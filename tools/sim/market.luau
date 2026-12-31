-- Khu chợ từng vùng, trứng theo vùng, lò rèn, Travelling Market, quặng; cửa sổ của chúng và NPC trên máy người chơi
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3 = E.D, E.base.Vector3
local process = require("@lune/process"); local phone = process.args[2] == "phone"
T.boot({ deferred = process.args[1] == "deferred" })
T.svc("MerchantService").NextAt = math.huge -- chỉ ghé khi bài thử gọi
local check, DS = T.check, T.svc("DataService")
local Markets, Pets, Weapons, Items, Merchant, Zones, Quests, Gear = T.cfg("Markets"), T.cfg("Pets"), T.cfg("Weapons"), T.cfg("Items"), T.cfg("Merchant"), T.cfg("Zones"), T.cfg("Quests"), T.cfg("Gear")
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
-- dữ liệu
for _, m in Markets.List do
	check(#m.Eggs >= 2 and #m.Eggs <= 3, `{m.Id}: {#m.Eggs} loại trứng`); check(#m.Weapons >= 2, m.Id .. " có vũ khí"); check(Gear.SetById[m.Set] ~= nil, m.Id .. " có bộ trang bị")
	for _, w in m.Weapons do check(w.Level >= m.Zone.Level - 10 and w.Level <= m.Zone.MaxLevel + 10, `{w.Id} hợp cấp {m.Id}`) end
	check(E.workspace:GetAttribute("Guide_market_" .. m.Id) ~= nil and E.workspace:GetAttribute("Guide_weapon_" .. m.Id) ~= nil and E.workspace:GetAttribute("Guide_npc_" .. m.Id) ~= nil, m.Id .. " có toạ độ dẫn đường")
	for _, e in m.Eggs do check(E.workspace:GetAttribute("Guide_egg_" .. e.Id) ~= nil, "có bệ trứng " .. e.Id) end
end
for _, e in Pets.Eggs do local sum = 0; for _, p in e.Pool do sum += p[2]; check(Pets.ById[p[1]] ~= nil, e.Id .. " có pet " .. p[1]) end; check(math.abs(sum - 100) < 1e-6, `tổng tỉ lệ {e.Id} = {sum}`); check((e.Cost ~= nil) ~= (e.Gems ~= nil), e.Id .. " một loại giá") end
local a = if phone then U.client("An", { id = 777, w = 844, h = 390, touch = true }) else U.client("An", { id = 777 }); local M = a.mod("UI.Manager"); E.run(1)
set(a, "Level", 330); set(a, "Coins", 1e13); set(a, "Gems", 1e6); set(a, "PetStorage", 200); E.run(0.3)
local function root() return M.Current and M.Current.Root end
local function texts() local t = {}; for _, x in root():GetDescendants() do if (x:IsA("TextLabel") or x:IsA("TextButton")) and x.Text ~= "" and U.visible(x) then table.insert(t, x.Text) end end; return table.concat(t, " | ") end
local function press(name) for _, x in U.buttons(root()) do if D[x].name == name then U.click(x); return true end end; return false end
local function open(name, arg) E.asClient(a.player, function() M.open(name, arg) end); E.run(0.8) end
local Guide = a.mod("Controllers.Guide")
-- mua ở đúng chợ, chỗ khác thì không
for _, m in Markets.List do
	T.market(a, m.Id)
	for _, e in m.Eggs do local before = T.data(a)[if e.Gems then "Gems" else "Coins"]; local ok, r = a.call("Hatch", e.Id, 1); check(ok, `ấp {e.Id}: {r}`); check(math.abs(before - T.data(a)[if e.Gems then "Gems" else "Coins"] - (e.Gems or e.Cost)) < 1e-3 * before, "trừ đúng loại tiền " .. e.Id); E.run(0.1) end
	for _, w in m.Weapons do check(a.call("BuyWeapon", w.Id), "mua " .. w.Id); E.run(0.1) end
	for _, id in m.Items do check(a.call("BuyItem", id, 1), `mua {id} ở {m.Id}`); E.run(0.1) end
	local ok, r = a.call("Summon", "gear", 1); check(ok and r[1].Set == m.Set, `rèn ở {m.Id} ra bộ {ok and r[1].Set}`)
	local other = Markets.List[m.Zone.Index % 6 + 1]; check(select(2, a.call("Hatch", other.Eggs[1].Id, 1)) == "Sold at the " .. other.Name, "không ấp trứng chợ khác")
end
a.goto(T.WM.ground(0, 0, 3)); E.run(0.2); check(a.call("BuyItem", "hppotion", 1) and a.call("BuyItem", "petfood", 1) == false and a.call("Summon", "gear", 1) == false and a.call("Hatch", "meadow", 1) == false, "thị trấn chỉ bán bình máu"); check(a.call("Summon", "hero", 1), "triệu hồi nhân vật vẫn ở thị trấn")
set(a, { "Weapons" }, { wood = true }); set(a, "Weapon", "wood"); E.run(0.3)
-- cửa sổ: ở thị trấn thì chỉ đường, ở chợ thì chỉ bày hàng của chợ
open("Shop", "weapon"); local t = texts(); check(t:find("Meadow Market") ~= nil and t:find("Travelling Market") ~= nil, "cửa hàng ghi tên chợ"); check(not t:find("nil"), "không có chữ nil")
T.market(a, "forest"); open("Shop", { Tab = "weapon", Market = "forest" }); t = texts(); check(t:find("Woodland Market") ~= nil and t:find("Thornblade") ~= nil and not t:find("Iron Sword"), "chợ rừng chỉ bày hàng của mình: " .. t:sub(1, 160))
open("Shop", { Tab = "item", Market = "forest" }); t = texts(); check(t:find("Wisdom") ~= nil and not t:find("Fortune"), "tạp hoá chợ rừng")
open("Egg", "moss"); t = texts(); check(t:find("Woodland Market") ~= nil and t:find("each") ~= nil, "cửa sổ trứng"); for _, e in Markets.ById.forest.Eggs do check(press("Pick_" .. e.Id), "chọn trứng " .. e.Id); E.run(0.2) end
open("Gacha", "gear"); t = texts(); check(t:find("Forest Guard") ~= nil and t:find("Pull 10") ~= nil, "lò rèn chợ rừng"); a.goto(T.WM.ground(0, 0, 3)); E.run(0.2); open("Gacha", "gear"); t = texts(); check(t:find("Forge at a market") ~= nil, "rời chợ thì lò rèn chỉ đường")
E.asClient(a.player, function() M.close() end); E.run(0.5)
-- NPC
set(a, "Quest", { Index = 5, Progress = 0 }); T.npc(a, "meadow"); E.run(0.3)
local signs = 0; for _, x in E.workspace:GetChildren() do if D[x].name:find("^QuestSign_") then local g = x:FindFirstChild("QuestSign", true); if g and g.Enabled and x:FindFirstChild("Beam") then signs += 1; check(D[x].name == "QuestSign_meadow", "biển ! đúng NPC") end end end; check(signs == 1, "một biển ! hiện: " .. signs)
E.asClient(a.player, function() a.npcTarget = Guide.target(a.root().Position) end); E.run(0.1); print("mục tiêu", a.npcTarget, E.workspace:GetAttribute("Guide_npc_meadow"), Guide.Track and Guide.Track.Id, T.data(a).Quest.Index); check(a.npcTarget ~= nil and (a.npcTarget - E.workspace:GetAttribute("Guide_npc_meadow")).Magnitude < 4, "mũi tên chỉ tới NPC")
open("Npc", "meadow"); t = texts(); check(t:find("Captain Rowan") ~= nil and t:find("Toxic Shrooms") ~= nil and t:find("HUNTS") ~= nil, "cửa sổ NPC: " .. t:sub(1, 200))
check(press("TakeQuest"), "nút nhận"); E.run(0.5); check(Quests.taken(T.data(a)), "đã nhận qua giao diện"); check(texts():find("In progress") ~= nil, "nút đổi thành đang làm"); check(press("Take_slime"), "nút săn"); E.run(0.5); check(T.data(a).Bounty.Target == "slime" and texts():find("Hunting now: 0/15") ~= nil, "nhận săn qua giao diện")
E.asClient(a.player, function() M.close() end); E.run(0.5)
for _ = 1, 12 do E.asServer(function() T.svc("ProgressService").Event:Fire(a.player, "kill", "mushroom", 1) end) end; E.run(1); check(T.data(a).Quest.Index == 6, "xong thì tự nhận"); local banner = false; for _, x in M.Top:GetDescendants() do if x:IsA("TextLabel") and x.Text == "Toxic Shrooms" then banner = true end end; check(banner, "biểu ngữ xong nhiệm vụ")
open("Quests", "quest"); t = texts(); check(t:find("NEXT QUEST") ~= nil and t:find("Talk to Captain Rowan") ~= nil and not t:find("Claim reward"), "nhật ký chỉ tới NPC"); E.asClient(a.player, function() M.close() end); E.run(4)
-- quặng
for _, id in { "ironore", "moonore", "starore" } do local give = Items.ById[id].Give; set(a, { "Items", id }, 2); local n = T.data(a).Items[give[1]] or 0; E.run(0.1); local ok, m = a.call("UseItem", id); local got = T.data(a).Items[give[1]] - n; check(ok and got >= give[2] and got <= give[3] and T.data(a).Items[id] == 1, `nung {id}: +{got} {m}`) end
-- túi chỉ hiện món đang có
set(a, "Items", { hppotion = 3, ironore = 2 }); E.run(0.3); open("Bag"); t = texts(); check(t:find("Health Potion") ~= nil and t:find("Iron Ore") ~= nil and not t:find("Wisdom") and not t:find("Boss Core"), "túi chỉ hiện món đang có: " .. t:sub(1, 200)); set(a, "Items", {}); E.run(0.3); check(texts():find("Your bag is empty") ~= nil, "túi trống"); E.asClient(a.player, function() M.close() end); E.run(0.4)
-- Travelling Market
local MS, RS = T.svc("MerchantService"), E.find("ReplicatedStorage")
open("Merchant"); check(texts():find("Next visit in") ~= nil, "đang đi vắng: đếm tới lần kế tiếp"); E.asClient(a.player, function() M.close() end); E.run(0.3)
local rng = E.base.Random.new(3); local seen = {}
for i = 1, 200 do local goods = Merchant.roll(rng, Zones.List[i % 6 + 1]); local ids = {}; check(#goods == Merchant.Slots + 2, "đủ món"); for _, g in goods do check(not ids[g.Id], "không trùng món"); ids[g.Id] = true; seen[g.Id] = true end; check(ids.ironore, "lần nào cũng có quặng") end
for _, g in Merchant.Goods do check(seen[g.Id], "có lúc bán " .. g.Id) end; for _, w in Merchant.Weapons do check(seen[w.Id], "có lúc bán " .. w.Id) end
for _, zone in Zones.List do
	E.asServer(MS.arrive, zone); E.run(0.3); local now = MS.current(); check(now and now.Zone == zone.Id and T.WM.zoneAt(now.X, now.Z) == zone, "dựng xe ở " .. zone.Id)
	for _, e in T.svc("EnemyService").List do local d = math.sqrt((e.Home.X - now.X) ^ 2 + (e.Home.Z - now.Z) ^ 2); if d < 30 then check(false, `xe ở {zone.Id} cách {e.Def.Id} có {math.floor(d)}`) end end
	local y = T.WM.land(now.X, now.Z); local lo, hi = y, y; for dx = -10, 10, 5 do for dz = -10, 10, 5 do local h = T.WM.land(now.X + dx, now.Z + dz); lo, hi = math.min(lo, h), math.max(hi, h) end end; check(hi - lo <= 3, `nền xe phẳng ở {zone.Id}: {hi - lo}`)
end
local now = MS.current(); check(RS:GetAttribute("Merchant_X") == now.X and RS:GetAttribute("Merchant_Until") == now.Until, "attribute cho bản đồ")
local parts = 0; for _, x in E.workspace:GetDescendants() do if x:IsA("BasePart") then local p = x; while p do if D[p].name == "TravellingMarket" then parts += 1; break end; p = p.Parent end end end; print("xe hàng:", parts, "khối"); check(parts > 60 and parts < 700, "số khối của xe " .. parts)
E.run(1); local card = false; for _, x in M.Top:GetDescendants() do if x:IsA("TextLabel") and x.Text == "Travelling Market" then card = true end end; check(card, "thẻ báo thương nhân tới")
set(a, "Coins", 1e9); set(a, "Gems", 5000); set(a, "Weapons", { wood = true }); E.run(0.2)
a.goto(T.WM.ground(0, 0, 3)); E.run(0.2); check(a.call("MerchantBuy", now.Visit, 1) == false, "đứng xa không mua được"); for _, bad in { 0, 99, "x", 0 / 0, 1.5 } do check(a.call("MerchantBuy", now.Visit, bad) == false, "ô hàng rác " .. tostring(bad)); E.run(0.1) end
a.goto(T.WM.ground(now.X, now.Z, 3) + V3.new(0, 0, -8)); E.run(0.3); open("Merchant"); t = texts(); check(t:find("Leaves in") ~= nil and t:find("Iron Ore") ~= nil and not t:find("nil"), "cửa sổ thương nhân: " .. t:sub(1, 200))
-- quái cạnh quầy không đụng tới người đang mua, trừ khi bị người đó đánh
do
	local ES = T.svc("EnemyService"); local mob = T.cfg("Enemies").ByZone[now.Zone][1]; local me = a.root().Position; local e; local dx, dz = 14, 0; for _, d in { { 14, 0 }, { -14, 0 }, { 0, -14 }, { 10, -10 }, { -10, -10 } } do local open = true; for k = 0, 1, 0.25 do local x, z = me.X + d[1] * k, me.Z + d[2] * k; open = open and not T.WM.isSafe(x, z) and math.abs(T.WM.height(x, z) - T.WM.height(me.X, me.Z)) <= 3 and not T.WM.waterAt(x, z) end; if open then dx, dz = d[1], d[2]; break end end; print("chỗ thả quái", dx, dz, T.WM.isSafe(me.X, me.Z)); E.asServer(function() e = ES.spawn(mob, T.WM.ground(me.X + dx, me.Z + dz, 0.6)) end)
	local function gap() local p = a.root().Position; return math.sqrt((e.Pos.X - p.X) ^ 2 + (e.Pos.Z - p.Z) ^ 2) end
	local swings = e.Part:GetAttribute("Atk"); E.run(4); check(e.Part:GetAttribute("Atk") == swings and a.hum().Health > 0, "đứng ở quầy không bị đánh"); E.asServer(ES.damage, e, a.player, 1); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9
	E.run(5); check(e.Part:GetAttribute("Atk") > swings, `đánh nó thì nó đánh lại: còn cách {gap()}`); E.asServer(ES.damage, e, a.player, 1e12); E.run(1)
	a.goto(T.WM.ground(now.X, now.Z, 3) + V3.new(0, 0, -8)); E.run(0.3)
end
for i, good in now.Goods do
	local def = Merchant.good(good); local cur, cost = Merchant.price(good, T.data(a).Level); local have = T.data(a)[cur]; check(cost > 0, "có giá " .. good.Id)
	for n = 1, good.Stock do local ok, m, count = a.call("MerchantBuy", now.Visit, i); check(ok and count == n, `mua {good.Id} lần {n}: {m}`); E.run(0.12) end
	check(have - T.data(a)[cur] == cost * good.Stock, "trừ đúng tiền " .. good.Id); check(a.call("MerchantBuy", now.Visit, i) == false, "hết hàng " .. good.Id); E.run(0.12)
	if good.Kind == "weapon" then check(T.data(a).Weapons[good.Id] and T.data(a).Weapon == good.Id, "có vũ khí " .. good.Id) end
end
open("Merchant"); E.run(0.3); t = texts(); check(t:find("Sold out") ~= nil and t:find("Owned") ~= nil, "giao diện ghi hết hàng"); T.synced(a, "sau mua")
E.asServer(MS.leave); E.run(0.5); check(MS.current() == nil and texts():find("on the road") ~= nil and RS:GetAttribute("Merchant_X") == nil, "thương nhân đi thì cửa sổ đổi theo"); check(a.call("MerchantBuy", now.Visit, 1) == false, "đi rồi không mua được"); E.asClient(a.player, function() M.close() end)
-- lịch tự chạy
Merchant.Stay, Merchant.Gap = 6, { 4, 4 }; MS.NextAt = 0; for _ = 1, 2 do E.run(12, nil, function() return MS.current() ~= nil end); check(MS.current() ~= nil, "tự ghé"); E.run(7, nil, function() return MS.current() == nil end); check(MS.current() == nil, "ở đủ giờ rồi đi") end
T.done()
