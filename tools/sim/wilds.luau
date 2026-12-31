-- wilds.luau: phần máy chủ. wilds.luau client: hình tiểu trùm, tên và AUTO trên máy người chơi
-- Đất hoang: bầy quái lang thang, tiểu trùm, làng và phế tích, dân nói chuyện, rương phế tích
local T = require("./common"); local U = require("./uitools"); local E = T.E; local check, D = T.check, E.D
local CLIENT = require("@lune/process").args[1] == "client"
T.boot({})
local V3 = E.base.Vector3
local WM, Wilds, Zones, Enemies = T.WM, T.cfg("Wilds"), T.cfg("Zones"), T.cfg("Enemies")
local DS, PS, ES, WS, WD, XS = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"), T.svc("WorldService"), T.svc("WildsService"), T.svc("ExploreService")
local P = WS.Points
Wilds.Mini.First, Wilds.Mini.Respawn, Wilds.Mini.Calm, Wilds.Packs.Respawn = { 1, 2 }, 30, 8, 10 -- rút ngắn thời gian chờ
for _, m in WD.Minis do m.Next = math.huge end
local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
local function parts(root) local n = 0; for _, x in root:GetDescendants() do if E.isA(D[x].class, "BasePart") then n += 1 end end; return n end
-- cách đường gần nhất bao xa: dò mép bằng offRoad
local function clear(p, d) local _, zone = WM.edge(p.X, p.Z); return WM.offRoad(zone, p.X, p.Z, d) end

if CLIENT then
	local a = U.client("An", { id = 777 }); E.asServer(DS.set, a.player, { "Stats", "Vitality" }, 1e6); E.asServer(DS.set, a.player, "Level", 160); E.asServer(PS.refresh, a.player)
	local told = 0; local mini = WD.rise("crystal"); a.goto(mini.Pos + V3.new(70, 4, 0)); E.run(3); check(mini ~= nil, "gọi được")
	local R, C, AF = a.mod("Controllers.EnemyRenderer"), a.mod("Controllers.Combat"), a.mod("Controllers.AutoFight"); local view; for _, v in R.List do if v.Def.Id == "mini_crystal" then view = v end end
	check(view ~= nil and view.Def.Name == "Sir Hollow" and view.Scale > 3, "máy người chơi vẽ được, đúng tên, to")
	E.asServer(DS.set, a.player, "Quest", { Index = 12, Progress = 0, Taken = false, Dropped = true }); a.goto(mini.Pos + V3.new(42, 4, 0)); E.run(0.3); E.run(2); E.asClient(a.player, C.setAuto, true); E.run(6); print("AUTO:", AF.Doing); check(mini.Hp == mini.MaxHp, "AUTO không tự tìm đánh tiểu trùm: " .. tostring(AF.Doing)); E.asClient(a.player, C.setAuto, false)
	a.goto(mini.Pos + V3.new(60, 4, 0)); E.run(0.5); E.asServer(ES.damage, mini, a.player, 1e15); E.run(5.6); local text = {}; for _, x in a.gui():GetDescendants() do if D[x].class == "TextLabel" then table.insert(text, x.Text) end end
	text = table.concat(text, "|"); check(text:find("SIR HOLLOW DROPS") ~= nil, "thẻ đồ rơi ghi tên tiểu trùm")
	for _, x in a.gui():GetDescendants() do if E.isA(D[x].class, "GuiButton") and U.visible(x) and tostring(x.Name):lower():find("teleport") then check(false, "không có nút dịch chuyển") end end
	for _, e in E.errors do print("LỖI", e) end; for _, e in E.warns do print("CẢNH BÁO", e) end; check(#E.errors + #E.warns == 0, "không lỗi"); T.done()
	return
end

-- 1. Làng, trạm nghỉ, tháp, phế tích
local kinds = {}; for _, s in P.settlements do kinds[s.Kind] = (kinds[s.Kind] or 0) + 1 end
print("khu dân cư:", #P.settlements, "làng", kinds.village, "trạm", kinds.rest, "tháp", kinds.tower, "phế tích", kinds.ruin)
for kind in Wilds.Places.Radius do check((kinds[kind] or 0) >= 2, "ít nhất hai chỗ kiểu " .. kind) end
check(#P.settlements >= #WM.Links, "ít nhất một chỗ cho mỗi đường nối")
local n = parts(E.workspace.World.Settlements); print("số khối khu dân cư:", n); check(n <= 3000, "không quá 3.000 khối: " .. n)
for i, s in P.settlements do
	local name = `{s.Kind} {i}`
	check(WS.between(s.Pos.X, s.Pos.Z), name .. " nằm ngoài vùng"); check(not WM.waterAt(s.Pos.X, s.Pos.Z) and WM.openAt(s.Pos.X, s.Pos.Z) > s.Radius, name .. " xa hồ và núi")
	check(clear(s.Pos, s.Radius + 8), name .. " không chắn đường"); check(s.Pos.X ^ 2 + s.Pos.Z ^ 2 > 230 ^ 2, name .. " xa thị trấn")
	for k = i + 1, #P.settlements do check(flat(s.Pos, P.settlements[k].Pos) > 90, name .. " cách chỗ khác") end
end
for _, z in Zones.List do
	local dens = P.dens[z.Id] or {}; check(#dens >= 1, "có hang tiểu trùm ở " .. z.Id)
	for _, d in dens do check(WS.between(d.X, d.Z) and clear(d, 40), "hang ngoài vùng, xa đường " .. z.Id); for _, s in P.settlements do check(flat(s.Pos, d) > 90, "hang xa làng " .. z.Id) end end
	check(Wilds.ByZone[z.Id] and Enemies.ById["mini_" .. z.Id] == Wilds.ByZone[z.Id], "có tiểu trùm " .. z.Id)
end

-- 2. Chưa có ai: không có bầy nào
E.run(5); check(#WD.Packs == 0, "chưa có người chơi thì không sinh bầy")

-- 3. Nói chuyện với dân, mở rương phế tích
local a = T.bot("An"); local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
set(a, "Level", 200); set(a, { "Stats", "Vitality" }, 1e6); E.asServer(PS.refresh, a.player); E.run(1)
local talk = {}; for _, x in E.workspace.World.Settlements:GetDescendants() do if D[x].class == "ProximityPrompt" then table.insert(talk, x) end end
check(#talk >= #P.settlements, "chỗ nào cũng có người: " .. #talk)
for _, p in talk do check(p.ActionText == "Talk" and p.Parent:HasTag("Figure"), "dân vẽ bằng Build.figure") end
local notes = 0; local said = {}
E.asServer(function() local Net = T.mod("ReplicatedStorage.Shared.Net"); local old = Net.notify; Net.notify = function(pl, text, kind) notes += 1; table.insert(said, text); return old(pl, text, kind) end end)
for _, p in talk do for _ = 1, 3 do E.fire(D[p].signals.Triggered, nil, a.player) end end; E.run(0.5)
check(notes == #talk * 3, "bấm lần nào cũng nói: " .. notes); local long = 0
for _, line in said do check(not line:find("[{}]"), "không sót chỗ trống: " .. line); long = math.max(long, #line) end; print("câu dài nhất", long); print(said[1]); print(said[2])
check(#XS.Ruins == #P.ruins and #P.ruins >= #Zones.List, "phế tích có rương: " .. #P.ruins)
local slot = XS.Ruins[1]; local c0 = T.data(a).Counters.Chests; local at = slot.Part.Position
E.fire(D[slot.Part.Prompt].signals.Triggered, nil, a.player); check(T.data(a).Counters.Chests == c0, "ở xa không mở được")
a.goto(at + V3.new(3, 1, 0)); E.run(1); local old = slot.Part; E.fire(D[old.Prompt].signals.Triggered, nil, a.player); E.run(3)
check(T.data(a).Counters.Chests == c0 + 1 and old.Parent == nil and slot.Part == nil, "mở được, rương biến mất"); slot.Next = 0; E.run(2); check(slot.Part ~= nil and flat(slot.Part.Position, at) < 0.1, "rương mọc lại đúng chỗ")

-- 4. Bầy quái: chỉ quanh người chơi, có trần, đúng chỗ, đúng quái của vùng
local rules = Wilds.Packs
local spots = {}; for id, dens in P.dens do table.insert(spots, { id, dens[1] }) end
local seen = 0
for _, s in spots do
	a.goto(s[2] + V3.new(60, 4, 0)); E.run(9)
	local near = 0
	for _, pack in WD.Packs do
		check(flat(pack.Pos, a.root().Position) < rules.Forget + 60, "bầy ở quanh người chơi"); near += 1; seen += 1
		check(#pack.List <= rules.Size[2], "cỡ bầy"); check(WS.between(pack.Pos.X, pack.Pos.Z) and clear(pack.Pos, 45) and not WM.waterAt(pack.Pos.X, pack.Pos.Z), "bầy ngoài vùng, xa đường, xa hồ")
		check(pack.Pos.X ^ 2 + pack.Pos.Z ^ 2 >= rules.Town ^ 2, "bầy xa thị trấn"); for _, w in P.settlements do check(flat(w.Pos, pack.Pos) > w.Radius + 50, "bầy xa làng") end
		for _, e in pack.List do check(e.Def.Zone == pack.Zone.Id and not e.Def.Boss and not e.Def.Mini, "quái của vùng gần nhất") end
	end
	check(near <= rules.Near + 2, "quanh một người không quá đông: " .. near); if near == 0 then print("không có bầy gần hang", s[1]) end
end
print("bầy đã gặp:", seen); check(seen >= #spots, "đi đâu cũng gặp bầy")
local pack = WD.Packs[1]
if check(pack ~= nil, "còn bầy để đánh") then
	local pos, before = pack.Pos, T.data(a).Counters.Kills
	for _, e in table.clone(pack.List) do E.asServer(ES.damage, e, a.player, 1e15) end; E.run(3)
	check(T.data(a).Counters.Kills > before, "giết quái trong bầy được tính"); check(table.find(WD.Packs, pack) == nil, "bầy chết hết thì bỏ")
	check(WD.fits(pos.X, pos.Z) == nil, "chỗ vừa diệt phải nghỉ"); E.run(rules.Respawn + 4); local ok = false
	for _ = 1, 1 do ok = WD.fits(pos.X, pos.Z) ~= nil or #WD.Packs > 0 end; check(ok, "hết giờ nghỉ thì có bầy lại")
end
a.goto(WM.ground(0, 60, 4)); E.run(8); check(#WD.Packs == 0, "về thị trấn thì dọn hết bầy: " .. #WD.Packs)
local wild = 0; for _, e in ES.List do if e.Wild and not e.Def.Mini then wild += 1 end end; check(wild == 0, "không sót quái: " .. wild)
-- người mới không gặp quái quá sức ở vùng đầu
set(a, "Level", 1); a.goto(P.dens.meadow[1] + V3.new(60, 4, 0)); E.run(12); for _, pk in WD.Packs do if pk.Zone.Id == "meadow" then check(pk.List[1] == nil or pk.List[1].Def.Level <= 7, "bầy vừa sức người mới") end end; set(a, "Level", 200)

-- 5. Tiểu trùm
for _, m in WD.Minis do m.Next = 0 end; E.run(3); local count = 0; for id, s in WD.Minis do if s.Enemy then count += 1; check(s.Enemy.Def.Mini and s.Enemy.MaxHp > T.mod("ReplicatedStorage.Shared.Formulas").enemyHp(s.Enemy.Def) * 10, "máu trâu " .. id) end end
check(count == #Zones.List, "mỗi vùng một tiểu trùm: " .. count)
local s = WD.Minis.crystal; local mini = s.Enemy; local b = T.bot("Binh"); b.goto(WM.ground(0, 60, 4)); set(b, "Level", 1)
a.goto(mini.Pos + V3.new(90, 4, 0)); E.run(3)
-- bỏ dở thì hồi đầy máu
E.asServer(ES.damage, mini, a.player, mini.MaxHp * 0.5); check(mini.Hp < mini.MaxHp, "mất máu"); a.goto(WM.ground(0, 60, 4)); E.run(Wilds.Mini.Calm + 6); check(mini.Hp == mini.MaxHp and next(mini.Damagers) == nil, "không ai đánh thì hồi đầy")
-- hạ
a.goto(mini.Pos + V3.new(60, 4, 0)); E.run(1); local items = T.data(a).Items; local ore, stone, loots = items.ore_crystal or 0, items.stone or 0, a.events.BossLoot or 0
E.asServer(ES.damage, mini, a.player, 1e15); E.run(1); items = T.data(a).Items
check((items.ore_crystal or 0) >= ore + 9, `rơi quặng của vùng: {ore} -> {items.ore_crystal}`); check((items.stone or 0) > stone, "rơi đá nâng cấp"); check(a.events.BossLoot == loots + 1 and a.last.BossLoot[2] == "mini_crystal", "gửi cảnh đồ rơi"); check((T.data(b).Items.ore_crystal or 0) == 0, "người không đánh thì không có")
check(s.Enemy == nil, "chờ hồi"); check(WD.rise("crystal") ~= nil and s.Enemy ~= nil, "gọi lại được"); check(WD.rise("crystal") == nil, "không ra hai con"); E.run(1); check((a.last.Announce or {})[1] ~= nil and a.last.Announce[1]:find("Sir Hollow") ~= nil, "báo cho người ở gần")
E.asServer(ES.damage, s.Enemy, a.player, 1e15); E.run(1); check(s.Enemy == nil, "hạ lần hai"); E.run(Wilds.Mini.Respawn - 6); check(s.Enemy == nil, "chưa tới giờ"); E.run(10); check(s.Enemy ~= nil, "tới giờ thì tự ra")
-- đồ rơi theo vùng: vùng cao nhiều hơn, có đủ loại
local DR = T.svc("DropService"); local function total(id) local sum, kindsOf = {}, {}; set(a, "Gear", {}); for _ = 1, 60 do E.asServer(function() for _, x in DR.mini(a.player, Wilds.ByZone[id], 1) do local key = x.Id or x.Kind; sum[key] = (sum[key] or 0) + (x.Amount or 1) end end) end; return sum end
local low, high = total("meadow"), total("sky"); print("60 lần đồng cỏ:", low.ore_meadow, low.gem_meadow, low.core, low.gearticket, low.heroticket, low.gear); print("60 lần thánh địa:", high.ore_sky, high.gem_sky, high.core, high.gearticket, high.heroticket, high.gear)
check(high.ore_sky > low.ore_meadow * 1.4 and (high.gem_sky or 0) > (low.gem_meadow or 0) and (high.core or 0) > 0 and (high.gearticket or 0) > 0 and (low.gear or 0) > 0, "đồ rơi tăng theo vùng")
T.synced(a, "cuối"); for _, e in E.errors do print("LỖI", e) end; for _, e in E.warns do print("CẢNH BÁO", e) end; check(#E.errors + #E.warns == 0, "không lỗi"); T.done()
