-- Bày từng món trang trí lên bàn để xem gần: lune run props.luau <món[:cỡ]>...  rồi  DATA=data/props.json node shot.mjs props
-- Mỗi món vẽ N kiểu (N= biến môi trường, mặc định 4); biến ZONE đặt món vào vùng đó để xem kiểu riêng của vùng
local E=require("../sim/engine");local fs,process=require("@lune/fs"),require("@lune/process")
E.load(process.env.RBXL);local D,isA=E.D,E.isA;local V,CF,A=E.base.Vector3.new,E.base.CFrame.new,E.base.CFrame.Angles
local function mod(p) return E.require(E.serverCtx,E.find(p)) end
local Build,Props=mod("ServerScriptService.Server.World.Build"),mod("ServerScriptService.Server.World.Props");local Zones=mod("ReplicatedStorage.Shared.Config.Zones")
local n=tonumber(process.env.N or "4");local gap=tonumber(process.env.GAP or "16")
local names,index,out={},{},{}
local function mat(m) if not index[m] then table.insert(names,m) index[m]=#names-1 end return index[m] end mat("SmoothPlastic")
local function r(x,k) return math.floor(x*k+.5)/k end
local count=0
local function add(x) local ok,tr=pcall(function() return x.Transparency end); tr=ok and tr or 0; if tr>=.99 then return end; count+=1; local s,c=x.Size,x.Color; local cp=table.pack(x.CFrame:GetComponents())
 local row={mat(x.Material.Name),r(tr,100),math.floor(c.R*255+.5)*65536+math.floor(c.G*255+.5)*256+math.floor(c.B*255+.5),r(s.X,100),r(s.Y,100),r(s.Z,100)}; for i=1,3 do table.insert(row,r(cp[i],100)) end; for i=4,12 do table.insert(row,r(cp[i],1e4)) end; table.insert(row,x.CastShadow and 1 or 0); table.insert(out,"["..table.concat(row,",").."]") end
local FLOOR={meadow={"Grass",E.base.Color3.fromRGB(112,186,84)},forest={"Grass",E.base.Color3.fromRGB(70,136,74)},desert={"Sand",E.base.Color3.fromRGB(244,216,154)},snow={"Snow",E.base.Color3.fromRGB(240,246,255)},volcano={"Basalt",E.base.Color3.fromRGB(92,78,84)},crystal={"Slate",E.base.Color3.fromRGB(128,104,182)}}
local zone=process.env.ZONE;local z=zone and Zones.ById[zone];local cams={}
local home=if z then V(z.X,20,z.Z) else V(0,20,0)
local holder=E.base.Instance and E.base.Instance.new("Folder") or E.new("Folder")
holder.Parent=E.workspace
local g=FLOOR[zone or "meadow"]
for k=1,#process.args do add(Build.part(holder,V(n*gap+40,4,n*gap*.7+40),CF(home)*CF(0,-2,(k-1)*400),g[2],{Material=E.Enum.Material[g[1]]})) end; for _,x in holder:GetChildren() do x:Destroy() end
for k,arg in process.args do local name,s=arg:match("([^:]+):?(.*)");s=tonumber(s) or 1
 for i=1,n do local at=CF(home)*CF((i-(n+1)/2)*gap,0,(k-1)*400)
  local before=count
  local rng=E.base.Random.new(i*17+3)
  local color=if z then z.Color:Lerp(E.base.Color3.fromRGB(255,230,170),.5) else nil
  local face=at*A(0,math.pi+math.rad(tonumber(process.env.TURN or "0")),0)
  if name=="tent" then Props.tent(holder,face,if z then z.Color else E.base.Color3.fromRGB(96,211,88),i%2+1) elseif name=="well" or name=="cart" or name=="bench" then Props[name](holder,face,z and name~="bench" and z.Color or nil) elseif name=="arch" then Props.arch(holder,face,6,E.base.Color3.fromRGB(255,140,180)) elseif name=="flowerbed" then Props.flowerbed(holder,face,9,3,rng) elseif name=="signpost" then Props.signpost(holder,face,{{"Market",E.base.Vector2.new(1,.3),E.base.Color3.fromRGB(255,170,70)},{"Royal Slime Pond",E.base.Vector2.new(-1,.2),E.base.Color3.fromRGB(230,70,70)}}) elseif name=="fence" then for q=0,2 do Props.fence(holder,face*CF(q*5-5,0,0),5,({"meadow","forest","desert","snow","volcano","crystal"})[i],q) end elseif name=="house" then Props.house(holder,face,E.base.Color3.fromRGB(250,238,214),E.base.Color3.fromRGB(196,84,74),1,false) elseif name=="stall" then Props.stall(holder,face,E.base.Color3.fromRGB(230,84,66),E.base.Color3.fromRGB(255,236,214),({"weapon","item","gacha","trade"})[i]) elseif name=="lamp" then Props.lamp(holder,face,color) elseif name=="banner" then Props.banner(holder,face,if z then z.Color else E.base.Color3.fromRGB(96,211,88)) else
  for j=1,i-1 do rng:NextNumber() end
  Props[name](holder,at*A(0,0,0),s,rng,i) end
  for _,x in holder:GetDescendants() do if isA(D[x].class,"BasePart") then if count>0 then add(x) end end end
  for _,x in holder:GetChildren() do x:Destroy() end
  print(name,i,count-before) end
 local c=(CF(home)*CF(0,0,(k-1)*400)).Position;local h=tonumber(process.env.H or "14");local w=n*gap*.5+6
 table.insert(cams,string.format('{"n":"%s","fov":42,"eye":[%.1f,%.1f,%.1f],"look":[%.1f,%.1f,%.1f],"span":%d}',name,c.X+w*.3,c.Y+h*.7,c.Z+w*1.12+5,c.X,c.Y+h*.42,c.Z,math.ceil(w*1.3))) end
for i,v in names do names[i]='"'..v..'"' end
fs.writeFile("data/props.json",'{"mats":['..table.concat(names,",")..'],"parts":['..table.concat(out,",")..'],"water":[],"lights":[]}')
fs.writeFile("data/props_cams.json","["..table.concat(cams,",").."]")
process.exit(0)
