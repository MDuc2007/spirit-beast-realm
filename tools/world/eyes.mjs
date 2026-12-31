// điểm cần vẽ cỏ phía máy khách: trước ống kính của từng ảnh
import {CAMS} from './cams.mjs';
const o=[];for(const n of process.argv.slice(2))for(const v of CAMS[n]){const dx=v.look[0]-v.eye[0],dz=v.look[2]-v.eye[2],d=Math.hypot(dx,dz)||1,k=Math.min(34,d*.6);if(v.eye[1]<75)o.push((v.eye[0]+dx/d*k).toFixed(1)+','+(v.eye[2]+dz/d*k).toFixed(1))}
console.log(o.join(';'));

// các điểm cần biết độ cao đất
if(process.env.UPS){const f=[];for(const n of process.argv.slice(2))for(const v of CAMS[n])if(v.up)for(const p of[v.eye,v.look])f.push(p[0].toFixed(1)+','+p[2].toFixed(1));(await import('fs')).writeFileSync('data/ups.txt',f.join(';'))}
