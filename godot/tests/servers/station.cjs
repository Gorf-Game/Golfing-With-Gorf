// Radio stations for tests/radio.sh: /live/<file> sends an MP3 file over and over, four seconds at once and then at its own pace, in pieces of any size. /fast/ does not wait, /cut/ hangs up after five seconds,
// /moved/ sends you on to /live/, /mute/ answers and says nothing, and anything else is 404. Usage: node station.cjs <port> <folder>
const http = require('http'), fs = require('fs')
let now = 0
http.createServer((q, r) => {
  const [, how, name] = q.url.split('/')
  if (how === 'count') return r.end(String(now))
  if (how === 'moved') { r.writeHead(302, {Location: '/live/' + name}); return r.end() }
  if (!['live', 'fast', 'cut', 'mute'].includes(how)) { r.writeHead(404); return r.end() }
  now++
  const f = fs.readFileSync(process.argv[3] + '/' + name), pace = Number(name.match(/_(\d+)k/)[1]) * 125, from = Date.now()
  r.useChunkedEncodingByDefault = false
  r.writeHead(200, {'Content-Type': 'audio/mpeg', Connection: 'close'})
  let at = 0
  const t = setInterval(() => {
    if (how === 'mute') return
    const s = (Date.now() - from) / 1000
    if (how === 'cut' && s > 5) return r.destroy()
    let due = how === 'fast' ? Math.min(at + 60000, f.length) : (s + 4) * pace
    while (at < due) { const a = at % f.length, n = Math.min(1 + Math.floor(Math.random() * 3000), f.length - a); r.write(f.subarray(a, a + n)); at += n }
  }, 50)
  r.on('close', () => { now--; clearInterval(t) })
}).listen(Number(process.argv[2]))
