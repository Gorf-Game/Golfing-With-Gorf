/* Turns the published web page into the desktop build: local files, direct multiplayer, a few words and two menu buttons. */
const fs = require('fs'); let s = fs.readFileSync('game.html', 'utf8');
const r = (a, b) => { if (s.split(a).length !== 2) throw new Error('expected exactly once: ' + a); s = s.replace(a, () => b); };
r('<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Instrument+Sans:wght@400;500;600&display=swap">',
  `<meta http-equiv="Content-Security-Policy" content="default-src 'self' data: blob:; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; connect-src *">
<style>@font-face{font-family:"Instrument Sans";src:url(font.woff2) format("woff2");font-weight:400 700}</style>`);
r('<script src="https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.min.js"></script>', '<script src="three.min.js"></script>\n<script src="peerjs.min.js"></script>\n<script src="build.js"></script>\n<script src="net.js"></script>');
r('Playing together needs everyone signed in to Claude and invited to this page.', 'Playing together is not available right now.');
r('Give the code to the others, or they can pick your game from the list.', 'Give this code to your friends. They type it in and press Join with code.');
r("mp.lobby.join('golf-'+code.toLowerCase())", "mp.lobby.join(code.toLowerCase(),host)");
r("e?.code==='limit_reached'?'No room for another game right now. Try again in a moment.':'Could not connect. Try again in a moment.'",
  "({no_game:'There is no game with that code.',full:'That game is full.',version:'You and the host have different versions. Both close the game and open it again to update.',offline:'Could not reach the matchmaking server. Check your internet connection.',blocked:'Found the game, but a network or firewall blocked the connection.',taken:'That code is in use. Press Host again for a new one.'})[e?.code]||'Could not connect. Try again in a moment.'");
r('<dl id="keysl">', '<button id="fsb">Full screen (F11)</button>\n  <button id="quitb">Quit to desktop</button>\n  <dl id="keysl">');
r("$('restart').addEventListener('click'", "$('fsb').addEventListener('click',()=>window.desktop?.fullscreen());$('quitb').addEventListener('click',()=>window.desktop?.quit());\n$('restart').addEventListener('click'");
fs.writeFileSync('app/game/index.html', s);
const c = (a, b) => fs.copyFileSync('node_modules/' + a, 'app/game/' + b);
c('three/build/three.min.js', 'three.min.js'); c('peerjs/dist/peerjs.min.js', 'peerjs.min.js');
c('@fontsource-variable/instrument-sans/files/instrument-sans-latin-wght-normal.woff2', 'font.woff2');

/* the build number: `node patch.js` keeps it, `node patch.js new` adds one. Then site/ holds what the host must serve. */
const cr = require('crypto'), old = JSON.parse(fs.existsSync('build-number.json') ? fs.readFileSync('build-number.json') : '{"build":1}').build;
const build = old + (process.argv[2] === 'new' ? 1 : 0), G = 'app/game/';
fs.writeFileSync('build-number.json', JSON.stringify({build})); fs.writeFileSync(G + 'build.json', JSON.stringify({build})); fs.writeFileSync(G + 'build.js', `window.GOLF_BUILD=${build};\n`);
const {SHELL} = require('./app/update.js'), out = `site/builds/${build}/`, files = {};
fs.mkdirSync(out, {recursive: true});
for (const n of fs.readdirSync(G)) { if (n === 'build.json') continue; const b = fs.readFileSync(G + n); files[n] = cr.createHash('sha256').update(b).digest('hex'); fs.writeFileSync(out + n, b); }
fs.writeFileSync('site/manifest.json', JSON.stringify({build, shell: SHELL, files}, null, 1));
console.log('build', build);
