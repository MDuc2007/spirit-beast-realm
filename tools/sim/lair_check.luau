-- Kiểm tra khu boss: sân trống, lối vào rộng, không chồng lên công trình khác, chỗ nào trong khu cũng quay ra được
local T=require("./common");local E=T.E local D,isA=E.D,E.isA
T.boot({})
local WM,Z=T.WM,T.cfg("Zones"); local W=E.workspace:FindFirstChild("World")
local fail,ok=0,0 local function check(c,t) if c then ok+=1 else fail+=1; if fail<60 then print("  ✗ "..t) end end end
local B,hash=16,{}
local function bounds(x) local s,p=x.Size/2,x.CFrame; local px,py,pz,a,b,c,d,e,f,h,i,j=p:GetComponents(); return px,py,pz,math.abs(a)*s.X+math.abs(b)*s.Y+math.abs(c)*s.Z,math.abs(d)*s.X+math.abs(e)*s.Y+math.abs(f)*s.Z,math.abs(h)*s.X+math.abs(i)*s.Y+math.abs(j)*s.Z end
local function obb(x) local c=x.CFrame; return {c.Position,{c.RightVector,c.UpVector,c.LookVector},x.Size/2} end
local function hits(p,q) local d=q[1]-p[1]; local s={{p[3].X,p[3].Y,p[3].Z},{q[3].X,q[3].Y,q[3].Z}}
 local function sep(ax) local l=ax.Magnitude; if l<1e-4 then return false end ax=ax/l; local rr=0; for i=1,3 do rr+=s[1][i]*math.abs(p[2][i]:Dot(ax))+s[2][i]*math.abs(q[2][i]:Dot(ax)) end; return math.abs(d:Dot(ax))>rr-.3 end
 for i=1,3 do if sep(p[2][i]) or sep(q[2][i]) then return false end for j=1,3 do if sep(p[2][i]:Cross(q[2][j])) then return false end end end return true end
for _,x in W:GetDescendants() do if isA(D[x].class,"BasePart") and x.CanCollide then
 local px,py,pz,ex,ey,ez=bounds(x); local s=x.Size/2; local _,_,_,a,b,c,d,e,f,h,i,j=x.CFrame:GetComponents()
 local q={x,px,py,pz,s.X,s.Y,s.Z,a,b,c,d,e,f,h,i,j}
 if ex<900 then for gx=(px-ex)//B,(px+ex)//B do for gz=(pz-ez)//B,(pz+ez)//B do local k=(gx+2048)*4096+gz+2048; hash[k]=hash[k] or {}; table.insert(hash[k],q) end end end
end end
local function column(x,z) local out={}
 for _,q in hash[(x//B+2048)*4096+z//B+2048] or {} do local dx,dy,dz=x-q[2],-q[3],z-q[4]; local lo,hi=-math.huge,math.huge
  for ax=1,3 do local r1,r2,r3=q[7+ax],q[10+ax],q[13+ax]; local o=dx*r1+dy*r2+dz*r3; local s=q[4+ax]
   if math.abs(r2)<1e-6 then if math.abs(o)>s then lo,hi=1,0 break end else local t1,t2=(-s-o)/r2,(s-o)/r2; if t1>t2 then t1,t2=t2,t1 end; lo=math.max(lo,t1); hi=math.min(hi,t2) end
   if lo>hi then break end end
  if lo<hi then table.insert(out,{lo,hi,q[1]}) end end return out end
local function stand(x,z,feet) local best; local col=column(x,z); for _,c in col do local top=c[2]; if top<=feet then local clear=true; for _,o in col do if o[1]<top+5 and o[2]>top+.05 then clear=false break end end; if clear and (not best or top>best) then best=top end end end return best end
for _,z in Z.List do local f=WM.LairFront[z.Id]; local cx,cz=z.Arena.X,z.Arena.Y; local base=WM.height(cx,cz); local n=0
 -- 1. sân trống
 for x=-46,46,2 do for y=-46,46,2 do if x*x+y*y<=46*46 then for _,c in column(cx+x,cz+y) do check(not(c[2]>base+1.2 and c[1]<base+14),`{z.Id} vật chắn trong sân ở {x},{y}: {c[1]-base//1}..{c[2]-base}`) end end end end
 -- 2. lối vào: rộng ít nhất 14, đi thẳng từ ngoài vào
 local wide=99 for t=90,40,-2 do local l,r=0,0
  local function open(s) local p=stand(cx+f.X*t-f.Y*s,cz+f.Y*t+f.X*s,base+3.2); return p and p>=base-3 end
  if not open(0) then check(false,`{z.Id} lối vào bị chặn ở {t}`) else while l<16 and open(l+1) do l+=1 end while r<16 and open(-r-1) do r+=1 end; check(l>=7 and r>=7,`{z.Id} lối vào hẹp ở {t}: {l}/{r}`); wide=math.min(wide,l+r) end end
 -- 3. mọi chỗ đứng được trong khu đều về được tâm (nhảy tối đa 7)
 local R,G=130,2; local seen={}; local function k(a,b,h) return (a+300)*1000+b+300+math.floor(h/3)*1e6 end
 local spots,queue={},{}
 for a=-R//G,R//G do for b=-R//G,R//G do if (a*a+b*b)*G*G<=R*R then local x,y=cx+a*G,cz+b*G
   local list={}; for _,c in column(x,y) do local top=c[2]; local s=stand(x,y,top+.01); if s and math.abs(s-top)<.02 and top<base+60 then table.insert(list,top) end end; spots[(a+300)*1000+b]={a,b,list} end end end
 -- lan ngược từ tâm: từ chỗ cao xuống chỗ thấp luôn được, leo tối đa 7
 local q={{0,0,stand(cx,cz,base+2)}}; local head=1; seen[k(0,0,q[1][3])]=true
 while q[head] do local c=q[head]; head+=1 for _,m in {{1,0},{-1,0},{0,1},{0,-1}} do local s=spots[(c[1]+m[1]+300)*1000+c[2]+m[2]]; if s then for _,h in s[3] do if c[3]-h<=7 and not seen[k(s[1],s[2],h)] then seen[k(s[1],s[2],h)]=true; table.insert(q,{s[1],s[2],h}) end end end end end
 local stuck=0 for _,s in spots do for _,h in s[3] do if h<base+3 and h>WM.land(cx+s[1]*G,cz+s[2]*G)-1 and h>WM.WaterLevel+1 and (s[1]^2+s[2]^2)*G*G<84^2 and not seen[k(s[1],s[2],h)] then stuck+=1; if stuck<14 then print("    kẹt",z.Id,"cách tâm",s[1]*G,s[2]*G,"cao",h-base); local t={} for _,m in {{1,0},{-1,0},{0,1},{0,-1}} do local o={} for _,c in column(cx+(s[1]+m[1])*G,cz+(s[2]+m[2])*G) do if c[2]>base-1 then table.insert(o,string.format("%.1f..%.1f %s",c[1]-base,c[2]-base,c[3].Parent.Name)) end end table.insert(t,table.concat(o,",")) end print("       ",table.concat(t," | ")) end end end end
 check(stuck==0,`{z.Id} {stuck} chỗ đứng không về được sân`)
 -- 4. không chồng lên công trình khác
 local arena=W[z.Id].Arena
 local boxes={}; for _,x in arena:GetDescendants() do if isA(D[x].class,"BasePart") and x.Transparency<1 then table.insert(boxes,{table.pack(bounds(x)),obb(x)}) end end
 local hit={}
 local function against(root,name) for _,x in root:GetDescendants() do if isA(D[x].class,"BasePart") and x.Transparency<1 then local p=table.pack(bounds(x)); local pp=obb(x); for _,oo in boxes do local o=oo[1]; if math.abs(p[1]-o[1])<p[4]+o[4]-.5 and math.abs(p[2]-o[2])<p[5]+o[5]-.5 and math.abs(p[3]-o[3])<p[6]+o[6]-.5 and hits(pp,oo[2]) then hit[name]=(hit[name] or 0)+1 break end end end end end
 for _,c in W[z.Id]:GetChildren() do if c~=arena then if c.Name=="Decor" then for _,d in c:GetChildren() do against(d,"decor "..d.Name) end else against(c,c.Name) end end end
 for _,n in {"Gateways","Lakes","Hub"} do against(W[n],n) end; for _,c in W:GetChildren() do if c.Name:sub(1,6)=="Portal" then against(c,c.Name) end end
 for name,c in hit do check(false,`{z.Id} khu boss chạm {name} ({c} khối)`) end
 print(z.Id,"lối vào hẹp nhất",wide,"khối",#boxes)
end
print("khu boss:",ok,"đạt",fail,"lỗi")
require("@lune/process").exit(if fail>0 then 1 else 0)
