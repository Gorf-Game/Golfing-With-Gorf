// forgets a door 4 seconds after it opens, without telling it; later doors stay
const {WebSocketServer,WebSocket}=require('ws');let n=0;new WebSocketServer({port:9127,host:'127.0.0.1'}).on('connection',(w,q)=>{const door=!/id=gorf18-p[0-9a-f]{24}/.test(q.url);const u=new WebSocket('ws://127.0.0.1:9124'+q.url);
u.on('message',d=>w.readyState==1&&w.send(d.toString()));const early=[];let up=0;w.on('message',d=>up?u.readyState==1&&u.send(d.toString()):early.push(d.toString()));u.on('open',()=>{up=1;early.forEach(x=>u.send(x))});w.on('close',()=>u.close());u.on('error',()=>{});w.on('error',()=>{});
if(door&&n++==0)setTimeout(()=>{console.log('forgot a door');u.close()},4000)})
