/* Direct multiplayer. Gives the game the same small "room" object it was written for:
     lobby.join(name, host) -> room;  room.presence(patch), room.peers(), room.onPeers(fn, lost), room.leave()
   Every player links straight to every other player. A matchmaking server is only used to find each other: the host also
   listens on an id made from the game code (the "door"), which answers newcomers with the list of players. If two players
   cannot link directly, whoever is linked to both passes their updates on. */
(() => {
const PRE = 'lowsungolf1-', MAX = 4, BEAT = 1000, GONE = 9000;
const srv = new URLSearchParams(location.search).get('server');
const opt = () => {
  if (!srv) return {debug: 0};
  const [host, port] = srv.split(':');
  return {debug: 0, host, port: +port || 9000, path: '/', secure: false, config: {iceServers: []}};
};
const BUILD = window.GOLF_BUILD || 0;
const fail = code => Object.assign(new Error(code), {code});
const uid = () => PRE + 'p' + [...crypto.getRandomValues(new Uint8Array(12))].map(b => b.toString(16).padStart(2, '0')).join('');
const okId = s => typeof s === 'string' && /^lowsungolf1-p[0-9a-f]{24}$/.test(s);

/* open an id on the matchmaking server, and stay registered so people can still join later */
function register(id) {
  return new Promise((yes, no) => {
    const p = new Peer(id, opt()); let up = false, wait = 1000;
    const t = setTimeout(() => { p.destroy(); no(fail('offline')); }, 15000);
    p.on('open', () => { up = true; wait = 1000; clearTimeout(t); yes(p); });
    p.on('error', e => { if (up) return; clearTimeout(t); p.destroy(); no(fail(e.type === 'unavailable-id' ? 'taken' : 'offline')); });
    p.on('disconnected', () => { if (!up || p.destroyed) return; setTimeout(() => { if (!p.destroyed && p.disconnected) try { p.reconnect(); } catch (e) {} }, wait); wait = Math.min(wait * 2, 30000); });
  });
}
const send = (c, m) => { if (c.open) try { c.send(m); } catch (e) {} };

/* ask the door of a game who is in it */
function knock(p, code) {
  return new Promise((yes, no) => {
    const c = p.connect(PRE + code, {serialization: 'json', reliable: true});
    const end = (f, v) => { clearTimeout(t); p.off('error', bad); f(v); setTimeout(() => c.close(), 200); };
    const bad = e => { if (e.type === 'peer-unavailable') end(no, fail('no_game')); };
    const t = setTimeout(() => end(no, fail('blocked')), 20000);
    p.on('error', bad);
    c.on('data', m => {
      if (m && m.v !== BUILD) end(no, fail('version'));
      else if (m?.full) end(no, fail('full'));
      else if (Array.isArray(m?.players)) end(yes, m.players.filter(okId).slice(0, MAX - 1));
    });
  });
}

async function join(name, host) {
  const code = name.replace(/[^a-z-]/g, ''), me = uid(), self = await register(me);
  const mine = {}, links = new Map(), known = new Map(), tried = new Map();
  let q = 0, door = null, opening = false, closed = false, wasHost = false, changed = () => {}, lost = () => {}, due = false;
  /* known: player -> {pres, seq per key, seen, via: relayed or direct, links} */
  const tell = () => { if (due || closed) return; due = true; setTimeout(() => { due = false; if (!closed) changed(); }, 0); };
  const cast = (m, but) => { for (const [id, c] of links) if (id !== but) send(c, m); };
  const state = d => ({t: 's', f: me, q: ++q, d, l: [...links.keys()]});

  function drop(id) { if (known.delete(id)) tell(); const c = links.get(id); links.delete(id); c?.close(); }
  function take(from, m) {
    if (!m || typeof m !== 'object' || !okId(m.f) || m.f === me) return;
    const direct = m.f === from;
    if (!direct && links.has(m.f)) return;
    if (m.t === 'bye') { if (direct || known.has(m.f)) drop(m.f); }
    else if (m.t === 's' && Number.isInteger(m.q) && m.d && typeof m.d === 'object') {
      let k = known.get(m.f);
      if (!k) { if (known.size >= MAX + 2) return; known.set(m.f, k = {pres: {}, seq: {}, links: []}); }
      k.seen = performance.now();
      let news = false;
      for (const key of ['n', 'p', 'g']) if (key in m.d && !(k.seq[key] > m.q)) { k.seq[key] = m.q; if (key !== 'p' && JSON.stringify(k.pres[key]) !== JSON.stringify(m.d[key])) news = true; k.pres[key] = m.d[key]; }
      if (Array.isArray(m.l)) k.links = m.l.filter(okId).slice(0, MAX + 2);
      if (news) tell();
    } else return;
    /* pass on to anyone who has no direct link to this player */
    if (direct) for (const [id, c] of links) if (id !== from && !known.get(id)?.links.includes(from)) send(c, m);
  }
  function adopt(c) {
    const id = c.peer;
    if (!okId(id)) { c.close(); return; }
    const ready = () => {
      if (closed || links.get(id) === c) return;
      const old = links.get(id); links.set(id, c); old?.close();
      send(c, state({...mine}));
    };
    c.on('open', ready); if (c.open) ready();
    c.on('data', m => take(id, m));
    c.on('close', () => { if (links.get(id) === c) links.delete(id); });
    c.on('error', () => {});
  }
  const link = id => { if (id === me || links.has(id)) return; tried.set(id, performance.now()); const c = self.connect(id, {serialization: 'json', reliable: false}); if (c) adopt(c); };
  self.on('connection', adopt);
  self.on('error', () => {});

  function answer(p) {
    p.on('error', () => {});
    p.on('connection', c => c.on('open', () => {
      const ids = [me, ...known.keys()];
      send(c, ids.length >= MAX ? {v: BUILD, full: true} : {v: BUILD, players: ids});
      setTimeout(() => c.close(), 5000);
    }));
  }
  async function openDoor() {
    if (door || opening || closed) return; opening = true;
    try { const p = await register(PRE + code); if (closed || !wasHost) p.destroy(); else answer(door = p); }
    catch (e) { /* a host that crashed keeps the id for a while: the next beat tries again */ await new Promise(r => setTimeout(r, 4000)); }
    opening = false;
  }
  const shut = () => { door?.destroy(); door = null; };

  const beat = setInterval(() => {
    const now = performance.now(), {n, g} = mine;
    cast(state({n, g}));
    if (wasHost) openDoor();
    for (const [id, k] of known) {
      if (now - k.seen > GONE) { drop(id); continue; }
      /* two people who joined at the same moment may have missed each other */
      for (const x of k.links) if (x > me && !links.has(x) && now - (tried.get(x) || -1e9) > 15000) link(x);
    }
  }, BEAT);
  const quit = () => { if (closed) return; closed = true; clearInterval(beat); cast({t: 'bye', f: me}); removeEventListener('pagehide', quit); shut(); setTimeout(() => self.destroy(), 250); };
  addEventListener('pagehide', quit);

  try {
    if (host) { wasHost = true; const p = await register(PRE + code); answer(door = p); }
    else {
      const ids = await knock(self, code);
      ids.forEach(link);
      await new Promise((yes, no) => { const t0 = performance.now(), t = setInterval(() => { if (known.size) { clearInterval(t); yes(); } else if (performance.now() - t0 > 20000) { clearInterval(t); no(fail('blocked')); } }, 50); });
    }
  } catch (e) { quit(); throw e; }

  return {
    presence(d) {
      if ('g' in d) { if (d.g) { wasHost = true; openDoor(); } else if (mine.g) { wasHost = false; shut(); } }
      Object.assign(mine, d); cast(state(d)); return Promise.resolve();
    },
    peers: () => [{peer: me, sameTab: true, kind: 'viewer', presence: mine}, ...[...known].map(([peer, k]) => ({peer, sameTab: false, kind: 'viewer', presence: k.pres}))],
    onPeers(f, l) { changed = f; lost = l; },
    leave() { quit(); return Promise.resolve(); }
  };
}
/* there is no public list of games: people join with the code */
const lobby = {join, presence: () => Promise.resolve(), peers: () => [], onPeers() {}};
window.claude = {use: async n => n === 'room' ? lobby : null};
})();
