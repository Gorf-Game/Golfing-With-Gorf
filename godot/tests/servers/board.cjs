const http=require('http'),{WebSocketServer,createWebSocketStream}=require('ws');
(async()=>{const m=require('aedes');const a=m.Aedes&&m.Aedes.createBroker?await m.Aedes.createBroker():m();
const s=http.createServer();new WebSocketServer({server:s}).on('connection',w=>a.handle(createWebSocketStream(w)));s.listen(+process.argv[2],'127.0.0.1',()=>console.log('board up'));
a.on('publish',(p,c)=>{if(c&&process.argv[3])console.log(p.topic.slice(0,40),p.payload.toString().slice(0,90))})})()
