-- Bản 14: ra dungeon về đúng cổng, rương ra quặng, ba bước hướng dẫn, huỷ nhiệm vụ, thẻ báo đảo mới, thợ đóng thuyền
local T = require("./common"); local U = require("./uitools"); local E = T.E; local phone = require("@lune/process").args[1] == "phone"
T.boot({}); T.calm(); local D, check, V3 = E.D, T.check, E.base.Vector3; T.svc("EventService").run = function() return true end
local DS, PS, WM = T.svc("DataService"), T.svc("ProgressService"), T.WM; local Q, Items, Craft, Folk, Zones, F = T.cfg("Quests"), T.cfg("Items"), T.cfg("Craft"), T.cfg("Folk"), T.cfg("Zones"), T.mod("ReplicatedStorage.Shared.Formulas")
local a = U.client("An", { id = 777, touch = phone }); local M, G = a.mod("UI.Manager"), a.mod("Controllers.Guide"); E.run(3)
local function data() return T.data(a) end
local function set(p, v) E.asServer(DS.set, a.player, p, v) end
local function find(name, root) for _, b in U.buttons(root or a.gui()) do if D[b].name == name and U.visible(b) then return b end end; return nil end
local function client(f, ...) return E.asClient(a.player, f, ...) end
local function flat(p, q) return ((p - q) * V3.new(1, 0, 1)).Magnitude end
-- ba bước hướng dẫn: thưởng bước trước đủ làm bước sau
check(Q.Starters == 3 and Q.Main[1].Type == "talk" and Q.Main[2].Type == "hatch" and Q.Main[3].Type == "craft", "3 bước hướng dẫn"); check(Q.Main[4].By == "meadow", "từ nhiệm vụ 4 phải tới NPC")
E.run(1); check(G.Call and flat(G.Call.Point, Folk.at("meadow", "npc")) < 2, "dấu ! trên NPC đầu tiên")
T.npc(a, "meadow"); client(function() M.open("Npc", "meadow") end); E.run(0.5); local take = find("TakeQuest"); check(take ~= nil and U.label(take) == "Accept", "bảng NPC có nút Accept"); U.click(take); E.run(0.5); check(data().Quest.Index == 2, "bước 1 xong: " .. data().Quest.Index)
client(function() M.close() end); T.market(a, "meadow"); local ok, why = a.call("Hatch", "meadow", 1); E.run(0.5); check(ok ~= false and data().Quest.Index == 3, `bước 2 xong bằng tiền có sẵn: {data().Quest.Index} {why}`)
local cost = Craft.gearCost("meadow", Craft.Gear[1]); print("chế đồ đầu tiên cần", cost.Coins, cost.Ore, cost.Wood, cost.Stone, "đang có", data().Coins); check(data().Coins >= cost.Coins, "đủ vàng chế đồ")
ok, why = a.call("Craft", "gear", "Head", Craft.Gear[1].Id); E.run(0.5); check(ok and data().Quest.Index == 4 and not Q.taken(data()), `bước 3 xong, nhiệm vụ 4 chưa nhận: {data().Quest.Index} {why}`)
-- bỏ qua phần hướng dẫn: nút Skip, sang thẳng nhiệm vụ của NPC, không có thưởng
do local coins = data().Coins; set("Quest", { Index = 2, Progress = 0 }); E.run(0.5); local skip = find("Abandon"); check(skip ~= nil and U.label(skip) == "Skip", "hướng dẫn có nút Skip: " .. tostring(skip and U.label(skip))); U.click(skip); E.run(0.3); check(data().Quest.Index == 2, "bấm lần đầu chỉ hỏi lại"); U.click(skip); E.run(0.5); check(data().Quest.Index == 4 and not Q.taken(data()) and data().Coins == coins, "bỏ qua hướng dẫn: " .. data().Quest.Index) end
-- huỷ nhiệm vụ
T.npc(a, "meadow"); check(a.call("TakeQuest", "meadow"), "nhận nhiệm vụ 4"); E.asServer(function() PS.Event:Fire(a.player, "kill", "slime", 2) end); E.run(0.5); check(data().Quest.Progress == 2, "có tiến độ")
local drop = find("Abandon"); check(drop ~= nil, "bảng nhiệm vụ có nút Abandon"); U.click(drop); E.run(0.3); check(Q.taken(data()) and U.label(drop) == "Sure?", "bấm lần đầu chỉ hỏi lại"); U.click(drop); E.run(0.5); check(not Q.taken(data()) and data().Quest.Progress == 0 and data().Quest.Index == 4, "bấm lần hai thì huỷ")
E.asServer(function() PS.Event:Fire(a.player, "kill", "slime", 2) end); E.run(0.2); check(data().Quest.Progress == 0, "huỷ rồi thì không tính"); check(a.call("DropQuest") == false, "không huỷ hai lần"); check(a.call("TakeQuest", "meadow") and data().Quest.Dropped == nil, "nhận lại được")
for _, w in { "Quests", "Npc" } do client(function() M.open(w, if w == "Npc" then "meadow" else "quest") end); E.run(0.5); local n = 0; for _, b in U.buttons(M.Main) do if D[b].name == "Abandon" and U.visible(b) then n += 1 end end; check(n == 1, "nút Abandon trong " .. w .. ": " .. n); client(function() M.close() end); E.run(0.4) end
check(a.call("TakeHunt", "meadow", "bee") and a.call("DropBounty") and data().Bounty.Target == nil and data().Bounty.Skip == "bee", "huỷ săn"); check(a.call("DropBounty") == false, "không có gì để huỷ")
T.synced(a, "nhiệm vụ")
-- vàng: quái cho bằng CoinShare phần của giá hàng
for _, def in T.cfg("Enemies").List do local r = F.enemyCoins(def) / F.coinWorth(def); check(r > 0.3 and r <= F.CoinShare + 0.01, "vàng quái " .. def.Id .. " " .. r) end
-- ra khỏi dungeon thì đứng ở chỗ đã vào
local spots = { WM.ground(Zones.ById.forest.Center.X, Zones.ById.forest.Center.Y, 3), WM.ground(0, 60, 3) }; set("Level", 60); E.run(4)
for i, at in spots do E.run(9, nil, function() return a.hum() and a.hum().Health > 0 end); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; a.goto(at); E.run(1); check(flat(a.root().Position, at) < 8, "đứng ở cổng trước khi vào " .. i); a.call("ModeCreate", "dungeon", "meadow", 1); a.call("ModeStart"); E.run(4); check(a.root().Position.X > 2000 or a.root().Position.Y > 280, "đã vào dungeon"); a.call("ModeLeave"); E.run(2); check(flat(a.root().Position, at) < 8, `rời dungeon về đúng chỗ {i}: {a.root().Position}`); E.run(4) end
-- bị loại (hết mạng): hồi sinh xong cũng về đúng chỗ
a.goto(spots[1]); E.run(1); a.call("ModeCreate", "dungeon", "meadow", 1); a.call("ModeStart"); E.run(4); local lives = 0; while DS.session(a.player).Room and lives < 12 do lives += 1; a.hum().Health = 0; E.run(6) end; print("số mạng", lives); check(flat(a.root().Position, spots[1]) < 8, `bị loại cũng về đúng chỗ: {a.root().Position}`)
-- rương: có quặng của vùng, vàng và kim cương ít
local ES = T.svc("ExploreService"); E.run(1); local zone, chest = Zones.ById.desert, nil; local got, gems = 0, 0; local ore = Craft.ore("desert"); set({ "Items", ore }, 0); set("Coins", 0); local g0, x0 = data().Gems, F.enemyXp({ Level = zone.Level })
print("API rương:", ES.Chests ~= nil, ES.open ~= nil, ES.loot ~= nil); if ES.loot then for _ = 1, 20 do E.asServer(ES.loot, a.player, zone, 1, V3.zero) end; got = data().Items[ore] or 0; gems = data().Gems - g0; check(got >= 60 and got <= 120, "quặng 20 rương: " .. got); check(gems >= 20 and gems <= 40 + 200, "kim cương 20 rương: " .. gems); print("vàng 20 rương", data().Coins, "một con quái", F.enemyCoins({ Level = zone.Level })) else check(false, "không gọi được phần thưởng rương") end
-- thẻ báo đảo mới
set("Level", Zones.ById.desert.Level - 1); E.asServer(PS.refresh, a.player); E.run(1); E.asServer(T.mod("ReplicatedStorage.Shared.Net").fireAll, "LevelUp", a.player, Zones.ById.desert.Level - 1); E.run(0.2); set("Level", Zones.ById.desert.Level); E.asServer(T.mod("ReplicatedStorage.Shared.Net").fireAll, "LevelUp", a.player, Zones.ById.desert.Level); E.run(4)
local Card = a.mod("UI.IslandCard"); check(Card.Shown == "desert", "thẻ đảo mới: " .. tostring(Card.Shown)); local go = find("GoIsland"); check(go ~= nil and U.label(go) == "Show the way", "nút chỉ đường"); U.click(go); E.run(0.6); check(G.Track and G.Track.Id == "npc_desert_npc" and Card.Shown == nil, "bấm thì theo dấu NPC đảo mới")
client(function() G.track(nil) end)
-- chuồng thú cưỡi: vùng nào cũng có, bấm Talk mở chuồng, mua rồi cưỡi
local n = 0; for land in Folk.Grooms do local at = Folk.at(land, "mount"); check(at ~= nil and at.Y > WM.WaterLevel and WM.landAt(at.X, at.Z) == land, "chuồng ở " .. land .. " " .. tostring(at and WM.landAt(at.X, at.Z))); if at then n += 1 end end; check(n == #WM.Docks, "đủ chuồng: " .. n)
local yard = Folk.at("hub", "mount"); set("Coins", 1e6); a.goto(yard + V3.new(0, 1, 6)); E.run(1.5); client(function() M.open("Stable", "hub") end); E.run(0.8); local buy = find("Mount_skiff"); check(buy ~= nil, "có thẻ thú cưỡi"); U.click(buy); E.run(0.5); check(data().Boats.skiff == true, "mua ở chuồng"); check(U.label(buy) == "Ride", "đổi thành Ride: " .. U.label(buy)); U.click(buy); E.run(1.2)
check(a.player:GetAttribute("Mount") == "skiff" and M.Current == nil, "lên yên, bảng tự đóng")
for _, e in E.errors do print("LỖI", e) end; for _, e in E.warns do print("CẢNH BÁO", e) end; T.synced(a, "cuối"); T.done()
