-- Thú cưỡi: mua ở chuồng, lên xuống yên, tốc độ, các lúc không được cưỡi, hình vẽ và nút bấm trên máy người chơi
local T = require("./common"); local U = require("./uitools"); local E = T.E; local check = T.check
T.boot({ deferred = require("@lune/process").args[1] == "deferred" })
local V3, B, Folk = E.base.Vector3, T.cfg("Mounts"), T.cfg("Folk"); local DS, CS = T.svc("DataService"), T.svc("CharacterService")
local a = U.client("An", { id = 777 }); local set = function(path, v) E.asServer(DS.set, a.player, path, v) end
local M, R, C = a.mod("UI.Manager"), a.mod("Controllers.Mounts"), a.mod("Controllers.Combat"); local client = function(fn, ...) return E.asClient(a.player, fn, ...) end
local function riding() return a.player:GetAttribute("Mount") end
local function find(name) for _, x in a.gui():GetDescendants() do if x.Name == name and E.isA(E.D[x].class, "GuiButton") then return x end end end
local mid = T.WM.ground(T.cfg("Zones").ById.meadow.Camp.X, T.cfg("Zones").ById.meadow.Camp.Y, 3); a.goto(mid); E.run(5)
-- mua
local ok, msg = a.call("BuyMount", "sloop"); check(not ok and msg == "Talk to a mount seller at a stable", "xa chuồng không mua được: " .. tostring(msg))
a.goto(Folk.at("hub", "mount") + V3.new(0, 1, 6)); E.run(1); check(T.data(a).Boat == "raft" and T.data(a).Boats.raft == true, "ngựa con có sẵn")
ok, msg = a.call("BuyMount", "sloop"); check(not ok and tostring(msg):find("Lv"), "chưa đủ cấp"); check(not a.call("BuyMount", "zzz") and not a.call("BuyMount", 5), "mã sai")
set("Level", 30); set("Coins", 100); ok, msg = a.call("BuyMount", "sloop"); check(not ok and msg == "Not enough coins", "thiếu vàng")
set("Coins", 60000); check(a.call("BuyMount", "sloop"), "mua được"); check(T.data(a).Coins == 60000 - B.ById.sloop.Cost and T.data(a).Boat == "sloop", "trừ đúng tiền"); check(not a.call("BuyMount", "sloop") and T.data(a).Coins == 60000 - B.ById.sloop.Cost, "không mua hai lần")
check(not a.call("Ride", "phoenix") and not a.call("Ride", 5), "chưa mua thì không cưỡi được")
-- lên yên
a.goto(mid); E.run(1); local walk, hip = a.hum().WalkSpeed, a.hum().HipHeight; check(a.call("Ride"), "lên yên"); E.run(0.3); check(riding() == "sloop" and R.Riding == "sloop", "đang cưỡi nai"); check(a.hum().WalkSpeed == B.ById.sloop.Speed and a.hum().WalkSpeed > walk, "nhanh hơn: " .. a.hum().WalkSpeed)
check(math.abs(a.hum().HipHeight - hip - B.ById.sloop.Saddle) < 0.01, "ngồi cao lên"); local views = E.workspace:FindFirstChild("MountViews"); check(#views:GetChildren() == 1, "có hình con thú"); local dashed; client(function() dashed = C.dash() end); check(dashed == false, "trên yên không lướt")
E.run(1); check(a.call("Ride", "raft") and riding() == "raft", "đổi con khác"); check(math.abs(a.hum().HipHeight - hip - B.ById.raft.Saddle) < 0.01, "đổi con không cộng dồn độ cao"); check(a.call("Ride") and riding() == nil, "xuống yên"); E.run(0.3)
check(a.hum().HipHeight == hip and math.abs(a.hum().WalkSpeed - walk) < 0.01, "trả lại tốc độ, độ cao"); check(#views:GetChildren() == 0, "xoá hình")
-- phím B, nút trên màn hình
client(R.press); E.run(0.5); check(riding() == "raft", "phím B"); local b = find("Mount"); check(b ~= nil and U.visible(b), "có nút thú cưỡi"); U.click(b); E.run(0.5); check(riding() == nil, "bấm nút thì xuống")
-- đánh, dịch chuyển, gục, đổi nhân vật thì xuống
a.call("Ride"); E.run(0.2); client(C.attack); E.run(0.3); check(riding() == nil and a.hum().HipHeight == hip, "ra đòn thì xuống yên"); E.run(1)
a.call("Ride"); E.asServer(CS.teleport, a.player, mid + V3.new(20, 0, 0)); E.run(0.5); check(riding() == nil, "dịch chuyển thì xuống yên")
a.call("Ride"); E.run(0.2); a.hum().Health = 0; E.run(8); check(riding() == nil and a.hum().Health > 0, "gục thì hết cưỡi"); check(a.hum().HipHeight == hip and a.hum().WalkSpeed < 40, "sống lại như thường"); a.goto(mid); E.run(1)
DS.session(a.player).HurtAt = os.clock(); ok, msg = a.call("Ride"); check(not ok and msg == "You are under attack!", "đang bị đánh thì không lên được"); E.run(4)
DS.session(a.player).PvpAt = os.clock(); ok = a.call("Ride"); check(not ok, "đang PvP thì không"); DS.session(a.player).PvpAt = nil
a.goto(V3.new(2300, 340, -1500)); ok = a.call("Ride"); check(not ok, "trong hầm thì không"); a.goto(mid); E.run(1)
-- đủ năm con dựng được, chân chạm đất
local Models = T.mod("ReplicatedStorage.Shared.Models.MountModels"); for _, def in B.List do local rig = Models.rig(def.Id); local low, n = 1e9, 0; for _, x in rig.Model:GetDescendants() do if E.isA(E.D[x].class, "BasePart") and x.Transparency < 1 then low = math.min(low, x.Position.Y - x.Size.Y / 2); n += 1 end end; print(def.Name, n, "khối"); check(math.abs(low) < 0.4 and n < 260, `{def.Id}: đáy {low}, {n} khối`); check(def.Speed < 96, "tốc độ dưới 96") end
T.synced(a, "cuối"); for _, e in E.errors do print("LỖI", e) end; for _, e in E.warns do print("CẢNH BÁO", e) end; check(#E.errors + #E.warns == 0, "không lỗi"); T.done()
