const {chromium}=require('/tmp/t/node_modules/playwright-core'),fs=require('fs');(async()=>{
const b=await chromium.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--allow-file-access-from-files']});const p=await b.newPage({viewport:{width:320,height:200}});
await p.goto('file:///tmp/gd/ex/ex.html');await p.waitForFunction(()=>window.IN&&!document.getElementById('go').disabled,null,{polling:200,timeout:60000});
const out=await p.evaluate(()=>{golf.stop();IN.setrand();document.getElementById('go').click();const R=[],{B,sw,wind}=IN;wind.x=wind.z=0;
 for(const [x,z] of [[0,0],[5,-150],[46,-322]])for(const c of (z<-300?[6]:[0,3,5]))for(const [back,thru,dy,drift] of [[14,-60,0,0],[14,-40,0,0],[7,-45,0,0],[14,-50,3,0],[14,-50,-6,0],[14,-110,0,0]]){
  const k=c===6?.35:1;golf.put(x,z);IN.club=c;golf.press();for(let i=0;i<80;i++)golf.tick(1/60);
  const shot={x,z,c,aim:IN.aim,m:[]};const mv=(dx,dy)=>{golf.move(dx,dy);shot.m.push([dx,dy]);golf.tick(1/60)};
  for(let i=0;i<30;i++)mv(back*k,0);for(let i=0;i<15;i++)mv(0,0);let n=0;while(!B.moving&&!sw.hitDone&&n++<60)mv(thru*k,dy);
  shot.v=[B.v.x,B.v.y,B.v.z];shot.w=[B.w.x,B.w.y,B.w.z];shot.rate=sw.rate;shot.off=sw.off;shot.top=sw.top;let g=0;while(B.moving&&g++<3600)golf.tick(1/60);shot.end=[B.x,B.z];R.push(shot);for(let i=0;i<5;i++)golf.tick(1/60)}
 return R});fs.writeFileSync('/tmp/gd/ex/out/swing.json',JSON.stringify(out));console.log(out.map(s=>[s.c,s.rate.toFixed(2),s.off.toFixed(3),s.end.map(v=>v.toFixed(1)).join()].join(' ')).join('\n'));await b.close()})().catch(e=>{console.log('FAIL',e.message);process.exit(1)});
