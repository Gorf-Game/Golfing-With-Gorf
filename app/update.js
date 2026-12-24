/* Finds the newest version of the game files. The host serves manifest.json: {build, shell, files: {name: sha256}} and the files under
   builds/<build>/. A download only counts once every file has arrived and matches, so a bad one can never replace a working game. */
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const SHELL = 1; /* raise when new game files need a newer exe */
const NAME = /^[a-z0-9][a-z0-9._-]{0,60}$/i, MAX = 30e6;
const sha = b => crypto.createHash('sha256').update(b).digest('hex');
const readJson = f => { try { return JSON.parse(fs.readFileSync(f, 'utf8')); } catch { return null; } };
const good = m => m && Number.isInteger(m.build) && m.build > 0 && Number.isInteger(m.shell) && m.files && typeof m.files === 'object'
  && 'index.html' in m.files && Object.keys(m.files).length <= 200 && Object.entries(m.files).every(([n, h]) => NAME.test(n) && /^[0-9a-f]{64}$/.test(h));
const whole = (dir, m) => { try { return Object.entries(m.files).every(([n, h]) => sha(fs.readFileSync(path.join(dir, n))) === h); } catch { return false; } };

async function pull(fetch, url, ms) {
  const r = await fetch(url, {cache: 'no-store', signal: AbortSignal.timeout(ms)});
  if (!r.ok) throw new Error(r.status + ' ' + url);
  const b = Buffer.from(await r.arrayBuffer()); if (b.length > MAX) throw new Error('too big: ' + url); return b;
}
/* returns {dir, build, how, needShell} */
async function newest({fetch, base, bundled, store}) {
  const own = readJson(path.join(bundled, 'build.json'))?.build || 0, saved = readJson(path.join(store, 'manifest.json'));
  const cached = () => { const m = saved; if (!good(m) || m.shell > SHELL || m.build <= own) return null; const dir = path.join(store, 'build-' + m.build); return whole(dir, m) ? {dir, build: m.build} : null; };
  const fall = (how, more) => ({...(cached() || {dir: bundled, build: own}), how, ...more});
  if (!base) return fall('no host');
  let m;
  try { m = JSON.parse(await pull(fetch, base + '/manifest.json', 5000)); if (!good(m)) throw new Error('bad manifest'); } catch (e) { return fall('offline: ' + e.message); }
  if (m.shell > SHELL) return fall('needs a newer exe', {needShell: true});
  if (m.build <= own) return {dir: bundled, build: own, how: 'bundled is newest'};
  if (saved?.build === m.build && cached()) return fall('up to date');
  const dir = path.join(store, 'build-' + m.build), tmp = path.join(store, 'tmp-' + process.pid);
  /* only files that changed are downloaded: the rest are copied from the last update or from the exe */
  const have = (n, h) => { for (const d of [good(saved) && path.join(store, 'build-' + saved.build), bundled]) if (d) try { const b = fs.readFileSync(path.join(d, n)); if (sha(b) === h) return b; } catch {} return null; };
  try {
    fs.rmSync(tmp, {recursive: true, force: true}); fs.mkdirSync(tmp, {recursive: true});
    await Promise.all(Object.entries(m.files).map(async ([n, h]) => {
      const b = have(n, h) || await pull(fetch, `${base}/builds/${m.build}/${n}`, 60000);
      if (sha(b) !== h) throw new Error('does not match: ' + n);
      fs.writeFileSync(path.join(tmp, n), b);
    }));
    fs.rmSync(dir, {recursive: true, force: true}); fs.renameSync(tmp, dir);
    fs.writeFileSync(path.join(store, 'manifest.new'), JSON.stringify(m)); fs.renameSync(path.join(store, 'manifest.new'), path.join(store, 'manifest.json'));
    for (const d of fs.readdirSync(store)) if (/^build-\d+$/.test(d) && d !== 'build-' + m.build) try { fs.rmSync(path.join(store, d), {recursive: true}); } catch {}
    return {dir, build: m.build, how: 'updated'};
  } catch (e) { try { fs.rmSync(tmp, {recursive: true, force: true}); } catch {} return fall('download failed: ' + e.message); }
}
module.exports = {newest, SHELL};
