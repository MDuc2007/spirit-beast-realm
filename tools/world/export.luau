-- Xuất khối, nước và đèn của thế giới (gốc) ra JSON gọn để dựng ảnh kiểm tra
local T=require("../sim/common");local E=T.E
local D,isA=E.D,E.isA
local fs=require("@lune/fs")
T.boot({})
local function r2(n) return math.floor(n*100+0.5)/100 end
local function r4(n) return math.floor(n*10000+0.5)/10000 end
local function g(p,k,def) local ok,v=pcall(function() return p[k] end); if ok and v~=nil then return v end; return def end
local names,index={},{}
local function mat(m) if not index[m] then table.insert(names,m) index[m]=#names-1 end return index[m] end
mat("SmoothPlastic")
local out,lights={},{}
local function add(x)
 local tr=g(x,"Transparency",0); if tr>=0.99 then return end
 local s,c=x.Size,x.Color; local cp=table.pack(x.CFrame:GetComponents())
 local row={ mat(g(x,"Material",E.Enum.Material.Plastic).Name), r2(tr), string.format("%d",math.floor(c.R*255+.5)*65536+math.floor(c.G*255+.5)*256+math.floor(c.B*255+.5)), r2(s.X),r2(s.Y),r2(s.Z) }
 for i=1,3 do table.insert(row,r2(cp[i])) end
 for i=4,12 do table.insert(row,r4(cp[i])) end
 table.insert(row,g(x,"CastShadow",true) and 1 or 0)
 local sh=g(x,"Shape"); local n=sh and sh.Name or "Block"; for _,q in (D[x] and D[x].children or {}) do if D[q].class=="SpecialMesh" then n="Ball" end end
 table.insert(row,if n=="Ball" then 1 elseif n=="Cylinder" then 2 elseif n=="Wedge" then 3 else 0)
 table.insert(out,"["..table.concat(row,",").."]")
end
for _,root in {"World","Caves"} do for _,x in E.workspace:FindFirstChild(root):GetDescendants() do
 if isA(D[x].class,"BasePart") then add(x)
 elseif D[x].class=="PointLight" then local p,c=x.Parent.Position,x.Color; table.insert(lights,string.format("[%.1f,%.1f,%.1f,%.2f,%.2f,%.2f,%.1f,%.2f]",p.X,p.Y,p.Z,c.R,c.G,c.B,x.Range,x.Brightness)) end end end
-- đồ trôi trên biển và năm loại thuyền xếp hàng cạnh bến thị trấn
for _,x in E.workspace:FindFirstChild("Boats"):GetDescendants() do if isA(D[x].class,"BasePart") then add(x) end end
do local BM=T.mod("ReplicatedStorage.Shared.Models.BoatModels") local WM=T.WM
 for i,def in T.cfg("Boats").List do local r=BM.rig(def.Id); r.Root.CFrame=E.base.CFrame.new(262+i*20,WM.WaterLevel,i*4-20)*E.base.CFrame.Angles(0,math.rad(28),0); for _,x in r.Model:GetDescendants() do if isA(D[x].class,"BasePart") then add(x) end end end
 local v=WM.DockOf.volcano; local p=WM.pierPoint(v,v.Length+26,0); local r=BM.rig("phoenix"); r.Root.CFrame=E.base.CFrame.lookAt(E.base.Vector3.new(p.X,WM.WaterLevel,p.Y),E.base.Vector3.new(p.X-v.Dir.X,WM.WaterLevel,p.Y-v.Dir.Y)); for _,x in r.Model:GetDescendants() do if isA(D[x].class,"BasePart") then add(x) end end end
-- mặt cổng dịch chuyển do máy khách vẽ: để cổng rừng ở trạng thái chưa mở khoá
do local CP,GM=T.cfg("Checkpoints"),T.mod("ReplicatedStorage.Shared.Models.GateModels"); local CFn,V=E.base.CFrame,E.base.Vector3
 for _,pt in CP.List do local on=pt.Id~="forest"; local cf,sh=CP.frame(pt),GM.shades(pt.Color)
  local function cube(size,at,c,neon) local p=E.new and nil or E.require(E.serverCtx,E.find("ServerScriptService.Server.World.Build")).part(E.workspace,size,at,c,{Material=if neon then E.Enum.Material.Neon else E.Enum.Material.SmoothPlastic,Collide=false,Shadow=false}); add(p); p:Destroy() end
  for _,s in GM.runes() do cube(s[1],cf*s[2],if on then sh[2] else E.base.Color3.fromRGB(74,70,100),on) end
  if on then for _,c in GM.Cells do cube(V.new(GM.Tile,GM.Tile,.5),cf*CFn.new(GM.Middle+V.new(c[1],c[2],0)*GM.Tile),sh[GM.swirl(c,.6)],true) end end end end
-- xe Travelling Market đậu ở đồng cỏ
do local z=T.cfg("Zones").ById.meadow; local at
 E.asServer(T.svc("MerchantService").arrive,z); local now=T.svc("MerchantService").current(); at=T.WM.ground(now.X,now.Z); local d=E.base.Vector2.new(z.Camp.X-at.X,z.Camp.Y-at.Z).Unit
 for _,x in E.workspace:GetDescendants() do if D[x].name=="TravellingMarket" then for _,q in x:GetDescendants() do if isA(D[q].class,"BasePart") then add(q) end end; break end end
 fs.writeFile("data/caravan.json",string.format("[%.1f,%.1f,%.1f,%.3f,%.3f]",at.X,at.Y,at.Z,d.X,d.Y)) end
-- người bán, trứng, pet đứng yên: máy khách vẽ (Controllers/Figures)
do local HM,PM,GM=T.mod("ReplicatedStorage.Shared.Models.HeroModels"),T.mod("ReplicatedStorage.Shared.Models.PetModels"),T.mod("ReplicatedStorage.Shared.Models.GearModels"); local eggs=T.cfg("Pets").EggById
 for _,x in E.workspace:GetDescendants() do local k=isA(D[x].class,"BasePart") and x:GetAttribute("Figure"); if k then local id,s=x:GetAttribute("FigureId"),x:GetAttribute("FigureScale")
  local r=if k=="hero" or k=="sitter" then HM.rig(id) elseif k=="egg" then PM.egg(eggs[id],s) elseif k=="gear" then GM.gear(id,"Head",s) else PM.rig(id,0,s); if k=="sitter" then local A=E.base.CFrame.Angles; for n,q in { LegL=A(1.28,0,0), LegR=A(1.28,0,0), ArmL=A(1,0,.42), ArmR=A(1.02,0,0) } do r:pose(n,q) end end; r.Model:PivotTo(x:GetAttribute("FigureAt")*E.base.CFrame.new(0,if k=="sitter" then -2 else 0,0)); for _,q in r.Model:GetDescendants() do if isA(D[q].class,"BasePart") then add(q) end end end end end
local n=#out
-- cỏ hoa vẽ phía client quanh vài điểm nhìn (mỗi máy chỉ vẽ quanh camera của mình)
local _,foliage=pcall(E.find,"StarterPlayer.StarterPlayerScripts.Client.Controllers.Foliage")
if type(foliage)=="string" then foliage=nil end
if foliage then local F=E.require(E.serverCtx,foliage)
 local spots={}; for v in (require("@lune/process").env.EYES or ""):gmatch("[^;]+") do local a,b=v:match("([^,]+),([^,]+)"); table.insert(spots,{tonumber(a),tonumber(b)}) end
 local seen={}; for _,s in spots do for _,q in F.around(s[1],s[2],select(2,F.budget(false)),(F.budget(false))) do local k=math.floor(q.CFrame.X*8)*65536+math.floor(q.CFrame.Z*8)+q.CFrame.Y; if not seen[k] then seen[k]=true; q.Transparency=q.Clear or 0; q.CastShadow=false; if q.Round then q.Shape={Name="Cylinder"} end; add(q) end end end end
local water={}
for _,f in E.fills do local c,s=f[1].Position,f[2]; if s.X<500 then table.insert(water,string.format("[%.1f,%.1f,%.1f,%.1f,%.1f,%.1f]",c.X,c.Y,c.Z,s.X,s.Y,s.Z)) end end
for i,v in names do names[i]='"'..v..'"' end
fs.writeFile("data/world.json",'{"mats":['..table.concat(names,",")..'],"parts":['..table.concat(out,",")..'],"water":['..table.concat(water,",")..'],"lights":['..table.concat(lights,",").."]}")
do local o={}; local ok,t=pcall(fs.readFile,"data/ups.txt"); for v in (if ok then t else ""):gmatch("[^;]+") do local a,b=v:match("([^,]+),([^,]+)"); table.insert(o,string.format('"%s":%.2f',v,math.max(T.WM.height(tonumber(a),tonumber(b)),12))) end; fs.writeFile("data/ups.json","{"..table.concat(o,",").."}") end
print(n,"khối máy chủ,",#out-n,"khối cỏ hoa phía máy khách")
require("@lune/process").exit(0)
