-- Thuyền (máy chủ): mua, gọi, chở khách, rời thuyền, dịch chuyển khi đang ngồi, đồ trôi, dọn dẹp
local T=require("./common");local E=T.E
local check=T.check
T.boot({deferred=require("@lune/process").args[1]=="deferred"})
local WM,B=T.WM,T.cfg("Boats") local S=T.mod("ReplicatedStorage.Shared.SeaMap") local BS=T.svc("BoatService") local DS=T.svc("DataService")
local V3,V2,CF=E.base.Vector3,E.base.Vector2,E.base.CFrame
local set=function(b,path,v) E.asServer(DS.set,b.player,path,v) end
local a,c,d=T.bot("An"),T.bot("Binh"),T.bot("Chi")
check(T.count(BS.Drifts)==B.Drift.Count,"đồ trôi đủ số")
for _,s in BS.Drifts do check(s.Model~=nil and S.open(s.X,s.Z,10) and WM.inland(s.X,s.Z)< -50,"đồ trôi nằm giữa biển") end
local Folk=T.cfg("Folk") local function yard(b,land) b.goto(Folk.at(land,"boat")+V3.new(0,1,6)); E.run(1) end
-- mua: chỉ ở chỗ thợ đóng thuyền
local ok,msg=a.call("BuyBoat","sloop"); check(not ok and msg=="Talk to a shipwright at a dock","xa thợ không mua được"); yard(a,"hub")
check(a.state.Boat=="raft" and a.state.Boats.raft==true,"bè có sẵn")
ok,msg=a.call("BuyBoat","sloop"); check(not ok and tostring(msg):find("Lv"),"chưa đủ cấp"); check(not a.call("BuyBoat","zzz"),"mã sai"); check(not a.call("BuyBoat",5),"mã không phải chữ")
set(a,"Level",30) set(a,"Coins",100); ok,msg=a.call("BuyBoat","sloop"); check(not ok and msg=="Not enough coins","thiếu vàng")
set(a,"Coins",60000); check(a.call("BuyBoat","sloop"),"mua thuyền"); check(T.data(a).Coins==60000-B.ById.sloop.Cost and T.data(a).Boat=="sloop","trừ đúng tiền")
local coins=T.data(a).Coins; check(a.call("BuyBoat","raft") and T.data(a).Coins==coins and T.data(a).Boat=="raft","đổi lại bè không mất tiền"); a.call("BuyBoat","sloop"); T.synced(a,"mua thuyền")
-- gọi giữa thị trấn: không được
a.goto(V3.new(0,24,20)); E.run(0.2); ok,msg=a.call("CallBoat"); check(not ok and msg,"xa biển không gọi được")
-- ra bến thị trấn gọi
local dk=WM.DockOf.hub local head=WM.pierPoint(dk,dk.Length-6,0)
yard(a,"hub"); check(a.call("CallBoat"),"gọi thuyền ở bến"); E.run(0.2)
local boat=BS.List[a.player]; check(boat~=nil and boat.Def.Id=="sloop","đúng loại thuyền"); check(#boat.Seats==B.ById.sloop.Seats,"đủ ghế")
for id in B.ById do check(#T.mod("ReplicatedStorage.Shared.Models.BoatModels").Seats[id]==B.ById[id].Seats,"số ghế khớp "..id) end
check(a.hum().SeatPart==boat.Seats[1] and a.hum().Sit,"ngồi ghế lái"); check(E.D[boat.Hull].netOwner==a.player and not boat.Hull.Anchored,"trao quyền lái")
check((a.root().Position-boat.Hull.Position).Magnitude<16,"ngồi đúng chỗ")
-- khách lên thuyền
local prompt=boat.Model:FindFirstChild("Board"):FindFirstChildOfClass("ProximityPrompt")
c.goto(boat.Hull.Position+V3.new(6,3,0)); E.run(0.1); E.fire(E.D[prompt].signals.Triggered,nil,c.player); E.run(0.2)
check(c.hum().SeatPart~=nil and c.hum().SeatPart~=boat.Seats[1],"khách ngồi ghế khách")
E.fire(E.D[prompt].signals.Triggered,nil,c.player); E.run(0.1); check(c.hum().Sit,"bấm lại vẫn ngồi")
-- lái ra khơi rồi khách rời: bơi cạnh thuyền
boat.Hull.CFrame=CF.new(520,12,-60); E.run(0.3); check((c.root().Position-boat.Hull.Position).Magnitude<16,"khách đi cùng thuyền")
c.hum().Sit=false; E.run(0.6); check(c.hum().SeatPart==nil and (c.root().Position-boat.Hull.Position).Magnitude<20,"giữa biển thì để bơi"); check(not boat.Hull.Anchored,"người lái vẫn lái")
-- nhặt đồ trôi, kể cả lúc chạy nhanh qua
local slot=BS.Drifts[1]; boat.Hull.CFrame=CF.new(slot.X-30,12,slot.Z); E.run(0.3); local c0,x0=T.data(a).Coins,slot.Model
boat.Hull.CFrame=CF.new(slot.X+20,12,slot.Z); E.run(0.6); check(slot.Model~=x0,"nhặt được đồ trôi"); check(T.data(a).Coins>c0,"nhận vàng"); check((a.events.Loot or 0)>0,"hiện chữ thưởng")
for i=2,B.Drift.Count do local s=BS.Drifts[i]; if s.Model then boat.Hull.CFrame=CF.new(s.X,12,s.Z); E.run(0.3) end end
local left=0 for _,s in BS.Drifts do if s.Model then left+=1 end end check(left<=8,"nhặt hết một vòng, còn "..left); E.run(95); left=0 for _,s in BS.Drifts do if s.Model then left+=1 end end check(left==B.Drift.Count,"mọc lại đủ: "..left)
-- rời thuyền ở bến núi lửa: đứng lên mặt bến
local v=S.berth("volcano"); boat.Hull.CFrame=CF.new(v.X,12,v.Y); E.run(0.2); check(a.call("CallBoat"),"bấm rời thuyền"); E.run(0.6)
local p=a.root().Position; check(a.hum().SeatPart==nil and WM.onDock(p.X,p.Z) and WM.landAt(p.X,p.Z)=="volcano","lên bến núi lửa"); check(boat.Hull.Anchored and boat.Deck.CanCollide,"thuyền neo lại")
E.run(1); check(a.call("CallBoat") and BS.List[a.player]==boat and a.hum().SeatPart==boat.Seats[1],"thuyền còn gần: ngồi lại")
-- dịch chuyển khi đang ngồi: thuyền ở lại, người không bị kéo về
local at=boat.Hull.Position; E.run(1); check(a.call("Teleport","hub"),"dịch chuyển khi ngồi thuyền"); E.run(1)
check(a.hum().SeatPart==nil and WM.landAt(a.root().Position.X,a.root().Position.Z)=="hub","người về thị trấn"); check((boat.Hull.Position-at).Magnitude<1 and boat.Hull.Anchored,"thuyền ở nguyên")
E.run(100); check(BS.List[a.player]==nil,"thuyền bỏ xa được cất")
-- chết trên thuyền
yard(a,"hub"); check(a.call("CallBoat"),"gọi lại"); E.run(0.3); boat=BS.List[a.player]; a.hum().Health=0; E.run(1); check(boat.Hull.Anchored,"người lái ngã thì thuyền dừng"); E.run(8); check(a.hum() and a.hum().Health>0,"hồi sinh")
-- mọi bến, mọi thuyền
for _,k in WM.Docks do local h=WM.pierPoint(k,k.Length-6,0) for _,def in B.List do set(a,{"Boats",def.Id},true) set(a,"Boat",def.Id); yard(a,k.Land); local r,why=a.call("CallBoat"); E.run(0.1)
 check(r and a.hum().SeatPart~=nil,`{k.Land}/{def.Id} gọi được: {why}`); local q=BS.List[a.player]; if q then local l=q.Hull.CFrame.LookVector; check(S.fits(q.Hull.Position.X,q.Hull.Position.Z,l.X,l.Z,def.Length,def.Width),`{k.Land}/{def.Id} không vướng`) end; E.run(0.8); a.call("CallBoat"); E.run(0.5); check(WM.onDock(a.root().Position.X,a.root().Position.Z),`{k.Land}/{def.Id} lên lại bến`) end end
-- nút trên bến và bảng bán thuyền
local docks=T.svc("WorldService").Points.docks; check(#docks==#WM.Docks,"đủ bến"); for _,k in docks do check(k.Wright:FindFirstChildOfClass("ProximityPrompt")~=nil and k.Angler:FindFirstChildOfClass("ProximityPrompt")~=nil,"nút ở bến "..k.Land) end
local w=d.events.OpenWindow or 0; E.fire(E.D[docks[1].Wright:FindFirstChildOfClass("ProximityPrompt")].signals.Triggered,nil,d.player); E.run(0.2); check((d.events.OpenWindow or 0)==w+1 and d.last.OpenWindow[1]=="Shipyard" and d.last.OpenWindow[2]==docks[1].Land,"mở cửa hàng thuyền")
yard(d,"hub"); check(d.call("CallBoat","raft"),"đóng bè ra biển"); E.run(0.5); check(d.hum().SeatPart~=nil,"ngồi ghế lái")
-- hai thuyền không đè nhau ở cùng bến
yard(c,"hub"); check(c.call("CallBoat"),"thuyền thứ hai"); E.run(0.2); check((BS.List[c.player].Hull.Position-BS.List[d.player].Hull.Position).Magnitude>=17,"không đè nhau")
-- thoát game: thuyền biến mất, khách được thả xuống
prompt=BS.List[d.player].Model:FindFirstChild("Board"):FindFirstChildOfClass("ProximityPrompt"); c.call("CallBoat"); E.run(1); c.goto(BS.List[d.player].Hull.Position); E.fire(E.D[prompt].signals.Triggered,nil,c.player); E.run(0.3); check(c.hum().SeatPart~=nil and c.hum().SeatPart.Parent==BS.List[d.player].Model,"sang thuyền bạn")
local model=BS.List[d.player].Model; E.leave(d.player); E.run(1); check(BS.List[d.player]==nil and E.D[model].destroyed,"chủ thoát thì cất thuyền"); check(c.hum() and c.hum().SeatPart==nil and c.hum().Health>0,"khách an toàn")
T.synced(a,"cuối"); T.done()
