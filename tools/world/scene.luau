-- Chụp cảnh thật trong khu trùm: bão của đảo, trùm ra mắt, rút lui. dùng: lune run scene.luau <storm|enter|rise|leave|skill> [vùng...]  rồi  node scene.mjs <kiểu>
local T=require("../sim/common");local U=require("../sim/uitools");local E=T.E;local D,isA,V3,CF=E.D,E.isA,E.base.Vector3,E.base.CFrame
local fs,serde,process=require("@lune/fs"),require("@lune/serde"),require("@lune/process")
T.boot({});local WS,ES,Zones,WM=T.svc("WeatherService"),T.svc("EnemyService"),T.cfg("Zones"),T.WM
T.svc("EventService").run=function() return true end
local mode=process.args[1] or "storm";local ids={table.unpack(process.args,2)};if #ids==0 then ids=if mode=="storm" or mode=="leave" then {"desert","snow","crystal"} else {"meadow","forest","desert","snow","volcano","crystal"} end
local a=U.client("An",{id=771});a.hum().MaxHealth=1e9;a.hum().Health=1e9
if process.env.PHONE=="1" then a.mod("Controllers.Pixels").Density=0.6 end
local ER,BS,Storms,Bosses,Amb=a.mod("Controllers.EnemyRenderer"),a.mod("Controllers.BossScene"),a.mod("Controllers.Storms"),a.mod("UI.Bosses"),a.mod("Controllers.Ambience")
local function r3(n) return math.floor(n*1000+0.5)/1000 end
local function row(p) local tr=p.Transparency or 0;if tr>=0.98 then return nil end;local cf,s,c=p.CFrame,p.Size,p.Color;if math.abs(cf.Y)>2000 then return nil end
 local o={if p.Material==E.Enum.Material.Neon then 1 else 0,r3(tr),math.floor(c.R*255),math.floor(c.G*255),math.floor(c.B*255)};for _,v in {cf:GetComponents()} do table.insert(o,r3(v)) end;for _,v in {s.X,s.Y,s.Z} do table.insert(o,r3(v)) end
 local sh=p.Shape;table.insert(o,if sh==E.Enum.PartType.Ball then 1 elseif sh==E.Enum.PartType.Cylinder then 2 elseif sh==E.Enum.PartType.Wedge then 3 else 0);return o end
local shots={}
local function comps(cf) local o={};for _,v in {cf:GetComponents()} do table.insert(o,r3(v)) end;return o end
local function beams() local out={};for _,x in E.workspace:FindFirstChild("Terrain"):GetDescendants() do if x.ClassName=="Beam" and x.Enabled and x.Attachment0 and x.Attachment1 and math.max(x.Width0,x.Width1)>0.01 then
 local col,tr={},{};for _,k in x.Color.Keypoints do table.insert(col,{r3(k.Time),math.floor(k.Value.R*255),math.floor(k.Value.G*255),math.floor(k.Value.B*255)}) end;for _,k in x.Transparency.Keypoints do table.insert(tr,{r3(k.Time),r3(k.Value)}) end
 table.insert(out,{a=comps(x.Attachment0.WorldCFrame),b=comps(x.Attachment1.WorldCFrame),c0=r3(x.CurveSize0 or 0),c1=r3(x.CurveSize1 or 0),w0=r3(x.Width0),w1=r3(x.Width1),col=col,tr=tr,le=x.LightEmission or 0,z=x.ZOffset or 0,seg=x.Segments or 10}) end end;return out end
local function hex(c) return "#"..c:ToHex() end
local cam=E.workspace.CurrentCamera;cam.CameraType=E.Enum.CameraType.Scriptable
local function snap(label,eye,look)
 local list={};for _,name in {"Effects","EnemyViews"} do for _,x in E.workspace[name]:GetDescendants() do if isA(D[x].class,"BasePart") then local q=row(x);if q then table.insert(list,q) end end end end
 for _,x in a.player.Character:GetDescendants() do if isA(D[x].class,"BasePart") then local q=row(x);if q then table.insert(list,q) end end end
 local look2=if Amb.Storm then Storms.LOOKS[Amb.Storm] else nil;local z=Amb.Zone
 local fog=if look2 then z.Fog:Lerp(look2.Fog,look2.Blend) else z and z.Fog
 local px=0;for _,x in E.workspace.Effects:GetChildren() do if D[x].class=="Part" and math.abs(x.Position.Y)<3000 then px+=1 end end;label..=` {px} khối`
 table.insert(shots,{n=label,fx=list,beams=beams(),eye={eye.X,eye.Y,eye.Z},look={look.X,look.Y,look.Z},span=110,fog=if fog then hex(fog) else nil,dense=if look2 then look2.Density else z and z.Density,tint=if look2 then hex(look2.Tint) else nil,time=if look2 and look2.Clock then "night" else "day"}) end
local function wait(t) local stop=E.now+t-1e-6;while E.now<stop do E.step(1/60) end end
for _,id in ids do local z=Zones.ById[id];for _=1,20 do local h=a.hum();if h and h.Health>0 then break end;E.run(0.5) end;a.hum().MaxHealth=1e9;a.hum().Health=1e9;for other in WS.List do if other~=id then E.asServer(WS.finish,other) end end;local entry=Bosses.ByZone[id];local front=WM.LairFront[id];local f,s=V3.new(front.X,0,front.Y),V3.new(-front.Y,0,front.X)
 local mid=WM.ground(z.Arena.X,z.Arena.Y,0);local stand=mid+f*44+V3.new(0,3,0);stand=WM.ground(stand.X,stand.Z,3)
 local eye,look=stand+f*18+s*7+V3.new(0,10,0),mid+V3.new(0,9,0);cam.CFrame=CF.lookAt(eye,look)
 local gated=WS.List[id];if gated and mode~="calm" then E.asServer(WS.begin,id);gated.Start=gated.Start-60 end
 if mode=="rise" and not gated then for _,e in table.clone(ES.List) do if e.Def==entry.Def then E.asServer(ES.remove,e) end end end
 a.goto(if mode=="storm" then WM.ground(z.Camp.X,z.Camp.Y,3) else stand);if mode~="storm" then a.root().Anchored=true;a.root().CFrame=CF.lookAt(stand,V3.new(mid.X,stand.Y,mid.Z)) end
 if mode=="storm" then E.run(8);local c=WM.ground(z.Camp.X,z.Camp.Y,0);local to=(mid-c)*V3.new(1,0,1);to=to.Unit;eye=c+to*20+V3.new(0,16,0);look=c+to*70+V3.new(0,9,0);cam.CFrame=CF.lookAt(eye,look);wait(3);snap(id.." 1",eye,look);wait(1.7);snap(id.." 2",eye,look)
  eye,look=stand+f*18+s*7+V3.new(0,10,0),mid+V3.new(0,9,0);cam.CFrame=CF.lookAt(eye,look);wait(3);E.asClient(a.player,Storms.STRIKE[id]);wait(0.14);snap(id.." sân trùm",eye,look)
 elseif mode=="enter" then a.goto(WM.ground(z.Camp.X,z.Camp.Y,3));E.run(8);for _,e in ES.List do if e.Def.Id==entry.Def.Id then T.svc("BossService").reset(e);e.Pos=e.Home;e.Part.CFrame=CF.new(e.Home);e.Speed=0 end end;local far=WM.ground(z.Arena.X+f.X*62,z.Arena.Y+f.Y*62,3);a.goto(far);a.root().CFrame=CF.lookAt(far,V3.new(mid.X,far.Y,mid.Z));E.run(1);if BS.Skip then E.asClient(a.player,BS.Skip) end;E.run(0.5);local view;for _,v in ER.List do if v.Def==entry.Def then view=v end end;cam.CFrame=CF.lookAt(eye,look);E.asClient(a.player,BS.entrance,entry,view);local last=0;for _,t in {0.5,0.95,1.35,1.8,2.5,3.1} do wait(t-last);last=t;local c=cam.CFrame;snap(id.." +"..t,c.Position,c.Position+c.LookVector*40) end;wait(1)
 elseif mode=="skill" then -- từng chiêu: ngay trước khi nổ, lúc nổ, một nhịp sau. ONLY= lọc mã chiêu, RAGE=1 bản nổi giận, TIMES= mốc
  local BK=T.cfg("BossSkills");E.run(5);local e;for _,x in ES.List do if x.Def.Id==entry.Def.Id then e=x end end;e.Speed=0;e.Brain.Rage=process.env.RAGE~="0";E.run(1);if BS.Skip then E.asClient(a.player,BS.Skip) end;eye,look=mid+f*38+s*18+V3.new(0,46,0),mid+V3.new(0,1,0);cam.CFrame=CF.lookAt(eye,look)
  for _,sk in BK.Kits[entry.Def.Id].Skills do if process.env.ONLY and not string.find(sk.Id,process.env.ONLY) then continue end;e.Pos=e.Home;e.Part.CFrame=CF.lookAt(e.Home,e.Home+f);e.NextAttack=1e12;e.Brain.Next=1e12;for _=1,20 do local h=a.hum();if h and h.Health>0 then break end;E.run(0.5) end;a.goto(stand);a.hum().MaxHealth=1e9;a.hum().Health=1e9;cam.CameraType=E.Enum.CameraType.Scriptable;wait(0.8);cam.CFrame=CF.lookAt(eye,look);E.asServer(T.svc("BossService").cast,e,sk);e.Brain.Next=1e12;local w=sk.Warn or 0.9;local last=0
   local times={w*0.8,w+0.12,w+0.4};if process.env.TIMES then times={};for x in string.gmatch(process.env.TIMES,"[%d%.]+") do table.insert(times,tonumber(x)) end end;for _,t in times do wait(t-last);last=t;snap(sk.Name.." +"..math.floor(t*100)/100,eye,look) end;for _=1,30 do e.Brain.Next=1e12;e.NextAttack=1e12;wait(0.5);if not e.Brain.Thread and #e.Brain.Minions==0 then break end end;wait(1) end
 elseif mode=="rise" then if not gated then local e=E.asServer(ES.spawn,entry.Def,WM.ground(z.Arena.X,z.Arena.Y,0.6)) end;local seen=false;for _=1,900 do E.step(1/60);for _,v in ER.List do seen=seen or v.Def==entry.Def and v.Entrance end;if seen then break end end;local last=0;for _,t in {0.5,1.1,1.45,1.65} do wait(t-last);last=t;snap(id.." +"..t,eye,look) end
 elseif mode=="leave" then E.run(9);gated.End=0;local view;for _=1,200 do E.step(1/60);for _,v in ER.List do if v.Leaving then view=v end end;if view then break end end;local last=0;for _,t in {0.2,0.6,1.0,1.4} do wait(t-last);last=t;snap(id.." +"..t,eye,look) end end
end
for _,e in E.errors do print(e) end
fs.writeFile(`data/scene_{mode}.json`,serde.encode("json",shots));print(#shots,"cảnh");process.exit(0)
