import * as K from './kit.js';
const sheet=(z,kind,ids,cols,dx,dy,o={})=>{const rows=Math.ceil(ids.length/cols),h=rows*dy,w=cols*dx;const d=Math.max(h,w*z.h/z.w)*2.1;const st=K.stage({...z,eye:[-d*.12,h*.5+d*.14,d],look:[0,h*.46,0],fov:30,exp:.92,sky:['#5a78d8','#8fb2f6','#b9cdf4'],light:{span:h+w*.6,keyP:[-14,22,18],keyI:2.6,rims:[[0x9fb8ff,1.4,[14,10,-16]]]},...o});ids.forEach((id,i)=>st.put(K.rig(kind,id,o.opt?o.opt(id,i):{}),(i%cols-(cols-1)/2)*dx,(rows-1-Math.floor(i/cols))*dy,0,o.yaw??-24));return st};
// Phóng to vài mô hình: zoom~<nhóm>~<id,id,...>~<số cột>~<góc xoay>~<khoảng cách ngang>. Nhóm: hero enemy weapon2 item2 pet. Cỡ mô hình tự canh, góc 180 là nhìn từ sau lưng
export const zoom=(z,n)=>{const[,kind,ids,cols='3',yaw='-28',gap='11']=n.split('~'),L=ids==='all'?Object.keys(K.MODELS[kind]):ids.split(','),C=Math.min(+cols,L.length),rows=Math.ceil(L.length/C);
 const box=id=>{let a=[1e9,1e9,1e9],b=[-1e9,-1e9,-1e9];for(const p of K.MODELS[kind][id].parts)for(let i=0;i<3;i++){const r=(p[9+i]!==undefined?0:0);a[i]=Math.min(a[i],p[6+i]);b[i]=Math.max(b[i],p[6+i])}return[a,b]};
 const D=11,X=+gap,st=K.stage({...z,eye:[0,rows*D*.5+1.6,rows*D*1.95*Math.max(1,C*X/(rows*D)*z.h/z.w)],look:[0,rows*D*.5-.2,0],fov:30,exp:.95,sky:['#5a78d8','#8fb2f6','#b9cdf4'],light:{span:rows*D+C*X*.6,keyP:[-14,22,18],keyI:2.6,rims:[[0x9fb8ff,1.4,[14,10,-16]]]}});
 L.forEach((id,i)=>{const[a,b]=box(id),h=Math.max(b[1]-a[1],b[0]-a[0],b[2]-a[2],1)+.6,k=9/h,g=K.rig(kind,id,kind==='hero'?{weapon:W[id],pose:{weapon:[-55,0,0],ArmR:[14,0,8],ArmL:[-10,0,-8]}}:{});st.put(g,(i%C-(C-1)/2)*X,(rows-1-Math.floor(i/C))*D+.6-a[1]*k,0,+yaw,k)});return st};
const M=K.MODELS,H=['novice','ronin','thief','druid','icemage','berserker','blossom','dragoon','saint','assassin','voidking','emperor','archer','wizard'],W={novice:'iron',archer:'frost',wizard:'void',ronin:'katana',thief:'scimitar',druid:'katana',icemage:'frost',berserker:'magma',blossom:'demon',dragoon:'magma',saint:'scimitar',assassin:'void',voidking:'void',emperor:'scimitar'};
const small=id=>{const p=M.enemy[id].parts;let m=0;for(const q of p)m=Math.max(m,q[7]);return m<9};

const {THREE}=K,HR=(id,o={})=>K.hero(id,{weapon:W[id],...o}),PET=(id,o)=>K.rig('pet',id,o),EN=(id,o)=>K.rig('enemy',id,o);
const place=(at,yaw,o={})=>{const r=yaw*Math.PI/180;return{at,right:[Math.cos(r),0,-Math.sin(r)],back:[Math.sin(r),0,Math.cos(r)],y:20,...o}};
const GRASS=['#6fc552','#7bd05c','#66b94b','#74ca56'],DAY=['#1f6fe0','#6cc0ff','#d8f2ff'];
const stepH=(cx,cz,rx,rz,top)=>(x,z)=>{const q=Math.hypot((x-cx)/rx,(z-cz)/rz)+.06*Math.sin(x*1.7)*Math.cos(z*1.3);return q>1?null:q>.86?top-2:q>.7?top-1:top};
// chỗ đứng trong một vùng: t dọc trục, p ngang (như Zones.place), nhìn dọc theo trục vào sâu
const spot=async(id,t,p)=>{const e=await(await fetch(`/data/env_${id}.json`)).json();const[dx,dz]=e.dir,[sx,sz]=e.side;return{at:[e.cx+dx*t+sx*p,e.cz+dz*t+sz*p],yaw:Math.atan2(-dx,-dz)*180/Math.PI}};
const CR=await spot('crystal',-180,0),VO=await spot('volcano',-108,0),ME=await spot('meadow',-218,-40);
const FIRE=['#fff3b0','#ffe066','#ffc02e','#ff9a1e','#ff6a14'];
const BG=[[-150,-300],-152,{y:46}],MAIN=[[-190,40],72,{y:34,skip:(p,v)=>Math.abs(v.x)<29&&v.z>-15&&v.z<30&&v.y>-1}],PETS=[ME.at,ME.yaw,{y:26,skip:(p,v)=>Math.abs(v.x)<29&&v.z>-15&&v.z<30&&v.y>-1}];
const CAP={boss:[['EPIC','BOSSES'],'#ffe94a','#ff3a12'],pets:[['36 PETS'],'#fff27a','#ff5ab0'],heroes:[['14 HEROES'],'#9ff4ff','#8a3aff'],islands:[['OPEN WORLD'],'#fff27a','#ff7a1a'],pvp:[['PVP'],'#ffe94a','#ff3a5a']};
// tư thế
const P={
 guardR:{ArmR:[70,10,10],ArmL:[-20,0,-14],LegL:[18,0,-4],LegR:[-22,0,4],weapon:[-40,0,-14],Torso:[4,12,0]},
 slash:{ArmR:[150,0,-26],ArmL:[-36,0,-22],LegL:[46,0,-6],LegR:[-34,0,6],weapon:[-30,0,0],Torso:[16,-18,0],Cape:[-38,0,0],Head:[-8,14,0]},
 cast:{ArmR:[96,8,12],ArmL:[78,-10,-34],LegL:[12,0,-4],LegR:[-14,0,5],weapon:[-78,0,0],Torso:[-4,0,0],Cape:[-24,0,0]},
 leap:{ArmR:[168,0,18],ArmL:[36,0,-46],LegL:[62,0,-8],LegR:[-28,0,8],weapon:[-52,0,0],Torso:[14,10,0],Cape:[-46,0,0],WingL:[0,-24,8],WingR:[0,24,-8]},
 stand:{ArmR:[16,0,10],ArmL:[-10,0,-10],LegL:[6,0,-3],LegR:[-6,0,3],weapon:[-58,0,0],Cape:[-12,0,0]},
 cheer:{ArmR:[158,0,16],ArmL:[20,0,-18],LegL:[8,0,-4],LegR:[-8,0,4],weapon:[-80,0,0],Cape:[-16,0,0],WingL:[0,-16,6],WingR:[0,16,-6]},
};
const icon=async z=>{const st=K.stage({...z,eye:[0,5.7,11.6],look:[.1,5.3,0],fov:35,exp:1.04,sky:['#2a0a78','#8a2ae8','#ff7a3a'],light:{keyP:[-6,10,16],keyI:3,span:14,amb:1,rims:[[0xff7a2a,3.6,[6,5,-9]],[0x6ad8ff,2.4,[-9,5,-7]]]}});
  K.rays(st,[0,5,-12],42,'#ffc83e','#6a1ee0',1,12);
  st.put(HR('dragoon',{weapon:null,pose:{ArmR:[-14,0,20],ArmL:[-10,0,-24],Torso:[3,-8,0],Head:[2,4,0],WingL:[0,-20,8],WingR:[0,20,-8]}}),-1.1,.7,0,6,1.18);
  for(const[r,x]of[[-34,-.6],[34,.4]]){const w=new THREE.Group();w.add(K.boxes(M.weapon['magma:lancer'],{glow:1.5}));w.scale.setScalar(1.5);w.position.set(x,4.6,-2.4);w.rotation.z=r*Math.PI/180;st.scene.add(w)}
  st.put(PET('icedragon',{pose:{WingL:[0,0,-28],WingR:[0,0,28]}}),1.9,2.1,3.2,-20,1.1);
  K.jet(st,[-3.6,0,-4],[-4.6,8,-5],{n:90,w0:4.4,w1:1,s:.46,grow:-.5,c:FIRE});K.jet(st,[4.2,0,-4],[4.8,7,-5],{n:90,w0:4.4,w1:1,s:.46,grow:-.5,c:FIRE});K.bits(st,{n:36,box:[-4.6,1,-3,4.6,9.6,2],s:.2,c:['#ffd23e','#ff8a1e','#fff3b0'],spin:1});return st};
const icL=(a,b,o={})=>({keyP:[-6,10,16],keyI:3,span:16,amb:1,rims:[[a,3.6,[6,5,-9]],[b,2.6,[-9,5,-7]]],...o});
const ICONS={
 // A: anh hùng + rồng băng, cận mặt
 icon_a:async z=>{const st=K.stage({...z,eye:[0,6.1,10.6],look:[.45,5.7,0],fov:35,exp:1.0,bloom:[.18,.4,1.2],sky:['#2a0a78','#8a2ae8','#ff7a3a'],light:icL(0xff7a2a,0x6ad8ff)});
  K.rays(st,[0,5.6,-12],42,'#ffc83e','#6a1ee0',1,12);
  st.put(HR('dragoon',{weapon:null,pose:{ArmR:[-14,0,22],ArmL:[-10,0,-26],Torso:[3,-10,0],Head:[3,6,-3],WingL:[0,-20,8],WingR:[0,20,-8]}}),-1.05,1.0,0,8,1.2);
  const w=new THREE.Group();w.add(K.boxes(M.weapon['magma:lancer'],{glow:1.5}));w.scale.setScalar(1.55);w.position.set(.5,4.9,-2.2);w.rotation.z=-36*Math.PI/180;st.scene.add(w);
  st.put(PET('icedragon',{pose:{WingL:[0,0,-28],WingR:[0,0,28]}}),1.75,3.05,3,-20,.98);
  K.jet(st,[-3.4,1,-4],[-4.4,9,-5],{n:90,w0:4,w1:1,s:.42,grow:-.5,c:FIRE});K.jet(st,[4,1,-4],[4.6,8.4,-5],{n:90,w0:4,w1:1,s:.42,grow:-.5,c:FIRE});
  K.bits(st,{n:34,box:[-4,2.4,-3,4,9.4,2],s:.17,c:['#ffd23e','#ff8a1e','#fff3b0'],spin:1});return st},
 // B: rồng lửa nhỏ nở từ trứng
 icon_b:async z=>{const st=K.stage({...z,eye:[-1.1,3.9,7.9],look:[.05,2.3,0],fov:38,exp:.98,bloom:[.14,.4,1.3],sky:['#0a2a9a','#1466e0','#28c0ff'],light:icL(0xffc04a,0x7ad0ff,{amb:.8,keyI:2.6})});
  K.rays(st,[0,2.4,-9],30,'#7ae0ff','#1a5aff',.5,12);
  st.put(PET('b_dragon',{pose:{WingL:[0,0,-30],WingR:[0,0,30],Tail:[0,20,0]}}),0,.7,0,16,1.28);
  const egg=['#8a3af0','#7a2ee0','#9a4cff'],l=[];for(let a=0;a<40;a++)for(let y=0;y<9;y++){const t=a/40*6.283,r=1.55+.3*Math.sin((y+1)/9*3.0),top=4.6+1.9*Math.abs(Math.sin(a*1.31+.6))-1.4*Math.max(0,Math.sin(t));if(y>top)continue;l.push({p:[Math.round(Math.cos(t)*r/.28)*.28,-.9+y*.28,Math.round(Math.sin(t)*r/.28)*.28],s:.285,c:y===3||(y===2||y===4)&&a%4<2?'#4ae0ff':egg[(a+y)%3]})}
  K.solids(st,l);
  K.bits(st,{n:34,box:[-3.4,.2,-3,3.4,5.8,-.4],s:.2,c:['#fff27a','#ffffff','#ffb02e'],spin:1});return st},
 // C: hai anh hùng đối đầu, sáng và tối
 icon_c:async z=>{const st=K.stage({...z,eye:[0,6.1,15.2],look:[0,5.75,0],fov:35,exp:.98,bloom:[.16,.4,1.25],sky:['#120632','#3a14a0','#c04a9a'],light:icL(0xffb03a,0xa84aff,{amb:.75,keyI:2.4,keyP:[0,9,16]})});
  K.rays(st,[0,5.6,-10],46,'#b07aff','#4a14c0',.55,14);
  st.put(HR('voidking',{weapon:null,pose:{ArmR:[-10,0,20],ArmL:[-10,0,-20],Torso:[2,14,0],Head:[2,4,0],WingL:[0,-14,8],WingR:[0,14,-8]}}),-2.55,.9,0,14,1.16);
  st.put(HR('dragoon',{weapon:null,pose:{ArmR:[-10,0,20],ArmL:[-10,0,-20],Torso:[2,-14,0],Head:[2,-4,0],WingL:[0,-14,8],WingR:[0,14,-8]}}),2.55,.9,0,-14,1.16);
  const b=[];let x=0;for(let i=0;i<30;i++){x=[0,.24,.48,.24,0,-.24,-.48,-.24][i%8]*.9;const y=.4+i*.38;for(const[dx,c,k]of[[-.32,'#b04aff',1],[0,'#ffffff',1.15],[.32,'#ffb01e',1]])b.push({p:[x+dx,y,2.4],s:[.32,.4,.3],c,k})}K.cubes(st,b);
  K.bits(st,{n:22,box:[-4.6,1.4,-2,-.8,10,2.2],s:.2,c:['#c46aff','#e6b0ff'],spin:1});K.bits(st,{n:22,box:[.8,1.4,-2,4.6,10,2.2],s:.2,c:['#ffd23e','#ff8a1e'],spin:1});return st},
};
const caps=Object.fromEntries(Object.entries(CAP).map(([k,[L,top,bottom]])=>['cap_'+k,z=>{const n=Math.max(...L.map(l=>l.length)),st=K.stage({...z,clear:true,eye:[0,-3,n*7.2+12],look:[0,0,0],fov:30,exp:1,envI:.25,light:{amb:.55,keyP:[-8,26,34],keyI:2.1,span:60}});L.forEach((t,i)=>{const g=K.title(t,{s:.5,top,bottom,edge:'#170c3a',edge2:'#ffffff',depth:2.6});g.position.y=((L.length-1)/2-i)*6;st.scene.add(g)});return st}]));
export const SCENES={...caps,...ICONS,
 // logo nền trong suốt
 logo:z=>{const st=K.stage({...z,clear:true,eye:[0,-5,49],look:[0,.4,0],fov:32,exp:1,envI:.25,light:{amb:.55,keyP:[-8,26,34],keyI:2.1,span:40}});
  const a=K.title('SPIRIT BEAST',{s:.36,top:'#ffe94a',bottom:'#ff5a12',edge:'#2a0f4a',edge2:'#8a2be8',depth:2.6});a.position.set(0,5.1,0);
  const b=K.title('REALM',{s:.68,top:'#8ff4ff',bottom:'#2450ff',edge:'#130c40',edge2:'#8a2be8',depth:2.6});b.position.set(0,-1.9,0);
  st.scene.add(a,b);st.put(PET('b_dragon',{pose:{WingL:[0,0,-24],WingR:[0,0,24]}}),-15.6,-4.9,2,26,2);st.put(PET('icefox'),15.6,-4.9,2,-26,2);return st},
 // hậu cảnh: hai anh hùng nhìn ra quần đảo
 background:async z=>{const st=K.stage({...z,eye:[8,10.5,27],look:[-2,7.6,-60],fov:46,exp:1.02,sky:['#1c5fe0','#5cb2ff','#ffe6c0'],fog:['#b4e0ff',420,2100],light:{key:0xffe2b0,keyI:3.3,keyP:[70,80,20],span:150,focus:[0,0,-90],amb:.95}});
  await K.env(st,'all',place(...BG));K.mound(st,{x0:-30,x1:26,z0:-9,z1:18,c:GRASS,deep:16,h:stepH(-3,8,24,14,0)});
  st.put(HR('ronin',{pose:P.stand}),-9,null,5,190);st.put(HR('blossom',{pose:P.stand}),-4.2,null,6,170);st.put(PET('b_dragon'),-13,null,6.4,200,1.1);st.put(PET('icefox'),-.4,null,7.4,150,1.1);
  K.bits(st,{n:90,box:[-34,2,-30,34,24,10],s:.24,c:['#ffd6ea','#ff9ac8','#ffffff'],k:1.05,spin:1});return st},
 thumb_main:async z=>{const st=K.stage({...z,eye:[0,4.2,27],look:[0,8,0],fov:42,exp:1.04,sky:DAY,fog:['#bfe6ff',300,1700],light:{keyP:[-14,24,26],keyI:3.1,span:40,amb:1,rims:[[0xff9a4a,2,[6,8,-14]],[0x8ad0ff,1.4,[-14,8,-8]]]}});
  await K.env(st,'all',place(...MAIN));K.mound(st,{x0:-30,x1:30,z0:-12,z1:14,c:GRASS,deep:16,h:stepH(0,2,26,12,0)});
  st.put(EN('dragon',{pose:{WingL:[0,0,-26],WingR:[0,0,26],Head:[10,0,0]}}),12.5,3.4,-16,-34,.92);
  st.put(HR('dragoon',{pose:{...P.leap,ArmR:[120,0,40],weapon:[-30,0,34]}}),-1,2,4.4,8,1.2);st.put(HR('assassin',{pose:P.slash}),-8,null,4.6,20,1.1);st.put(HR('icemage',{pose:P.cast}),6.6,null,4.6,-16,1.1);st.put(HR('emperor',{pose:P.cheer}),13,null,1,-24,1.1);st.put(HR('blossom',{pose:P.cheer}),-14,null,1.4,26,1.1);
  st.put(PET('fox'),-4.4,null,8.6,12,1.15);st.put(PET('b_dragon',{pose:{WingL:[0,0,-20],WingR:[0,0,20]}}),3.2,null,8.8,-14,1.15);st.put(PET('penguin'),-11.4,null,7.4,20,1.1);st.put(PET('b_void',{pose:{WingL:[0,0,-20],WingR:[0,0,20]}}),10.4,null,7.6,-22,1.1);
  K.arc(st,{p:[-1.6,6.4,5.6],rot:[-20,-14,24],r:5,arc:160,c:'#ffb24a',d:'#ff5a1e',w:1.5,px:.24});K.bits(st,{n:110,box:[-20,1,-10,20,17,8],s:.26,c:['#ffd23e','#ff9a2e','#fff3b0'],spin:1});return st},
 thumb_boss:async z=>{const st=K.stage({...z,eye:[-2,3,27],look:[1,8.4,0],fov:42,exp:1.04,sky:['#5a1a5a','#e8603a','#ffd27a'],fog:['#e88a4a',140,1000],light:{key:0xffcfa0,keyI:2.7,keyP:[-16,22,22],span:40,amb:.8,sky:0xffd0b0,gnd:0x5a2a2a,rims:[[0xff5a1e,3,[8,8,-14]],[0x7ad8ff,1.8,[-16,8,6]]]}});
  await K.env(st,'volcano',place(VO.at,VO.yaw,{y:21.4,skip:(p,v)=>Math.abs(v.x)<29&&v.z>-15&&v.z<30&&v.y>-1}));K.mound(st,{x0:-34,x1:34,z0:-26,z1:14,u:2,c:['#54465a','#5e4f60','#4b3f50'],d:'#2c2430',deep:8,h:(x,q)=>Math.hypot(x/33,(q+5)/20)>1?null:0});
  st.put(EN('dragon',{pose:{WingL:[0,0,-34],WingR:[0,0,34],Head:[14,0,0]}}),10.4,0,-17,-34,1.3);K.jet(st,[3.4,16.6,-9.6],[-8.4,4.6,3],{n:380,w0:.5,w1:4,s:.42,grow:1.3,c:FIRE});
  st.put(HR('icemage',{pose:P.cast}),-12.4,0,6.4,124,1.15);st.put(HR('ronin',{pose:P.leap}),-1.6,1.2,9.4,150,1.05);st.put(HR('berserker',{pose:P.slash}),12.6,0,7.4,214,1.15);st.put(PET('icefox'),-14.6,0,9.4,130,1.1);st.put(PET('b_dragon'),6.4,0,10.4,190,1.1);
  K.arc(st,{p:[-2.4,4.6,8],rot:[-6,196,34],r:4.6,arc:165,c:'#8dffc8',d:'#2ad08a',w:1.6,px:.24});
  const sh=[];for(let i=0;i<11;i++)for(let j=0;j<9;j++){const a=(i-5)/5.4,b=(j-4)/4.6;if(a*a+b*b<1)sh.push({p:[-8.8+a*a*-.9,j*.86+.5,4.6+i*.86-4.6],s:[.22,.8,.8],c:(i+j)%2?'#a8f0ff':'#64ccff',k:1.02})}K.cubes(st,sh);
  K.bits(st,{n:200,box:[-24,0,-16,24,20,10],s:.28,c:['#ffb02e','#ff7a1e','#ffe08a'],spin:1});return st},
 thumb_pets:async z=>{const st=K.stage({...z,eye:[0,6.4,27],look:[0,5.6,0],fov:38,exp:1.04,sky:DAY,fog:['#c4ecff',260,1500],light:{keyP:[-12,24,24],keyI:3,span:34,amb:1,rims:[[0xffe0a0,1.4,[10,8,-14]]]}});
  await K.env(st,'meadow',place(...PETS));K.mound(st,{x0:-30,x1:30,z0:-14,z1:14,c:GRASS,deep:12,h:(x,q)=>{const e=Math.hypot(x/28,(q+1)/13.5);return e>1?null:q<-7?6:q<-3?4:q<1?2:0}});
  const rows=[['b_dragon','bunny','fox','penguin','cat','icefox'],['b_slime','firecat','deer','owl','chick','polar','kitsune'],['icedragon','unicorn','phoenix','galaxydragon','b_pharaoh','leafdragon','spacebear'],['eagle','b_elder','sphinx','b_void','voidicorn','b_queen','dog']];
  rows.forEach((r,j)=>r.forEach((id,i)=>{const x=(i-(r.length-1)/2)*4.5;st.put(PET(id,{pose:{WingL:[0,0,-18],WingR:[0,0,18]}}),x,null,6.4-j*4.2,-x*1.2,1.35)}));
  K.bits(st,{n:90,box:[-22,1,-10,22,19,9],s:.26,c:['#fff27a','#ffb3dc','#9ff0ff','#ffffff'],k:1.1,spin:1});return st},
 thumb_heroes:async z=>{const st=K.stage({...z,eye:[0,4.6,31],look:[0,7.4,0],fov:38,exp:1.02,sky:['#241460','#7a46dc','#ffb0e0'],fog:['#b48af0',200,1100],light:{key:0xfff0e0,keyP:[-10,22,26],keyI:3,span:38,amb:1,rims:[[0xc06aff,2.6,[10,10,-14]],[0x6ad8ff,2,[-12,8,-12]]]}});
  await K.env(st,'crystal',place(CR.at,CR.yaw,{y:22,skip:(p,v)=>Math.abs(v.x)<29&&v.z>-15&&v.z<30&&v.y>-1}));K.mound(st,{x0:-30,x1:30,z0:-14,z1:14,c:['#b48cf0','#a57de6','#bd98f4'],d:'#6a48b0',deep:12,h:(x,q)=>{const e=Math.hypot(x/28,(q+1)/13.5);return e>1?null:q<-5?4:q<.6?2:0}});
  const F=[['archer','guardR',-9.8,6.2],['novice','slash',-4.9,6.8],['wizard','cast',.3,7],['dragoon','leap',5.6,6.6],['blossom','cheer',10.8,6.2],['berserker','guardR',-13.6,-1.2],['ronin','slash',-7.4,-1.4],['icemage','cast',-2.2,-1.4],['assassin','slash',3,-1.4],['saint','cast',8.2,-1.4],['thief','cheer',13.6,-1.2],['druid','cast',-10.6,-8],['voidking','cheer',-4.6,-8],['emperor','cheer',5.6,-8]];
  for(const[id,p,x,q]of F)st.put(HR(id,{pose:P[p]}),x,p==='leap'?1:null,q,-x*1.4,1.12);
  K.bits(st,{n:120,box:[-22,0,-12,22,20,9],s:.26,c:['#e6a6ff','#8af0ff','#ffd6f4'],spin:1});return st},
 thumb_islands:async z=>{const st=K.stage({...z,eye:[600,860,820],look:[-600,0,-600],fov:44,exp:1.03,aoR:6,sky:DAY,fog:['#bfe6ff',2300,6200],light:{keyP:[260,420,160],keyI:3.2,span:1700,amb:.95,focus:[-700,0,-700]}});await K.env(st,'all',place([0,0],0,{y:0}));return st},
 thumb_pvp:async z=>{const st=K.stage({...z,eye:[0,3.6,25],look:[0,7,0],fov:42,exp:1.02,sky:['#1a1650','#5a48c8','#ffb8c8'],fog:['#9a88e0',160,1000],light:{keyP:[-6,22,26],keyI:3,span:34,amb:.95,rims:[[0xffd24a,2.6,[14,8,-8]],[0xa84aff,2.8,[-14,8,-8]]]}});
  await K.env(st,'hub',place([0,-52],180,{y:21,skip:(p,v)=>Math.abs(v.x)<20&&v.z>-6&&v.z<30&&v.y>-1}));K.mound(st,{x0:-30,x1:30,z0:-12,z1:14,u:2,c:['#c9b8ea','#bca9e2','#d4c6f0'],d:'#6a5a90',h:(x,q)=>Math.hypot(x/28,(q+1)/13)>1?null:0});
  st.put(HR('assassin',{pose:P.slash}),-7.4,.6,5,38,1.4);st.put(HR('emperor',{pose:P.guardR}),7.6,.6,5,-38,1.4);st.put(PET('b_void'),-14,null,5.6,30,1.3);st.put(PET('b_pharaoh'),14.2,null,5.6,-30,1.3);
  K.arc(st,{p:[-6.4,3.4,6.4],rot:[0,0,-22],r:9.4,arc:84,c:'#c46aff',d:'#6a1ee0',w:1.9,px:.28});K.arc(st,{p:[6.4,3.4,6.2],rot:[0,180,-22],r:9.4,arc:84,c:'#ffe27a',d:'#ff9a1e',w:1.9,px:.28});
  const l=[];for(let i=0;i<190;i++){const a=K.rnd()*6.283,b=K.rnd()*3-1.5,r=.3+Math.pow(K.rnd(),1.5)*5.4,x=Math.cos(a)*r,y=Math.sin(a)*r;l.push({p:[x,6.6+y,5.6+b],s:.1+.5*K.rnd()*(1-r/7),c:x<0?['#d69aff','#8a3aff','#ffffff'][i%3]:['#fff2b0','#ffc02e','#ffffff'][i%3],k:1.3,r:[a,b,r]})}K.cubes(st,l);return st},
 icon:async z=>icon(z),
 heroes:z=>sheet(z,'hero',H,6,5.4,8,{opt:id=>({weapon:W[id],pose:{weapon:[-55,0,0],ArmR:[14,0,8],ArmL:[-10,0,-8]}})}),
 faces:z=>sheet(z,'hero',H.slice(1,7),6,4.6,6.6,{yaw:-8,opt:id=>({weapon:W[id]})}),
 pets:z=>sheet(z,'pet',Object.keys(M.pet),9,3.2,4),
 petzoom:z=>sheet(z,'pet',['cat','fox','dragon','slime','owl','penguin'].filter(k=>M.pet[k]).concat(Object.keys(M.pet).slice(0,6)).slice(0,6),6,3.2,4,{yaw:-12}),
 enemies:z=>sheet(z,'enemy',Object.keys(M.enemy).filter(small),8,6.4,8),
 bosses:z=>sheet(z,'enemy',Object.keys(M.enemy).filter(i=>!small(i)),3,24,24,{light:{span:60,keyP:[-30,50,40]}}),
 weapons:z=>sheet(z,'weapon2',Object.keys(M.weapon2),12,3.2,7,{yaw:0}),
 items:z=>sheet(z,'item2',Object.keys(M.item2),8,4,4.4,{yaw:-20}),
};
