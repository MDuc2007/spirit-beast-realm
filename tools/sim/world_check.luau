-- Kiểm tra thế giới: cầu, đường, bến cảng, chỗ đứng công trình, bãi biển, điểm quái, dẫn đường, đường biển
local T=require("./common");local E=T.E local D,isA=E.D,E.isA
local Vector2,Vector3,Random=E.base.Vector2,E.base.Vector3,E.base.Random
-- bộ sinh số tốt hơn bản giả lập; SALT đổi cách rải để thử nhiều bố cục (Roblox cho dãy số khác)
local salt=tonumber(require("@lune/process").env.SALT or "0")
do local old=E.base.Random.new
 E.base.Random.new=function(seed) local r=old(seed); local s=bit32.bxor(((seed or os.clock()*1e6)//1)%2^32,0x9E3779B9+salt*7919)
  local function nxt() local out=0; s=bit32.bor(s,0); for _=1,2 do s=(s+0x6D2B79F5)%2^32; local t=s; t=bit32.bxor(t,bit32.rshift(t,15)); t=(t%65536*(bit32.bor(1,s)%65536)+((t//65536*(bit32.bor(1,s)%65536)+t%65536*(bit32.bor(1,s)//65536))%65536)*65536)%2^32; t=bit32.bxor(t,bit32.rshift(t,14)); out=(out/2^32+t)/2^32 end return out end
  local meta=getmetatable(r)
  return setmetatable({NextNumber=function(_,a,b) if a then return a+nxt()*(b-a) end return nxt() end,NextInteger=function(_,a,b) return math.min(b,a+math.floor(nxt()*(b-a+1))) end,NextUnitVector=r.NextUnitVector,Shuffle=r.Shuffle,Clone=r.Clone},meta) end end
T.boot({})
local WM,Z,X=T.WM,T.cfg("Zones"),T.cfg("Explore") local WS,XS=T.svc("WorldService"),T.svc("ExploreService")
do local r,n,h=E.base.Random.new(5),20000,{} for i=1,n do local k=math.floor(r:NextNumber()*10); h[k]=(h[k] or 0)+1 end local t={} for i=0,9 do table.insert(t,h[i]) end print("bố cục SALT "..salt..", phân bố số ngẫu nhiên:",table.concat(t," ")) end
local fail,ok=0,0
local shown={}
local function check(c,group,text) if c then ok+=1 else fail+=1; shown[group]=(shown[group] or 0)+1; if shown[group]<=8 then print("  ✗ "..group..": "..text) end end return c end
local function Q(t) local i=0 return function() i+=1 return t[i] end end -- duyệt hàng đợi đang dài ra
local function f1(n) return string.format("%.1f",n) end
local function g(p,k,def) local s,v=pcall(function() return p[k] end); if s and v~=nil then return v end return def end

-- ===== băm không gian các khối va chạm =====
local W=E.workspace:FindFirstChild("World")
local hash,B={},16
local list={}
for _,x in W:GetDescendants() do if isA(D[x].class,"BasePart") and g(x,"CanCollide",true) then
 local s,cf=x.Size/2,x.CFrame; local px,py,pz,a,b,c,d,e,f,h,i,j=cf:GetComponents()
 local ex=math.abs(a)*s.X+math.abs(b)*s.Y+math.abs(c)*s.Z; local ez=math.abs(h)*s.X+math.abs(i)*s.Y+math.abs(j)*s.Z
 local q={x,px,py,pz,s.X,s.Y,s.Z,a,b,c,d,e,f,h,i,j}
 if ex<900 then for gx=(px-ex)//B,(px+ex)//B do for gz=(pz-ez)//B,(pz+ez)//B do local k=(gx+2048)*4096+gz+2048; local t=hash[k]; if not t then t={}; hash[k]=t end; table.insert(t,q) end end end
end end
-- các khoảng [đáy, đỉnh] mà đường thẳng đứng qua (x,z) cắt vào khối
local function column(x,z,skip)
 local out={}
 for _,q in hash[(x//B+2048)*4096+z//B+2048] or {} do
  local dx,dy,dz=x-q[2],-q[3],z-q[4]
  local lo,hi=-math.huge,math.huge
  for ax=1,3 do -- cột ax của ma trận quay
   local r1,r2,r3=q[7+ax],q[10+ax],q[13+ax]
   local o=dx*r1+dy*r2+dz*r3; local s=q[4+ax]+(if math.abs(r2)<1e-6 then .02 else 0)
   if math.abs(r2)<1e-6 then if math.abs(o)>s then lo,hi=1,0 break end
   else local t1,t2=(-s-o)/r2,(s-o)/r2; if t1>t2 then t1,t2=t2,t1 end; lo=math.max(lo,t1); hi=math.min(hi,t2) end
   if lo>hi then break end
  end
  if lo<hi and not (skip and q[1]:IsDescendantOf(skip)) then table.insert(out,{lo,hi,q[1]}) end
 end
 return out
end
-- bước từ độ cao feet sang (x,z): trả về độ cao mới và bậc phải leo, nil nếu bị chặn hẳn
local function step(x,z,feet)
 local col=column(x,z); local best,low
 for _,c in col do local top=c[2]
  if top<=feet+7.2 then local clear=true
   for _,o in col do if o[1]<top+5 and o[2]>top+.05 then clear=false break end end
   if clear and (not best or top>best) then best=top end
  end end
 return best,best and best-feet,col
end

-- ===== 1. cầu =====
local worst=0
for _,s in WM.Bridges do local n=Vector2.new(-s.Dir.Y,s.Dir.X)
 for _,lane in {-5,0,5} do local feet
  for t=-10,s.Length+10 do local p=s.A+s.Dir*t+n*lane; local top=step(p.X,p.Y,feet or WM.BridgeWidth+14)
   if not top then check(false,"cầu",`{s.From}-{s.To} bị chặn ở t={f1(t)} làn {lane}`) break end
   if feet then local d=math.abs(top-feet); worst=math.max(worst,d); check(d<=1.55,"cầu",`{s.From}-{s.To} bậc {f1(d)} ở t={f1(t)}/{f1(s.Length)} làn {lane} ({f1(feet)}→{f1(top)} tại {f1(p.X)},{f1(p.Y)})`) end
   if t>=0 and t<=s.Length then local q2,q3=p-s.Dir*1.1,p+s.Dir*1.1; check(math.min(math.abs(top-WM.height(p.X,p.Y)),math.abs(top-WM.height(q2.X,q2.Y)),math.abs(top-WM.height(q3.X,q3.Y)))<.2,"cầu",`{s.From}-{s.To} mặt cầu {f1(top)} khác height {WM.height(p.X,p.Y)} ở t={f1(t)}`) end
   feet=top
  end end end
print("1. cầu:",#WM.Bridges,"cây, bậc lớn nhất",f1(worst))

-- ===== 2. đường: tìm lối trong hành lang rộng 16 =====
local function walk(points,limit,wide) -- lưới 2 stud quanh đường gấp khúc
 local seen,queue={}, {}
 local function inside(x,z) for i=1,#points-1 do local a,b=points[i],points[i+1]; local d=b-a; local t=math.clamp(((x-a.X)*d.X+(z-a.Y)*d.Y)/d:Dot(d),0,1); if (Vector2.new(x,z)-(a+d*t)).Magnitude<=wide then return true end end return false end
 local s,goal=points[1],points[#points]
 local y0=step(s.X,s.Y,24) if not y0 then return false,s end
 local ix,iz=s.X//2,s.Y//2; table.insert(queue,{ix,iz,y0}); seen[ix*4096+iz]=true; local far,fd=s,math.huge
 for q in Q(queue) do local cx,cz=q[1]*2+1,q[2]*2+1; local d=(Vector2.new(cx,cz)-goal).Magnitude; if d<fd then fd=d far=Vector2.new(cx,cz) end if d<4 then return true end
  for _,m in {{1,0},{-1,0},{0,1},{0,-1}} do local nx,nz=q[1]+m[1],q[2]+m[2]; local k
   if inside(nx*2+1,nz*2+1) then local top,up=step(nx*2+1,nz*2+1,q[3]); k=top and (nx*4096+nz)*64+top//4; if top and up<=limit and not seen[k] then seen[k]=true; table.insert(queue,{nx,nz,top}) end end end end
 return false,far,fd
end
local n2=0
for _,z in Z.List do local r,far=walk(WM.Trails[z.Id],3,9); n2+=1; check(r,"đường",`đường mòn {z.Id} kẹt ở {far and f1(far.X)}, {far and f1(far.Y)}`) end
for _,s in WM.Links do local pts={}; for _,p in s.Walk[1] do table.insert(pts,p) end; for i=#s.Walk[2],1,-1 do table.insert(pts,s.Walk[2][i]) end
 if s.From=="hub" then table.insert(pts,1,pts[1].Unit*58) end
 local r,far=walk(pts,3,9); n2+=1; check(r,"đường",`{s.From} → {s.To} kẹt ở {far and f1(far.X)}, {far and f1(far.Y)}`) end
local LANDLOCKED={meadow=true,forest=true,desert=true,snow=true}
local S=T.mod("ReplicatedStorage.Shared.SeaMap")
do -- từ thị trấn đi bộ được khắp đất liền; đảo riêng phải có bến cảng và luồng tàu
 local seen,q={hub=true},{"hub"}; for id in Q(q) do for _,s in WM.Links do local o=if s.From==id then s.To elseif s.To==id then s.From else nil; if o and not seen[o] then seen[o]=true table.insert(q,o) end end end
 for _,l in WM.Lands do check((seen[l.Id]==true)==(l.Id=="hub" or LANDLOCKED[l.Id]==true),"đường","nối đất liền sai: "..l.Id); check(WM.DockOf[l.Id]~=nil,"bến","thiếu bến "..l.Id)
  check(WM.needBoat("hub",l.Id)==not (l.Id=="hub" or LANDLOCKED[l.Id]==true),"bến","needBoat sai "..l.Id) end
 -- không xếp vòng tròn quanh thị trấn: khoảng cách từ thị trấn tới các vùng phải khác nhau rõ rệt; các vùng cách nhau bằng biển
 local lo,hi=1e9,0; for _,z in Z.List do lo=math.min(lo,z.Center.Magnitude) hi=math.max(hi,z.Center.Magnitude) end; check(hi>lo*2.5,"bố cục",`gần nhất {f1(lo)}, xa nhất {f1(hi)}`); print("   khoảng cách thị trấn → vùng:",f1(lo).." .. "..f1(hi))
 for i,a in WM.Lands do for j,b in WM.Lands do if j>i and not (LANDLOCKED[a.Id] and LANDLOCKED[b.Id]) then local A,B=Vector2.new(a.X,a.Z),Vector2.new(b.X,b.Z); local sea,D2=0,(B-A).Magnitude; for t=0,D2,4 do local p=A+(B-A)*(t/D2); if WM.inland(p.X,p.Y)<0 then sea+=4 end end
  local want=if a.Id=="hub" and b.Id=="meadow" then 120 elseif a.Id=="cove" or b.Id=="cove" or a.Id=="frost" or b.Id=="frost" then 150 else 320; check(sea>=want,"bố cục",`{a.Id}-{b.Id} chỉ cách {sea} stud biển`) end end end
end
local SHIPS=T.cfg("Boats")
for _,dk in WM.Docks do n2+=1; local id=dk.Land; local head=WM.pierPoint(dk,dk.Length-7,0)
 local start=if id=="hub" then Vector2.new(98,0) else dk.A-dk.Dir*22
 local r,far=walk({start,head},3,if id=="hub" then 6 else 4.5); check(r,"bến",`{id} kẹt ở {far and f1(far.X)}, {far and f1(far.Y)}`)
 for t=2,dk.Length-1,1.5 do local p=WM.pierPoint(dk,t,0); check(WM.height(p.X,p.Y)>=dk.Level,"bến",id.." thủng ở "..t) end
 check(WM.inland(dk.A.X,dk.A.Y)>12,"bến",id.." gốc bến không nằm trên bờ")
 for _,s in S.Ships do check((Vector2.new(s.X,s.Z)-head).Magnitude>90,"bến",id.." vướng tàu lớn") end
 for _,b in SHIPS.List do local h=WM.pierPoint(dk,dk.Length-5,0); local at,dir=S.launch(h.X,h.Y,b.Length,b.Width); check(at~=nil,"bến",`{id} không có chỗ hạ {b.Id}`)
  if at then local sh=S.shore(at.X,at.Y,b.Length/2+26); check(sh~=nil and WM.onDock(sh.X,sh.Z),"bến",`{id} rời {b.Id} không lên được bến`) end end
 local q=S.berth(id); check(S.open(q.X,q.Y,6),"bến",id.." chỗ cập bị chắn") end
for _,s in S.Ships do for a=0,7 do local x,z=s.X+math.cos(a*math.pi/4)*30,s.Z+math.sin(a*math.pi/4)*30; check(WM.inland(x,z)<-20,"tàu",`tàu ở {s.X},{s.Z} quá gần bờ`) end; for _,i in WM.Islets do check((Vector2.new(i.X,i.Z)-Vector2.new(s.X,s.Z)).Magnitude>60,"tàu","đè đảo hoang") end end
for _,i in WM.Islets do for a=0,7 do local x,z=i.X+math.cos(a*math.pi/4)*24,i.Z+math.sin(a*math.pi/4)*24; check(WM.inland(x,z)<-24,"đảo hoang",`{i.Kind} {i.X},{i.Z} dính bờ`) end end
print("2. đường: kiểm",n2,"tuyến, bậc tối đa 3 stud")

-- ===== 3. công trình trên đất, không chồng nhau =====
local function ground(cx,cz,r) local lo,hi=1e9,-1e9; for a=0,15 do for _,k in {0,.5,1} do local h=WM.land(cx+math.cos(a/8*math.pi)*r*k,cz+math.sin(a/8*math.pi)*r*k); lo=math.min(lo,h) hi=math.max(hi,h) end end return lo,hi end
local ARENA=Z.ArenaRadius+3
local gates=0
for _,z in Z.List do local items={{"trại",z.Camp.X,z.Camp.Y,31},{"đấu trường",z.Arena.X,z.Arena.Y,ARENA}}
 local gp=WM.dungeonGate(z); table.insert(items,{"cổng phụ bản",gp.X,gp.Y,12})
 for _,m in X.ByZone[z.Id] do table.insert(items,{m.Id,m.X,m.Z,WM.Foot[m.Kind]}) end
 table.insert(items,{"hầm mỏ",WS.Points.mines[z.Id].At.X,WS.Points.mines[z.Id].At.Z,14})
 for i,s in XS.Chests do if s.Zone==z and not s.Sea then local p=s.Part.Position; table.insert(items,{"rương"..i,p.X,p.Z,2}) end end
 for i,cf in WS.Points.chests[z.Id] do local c=cf.Position; local top=-1e9; for _,k in column(c.X,c.Z) do if k[2]<c.Y+1 and k[2]>top then top=k[2] end end
  check(math.abs(top-c.Y)<.6,"rương ngoài khơi",`{z.Id} mặt đất {f1(top)} rương {f1(c.Y)}`); check(WM.landAt(c.X,c.Z)~=z.Id,"rương ngoài khơi",z.Id.." nằm trong vùng") end
 for i,a in items do
  local lo,hi=ground(a[2],a[3],a[4]); check(lo>WM.WaterLevel+2,"đất",`{z.Id}/{a[1]} chạm nước ({lo})`); check(hi-lo<=1,"đất",`{z.Id}/{a[1]} nền chênh {hi-lo} ({lo}..{hi})`)
  check(WM.zoneAt(a[2],a[3])==z,"đất",`{z.Id}/{a[1]} ngoài đảo`)
  if i>2 then check(WM.offRoad(z,a[2],a[3],a[4]*.92+7),"trên đường",`{z.Id}/{a[1]}`) end
  for _,dk in WM.Docks do check((dk.A-Vector2.new(a[2],a[3])).Magnitude>a[4]+7,"đầu bến",`{z.Id}/{a[1]}`) end
  for _,s in WM.Bridges do for _,p in {s.A,s.B} do check((p-Vector2.new(a[2],a[3])).Magnitude>a[4]+9,"đầu cầu",`{z.Id}/{a[1]}`) end end
  for j=i+1,#items do local b=items[j]; local d=math.sqrt((a[2]-b[2])^2+(a[3]-b[3])^2); check(d>=a[4]+b[4],"chồng nhau",`{z.Id}: {a[1]} và {b[1]} cách {f1(d)} < {a[4]+b[4]}`) end
 end
 -- kích thước thật của địa danh, khối thấp nhất chạm đất
 for _,m in X.ByZone[z.Id] do local model=W[z.Id]:FindFirstChild("Landmark_"..m.Id); local far,low,cover=0,1e9,0
  for _,x in model:GetDescendants() do if isA(D[x].class,"BasePart") and g(x,"Transparency",0)<.99 then local s,cf=x.Size/2,x.CFrame; local _,py,_,a,b,c,d,e,f,h,i,j=cf:GetComponents()
    local ey=math.abs(d)*s.X+math.abs(e)*s.Y+math.abs(f)*s.Z; low=math.min(low,py-ey)
    if py-ey<WM.land(m.X,m.Z)+3 then far=math.max(far,math.sqrt((cf.X-m.X)^2+(cf.Z-m.Z)^2)); if py+ey>WM.land(m.X,m.Z) then cover+=1 end end end end
  check(m.Kind=="skyisle" or low<=WM.land(m.X,m.Z)+.1,"lơ lửng",m.Id.." đáy "..f1(low)); check(cover>=1,"bị chôn",m.Id); check(far<=WM.Foot[m.Kind]+13,"chân đế",`{m.Id} khối xa {f1(far)} > {WM.Foot[m.Kind]}`)
 end
 -- cây, đá
 local bad=0
 for _,model in W[z.Id].Decor:GetChildren() do local low,mx,mz,n=1e9,0,0,0
  if isA(D[model].class,"BasePart") then local q=model.Position; local w=WM.waterAt(q.X,q.Z); check(w~=nil and q.Y-w.Top>0 and q.Y-w.Top<1,"lá súng",`{z.Id} không nằm trên hồ`); continue end
  for _,x in model:GetChildren() do if isA(D[x].class,"BasePart") and g(x,"Transparency",0)<.99 then local q,z=x.CFrame,x.Size; low=math.min(low,x.Position.Y-(if g(x,'Shape')==E.Enum.PartType.Cylinder then math.abs(q.RightVector.Y)*z.X+math.abs(q.UpVector.Y)*z.Y+math.abs(q.LookVector.Y)*z.Z else z.Y)/2); mx+=x.Position.X mz+=x.Position.Z n+=1 end end
  mx/=n mz/=n; local h=WM.land(mx,mz)
  check(h>WM.WaterLevel+1,"cây",`{z.Id}/{model.Name} dưới nước`); if model.Name~="floatrock" then check(low<=h-.1,"cây",`{z.Id}/{model.Name} lơ lửng {f1(low-h)}`) end
  check(WM.offRoad(z,mx,mz,10),"cây",`{z.Id}/{model.Name} trên đường`); check(not WM.bridgeAt(mx,mz) and not WM.dockAt(mx,mz,3),"cây",`{z.Id}/{model.Name} trên cầu hoặc bến {f1(mx)},{f1(mz)}`) end
end
-- cổng dịch chuyển: khung cổng và chỗ bước ra không đè lên vật nào khác, đi bộ tới được từ đường mòn hoặc bến
local CP=T.cfg("Checkpoints")
for _,pt in CP.List do local model=W:FindFirstChild("Portal_"..pt.Id); check(model~=nil,"cổng","thiếu "..pt.Id); if not model then continue end
 local cf=CP.frame(pt); local base=cf.Y
 for x=-11,11,1 do for z=-15,5,1 do local p=(cf*T.E.base.CFrame.new(x,0,z)).Position; if z<-5 and math.abs(x)>5 then continue end
  for _,c in column(p.X,p.Z,model) do if c[2]>base+1.8 and c[1]<base+20 then check(false,"cổng",`{pt.Id} vướng {c[3].Parent.Name}/{c[3].Name} ở ({x},{z}) cao {f1(c[1]-base)}..{f1(c[2]-base)}`) end end end end
 local lo,hi=ground(pt.X,pt.Z,10); check(hi-lo<=1,"cổng",`{pt.Id} nền chênh {hi-lo}`)
 local dk=WM.DockOf[pt.Id]; local from=if pt.Zone then pt.Zone.Camp+pt.Zone.Dir*8 elseif pt.Id=="hub" then Vector2.new(0,-50) else dk.A-dk.Dir*4
 local r,far=walk({from,pt.Land},3,7); check(r,"cổng",`{pt.Id} không đi bộ tới được, kẹt ở {far and f1(far.X)}, {far and f1(far.Y)}`)
 local x2=step(pt.Land.X,pt.Land.Y,base+3); check(x2~=nil and math.abs(x2-base)<2.2,"cổng",pt.Id.." chỗ bước ra bị chắn") end
-- người, trứng, điểm hồi sinh
local people=0
for _,x in W:GetDescendants() do if isA(D[x].class,"ProximityPrompt") then local p=x.Parent; if isA(D[p].class,"BasePart") then people+=1; local q=p.Position; if WM.landAt(q.X,q.Z)==nil and p.Parent.Name:find("^Chest_") or WM.dockAt(q.X,q.Z,4) then continue end; local h=WM.land(q.X,q.Z)
 check(h>WM.WaterLevel+3,"điểm tương tác",p.Name.." "..p.Parent.Name.." đất "..h.." ở "..f1(q.X)..","..f1(q.Z)); local top=-1e9; for _,c in column(q.X,q.Z) do if c[1]<h+.2 and c[2]>top then top=c[2] end end; check(q.Y-p.Size.Y/2<=math.max(h,top)+7,"điểm tương tác",`{p.Name} cao {f1(q.Y-h)}`); check(q.Y>h,"điểm tương tác",p.Name.." bị chôn") end end end
do local top,up=step(0,36,WM.Base); check(top and math.abs(up)<=3,"hồi sinh","điểm hồi sinh") end
-- hai địa danh/toà nhà của thị trấn không chồng nhau: tâm các mô hình lớn
-- sông hồ: nước thấp hơn hoặc bằng bờ, không chạm đường, trại, đấu trường; đi bộ lên bờ được
local wetCells,stuck=0,0
for ix=WM.Bounds.X0//WM.Cell,WM.Bounds.X1//WM.Cell-1 do for iz=WM.Bounds.Z0//WM.Cell,WM.Bounds.Z1//WM.Cell-1 do local x,zz=(ix+.5)*WM.Cell,(iz+.5)*WM.Cell; local w=WM.waterAt(x,zz)
 if w then wetCells+=1; local zone=WM.zoneAt(x,zz); check(zone~=nil and WM.offRoad(zone,x,zz,6),"sông",`nước tràn lên đường ở {x},{zz}`); check(WM.cellHeight(ix,iz)<=w.Top,"sông",`đáy cao hơn mặt nước ở {x},{zz}`)
  if zone then check((Vector2.new(x,zz)-zone.Camp).Magnitude>30 and (Vector2.new(x,zz)-zone.Arena).Magnitude>ARENA,"sông",`nước trong trại/đấu trường {zone.Id}`) end
  if w.Top<WM.Mesa-4 then local out=false; for d=1,14 do for _,v in {{d,0},{-d,0},{0,d},{0,-d}} do local a,b=x+v[1]*WM.Cell,zz+v[2]*WM.Cell; if not WM.waterAt(a,b) and WM.land(a,b)-w.Top<=4.5 then out=true end end; if out then break end end; if not out then stuck+=1 end end end end end
check(stuck==0,"sông",stuck.." ô không có bờ thoai thoải để lên"); print("   sông hồ:",wetCells,"ô")
print("3. công trình: xong,",people,"điểm tương tác")

-- ===== 4. bãi biển =====
local N,CELL,BB=512,WM.Cell,WM.Bounds local function key(x,z) return (x+N)*4096+z+N end
local H={} for x=BB.X0//CELL,BB.X1//CELL-1 do for z=BB.Z0//CELL,BB.Z1//CELL-1 do H[key(x,z)]=WM.cellHeight(x,z) end end
local DIR={{1,0},{-1,0},{0,1},{0,-1}}
local isl={} for _,l in WM.Lands do table.insert(isl,{l.Id,l.X,l.Z}) end
local coast,poor,trap=0,0,0
local fromCenter={}
for _,c in isl do local sx,sz=c[2]//CELL,c[3]//CELL
 -- ô có thể đi VỀ tâm đảo (leo ≤6)
 local good,q={[key(sx,sz)]=true},{{sx,sz}}
 for p in Q(q) do local h=H[key(p[1],p[2])]; for _,m in DIR do local x,z=p[1]+m[1],p[2]+m[2]; local k=key(x,z); local n=H[k]; if n and not good[k] and n>=WM.WaterLevel and h-n<=6 then good[k]=true; table.insert(q,{x,z}) end end end
 -- ô đi TỚI được từ tâm
 local reach,r={[key(sx,sz)]=true},{{sx,sz}}
 for p in Q(r) do local h=H[key(p[1],p[2])]; for _,m in DIR do local x,z=p[1]+m[1],p[2]+m[2]; local k=key(x,z); local n=H[k]; if n and not reach[k] and n>=WM.WaterLevel and n-h<=6 then reach[k]=true; table.insert(r,{x,z}) end end end
 for k in reach do fromCenter[k]=true end
 -- ô sát mép nước thì bơi vòng ra bãi khác được
 local out,o={},{} for k in good do out[k]=true end
 for _,p in r do for _,m in DIR do if (H[key(p[1]+m[1],p[2]+m[2])] or 0)<WM.WaterLevel then local k=key(p[1],p[2]); if not out[k] then out[k]=true table.insert(o,p) end end end end
 for p in Q(o) do local h=H[key(p[1],p[2])]; for _,m in DIR do local x,z=p[1]+m[1],p[2]+m[2]; local k=key(x,z); local n=H[k]; if n and not out[k] and n>=WM.WaterLevel and h-n<=6 then out[k]=true table.insert(o,{x,z}) end end end
 for _,p in r do if not out[key(p[1],p[2])] then trap+=1; if trap<=12 then print('    hố',c[1],p[1]*CELL,p[2]*CELL,'cao',H[key(p[1],p[2])]) end end end
 local land={} for _,p in q do if H[key(p[1],p[2])]-WM.WaterLevel<=6 then for _,m in DIR do if (H[key(p[1]+m[1],p[2]+m[2])] or 0)<WM.WaterLevel then table.insert(land,p) break end end end end
 local all,vis={},{[key(sx,sz)]=true} table.insert(all,{sx,sz})
 for p in Q(all) do local edge=false; for _,m in DIR do local x,z=p[1]+m[1],p[2]+m[2]; local k=key(x,z); local n=H[k]; if n then if n<WM.WaterLevel then edge=true elseif not vis[k] then vis[k]=true table.insert(all,{x,z}) end end end
  if edge then coast+=1; local near=false; for _,l in land do if (l[1]-p[1])^2+(l[2]-p[2])^2<=(60/8)^2 then near=true break end end; if not near then poor+=1 end; check(near,"bãi biển",`{c[1]} không lên bờ được gần {p[1]*CELL}, {p[2]*CELL}`) end end
end
check(trap==0,"hố kẹt",trap.." ô không thoát ra được")
for _,m in X.List do check(fromCenter[key(m.X//CELL,m.Z//CELL)],"tới được","địa danh "..m.Id) end
for _,s in XS.Chests do if not s.Sea then local p=s.Part.Position; check(fromCenter[key(p.X//CELL,p.Z//CELL)],"tới được","rương "..s.Zone.Id) end end
for id,m in WS.Points.mines do local p=m.Front.Position; check(fromCenter[key(p.X//CELL,p.Z//CELL)],"tới được","cửa hầm "..id) end
print("4. bờ biển:",coast,"ô mép nước,",poor,"ô không có lối lên trong 60 stud; hố kẹt",trap)

-- ===== 5. điểm quái =====
local rng=Random.new(9) local low=1e9
for _,z in Z.List do for i=1,400 do local p=WS.randomPoint(z,rng,8,i%2==0 and .92 or .6); local h=WM.land(p.X,p.Z); low=math.min(low,h); check(h>WM.WaterLevel+3 and WM.zoneAt(p.X,p.Z)==z,"điểm quái",z.Id.." h="..h); check(fromCenter[key(p.X//CELL,p.Z//CELL)],"điểm quái",`{z.Id} {f1(p.X)},{f1(p.Z)} không tới được`) end end
print("5. điểm quái: 2400 mẫu, đất thấp nhất",low)

-- ===== 6. dẫn đường =====
local trips,longest=0,0
local ends={} for _,c in isl do table.insert(ends,{c[1],Vector2.new(c[2],c[3]+(c[1]=="hub" and 40 or 0))}) end
for _,z in Z.List do table.insert(ends,{z.Id.."/camp",z.Camp}) table.insert(ends,{z.Id.."/arena",z.Arena}); for i=1,3 do local p=WS.randomPoint(z,rng,4,.9); table.insert(ends,{z.Id.."/ngẫu nhiên",Vector2.new(p.X,p.Z)}) end end
table.insert(ends,{"bến cảng",Vector2.new(210,3)})
local sails,seaLong=0,0
-- đi bộ theo mũi tên tới goal; stop(p) = dừng sớm. Trả về điểm cuối, chỗ xuống biển nếu có
local function hike(p,goal,stop) local n=0
 while (p-goal).Magnitude>5 and n<1600 and not (stop and stop(p)) do local x,z=WM.waypoint(p.X,p.Y,goal.X,goal.Y); local d=Vector2.new(x,z)-p; if d.Magnitude<.01 then break end; p+=d.Unit*math.min(6,d.Magnitude); n+=1
  if WM.land(p.X,p.Y)<WM.WaterLevel and not WM.bridgeAt(p.X,p.Y) and not WM.onDock(p.X,p.Y) then return p,p,n end end
 return p,nil,n end
local routes={}
local function sail(from,to) -- từ bến này tới bến kia theo SeaMap.route
 local key=from..">"..to; if routes[key] then return end; routes[key]=true; sails+=1
 local p,goal,n=S.berth(from),S.berth(to),0
 while (p-goal).Magnitude>12 and n<1400 do local aim=S.route(p.X,p.Y,to); local d=aim-p; if d.Magnitude<.01 then break end; p+=d.Unit*math.min(12,d.Magnitude); n+=1
  if not S.open(p.X,p.Y,5) then check(false,"đường biển",`{key} vướng ở {f1(p.X)}, {f1(p.Y)}`) return end end
 seaLong=math.max(seaLong,n*12); check((p-goal).Magnitude<=12,"đường biển",`{key} không tới nơi, dừng {f1(p.X)}, {f1(p.Y)}`) end
for _,a in WM.Docks do for _,b in WM.Docks do if a~=b then sail(a.Land,b.Land) end end end
for _,a in ends do for _,b in ends do if a~=b then trips+=1
 local la,lb=WM.landAt(a[2].X,a[2].Y) or "hub",WM.landAt(b[2].X,b[2].Y) or "hub"
 local p,wet,n=a[2],nil,0
 if WM.needBoat(la,lb) then
  local port; p,wet,n=hike(p,b[2],function(q) local dk,t=WM.dockAt(q.X,q.Y); if dk and t>dk.Length-9 then port=dk return true end return false end)
  check(wet or port,"dẫn đường",`{a[1]} → {b[1]} không ra tới bến, dừng {f1(p.X)}, {f1(p.Y)}`)
  if port and not wet then sail(port.Land,lb); local dk=WM.DockOf[lb]; p=WM.pierPoint(dk,dk.Length-5,0) end
 end
 if not wet then local m; p,wet,m=hike(p,b[2]); n+=m end
 longest=math.max(longest,n)
 check(not wet,"dẫn đường",`{a[1]} → {b[1]} xuống biển ở {wet and f1(wet.X)}, {wet and f1(wet.Y)}`); check(wet or (p-b[2]).Magnitude<=5,"dẫn đường",`{a[1]} → {b[1]} không tới nơi, dừng {f1(p.X)}, {f1(p.Y)}`) end end end
print("6. dẫn đường:",trips,"chuyến, dài nhất",longest,"bước; đường biển",sails,"tuyến, dài nhất",seaLong,"stud")
print(string.format("KẾT QUẢ: %d đạt, %d lỗi",ok,fail)) for k,v in shown do print("   ",k,v) end
require("@lune/process").exit(0)
