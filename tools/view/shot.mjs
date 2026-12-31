import {createRequire} from 'module';import http from 'http';import fs from 'fs';import path from 'path';
const {chromium}=createRequire('/')('playwright');const root=process.cwd();
const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.woff2':'font/woff2','.png':'image/png'};
const srv=http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b)})});
await new Promise(r=>srv.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+srv.address().port;const DPR=+(process.env.DPR||1),OUT=process.env.OUT||(DPR>1?'out2':'out');fs.mkdirSync(OUT,{recursive:true});
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
for(const a of process.argv.slice(2)){const[f,bg,extra]=a.split(',');const d=JSON.parse(fs.readFileSync('data/'+f+'.json'));const p=await b.newPage({viewport:{width:d.w,height:d.h},deviceScaleFactor:DPR});p.on('pageerror',e=>console.log(f,'ERR',e.message));p.on('console',m=>m.type()==='error'&&!m.text().includes('404')&&console.log(f,m.text()));const t=Date.now();
 await p.goto(`${base}/page.html?f=${f}&dpr=${DPR}${bg?'&bg='+bg:''}${extra?'&'+extra:''}`);await p.waitForFunction('window.READY',{timeout:40000}).catch(e=>console.log(f,'timeout'));await p.waitForTimeout(150);await p.screenshot({path:`${OUT}/${f}${extra?'_clean':''}.png`});const o=await p.evaluate('window.OVER||[]');console.log(f,((Date.now()-t)/1000).toFixed(1)+'s',o.length?'TRÀN CHỮ: '+o.slice(0,12).join(' ; '):'');await p.close()}
await b.close();srv.close();
