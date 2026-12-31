// toạ độ góc máy: pt(vùng, t dọc trục, p ngang, cao) theo Zones.place
import fs from 'fs';
const S=fs.readFileSync(new URL('../../src/shared/Config/Zones.luau',import.meta.url),'utf8');const Z={};
for(const m of S.matchAll(/Id = "(\w+)"[^\n]*\n\s*X = (-?\d+), Z = (-?\d+), Angle = (\d+),( Flip = true,)? Stretch = ([\d.]+)/g)){const a=m[4]*Math.PI/180;Z[m[1]]={x:+m[2],z:+m[3],c:Math.cos(a),s:Math.sin(a),f:m[5]?-1:1,k:+m[6]}}
const pt=(z,t,p,y)=>{const q=Z[z];t=(t-620)*q.k;p*=q.f;return[(q.x+q.c*t-q.s*p)*1.5+72,y,(q.z+q.s*t+q.c*p)*1.5+48]};
const M={};for(const m of fs.readFileSync(new URL('../../src/shared/Config/Explore.luau',import.meta.url),'utf8').matchAll(/mark\("(\w+)", "(\w+)", "[^"]*", "[^"]*", "\w+", (-?\d+), (-?\d+)/g))M[m[1]]=[m[2],+m[3]+620,+m[4]];
const mark=(id,dy=26,d=62)=>{const[z,t,p]=M[id];const s=p>0?-1:1;return{n:id,eye:pt(z,t-d*.75,p+s*d*.65,26+dy),look:pt(z,t,p,26+dy*.35)}};
export const CAMS={
  top:[{n:'top',nofog:1,fov:46,eye:[330,1900,1450],look:[-960,0,-960],span:1500}],
 aerial:Object.keys(Z).map(z=>({n:z,eye:pt(z,250,-170,190),look:pt(z,610,10,20),span:330})),
 ground:Object.keys(Z).map(z=>({n:z,eye:pt(z,425,4,29),look:pt(z,560,-14,27),span:150})),
 inner:Object.keys(Z).map(z=>({n:z,eye:pt(z,560,-40,30),look:pt(z,660,40,24),span:150})),
 hub:[{n:'từ cầu',eye:pt('meadow',175,0,34),look:[0,40,0]},{n:'quảng trường',eye:[30,26,62],look:[-10,32,0]},{n:'trên cao',eye:[110,150,220],look:[0,20,0],span:200},{n:'cổng',eye:[0,27,60],look:[0,32,130]}],
 bridge:[{n:'trên cầu',eye:pt('meadow',160,0,31),look:pt('meadow',330,0,27)},{n:'bên hông',eye:pt('meadow',250,-90,34),look:pt('meadow',280,0,24)},{n:'vòng',eye:pt('forest',250,-150,60),look:pt('forest',560,-260,20),span:300}],
 marks1:['windmill','stonecircle','lookout','mothertree','shrine','lostcamp','pyramid','oasis','bones'].map(id=>mark(id,...({lookout:[30,70],mothertree:[60,130],pyramid:[50,110],windmill:[30,70]}[id]||[]))),
 marks2:['frozenship','icegate','peak','altar','forge','dragonnest','spire','skyisle','rift'].map(id=>mark(id,...({frozenship:[34,72],peak:[30,70],spire:[50,110],skyisle:[50,100]}[id]||[]))),
};
CAMS.inner2=[];for(const z of Object.keys(Z))CAMS.inner2.push({n:z,eye:pt(z,520,-70,30),look:pt(z,640,-20,24),span:120});
CAMS.camp=Object.keys(Z).map(z=>({n:z,eye:pt(z,438,-22,40),look:pt(z,474,6,22),span:70}));
CAMS.arena=Object.keys(Z).map(z=>({n:z,eye:pt(z,650,-50,56),look:pt(z,718,0,22),span:90}));
CAMS.gate=Object.keys(Z).map(z=>({n:z,eye:pt(z,520,0,40),look:pt(z,544,40,26),span:60}));
CAMS.sea=[{n:'cảng',eye:[262,46,70],look:[188,22,0],span:120},{n:'từ quảng trường ra cảng',eye:[96,30,0],look:[200,26,0]},{n:'hải đăng',eye:[250,30,40],look:[352,34,-22]},{n:'đảo nhỏ',eye:pt('meadow',240,20,40),look:[150,20,290],span:200},{n:'tàu',eye:[215,30,-60],look:[186,24,-18]},{n:'biển xa',eye:[-60,60,240],look:[-200,20,320],span:200}];
CAMS.gateway=Object.keys(Z).map(z=>({n:z,eye:pt(z,372,5,30),look:pt(z,412,0,30),span:70}));
CAMS.spawn=[{n:'lúc vào game',eye:[0,29,56],look:[0,28,0]},{n:'nhìn ra cảng',eye:[-40,40,30],look:[140,20,-10],span:150},{n:'cảng nhìn về',eye:[232,24,0],look:[120,28,0],span:140},{n:'trên cầu tới đảo',eye:pt('forest',300,3,34),look:pt('forest',440,0,30),span:180}];
CAMS.shore=Object.keys(Z).map(z=>({n:z,eye:pt(z,540,-330,34),look:pt(z,640,-120,26),span:240}));
CAMS.best=[{n:'',eye:[-150,95,250],look:[40,18,-20],span:260},{n:'',eye:pt('forest',330,-70,60),look:pt('forest',590,30,24),span:260},{n:'',eye:pt('volcano',360,120,60),look:pt('volcano',640,0,34),span:300},{n:'',eye:[265,40,80],look:[185,24,-6],span:120}];
CAMS.fix=[CAMS.inner2[3],CAMS.marks1[7],{n:'snow',eye:pt('snow',500,-60,40),look:pt('snow',600,-10,24),span:120},CAMS.marks1[6]];

// so sánh trước/sau: thị trấn và từng đảo ở tầm mắt người chơi
CAMS.hub2=[{n:'Hub',eye:[270,150,330],look:[-60,0,-60],span:420},{n:'Spawn',eye:[0,30,60],look:[0,28,0],span:90},{n:'Street',eye:[-34,28,58],look:[-62,24,104],span:80},{n:'Harbor',eye:[265,40,80],look:[185,24,-6],span:120}];
CAMS.isles=Object.keys(Z).map(z=>({n:z,eye:pt(z,520,-34,34),look:pt(z,640,-60,24),span:130}));
CAMS.wide=Object.keys(Z).map(z=>({n:z,eye:pt(z,395,-150,95),look:pt(z,640,-20,18),span:260}));
CAMS.falls=[['meadow',-1],['forest',1],['volcano',1],['crystal',1]].map(([z,s])=>({n:z,eye:pt(z,640,s*96,40),look:pt(z,752,s*118,28),span:110}));
CAMS.ponds=['meadow','forest','snow','crystal'].map(z=>({n:z,eye:pt(z,462,-58,34),look:pt(z,508,-84,18),span:60}));
CAMS.night=[{n:'hub',time:'night',eye:[-34,28,58],look:[-62,24,104],span:80},{n:'dusk',time:'dusk',eye:[232,28,10],look:[120,30,-4],span:140},{n:'night camp',time:'night',eye:pt('forest',425,4,31),look:pt('forest',480,-4,24),span:80},{n:'dusk bridge',time:'dusk',eye:[-200,38,40],look:[-250,24,-70],span:180}];

// bến cảng từng vùng: đứng ngoài khơi nhìn vào
CAMS.boats=[{n:'boats',fov:44,eye:[336,34,62],look:[318,18,-14],span:90},{n:'boats back',eye:[275,40,-70],look:[325,16,0],span:90},{n:'harbor',eye:[262,40,56],look:[196,22,0],span:120},{n:'dock deck',eye:[196,28,3],look:[232,20,0],span:60}];
let DOCKS={};try{DOCKS=JSON.parse(fs.readFileSync(new URL('./data/docks.json',import.meta.url),'utf8'))}catch{}
CAMS.docks=Object.entries(DOCKS).filter(([n])=>n!='hub').map(([n,[x,z,dx,dz,l]])=>({n,eye:[x+dx*(l+46)-dz*38,34,z+dz*(l+46)+dx*38],look:[x+dx*l*.3,20,z+dz*l*.3],span:150}));
CAMS.joins=[{n:'meadow-forest',eye:[-420,120,-180],look:[-540,14,-350],span:230},{n:'forest-desert',eye:[-690,120,-330],look:[-690,14,-560],span:230},{n:'desert-snow',eye:[-1200,120,-830],look:[-1010,14,-920],span:230},{n:'border',eye:[-548,30,-300],look:[-505,24,-420],span:120},{n:'bridge',eye:[-230,34,20],look:[-240,24,-66],span:150},{n:'volcano from sea',eye:[-1480,70,-860],look:[-1900,40,-940],span:420}];

// cổng dịch chuyển: khớp với Config/Checkpoints (trại + 21 dọc, 14 ngang; quay mặt về trại)
const gateCam=(n,x,z,dx,dz,y=20)=>({n,eye:[x+dx*36-dz*13,y+15,z+dz*36+dx*13],look:[x,y+9,z],span:90});
const zoneGate=z=>{const q=Z[z],cx=q.x-q.c*150*q.k,cz=q.z-q.s*150*q.k,ox=q.c*21-q.s*14,oz=q.s*21+q.c*14,d=Math.hypot(ox,oz);return gateCam(z,cx+ox,cz+oz,-ox/d,-oz/d)};
CAMS.portal=[gateCam('hub',0,-80,0,1),...Object.keys(Z).map(zoneGate)];
CAMS.portal2=[{n:'từ chỗ vào game',eye:[14,34,52],look:[0,30,-80],span:160},gateCam('cove',120,-590,-.47,.88),gateCam('frost',-1190,-1660,.77,.64)];
CAMS.afk=[{n:'afk',nofog:1,eye:[3200,352,-3118],look:[3200,322,-3200],span:120},{n:'afk gần',nofog:1,eye:[3172,334,-3176],look:[3196,323,-3204],span:90}];

// phòng dungeon, raid, tháp: dữ liệu ở data/rooms.json (rooms.luau), tâm phòng khớp với bảng nó in ra
const eyeIn=(n,x,z,h,time)=>({n,time,fog:'#2c2242',eye:[x+3,316,z-h+5],look:[x,303,z+8],span:80});
CAMS.rooms=[{n:'dungeon toàn cảnh',time:'dusk',eye:[3260,470,2930],look:[3365,300,3150],span:260},eyeIn('cỏ, phòng đầu',3420,3000,34,'dusk'),eyeIn('sa mạc, bẫy',3944,3000,34,'dusk'),eyeIn('sa mạc, trùm',3944,3320,42,'dusk'),eyeIn('pha lê, kho báu',4156,3104,34,'night'),eyeIn('pha lê, trùm',4156,3320,42,'night')];
CAMS.raids=[...[[4680,'Stone Colossus'],[5100,'Storm Leviathan'],[5520,'World Eater']].map(([x,n])=>({n,time:'dusk',fog:'#78304f',eye:[x+14,326,2924],look:[x,316,3000],span:130})),{n:'raid toàn cảnh',time:'dusk',eye:[4680,430,2860],look:[4680,300,3000],span:160},{n:'tháp cỏ',eye:[5948,316,2964],look:[5940,304,3006],span:90},{n:'tháp toàn cảnh',eye:[6360,400,2890],look:[6360,304,3006],span:90}];
CAMS.prev=[CAMS.rooms[2],CAMS.rooms[4],CAMS.rooms[0],CAMS.raids[0],CAMS.raids[1],CAMS.raids[4]];CAMS.prevgate=[CAMS.portal[1]];

// khu boss: nhìn từ lối vào, và nhìn từ trên cao. f = khoảng cách về phía lối vào, s = lệch ngang
const LAIR={};for(const m of S.matchAll(/Id = "(\w+)"[\s\S]*?Trail = \{[^\n]*\{ (-?\d+), (-?\d+) \} \}, Arena = \{ (-?\d+), (-?\d+) \}/g))LAIR[m[1]]=m.slice(2,6).map(Number);
const lair=(z,f,s,y)=>{const[a,b,c,d]=LAIR[z];const o=pt(z,620+c,d,0),q=pt(z,620+a,b,0),l=Math.hypot(q[0]-o[0],q[2]-o[2]),x=(q[0]-o[0])/l,w=(q[2]-o[2])/l;return[o[0]+x*f-w*s,y,o[2]+w*f+x*s]};
CAMS.lair=Object.keys(Z).map(z=>({n:z,eye:lair(z,118,14,33),look:lair(z,0,-4,44),span:150}));
CAMS.lairtop=Object.keys(Z).map(z=>({n:z,eye:lair(z,120,-90,150),look:lair(z,-8,0,24),span:170}));
CAMS.lairin=Object.keys(Z).map(z=>({n:z,eye:lair(z,34,10,31),look:lair(z,-60,-6,50),span:120}));
CAMS.lairfar=Object.keys(Z).map(z=>({n:z,eye:pt(z,520,-30,58),look:lair(z,-40,0,44),span:220}));

// khu chợ từng vùng: nhìn từ phía trại vào, và từ trên cao; xe Travelling Market (vị trí do export.luau ghi)
const YARDS={};for(const m of S.matchAll(/Id = "(\w+)"[\s\S]*?Camp = \{ (-?\d+), (-?\d+) \}, Market = \{ (-?\d+), (-?\d+) \}/g))YARDS[m[1]]=m.slice(2,6).map(Number);
const yardCam=(z,f,s,y)=>{const[a,b,c,d]=YARDS[z];const o=pt(z,620+c,d,0),q=pt(z,620+a,b,0),l=Math.hypot(q[0]-o[0],q[2]-o[2]),x=(q[0]-o[0])/l,w=(q[2]-o[2])/l;return[o[0]+x*f-w*s,y,o[2]+w*f+x*s]};
CAMS.market=Object.keys(Z).map(z=>({n:z,eye:yardCam(z,42,6,34),look:yardCam(z,0,0,24),span:80}));
CAMS.markettop=Object.keys(Z).map(z=>({n:z,eye:yardCam(z,60,-50,86),look:yardCam(z,4,0,20),span:120}));
CAMS.marketin=Object.keys(Z).map(z=>({n:z,eye:yardCam(z,14,0,30),look:yardCam(z,-16,0,25),span:60}));
CAMS.bench=Object.keys(Z).map(z=>({n:z,eye:yardCam(z,19,-3,31),look:yardCam(z,-2,-5.8,22),span:40}));
try{const[x,y,z,a,b]=JSON.parse(fs.readFileSync(new URL('./data/caravan.json',import.meta.url),'utf8'));CAMS.caravan=[{n:'gần',eye:[x+a*30-b*10,y+12,z+b*30+a*10],look:[x,y+9,z],span:60},{n:'xa',eye:[x+a*95-b*60,y+24,z+b*95+a*60],look:[x,y+24,z],span:130}]}catch{CAMS.caravan=[]}

// tầm mắt người chơi: up = cao hơn mặt đất bao nhiêu (độ cao đất do export.luau ghi vào data/ups.json)
const see=(n,a,b,up=8.5,lup=4,o={})=>({n,up,lup,eye:[a[0],28,a[2]],look:[b[0],24,b[2]],span:90,...o});
const cp=(z,f,s)=>{const[a,b]=YARDS[z];return pt(z,620+a+f/Z[z].k,b+s,0)}; // f dọc trục, s ngang, tính từ lửa trại (stud)
CAMS.eyecamp=Object.keys(Z).map(z=>see(z,cp(z,-30,-7),cp(z,2,4)));
CAMS.eyefire=Object.keys(Z).map(z=>see(z,cp(z,-15,12),cp(z,3,-7),7,2.5,{span:50}));
CAMS.eyetrail=Object.keys(Z).map(z=>see(z,pt(z,525,-8,0),pt(z,620,8,0)));
CAMS.eyewild=Object.keys(Z).map(z=>see(z,pt(z,556,-52,0),pt(z,624,-84,0)));
CAMS.eyewild2=Object.keys(Z).map(z=>see(z,pt(z,640,58,0),pt(z,560,82,0)));
CAMS.eyemarket=Object.keys(Z).map(z=>see(z,yardCam(z,31,3,0),yardCam(z,0,-2,0),8.5,5));
CAMS.eyestall=Object.keys(Z).map(z=>see(z,yardCam(z,6,3,0),yardCam(z,2,-16,0),7.5,5,{span:40}));
CAMS.eyebench=Object.keys(Z).map(z=>see(z,yardCam(z,13,0,0),yardCam(z,-4,1,0),8,3.6,{span:40}));
CAMS.eyelair=Object.keys(Z).map(z=>see(z,lair(z,96,6,0),lair(z,40,0,0),8.5,12));
CAMS.eyehub=[see('chỗ vào game',[0,0,58],[0,0,0],9,9),see('đường ra cổng',[-38,0,-22],[-92,0,-53],8.5,7),see('chợ thị trấn',[46,0,20],[84,0,4],8.5,6),see('đền',[-44,0,8],[-84,0,0],8.5,6),see('ghế, bồn hoa',[-20,0,36],[-50,0,30],7.5,3),see('nhà dân',[70,0,66],[100,0,112],8.5,8),see('ruộng',[-66,0,28],[-86,0,52],9,3),see('ra cảng',[92,0,4],[150,0,0],8.5,7),see('vườn thú',[-24,0,48],[-44,0,78],8,5)];
CAMS.eyemark1=['windmill','stonecircle','lookout','mothertree','shrine','lostcamp','pyramid','oasis','bones'].map(id=>{const c=mark(id,0,{mothertree:62,pyramid:78,lookout:52}[id]||46);return see(id,c.eye,c.look,8.5,8)});
CAMS.eyemark2=['frozenship','icegate','peak','altar','forge','dragonnest','spire','skyisle','rift'].map(id=>{const c=mark(id,0,{peak:52,spire:60,skyisle:62}[id]||46);return see(id,c.eye,c.look,8.5,8)});
CAMS.eyeshore=Object.keys(Z).map(z=>see(z,pt(z,560,-150,0),pt(z,600,-230,0),9,2,{span:120}));
try{const U=JSON.parse(fs.readFileSync(new URL('./data/ups.json',import.meta.url),'utf8'));for(const g of Object.values(CAMS))for(const v of g)if(v.up){const h=p=>U[p[0].toFixed(1)+','+p[2].toFixed(1)]??20;v.eye[1]=h(v.eye)+v.up;v.look[1]=h(v.look)+v.lup}}catch{}
try{CAMS.props=JSON.parse(fs.readFileSync(new URL('./data/props_cams.json',import.meta.url),'utf8'))}catch{}

// khu chợ từng vùng: đứng trên cao phía cổng nhìn vào, và tầm mắt người chơi
const STALLS={};for(const m of S.matchAll(/Id = "(\w+)"[\s\S]*?Camp = \{ (-?\d+), (-?\d+) \}, Market = \{ (-?\d+), (-?\d+) \}/g))STALLS[m[1]]=[+m[2],+m[3],+m[4],+m[5]];
const stallCam=(z,back,up,fwd,h)=>{const q=Z[z],[ct,cp,t,p]=STALLS[z],a=pt(z,620+ct,cp,0),b=pt(z,620+t,p,0),d=Math.hypot(a[0]-b[0],a[2]-b[2]),u=[(a[0]-b[0])/d,(a[2]-b[2])/d];return{n:z,eye:[b[0]+u[0]*back,20+up,b[2]+u[1]*back],look:[b[0]-u[0]*fwd,20+h,b[2]-u[1]*fwd],span:130}};
CAMS.market=Object.keys(Z).map(z=>stallCam(z,78,62,6,0));
CAMS.market2=Object.keys(Z).map(z=>stallCam(z,34,9,26,5));

// người câu cá ở đầu bến
CAMS.angler=Object.entries(DOCKS).filter(([n])=>['hub','meadow','snow','cove'].includes(n)).map(([n,[x,z,dx,dz,l]])=>{const w=n=='hub'?19.6:8.4;const px=x+dx*l-dz*w,pz=z+dz*l+dx*w;return{n,eye:[px+dx*13+dz*9,25,pz+dz*13-dx*9],look:[px,20,pz],span:30}});
