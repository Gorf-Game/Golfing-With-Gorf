const {chromium}=require('/tmp/t/node_modules/playwright-core'),fs=require('fs');(async()=>{
const b=await chromium.launch({executablePath:'/usr/bin/google-chrome',args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--allow-file-access-from-files']});const p=await b.newPage({viewport:{width:320,height:200}});p.on('pageerror',e=>console.log('ERR',e.message));
await p.goto('file:///tmp/gd/ex/ex.html');await p.waitForFunction(()=>window.IN&&!document.getElementById('go').disabled,null,{polling:200,timeout:60000});await p.evaluate(()=>golf.stop());
fs.mkdirSync('out',{recursive:true});
const out=await p.evaluate(async()=>{const {T}=IN,R={files:{},raw:{}};const b64=u=>{let s='';const a=new Uint8Array(u);for(let i=0;i<a.length;i+=32768)s+=String.fromCharCode.apply(null,a.subarray(i,i+32768));return btoa(s)};
 const glb=o=>new Promise((y,n)=>new GLTFExporter().parse(o,r=>y(b64(r)),n,{binary:true}));
 const half=g=>{g=g.clone();const c=g.attributes.color;if(c)for(let i=0;i<c.array.length;i++)c.array[i]*=.5;return g};
 const inst={};const png=c=>c.toDataURL('image/png').split(',')[1];
 for(const e of EX){const G=new T.Group(),l=new T.Mesh(half(e.A.geometry),new T.MeshStandardMaterial()),w=new T.Mesh(half(e.B.geometry),new T.MeshStandardMaterial());l.name='leaf';w.name='wood';G.add(l,w);R.files[`${e.name}_${e.v}.glb`]=await glb(G);
  inst[`${e.name}_${e.v}`]={m:Array.from(e.A.instanceMatrix.array,x=>+x.toFixed(4)),c:Array.from(e.A.instanceColor.array,x=>+x.toFixed(3))};
  if(!R.raw['leaf_'+e.name]){R.raw['leaf_'+e.name]=b64(e.map.image.data);R.files['bark_'+e.name+'.png']=png(e.bark.image)}}
 R.files['turf_mown.png']=png(IN.mown.t.image);R.files['turf_long.png']=png(IN.long.t.image);
 const std=(o,name)=>{o=o.clone();o.name=name;o.visible=true;o.position.set(0,0,0);o.rotation.set(0,0,0);o.scale.set(1,1,1);o.traverse(m=>{m.visible=true;if(m.material){m.material=m.material.clone();m.material.envMap=null}});return o};
 for(let i=0;i<7;i++)R.files[`club_${i}.glb`]=await glb(std(IN.heads[i],'club'));
 R.files['hand_a.glb']=await glb(std(IN.handA,'hand'));R.files['hand_b.glb']=await glb(std(IN.handB,'hand'));R.files['buggy.glb']=await glb(std(IN.buggy,'buggy'));
 R.files['grip.png']=png(IN.gripT.image);R.files['shaft.png']=png(IN.stepT.image);
 R.json={inst,trees:golf.trees.map(t=>[t.x,t.z,t.y,t.s,t.k,t.tr]),mM:IN.mown.m.toArray(),lM:IN.long.m.toArray(),clubs:IN.CLUBS.map(c=>[c.n,c.v,c.d])};return R});
for(const n in out.files)fs.writeFileSync('out/'+n,Buffer.from(out.files[n],'base64'));for(const n in out.raw)fs.writeFileSync('out/'+n+'.rgba',Buffer.from(out.raw[n],'base64'));fs.writeFileSync('out/data.json',JSON.stringify(out.json));console.log(out.json.clubs,out.json.mM,out.json.lM,out.json.trees.length);
/* reference shots: exact velocity in, landing out; and scripted swings */
const ref=await p.evaluate(()=>{const {B,CLUBS,wind,sw}=IN,R={h:[],flight:[],swing:[]};IN.setrand();
 for(let i=0;i<400;i++){const x=-140+(i*37.7%320),z=35-(i*53.3%470);R.h.push([x,z,IN.H(x,z),IN.ground(x,z),IN.surf(x,z)])}
 document.getElementById('go').click();
 const settle=(cap)=>{let n=0;while(B.moving&&n++<240*60)IN.ballStep(1/240);return [B.x,B.y,B.z,n]};
 const starts=[[0,0],[5,-150],[30,-250],[46,-320],[-13,-212],[-30,-180]];
 for(let c=0;c<7;c++)for(const [sx,sz]of starts)for(const w of[[0,0],[2.5,-1.5]]){golf.wind.x=w[0];golf.wind.z=w[1];golf.put(sx,sz);const C=CLUBS[c],a=C.l*Math.PI/180,A=Math.atan2(IN.PIN.x-sx,-(IN.PIN.z-sz)),v=C.v*.9;
  B.v={x:Math.sin(A)*Math.cos(a)*v,y:Math.sin(a)*v,z:-Math.cos(A)*Math.cos(a)*v};const s=C.s*Math.PI/30;B.w={x:Math.cos(A)*s,y:-.1*s,z:Math.sin(A)*s};B.roll=!!C.putt;B.moving=true;B.t=0;B.still=0;
  R.flight.push({c,sx,sz,w,v:Object.values(B.v),s:Object.values(B.w),end:settle(),shots:golf.s.phase})}
 return R});
fs.writeFileSync('out/ref.json',JSON.stringify(ref));console.log(ref.flight.slice(0,3),ref.flight.map(f=>f.shots).filter((x,i,a)=>a.indexOf(x)===i));await b.close()})().catch(e=>{console.log('FAIL',e);process.exit(1)});
