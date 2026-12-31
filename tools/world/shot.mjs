// node shot.mjs tên_nhóm → out/<nhóm>.png dạng lưới. cams.mjs định nghĩa các nhóm
import {createRequire} from 'module';import http from 'http';import fs from 'fs';import path from 'path';
const {chromium}=createRequire('/')('playwright');const root=path.resolve('.');
const {CAMS}=await import('./cams.mjs');
const types={'.html':'text/html','.js':'text/javascript','.json':'application/json'};
const srv=http.createServer((q,r)=>{let u=decodeURIComponent(q.url.split('?')[0]);const f=path.join(root,u);fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b)})});
await new Promise(r=>srv.listen(0,'127.0.0.1',r));
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const [W,H]=(process.env.SIZE||'640x400').split('x').map(Number);
for(const n of process.argv.slice(2)){const list=CAMS[n];const p=await b.newPage({viewport:{width:W,height:H},deviceScaleFactor:1});p.on('pageerror',e=>console.log('ERR',e.message));const t=Date.now();
 await p.goto(`http://127.0.0.1:${srv.address().port}/page.html?data=${process.env.DATA||'data/world.json'}&cams=${encodeURIComponent(JSON.stringify(list))}`);await p.waitForFunction('window.READY',{timeout:60000});
 const shots=[];for(let i=0;i<list.length;i++)shots.push(await p.evaluate(i=>{shoot(i);return document.querySelector('canvas').toDataURL('image/jpeg',.9)},i));
 const cols=+(process.env.COLS||Math.ceil(Math.sqrt(list.length)));await p.setViewportSize({width:W*cols,height:H*Math.ceil(list.length/cols)});
 await p.setContent(`<body style="margin:0;display:grid;grid-template-columns:repeat(${cols},${W}px);font:700 18px sans-serif">`+shots.map((s,i)=>`<div style="position:relative;height:${H}px"><img src="${s}" style="display:block"><b style="position:absolute;left:8px;top:6px;color:#fff;text-shadow:0 0 4px #000">${list[i].n||''}</b></div>`).join('')+'</body>');
 await p.screenshot({path:`out/${process.env.PRE||''}${n}.png`});console.log(n,((Date.now()-t)/1000).toFixed(1)+'s');await p.close()}
await b.close();srv.close();
