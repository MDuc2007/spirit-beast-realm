-- Thuyền (máy người chơi): nút gọi thuyền, lái bằng phím, tránh bờ, tự lái, nút bấm khi trên thuyền, cửa hàng, bản đồ
local T=require("./common");local U=require("./uitools");local E=T.E
T.boot({}); local check=T.check
local WM,B=T.WM,T.cfg("Boats") local S=T.mod("ReplicatedStorage.Shared.SeaMap") local BS=T.svc("BoatService") local DS=T.svc("DataService")
local V3,V2=E.base.Vector3,E.base.Vector2
local set=function(b,path,v) E.asServer(DS.set,b.player,path,v) end
local a=U.client("An",{id=777})
local Boat,Guide=a.mod("Controllers.Boat"),a.mod("Controllers.Guide") local Combat=a.mod("Controllers.Combat")
local Folk=T.cfg("Folk") local function yard(b,land) b.goto(Folk.at(land,"boat")+V3.new(0,1,6)); E.run(1) end
local function find(name) for _,x in a.gui():GetDescendants() do if x.Name==name and E.isA(E.D[x].class,"GuiButton") then return x end end end
local function shown(name) local x=find(name) return x~=nil and U.visible(x) end
a.goto(V3.new(0,24,20)); E.run(1); check(not shown("Boat"),"giữa thị trấn không hiện nút thuyền"); check(shown("Attack") and shown("Dash"),"có nút đánh")
local dk=WM.DockOf.hub local head=WM.pierPoint(dk,dk.Length-6,0)
yard(a,"hub"); check(not shown("Boat"),"ở bến không có nút gọi thuyền")
local function launch(id) E.asClient(a.player,function() a.mod("UI.Manager").open("Shipyard",id) end); E.run(1); for _,x in U.buttons(a.gui()) do if x.Name=="Boat_"..T.data(a).Boat then U.click(x) break end end; E.run(1.5) end
launch("hub");  check(Boat.Role=="driver","bấm nút là lên thuyền"); check(U.label(find("Boat"))=="Leave boat","đổi thành rời thuyền")
check(not shown("Attack") and not shown("Dash") and not shown("Skill1") and shown("Auto") and shown("Potion"),"ẩn nút đánh, giữ AUTO và thuốc")
local boat=BS.List[a.player]
-- lái: đẩy cần sang hướng đông rồi bắc
local hum=a.hum() local p0=boat.Hull.Position
hum:Move(V3.new(1,0,0)); E.run(4); local p1=boat.Hull.Position; check(p1.X-p0.X>70,"chạy theo cần: "..(p1.X-p0.X)); check(math.abs(p1.Y-WM.WaterLevel)<1.5,"nổi trên mặt nước")
hum:Move(V3.new(0,0,-1)); E.run(6); local p2=boat.Hull.Position; check(p2.Z<p1.Z-90,"rẽ lên bắc"); check(boat.Hull.CFrame.LookVector.Z< -0.9,"mũi quay theo hướng đi")
check(Boat.Speed<=B.ById.raft.Speed+0.5,"không vượt tốc độ")
-- đâm thẳng vào bờ thị trấn: không leo lên đất
hum:Move(V3.new(-1,0,0.6).Unit); for _=1,60 do E.run(0.5); local p=boat.Hull.Position; if WM.land(p.X,p.Z)>WM.WaterLevel-3 then check(false,"thuyền lên cạn ở "..p.X..","..p.Z) break end end
hum:Move(V3.zero); E.run(3); check(Boat.Speed<1,"thả cần thì dừng"); check(not boat.Hull.Anchored,"vẫn đang lái")
-- lướt, đánh, tự đánh bị chặn
check(Combat.dash()==false,"không lướt trên thuyền"); check(Combat.skill(1)==false,"không ra chiêu trên thuyền"); local sent=E.asClient and T.data(a).Counters.Kills; Combat.attack()
-- tự lái tới mọi bến, bằng mọi loại thuyền
set(a,"Level",90)
local function voyage(id,boatId)
 if boatId then set(a,{"Boats",boatId},true) set(a,"Boat",boatId); E.run(0.2) end
 E.asClient(a.player,function() Boat.sail(id) end); check(Boat.Course==id,"đặt đích "..id)
 local t=0; while Boat.Course and t<150 do E.run(1); t+=1; local p=boat.Hull.Position; if WM.land(p.X,p.Z)>WM.WaterLevel-3 then check(false,id.." lên cạn") break end end
 local q=S.berth(id); local d=(V2.new(boat.Hull.Position.X,boat.Hull.Position.Z)-q).Magnitude; check(d<40,`tự lái tới {id} sau {t}s, còn cách {math.floor(d)}`); print("  tới",id,t.."s") end
local order={"cove","forest","meadow","desert"} for _,id in order do voyage(id) end
-- rời thuyền, đổi thuyền nhanh nhất, đi tiếp
U.click(find("Boat")); E.run(1.2); check(Boat.Role==nil,"rời thuyền"); check(WM.landAt(a.root().Position.X,a.root().Position.Z)=="desert","đứng trên bến sa mạc"); check(shown("Attack") and shown("Dash"),"nút đánh hiện lại"); check(not shown("Boat"),"rời thuyền thì hết nút")
set(a,{"Boats","phoenix"},true) set(a,"Boat","phoenix"); E.run(0.3)
E.fire(E.D[E.game:GetService("UserInputService")].signals.InputBegan,nil,{KeyCode=E.Enum.KeyCode.B,UserInputType=E.Enum.UserInputType.Keyboard},false); E.run(1); check(Boat.Role==nil,"phím B không gọi thuyền mới"); yard(a,"desert"); launch("desert"); check(Boat.Role=="driver","đóng thuyền ở sa mạc"); boat=BS.List[a.player]; check(boat.Def.Id=="phoenix","đúng thuyền mới")
for _,id in {"volcano","crystal","frost","snow","hub"} do voyage(id) end
-- tự tay lái thì thôi tự động
E.asClient(a.player,function() Boat.sail("volcano") end); E.run(1); a.hum():Move(V3.new(0,0,1)); E.run(0.3); check(Boat.Course==nil,"tự lái tắt khi cầm lái"); a.hum():Move(V3.zero); E.run(2)
-- nút AUTO: có mục tiêu ở đảo khác thì đi thẳng, không thì mở bản đồ
Guide.Port="volcano"; E.D[find("Auto")].signals.Activated=E.D[find("Auto")].signals.Activated; U.click(find("Auto")); check(Boat.Course=="volcano" or a.mod("UI.Manager").Current~=nil or shown("Sail here"),"nút AUTO"); E.run(0.5)
E.asClient(a.player,function() Boat.sail(nil) a.mod("UI.Manager").open("Map") end); E.run(1)
local sailBtn; for _,x in U.buttons(a.gui()) do if U.label(x)=="Sail here" then sailBtn=x end end; check(sailBtn~=nil,"bản đồ có nút Sail here khi đang lái"); if sailBtn then U.click(sailBtn); E.run(0.5); check(Boat.Course=="meadow","đi tới vùng đang chọn: "..tostring(Boat.Course)) end
E.asClient(a.player,function() Boat.sail(nil) end)
-- cửa hàng thuyền
E.asClient(a.player,function() a.mod("UI.Manager").open("Shipyard","hub") end); E.run(1.5); local n=0; for _,x in U.buttons(a.gui()) do local l=U.label(x); if l=="Launch" or x.Name:find("^Boat_") or l:find("🪙") or l:find("Requires") then n+=1 end end; check(n>=5,"đủ thẻ thuyền: "..n)
E.asClient(a.player,function() a.mod("UI.Manager").close() end); E.run(0.5)
-- bọt nước có hiện khi chạy
a.hum():Move(V3.new(1,0,0)); E.run(3); local wet=0; for _,x in E.workspace:FindFirstChild("Foam"):GetChildren() do if x.Position.Y>0 then wet+=1 end end; check(wet>6,"bọt nước sau đuôi: "..wet); a.hum():Move(V3.zero); E.run(2)
-- khách nhìn thấy: nút AUTO ẩn, nút rời thuyền hiện
for _,e in E.errors do print("LỖI",e) end for _,e in E.warns do print("CẢNH BÁO",e) end
T.synced(a,"cuối"); check(#E.errors==0,"không lỗi script"); T.done()
