import {createRequire} from 'module';import http from 'http';import fs from 'fs';import path from 'path';
const {chromium}=createRequire('/')('playwright');const root=process.cwd();
const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.woff2':'font/woff2','.png':'image/png'};
const srv=http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,b)=>{if(e){q.url.includes('favicon')||console.log('404',q.url);r.writeHead(404);r.end();return}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b)})});
await new Promise(r=>srv.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+srv.address().port;
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
// tên[:kích thước][:r=độ nét][:notext][:o=tên file ảnh]
for(const a of process.argv.slice(2)){const[n,...x]=a.split(':');const size=x.find(v=>/^\d+x\d+$/.test(v))||'1920x1080',r=(x.find(v=>v.startsWith('r='))||'r=1').slice(2),nt=x.includes('notext');const[w,h]=size.split('x').map(Number);const D=+(process.env.DSF||1);
 const p=await b.newPage({viewport:{width:w,height:h},deviceScaleFactor:D});p.on('pageerror',e=>console.log(n,'ERR',e.message,(e.stack||'').slice(0,300)));p.on('crash',()=>console.log(n,'CRASH'));p.on('console',m=>m.type()==='error'&&console.log(n,m.text().slice(0,300)));const t=Date.now();
 await p.goto(`${base}/page.html?s=${n}&size=${size}&r=${r}${nt?'&notext=1':''}`);await p.waitForFunction('window.READY',{timeout:70000}).catch(()=>console.log(n,'timeout'));await p.screenshot({path:`out/${x.find(v=>v.startsWith('o='))?.slice(2)||n}${nt?'_notext':''}${process.env.SUF||''}.png`,timeout:60000,omitBackground:/^(logo|cap)/.test(n)});console.log(n,((Date.now()-t)/1000).toFixed(1)+'s');await p.close()}
await b.close();srv.close();
