-- Chụp hái lượm: cửa hầm, hang, chặt cây, câu cá, rương. dùng: lune run export.luau  rồi  lune run gather.luau  rồi  node scene.mjs gather
local T=require("../sim/common");local U=require("../sim/uitools");local E=T.E;local D,isA,V3,CF=E.D,E.isA,E.base.Vector3,E.base.CFrame
local fs,serde,process=require("@lune/fs"),require("@lune/serde"),require("@lune/process")
T.boot({});T.calm();local G,Zones,WM,WS,GS,XS=T.cfg("Gather"),T.cfg("Zones"),T.WM,T.svc("WorldService"),T.svc("GatherService"),T.svc("ExploreService")
T.svc("EventService").run=function() return true end
local a=U.client("An",{id=771});a.hum().MaxHealth=1e9;a.hum().Health=1e9
local function set(p,v) E.asServer(T.svc("DataService").set,a.player,p,v) end;set("Level",60);set({"Tools","wood"},4);set({"Tools","mine"},5);set({"Tools","fish"},3)
local function r3(n) return math.floor(n*1000+0.5)/1000 end
local function row(p) local tr=math.max(p.Transparency or 0,D[p].props.LocalTransparencyModifier or 0);if tr>=0.98 then return nil end;local cf,s,c=p.CFrame,p.Size,p.Color;if math.abs(cf.Y)>2000 then return nil end
 local o={if p.Material==E.Enum.Material.Neon then 1 else 0,r3(tr),math.floor(c.R*255),math.floor(c.G*255),math.floor(c.B*255)};for _,v in {cf:GetComponents()} do table.insert(o,r3(v)) end;for _,v in {s.X,s.Y,s.Z} do table.insert(o,r3(v)) end
 local sh=p.Shape;for _,q in D[p].children do if D[q].class=="SpecialMesh" and q.MeshType==E.Enum.MeshType.Sphere then sh=E.Enum.PartType.Ball end end;table.insert(o,if sh==E.Enum.PartType.Ball then 1 elseif sh==E.Enum.PartType.Cylinder then 2 elseif sh==E.Enum.PartType.Wedge then 3 else 0);return o end
local shots={};local cam=E.workspace.CurrentCamera;cam.CameraType=E.Enum.CameraType.Scriptable
local function aim(eye,look) cam.CFrame=CF.lookAt(eye,look) end
local function snap(label,eye,look,o) o=o or {};local list={}
 for _,name in {"Effects","EnemyViews","GatherModels","FishingLines"} do local f=E.workspace:FindFirstChild(name);if f then for _,x in f:GetDescendants() do if isA(D[x].class,"BasePart") then local q=row(x);if q then table.insert(list,q) end end end end end
 for _,x in a.player.Character:GetDescendants() do if isA(D[x].class,"BasePart") then local q=row(x);if q then table.insert(list,q) end end end
 -- dây câu: Beam vẽ thành các đoạn thẳng
 for _,x in E.workspace.FishingLines:GetDescendants() do if D[x].class=="Beam" then local p,q=x.Attachment0.WorldPosition,x.Attachment1.WorldPosition;local n=10;local last=p;for i=1,n do local k=i/n;local at=p:Lerp(q,k)-V3.new(0,math.sin(k*math.pi)*(p-q).Magnitude*0.1,0);local mid=CF.lookAt((last+at)/2,at);local r={0,0,255,255,255};for _,v in {mid:GetComponents()} do table.insert(r,r3(v)) end;for _,v in {0.09,0.09,(at-last).Magnitude} do table.insert(r,r3(v)) end;table.insert(r,0);table.insert(list,r);last=at end end end
 table.insert(shots,{n=label,fx=list,eye={eye.X,eye.Y,eye.Z},look={look.X,look.Y,look.Z},span=o.span or 80,fog=o.fog,dense=o.dense,tint=o.tint,time=o.time or "day",fov=o.fov}) end
local function wait(t) local stop=E.now+t-1e-6;while E.now<stop do E.step(1/60) end end
local function stand(p,look) a.goto(p);a.root().CFrame=CF.lookAt(p,V3.new(look.X,p.Y,look.Z)) end
local only=process.args[1]
local function on(n) return not only or only==n end
if on("door") then for _,id in {"meadow","volcano"} do local m=WS.Points.mines[id];local f=m.Front.Position;stand(f+V3.new(0,2,0),m.At);E.run(2);local to=((m.At-f)*V3.new(1,0,1)).Unit;local side=V3.new(-to.Z,0,to.X);local eye,look=f-to*20+side*9+V3.new(0,10,0),m.At+V3.new(0,7,0);aim(eye,look);wait(1);snap("cửa hầm "..id,eye,look) end end
if on("cave") then for _,id in {"meadow","volcano","crystal"} do local m=WS.Points.mines[id];a.goto(m.Entry.Position);E.run(2.5);local c=G.caveCenter(id);local rock;local best=1e9;for _,n in GS.Nodes do if n.Zone.Id==id and n.Kind=="rock" and not n.Down then local d=(n.Part.Position-c-V3.new(-14,0,22)).Magnitude;if d<best then best,rock=d,n end end end
  local p=rock.Part.Position;stand(p+V3.new(4.6,0.6,2),p);E.run(1);E.fire(D[rock.Prompt].signals.Triggered,nil,a.player);local eye,look=p*V3.new(1,0,1)+V3.new(17,c.Y+10,17),p+V3.new(1,4,-9);aim(eye,look);for _=1,60 do E.step(1/60);if rock.Hp<rock.Max then break end end;wait(0.36);snap("hang "..id,eye,look,{time="night",fog="#1c1430",dense=0.1,tint="#c8b4e6",fov=70}) end end
if on("tree") then for _,id in {"meadow","snow","volcano"} do local t;for _,n in GS.Nodes do if n.Zone.Id==id and n.Kind=="tree" and not n.Down then t=n;break end end;local p=t.Part.Position-V3.new(0,4,0);stand(p+V3.new(4,3,0),p);E.run(1.5);local eye,look=p+V3.new(4,7,19),p+V3.new(1,6,0);aim(eye,look);E.fire(D[t.Prompt].signals.Triggered,nil,a.player);for _=1,60 do E.step(1/60);if t.Hp<t.Max then break end end;wait(0.38);snap("chặt "..id,eye,look)
  if id=="meadow" then for _=1,900 do E.step(1/60);if t.Down then break end end;wait(0.32+0.75);snap("cây đổ",eye,look) end end end
if on("fish") then local z=Zones.ById.meadow;local st,sp;for r=60,460,6 do for k=0,40 do local x,y=z.Center.X+math.cos(k/41*6.28)*r,z.Center.Y+math.sin(k/41*6.28)*r;if not st and G.water(x,y)=="sea" then for q=0,11 do local sx,sz=x+math.cos(q)*16,y+math.sin(q)*16;if WM.landAt(sx,sz)=="meadow" and not WM.waterAt(sx,sz) and WM.height(sx,sz)>13 and WM.height(sx,sz)<17 then st=WM.ground(sx,sz,3);sp=V3.new(x,0,y) end end end end end
 stand(st,sp);E.run(1.5);local to=((sp-st)*V3.new(1,0,1)).Unit;local side=V3.new(-to.Z,0,to.X);local eye,look=st-to*8-side*13+V3.new(0,7,0),st+to*9+V3.new(0,-1,0);aim(eye,look);local F=a.mod("Controllers.Fishing");E.run(0.5);E.asClient(a.player,F.press);wait(0.72);snap("ném phao",eye,look);wait(1.6);snap("chờ cá",eye,look)
 local line=T.svc("FishService").Casts[a.player];if line then for _=1,900 do E.step(1/60);if line.Stage=="bite" then break end end;wait(0.15);snap("cá cắn",eye,look) end end
if on("chest") then for i,k in {"wood","silver","gold"} do local s;for _,x in XS.Chests do if not x.Sea and x.Part and x.Part:GetAttribute("Kind")==k then s=x;break end end
  if not s then print("không có rương",k) continue end;local p=s.Part.Position;local f=s.Part.CFrame.LookVector;local r=V3.new(-f.Z,0,f.X);stand(p+f*3.4+r*5+V3.new(0,1.5,0),p);E.run(1.5);local eye,look=p+f*15-r*4+V3.new(0,6,0),p+V3.new(0,2,0);aim(eye,look);wait(0.9);snap("rương "..k,eye,look);if i>=2 then E.fire(D[s.Part.Prompt].signals.Triggered,nil,a.player);wait(0.5);snap("mở "..k,eye,look) end end end
for _,e in E.errors do print(e) end
fs.writeFile("data/scene_gather.json",serde.encode("json",shots));print(#shots,"cảnh");process.exit(0)
