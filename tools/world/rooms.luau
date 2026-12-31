-- Xuất vài phòng dungeon, raid, tháp có sẵn quái ra JSON để dựng ảnh kiểm tra (DATA=data/rooms.json)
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
 table.insert(out,"["..table.concat(row,",").."]")
end
local Rooms=T.mod("ServerScriptService.Server.World.Rooms"); local EM=T.mod("ReplicatedStorage.Shared.Models.EnemyModels")
local Zones,Raids,Enemies=T.cfg("Zones"),T.cfg("Raids"),T.cfg("Enemies"); local V,CFn=E.base.Vector3,E.base.CFrame; local rng=E.env and E.env.Random.new(4) or T.E.base.Random.new(4)
local function foe(def,at,ang) local r=EM.rig(def); r.Model:PivotTo(CFn.new(at)*CFn.Angles(0,ang or 0,0)); for _,x in r.Model:GetDescendants() do if isA(D[x].class,"BasePart") then add(x) end end; r.Model:Destroy() end
local function dump(room) for _,x in room.Model:GetDescendants() do if isA(D[x].class,"BasePart") then add(x) elseif D[x].class=="PointLight" then local p,c=x.Parent.Position,x.Color; table.insert(lights,string.format("[%.1f,%.1f,%.1f,%.2f,%.2f,%.2f,%.1f,%.2f]",p.X,p.Y,p.Z,c.R,c.G,c.B,x.Range,x.Brightness)) end end end
local info={}
for i,id in {"meadow","desert","crystal"} do local z=Zones.ById[id]; local room={Id=i,Mode="dungeon",Zone=z}; Rooms.dungeon(room,{"fight","trap","treasure","elite","boss"},rng); local n0=#out; dump(room); print("dungeon",id,#out-n0,"khối")
 local list=Enemies.ByZone[id]; for ci,c in room.Layout.Cells do if ci==5 then foe(list[#list],c.Center,0) else for k=1,3 do foe(list[k%(#list-1)+1],c.Center+V.new(k*9-18,0,6),0) end end; table.insert(info,string.format("%s %d %.1f %.1f %.1f %.1f",id,ci,c.Center.X,c.Center.Y,c.Center.Z,c.Half)) end end
for i,r in Raids.List do local room={Id=3+i,Mode="raid",Zone=Zones.ById[r.Zone],Raid=r}; Rooms.arena(room,rng); local n0=#out; dump(room); print("raid",r.Id,#out-n0,"khối"); foe(r.Boss,room.Origin,0); for k=1,3 do local a=k/3*math.pi*2; foe(Raids.Crystal,room.Origin+V.new(math.cos(a),0,math.sin(a))*50) end; table.insert(info,string.format("%s 0 %.1f %.1f %.1f %.1f",r.Id,room.Origin.X,room.Origin.Y,room.Origin.Z,room.Radius)) end
for i,id in {"meadow","volcano"} do local room={Id=6+i,Mode="tower",Zone=Zones.ById[id]}; Rooms.arena(room,rng); local n0=#out; dump(room); print("tower",id,#out-n0,"khối"); local list=Enemies.ByZone[id]; for k=1,4 do foe(list[k%(#list-1)+1],room.Origin+V.new(k*12-30,0,4),0) end; table.insert(info,string.format("tower_%s 0 %.1f %.1f %.1f %.1f",id,room.Origin.X,room.Origin.Y,room.Origin.Z,room.Radius)) end
for _,l in info do print(l) end
for i,v in names do names[i]='"'..v..'"' end
fs.writeFile("data/rooms.json",'{"mats":['..table.concat(names,",")..'],"parts":['..table.concat(out,",")..'],"water":[],"lights":['..table.concat(lights,",").."]}")
require("@lune/process").exit(0)
