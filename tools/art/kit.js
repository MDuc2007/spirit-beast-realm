import * as THREE from 'three';
import {EffectComposer} from 'three/addons/postprocessing/EffectComposer.js';
import {RenderPass} from 'three/addons/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'three/addons/postprocessing/UnrealBloomPass.js';
import {GTAOPass} from 'three/addons/postprocessing/GTAOPass.js';
import {OutputPass} from 'three/addons/postprocessing/OutputPass.js';
export {THREE};
const J=async f=>(await fetch('/data/'+f+'.json')).json();
export const MODELS=await J('models');MODELS.weapon2={};for(const k in MODELS.weapon)if(!k.includes(':'))MODELS.weapon2[k]={parts:MODELS.weapon[k].map(p=>{const q=p.slice();q[7]+=1.6;return q}),piv:{}};MODELS.held={};for(const k in MODELS.weapon)if(k.includes(':'))MODELS.held[k.replace(':','=')]={parts:MODELS.weapon[k],piv:{}};MODELS.item2={...MODELS.item,...MODELS.egg};
export const rgb=(r,g,b)=>new THREE.Color().setRGB(r/255,g/255,b/255,THREE.SRGBColorSpace);
const hex=c=>new THREE.Color(c);
const V=(x,y,z)=>new THREE.Vector3(x,y,z);
let seed=7;export const rnd=()=>{seed=(seed*16807)%2147483647;return seed/2147483647};export const reseed=s=>{seed=s};
const TC={Grass:[118,186,84],LeafyGrass:[70,132,74],Ground:[150,116,78],Mud:[104,82,62],Sand:[240,208,144],Sandstone:[216,164,104],Snow:[240,247,255],Glacier:[158,210,240],Ice:[180,226,250],Basalt:[66,58,68],CrackedLava:[255,104,40],Rock:[122,124,136],Slate:[124,96,170],Limestone:[168,124,210],Pavement:[196,176,226],Cobblestone:[176,172,166]};
// ---------- hình khối
const box=new THREE.BoxGeometry(1,1,1),sph=new THREE.SphereGeometry(.5,40,28),cyl=new THREE.CylinderGeometry(.5,.5,1,40);cyl.rotateZ(Math.PI/2);
const wedge=new THREE.BufferGeometry();{const a=[-.5,-.5,-.5],b=[.5,-.5,-.5],c=[.5,-.5,.5],d=[-.5,-.5,.5],e=[.5,.5,.5],f=[-.5,.5,.5];wedge.setAttribute('position',new THREE.Float32BufferAttribute([a,b,c,a,c,d,d,c,e,d,e,f,a,f,e,a,e,b,a,d,f,b,e,c].flat(),3));wedge.computeVertexNormals()}
const GEO=[box,sph,cyl,wedge];
function stdMat(m,op,c,glow=1){const o={transparent:op<1,opacity:op,side:THREE.DoubleSide};
 if(m==='Neon'){const k=c.clone().multiplyScalar(1.5*glow);return new THREE.MeshBasicMaterial({...o,color:k})}
 const metal=m==='Metal';return new THREE.MeshPhysicalMaterial({...o,color:c,roughness:metal?.28:m==='Fabric'?.9:.46,metalness:metal?.45:0,clearcoat:m==='Fabric'?0:.35,clearcoatRoughness:.35,envMapIntensity:.7})}
function boxes(list,o={}){const g=new THREE.Group(),by=new Map(),M=new THREE.Matrix4(),S2=new THREE.Matrix4();
 for(const p of list){const k=p[1]+'|'+p[2]+'|'+(p[0]||0);(by.get(k)||by.set(k,[]).get(k)).push(p)}
 for(const[k,l]of by){const[m,tr,sh]=k.split('|'),neon=m==='Neon',metal=m==='Metal';
  const mt=neon?new THREE.MeshBasicMaterial({transparent:+tr>0,opacity:1-tr}):new THREE.MeshStandardMaterial({transparent:+tr>0,opacity:1-tr,roughness:metal?.38:.62,metalness:metal?.35:0,envMapIntensity:.8,depthWrite:tr<.3});
  const im=new THREE.InstancedMesh(GEO[+sh],mt,l.length);im.frustumCulled=false;
  l.forEach((p,i)=>{const[,,,r,gg,b,x,y,z,a,b1,c,d,e,f,g1,h,j,sx,sy,sz]=p;M.set(a,b1,c,x,d,e,f,y,g1,h,j,z,0,0,0,1);S2.makeScale(sx,sy,sz);M.multiply(S2);im.setMatrixAt(i,M);const q=rgb(r,gg,b);if(neon)q.multiplyScalar(o.glow||1.25);im.setColorAt(i,q)});
  if(!neon&&tr<.4)im.castShadow=im.receiveShadow=true;g.add(im)}return g}
// ---------- cây khớp
function joint(parent,piv){const g=new THREE.Group();const base=parent.userData.piv||V(0,0,0);g.position.copy(piv).sub(base);g.userData.piv=piv.clone();parent.add(g);const inner=new THREE.Group();inner.position.copy(piv).multiplyScalar(-1);g.add(inner);g.userData.inner=inner;return g}
const rad=Math.PI/180,rot=(g,r)=>{if(r)g.rotation.set(r[0]*rad,r[1]*rad,r[2]*rad,'YXZ')};
/* pose: { Torso, Head, ArmL, ArmR, LegL, LegR, Cape, WingL, WingR, weapon: [x,y,z] } độ. Mô hình nhìn về -Z. */
export function rig(kind,id,o={}){const D=MODELS[kind][id],root=new THREE.Group(),G={},base=new THREE.Group(),pose=o.pose||{};base.userData.piv=V(0,0,0);base.userData.inner=base;root.add(base);G.body=base;
 const body=kind==='hero';if(body){G.Torso=joint(base,V(0,2.1,0));rot(G.Torso,pose.Torso)}
 for(const k in D.piv)if(!G[k]){const on=body&&!k.startsWith('Leg')?G.Torso:base;G[k]=joint(on.userData.inner===base?base:on.userData.inner,V(...D.piv[k]));if(on!==base){G[k].position.copy(V(...D.piv[k]))}rot(G[k],pose[k])}
 const by={};for(const p of D.parts)(by[p[21]]=by[p[21]]||[]).push(p);for(const k in by)(G[k]||base).userData.inner.add(boxes(by[k],o));
 if(o.weapon){const st=D.style||'sword',W=MODELS.weapon[o.weapon+':'+st]||MODELS.weapon[o.weapon];for(const h of st==='dual'||st==='dancer'?['R','L']:[o.hand==='L'?'L':'R']){const s=h==='L'?-1:1,hold=new THREE.Group();hold.position.set(1.4*s,2,-.1);hold.add(boxes(W,o));hold.scale.setScalar(o.weaponScale||1);rot(hold,h==='L'?pose.weaponL||pose.weapon||[-90,0,0]:pose.weapon||[-90,0,0]);G['Arm'+h].userData.inner.add(hold);G['weapon'+h]=hold}}
 root.userData.G=G;return root}
export const hero=(id,o)=>rig('hero',id,o);
// ---------- bối cảnh
export async function env(st,id,place){const D=await J('env_'+id),g=new THREE.Group();
 const R=V(...place.right),F=V(...place.back);// back: hướng từ sân khấu tới máy quay
 const B=new THREE.Matrix4().makeBasis(R,V(0,1,0),F);B.setPosition(V(place.at[0],place.y??20,place.at[1]));const inv=B.clone().invert();g.matrixAutoUpdate=false;g.matrix.copy(inv);
 const keep=D.parts.filter(p=>!(place.skip&&place.skip(p,V(p[6],p[7],p[8]).applyMatrix4(inv))));g.add(boxes(keep,{glow:place.neon||1.3}));
 if(place.sea!==false){const w=new THREE.Mesh(new THREE.PlaneGeometry(9000,9000),new THREE.MeshStandardMaterial({color:hex(place.seaColor||'#1f9be8'),transparent:true,opacity:.82,roughness:.16,metalness:.1}));w.rotation.x=-Math.PI/2;w.position.y=12;w.receiveShadow=true;g.add(w)}
 st.scene.add(g);st.toLocal=(X,Y,Z)=>V(X,Y,Z).applyMatrix4(inv);return g}
// ---------- hiệu ứng
const add={transparent:true,depthWrite:false,blending:THREE.AdditiveBlending,side:THREE.DoubleSide};
const soft=(()=>{const c=document.createElement('canvas');c.width=c.height=128;const x=c.getContext('2d'),g=x.createRadialGradient(64,64,0,64,64,64);g.addColorStop(0,'rgba(255,255,255,1)');g.addColorStop(.25,'rgba(255,255,255,.65)');g.addColorStop(.6,'rgba(255,255,255,.16)');g.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=g;x.fillRect(0,0,128,128);const t=new THREE.CanvasTexture(c);return t})();
export function glow(st,p,size,c,op=1){const s=new THREE.Sprite(new THREE.SpriteMaterial({map:soft,color:hex(c),opacity:op,...add,side:undefined}));s.position.set(...p);s.scale.setScalar(size);st.scene.add(s);return s}
export function particles(st,o){const n=o.n||200;for(let i=0;i<n;i++){const s=new THREE.Sprite(new THREE.SpriteMaterial({map:soft,color:hex(o.c[Math.floor(rnd()*o.c.length)]).multiplyScalar(o.k||1.6),opacity:(o.op||.9)*(.4+.6*rnd()),...add,side:undefined}));const b=o.box;s.position.set(b[0]+(b[3]-b[0])*rnd(),b[1]+(b[4]-b[1])*rnd(),b[2]+(b[5]-b[2])*rnd());const z=(o.s||.3)*(.3+rnd()*rnd()*1.6);s.scale.set(z,z*(o.stretch||1),1);if(o.tilt)s.material.rotation=o.tilt*(rnd()-.5);st.scene.add(s)}}
export function petals(st,o){const g=new THREE.SphereGeometry(.5,10,8);for(let i=0;i<o.n;i++){const m=new THREE.Mesh(g,new THREE.MeshStandardMaterial({color:hex(o.c[i%o.c.length]),roughness:.7}));const b=o.box;m.position.set(b[0]+(b[3]-b[0])*rnd(),b[1]+(b[4]-b[1])*rnd(),b[2]+(b[5]-b[2])*rnd());const z=o.s*(.5+rnd());m.scale.set(z,z*.12,z*.6);m.rotation.set(rnd()*6,rnd()*6,rnd()*6);st.scene.add(m)}}
export function rays(st,p,size,c1,c2,op=.8,n=14,face){const m=new THREE.Mesh(new THREE.PlaneGeometry(size,size),new THREE.ShaderMaterial({...add,fog:false,uniforms:{a:{value:hex(c1)},b:{value:hex(c2)},o:{value:op},n:{value:n}},vertexShader:'varying vec2 u;void main(){u=uv*2.-1.;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying vec2 u;uniform vec3 a,b;uniform float o,n;void main(){float r=length(u),t=atan(u.y,u.x);float k=.5+.5*sin(t*n+.7);k=smoothstep(.35,.75,k);float k2=.5+.5*sin(t*n*2.3+2.);float f=pow(max(0.,1.-r),1.5);gl_FragColor=vec4(mix(b,a,f)*(f*(.35+.65*k)+.25*f*k2+.9*pow(max(0.,1.-r*1.7),2.5)),o);}'}));m.position.set(...p);m.lookAt(face?V(...face):st.cam.position);st.scene.add(m);return m}
// vệt chém: cung tròn sáng, mép ngoài sắc
export function slash(st,o){const g=new THREE.RingGeometry(.52,1,90,6,0,Math.PI*2),m=new THREE.ShaderMaterial({...add,uniforms:{c:{value:hex(o.c)},w:{value:hex(o.w||'#ffffff')},a:{value:(o.arc||200)*rad},k:{value:o.k||1.6}},vertexShader:'varying vec2 p;void main(){p=position.xy;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying vec2 p;uniform vec3 c,w;uniform float a,k;void main(){float t=atan(p.y,p.x);if(t<0.)t+=6.28318;float u=t/a;if(u>1.)discard;float r=length(p);float inner=mix(.97,.58,sin(u*3.14159)*u);float q=clamp((r-inner)/(1.-inner),0.,1.);float al=pow(u,1.4)*smoothstep(0.,.25,q)*smoothstep(1.,.96,u);vec3 col=mix(c,w,pow(q,5.));gl_FragColor=vec4(col*k*al*(.35+.65*q),al);}'});const e=new THREE.Mesh(g,m);e.position.set(...o.p);e.rotation.set(o.r[0]*rad,o.r[1]*rad,o.r[2]*rad);e.scale.setScalar(o.s);st.scene.add(e);return e}
export function flame(st,a,b,o={}){const A=V(...a),B=V(...b),n=o.n||150,cs=o.c||['#fff6c8','#ffd24a','#ff8a1e','#ff4a12','#b81c10'];for(let i=0;i<n;i++){const t=Math.pow(rnd(),.8),w=(o.w0||.3)+t*(o.w1||4),p=A.clone().lerp(B,t).add(V((rnd()-.5)*w,(rnd()-.5)*w,(rnd()-.5)*w));const s=new THREE.Sprite(new THREE.SpriteMaterial({map:soft,color:hex(cs[Math.min(cs.length-1,Math.floor(t*cs.length*.8+rnd()*1.2))]).multiplyScalar(o.k||1.1),opacity:(o.op||.6)*(1-t*.55),...add,side:undefined}));s.position.copy(p);const z=(.6+t*(o.grow||3.2))*(.6+rnd()*.8);s.scale.setScalar(z*(o.s||1));st.scene.add(s)}}
export function pillar(st,p,r,h,c,op=.5){const m=new THREE.Mesh(new THREE.CylinderGeometry(r,r*1.1,h,48,1,true),new THREE.ShaderMaterial({...add,uniforms:{c:{value:hex(c)},o:{value:op}},vertexShader:'varying vec2 u;varying vec3 n;void main(){u=uv;n=normalize(normalMatrix*normal);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying vec2 u;varying vec3 n;uniform vec3 c;uniform float o;void main(){float e=pow(abs(n.z),1.6);float s=.65+.35*sin(u.x*90.)*sin(u.x*37.);gl_FragColor=vec4(c*pow(1.-u.y,1.5)*e*s*1.4,o);}'}));m.position.set(p[0],p[1]+h/2,p[2]);st.scene.add(m)}
export function rune(st,p,r,c){for(const[k,w]of[[1,.05],[.84,.02],[.55,.03]]){const m=new THREE.Mesh(new THREE.RingGeometry(r*(k-w),r*k,80),new THREE.MeshBasicMaterial({...add,color:hex(c).multiplyScalar(1.4),opacity:.9}));m.rotation.x=-Math.PI/2;m.position.set(p[0],p[1]+.06,p[2]);st.scene.add(m)}for(let i=0;i<6;i++){const m=new THREE.Mesh(new THREE.PlaneGeometry(r*1.02,r*.025),new THREE.MeshBasicMaterial({...add,color:hex(c),opacity:.8}));m.rotation.set(-Math.PI/2,0,i*Math.PI/3);const a=i*Math.PI/3+Math.PI/2;m.position.set(p[0]+Math.cos(a)*r*.42,p[1]+.07,p[2]-Math.sin(a)*r*.42);st.scene.add(m)}}
export function disc(st,p,r,h,c,edge){const m=new THREE.Mesh(new THREE.CylinderGeometry(r,r*1.04,h,72),stdMat('SmoothPlastic',1,hex(c)));m.position.set(p[0],p[1]+h/2,p[2]);m.receiveShadow=m.castShadow=true;st.scene.add(m);if(edge){const e=new THREE.Mesh(new THREE.TorusGeometry(r*1.005,.07,12,90),new THREE.MeshBasicMaterial({color:hex(edge).multiplyScalar(1.7)}));e.rotation.x=Math.PI/2;e.position.set(p[0],p[1]+h,p[2]);st.scene.add(e)}}
const cube=(st,l)=>{const m=new THREE.InstancedMesh(box,new THREE.MeshBasicMaterial({transparent:true,depthWrite:true}),l.length),D=new THREE.Object3D();m.frustumCulled=false;l.forEach((q,i)=>{D.position.set(...q.p);D.rotation.set(...(q.r||[0,0,0]));const z=q.s;Array.isArray(z)?D.scale.set(...z):D.scale.setScalar(z);D.updateMatrix();m.setMatrixAt(i,D.matrix);m.setColorAt(i,hex(q.c).multiplyScalar(q.k||1.3))});st.scene.add(m);return m};
export {cube as cubes};
// khối nhỏ bay: box = [x0,y0,z0,x1,y1,z1]
export function bits(st,o){const l=[],b=o.box;for(let i=0;i<o.n;i++)l.push({p:[b[0]+(b[3]-b[0])*rnd(),b[1]+(b[4]-b[1])*rnd(),b[2]+(b[5]-b[2])*rnd()],s:o.s*(.35+rnd()*rnd()*1.3),c:o.c[Math.floor(rnd()*o.c.length)],k:o.k,r:o.spin?[rnd()*6,rnd()*6,rnd()*6]:0});return cube(st,l)}
// luồng lửa / nổ bằng khối, từ a tới b, loe dần
export function jet(st,a,b,o={}){const A=V(...a),B=V(...b),l=[],cs=o.c||['#fff3b0','#ffd23e','#ff9a1e','#ff5a14','#d42a10','#7a1410'];for(let i=0;i<(o.n||260);i++){const t=Math.pow(rnd(),.75),w=(o.w0||.3)+t*(o.w1||4),p=A.clone().lerp(B,t).add(V((rnd()-.5)*w,(rnd()-.5)*w,(rnd()-.5)*w));l.push({p:p.toArray(),s:(o.s||.5)*(.5+t*(o.grow||1.6))*(.5+rnd()),c:cs[Math.min(cs.length-1,Math.floor((t*.85+rnd()*.25)*cs.length))],k:o.k||1.5})}return cube(st,l)}
// vệt chém xếp bậc: cung bán kính r trong hệ toạ độ xoay
export function arc(st,o){const g=new THREE.Group(),n=o.n||34,l=[];for(let i=0;i<n;i++){const u=i/(n-1),t=u*(o.arc||170)*rad,w=Math.sin(Math.pow(u,1.3)*Math.PI*.92)*(o.w||1.6);for(let j=0;j<Math.max(1,Math.round(w/(o.px||.3)));j++){const R=o.r-j*(o.px||.3),q=[Math.round(Math.cos(t)*R/(o.px||.3))*(o.px||.3),Math.round(Math.sin(t)*R/(o.px||.3))*(o.px||.3),0];l.push({p:q,s:[(o.px||.3)*1.02,(o.px||.3)*1.02,.12],c:j===0?'#ffffff':j<w/(o.px||.3)*.45?o.c:o.d||o.c,k:j===0?1.7:1.35})}}const m=cube(st,l);g.add(m);g.position.set(...o.p);g.rotation.set(o.rot[0]*rad,o.rot[1]*rad,o.rot[2]*rad);st.scene.add(g);return g}
// ---------- sân khấu
export function stage(o){const W=o.w,H=o.h,dpr=o.dpr,R=new THREE.WebGLRenderer({antialias:!!o.clear,alpha:!!o.clear,preserveDrawingBuffer:true});R.setPixelRatio(dpr);R.setSize(W,H);R.shadowMap.enabled=true;R.shadowMap.type=THREE.PCFSoftShadowMap;R.toneMapping=o.clear?THREE.NoToneMapping:THREE.ACESFilmicToneMapping;R.toneMappingExposure=o.exp||1.05;
 const scene=new THREE.Scene(),cam=new THREE.PerspectiveCamera(o.fov||40,W/H,.3,6000);cam.position.set(...o.eye);cam.up.set(Math.sin((o.roll||0)*rad),Math.cos((o.roll||0)*rad),0);cam.lookAt(...o.look);cam.updateMatrixWorld();
 const sk=o.sky||['#2a5cd6','#9fd0ff','#dff0ff'];const skm=c=>new THREE.ShaderMaterial({side:THREE.BackSide,depthWrite:false,fog:false,uniforms:{a:{value:hex(sk[0])},b:{value:hex(sk[1])},c:{value:hex(sk[2])}},vertexShader:'varying vec3 p;void main(){p=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',fragmentShader:'varying vec3 p;uniform vec3 a,b,c;void main(){float y=p.y;vec3 k=mix(c,b,smoothstep(-.02,.18,y));k=mix(k,a,smoothstep(.12,.62,y));gl_FragColor=vec4(k,1.);}'});
 const sky=new THREE.Mesh(new THREE.SphereGeometry(4000,48,24),skm());if(!o.clear)scene.add(sky);
 if(o.fog)scene.fog=new THREE.Fog(hex(o.fog[0]),o.fog[1],o.fog[2]);
 const es=new THREE.Scene();es.add(new THREE.Mesh(new THREE.SphereGeometry(50,32,16),skm()));const kl=new THREE.Mesh(new THREE.PlaneGeometry(30,30),new THREE.MeshBasicMaterial({color:hex('#ffffff').multiplyScalar(3),side:THREE.DoubleSide}));kl.position.set(20,28,20);kl.lookAt(0,0,0);es.add(kl);const pm=new THREE.PMREMGenerator(R);scene.environment=pm.fromScene(es,.02).texture;scene.environmentIntensity=o.envI??.55;
 const L=o.light||{};scene.add(new THREE.HemisphereLight(L.sky||0xe6ecff,L.gnd||0x8a7a78,L.amb??.9));
 const key=new THREE.DirectionalLight(L.key||0xfff0d8,L.keyI??3);const kp=L.keyP||[14,22,18],kt=o.focus||o.look;key.position.set(kt[0]+kp[0],kt[1]+kp[1],kt[2]+kp[2]);key.target.position.set(...kt);key.castShadow=true;key.shadow.mapSize.set(4096,4096);const e=L.span||34;Object.assign(key.shadow.camera,{left:-e,right:e,top:e,bottom:-e,near:.5,far:e*8});key.shadow.bias=-.0004;key.shadow.normalBias=.04;key.shadow.radius=5;scene.add(key,key.target);
 for(const r of L.rims||[]){const d=new THREE.DirectionalLight(r[0],r[1]);d.position.set(kt[0]+r[2][0],kt[1]+r[2][1],kt[2]+r[2][2]);d.target.position.set(...kt);scene.add(d,d.target)}
 for(const r of L.points||[]){const d=new THREE.PointLight(r[0],r[1],r[3]||40,1.6);d.position.set(...r[2]);scene.add(d)}
 const st={scene,cam,R,W,H,ground:()=>0,put(m,x,y,z,yaw=0,s=1,extra){m.position.set(x,y===null?this.ground(x,z):y,z);m.rotation.set((extra?.[0]||0)*rad,(180+yaw)*rad,(extra?.[1]||0)*rad,'YXZ');m.scale.setScalar(s);scene.add(m);return m},
  render(){if(o.clear){R.setClearColor(0,0);R.render(scene,cam);return}const rt=new THREE.WebGLRenderTarget(W*dpr,H*dpr,{type:THREE.HalfFloatType,samples:4});const c=new EffectComposer(R,rt);c.setPixelRatio(dpr);c.setSize(W,H);c.addPass(new RenderPass(scene,cam));
   if(o.ao!==false&&dpr>=1){const g=new GTAOPass(scene,cam,W,H);g.updateGtaoMaterial({radius:o.aoR||.9,distanceExponent:1.2,thickness:1.2,scale:1.1,samples:12,distanceFallOff:1});g.blendIntensity=.75;
     // ẩn hiệu ứng cộng sáng khỏi lượt tính bóng tiếp xúc
     const ov=g.overrideVisibility.bind(g);g.overrideVisibility=function(){ov();scene.traverse(q=>{if((q.isMesh||q.isSprite)&&q.visible&&(q.isSprite||q.material.blending===THREE.AdditiveBlending)){this._visibilityCache.set?this._visibilityCache.set(q,q.visible):0;q.visible=false}})};c.addPass(g)}
   const B=o.bloom||[.35,.5,1];c.addPass(new UnrealBloomPass(new THREE.Vector2(W,H),B[0],B[1],B[2]));c.addPass(new OutputPass());c.render()}};
 return st}
// ---------- chữ pixel 3D: lấy mặt nạ 8x8 từ phông Press Start 2P
export function mask(text){const c=document.createElement('canvas');c.width=text.length*8;c.height=8;const x=c.getContext('2d',{willReadFrequently:true});x.font='8px PS2P';x.textBaseline='top';x.fillStyle='#fff';x.fillText(text,0,0);const d=x.getImageData(0,0,c.width,8).data,m=[];for(let j=0;j<8;j++){m.push([]);for(let i=0;i<c.width;i++)m[j].push(d[(j*c.width+i)*4+3]>110?1:0)}return m}
// o: {s: cạnh pixel, top, bottom: màu chuyển, edge: viền, depth, squeeze: bớt khoảng cách}
export function title(text,o){const m=mask(text),W=m[0].length,H=8,s=o.s,g=new THREE.Group(),parts=[],at=(i,j)=>j>=0&&j<H&&i>=0&&i<W&&m[j][i];const A=hex(o.top),B=hex(o.bottom),E1=hex(o.edge||'#1a1038'),E2=hex(o.edge2||'#3a2270');
 const push=(i,j,z,w,h,d,c)=>{const q=c.clone().convertLinearToSRGB();parts.push([0,'SmoothPlastic',0,q.r*255,q.g*255,q.b*255,(i+w/2-W/2)*s,(H-j-h/2-H/2)*s,z*s,1,0,0,0,1,0,0,0,1,w*s,h*s,d*s])};
 for(let j=0;j<H;j++)for(let i=0;i<W;i++)if(at(i,j)){let c=A.clone().lerp(B,j/6);if(!at(i,j-1))c.lerp(hex('#ffffff'),.55);else if(!at(i,j+1))c.lerp(hex('#200a3c'),.28);push(i,j,0,1,1,o.depth||2,c)}
 const near=(i,j,r)=>{for(let y=-r;y<=r;y++)for(let x=-r;x<=r;x++)if(at(i+x,j+y)&&Math.abs(x)+Math.abs(y)<=r+.5)return 1;return 0};
 for(let j=-2;j<H+2;j++)for(let i=-2;i<W+2;i++){if(near(i,j,1))push(i,j,-.9,1,1,2.2,E1);else if(o.edge2&&near(i,j,2))push(i,j,-1.8,1,1,2.2,E2)}
 g.add(boxes(parts,{glow:1}));g.userData={W:W*s,H:H*s};return g}

// mô đất khối vuông làm sân khấu tiền cảnh. h(x,z) trả về độ cao bậc hoặc null
export function mound(st,o){const parts=[],u=o.u||1;for(let x=o.x0;x<o.x1;x+=u)for(let z=o.z0;z<o.z1;z+=u){const h=o.h(x+u/2,z+u/2);if(h==null)continue;const c=hex(o.c[Math.floor(rnd()*o.c.length)]).convertLinearToSRGB(),d=hex(o.d||'#7a5536').convertLinearToSRGB();parts.push([0,'SmoothPlastic',0,c.r*255,c.g*255,c.b*255,x+u/2,h-.5,z+u/2,1,0,0,0,1,0,0,0,1,u,1,u]);parts.push([0,'SmoothPlastic',0,d.r*255,d.g*255,d.b*255,x+u/2,h-1-(o.deep||6)/2,z+u/2,1,0,0,0,1,0,0,0,1,u,o.deep||6,u])}const g=boxes(parts);st.scene.add(g);const old=st.ground;st.ground=(x,z)=>o.h(x,z)??old(x,z);return g}
export {boxes};

// khối đặc có bóng đổ, cùng dữ liệu với cubes
export function solids(st,l){const p=l.map(q=>{const c=hex(q.c).convertLinearToSRGB(),s=Array.isArray(q.s)?q.s:[q.s,q.s,q.s];return[0,'SmoothPlastic',0,c.r*255,c.g*255,c.b*255,...q.p,1,0,0,0,1,0,0,0,1,...s]});const g=boxes(p);st.scene.add(g);return g}
