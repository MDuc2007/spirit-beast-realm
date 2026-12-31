-- Quặng từng vùng, bàn chế đồ, nâng cấp bằng quặng.
-- craft live | craft deferred: rơi quặng, chế, nâng cấp.   craft live ui | craft live phone: các cửa sổ
local T = require("./common"); local U = require("./uitools"); local L = require("./layout"); local E = T.E
local process = require("@lune/process"); local phone, ui = process.args[2] == "phone", process.args[2] ~= nil
if phone then T.preboot = true end
T.boot({ deferred = process.args[1] == "deferred" })
local D, check, V3 = E.D, T.check, E.base.Vector3
if phone then local UIS = E.game:GetService("UserInputService"); D[UIS].props.TouchEnabled = true; D[UIS].props.KeyboardEnabled = false end
E.workspace.CurrentCamera.ViewportSize = if phone then E.base.Vector2.new(812, 375) else E.base.Vector2.new(1280, 720)
local DS, ES, DR = T.svc("DataService"), T.svc("EnemyService"), T.svc("DropService")
local F, Craft, Weapons, Items, Zones, Markets, Enemies, Gear, Rar = T.mod("ReplicatedStorage.Shared.Formulas"), T.cfg("Craft"), T.cfg("Weapons"), T.cfg("Items"), T.cfg("Zones"), T.cfg("Markets"), T.cfg("Enemies"), T.cfg("Gear"), T.cfg("Rarities")
T.svc("EventService").run = function() return true end; T.calm()
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function srv(f, ...) local args, out = table.pack(...), nil; E.asServer(function() out = table.pack(f(table.unpack(args, 1, args.n))) end); return table.unpack(out, 1, out.n) end
local function errs(label) check(#E.errors == 0, `không lỗi script sau {label}: {E.errors[1]}`) end
local function clear() E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end) end

-- ===== 1. Cấu hình =====
local seen = {}
for _, z in Zones.List do
	local ore, gem = Items.ById[Craft.ore(z.Id)], Items.ById[Craft.gem(z.Id)]
	check(ore and gem and ore.Zone == z.Id and gem.Zone == z.Id and ore.Ore and gem.Gem, "quặng và đá quý của " .. z.Id)
	for _, i in { ore, gem } do check(not seen[i.Name] and not seen[i.Icon] and not i.Cost and not i.CoinCost, i.Id .. " riêng, không bán"); seen[i.Name] = true; seen[i.Icon] = true end
	local list = Weapons.ByCraft[z.Id]; check(list and #list == 2, "2 vũ khí chế ở " .. z.Id)
	local boss = Weapons.ByBoss[Enemies.ByZone[z.Id][#Enemies.ByZone[z.Id]].Id]; local function dps(w) return w.Damage * w.Speed end
	local top = 0; for _, w in Weapons.ByZone[z.Id] do if w.Level <= list[2].Level then top = math.max(top, dps(w)) end end
	print(string.format("%-8s %-22s Lv.%3d dps %6d | %-22s Lv.%3d dps %6d | bán %6d | trùm %6d (Lv.%d)  giá %d / %d vàng", z.Id, list[1].Name, list[1].Level, dps(list[1]), list[2].Name, list[2].Level, dps(list[2]), top, dps(boss), boss.Level, Craft.weaponCost(list[1]).Coins, Craft.weaponCost(list[2]).Coins))
	check(dps(list[2]) > top, list[2].Id .. " mạnh hơn món bán cùng cấp"); check(dps(list[2]) < dps(boss), list[2].Id .. " vẫn yếu hơn vũ khí trùm"); check(dps(list[1]) < dps(list[2]), "món sau mạnh hơn món đầu")
	for _, w in list do check(w.Level >= z.Level and w.Level <= z.MaxLevel, `{w.Id} đúng tầm cấp`); check(not w.Cost and not w.Boss and not w.Merchant, w.Id .. " chỉ chế mới có") end
	for _, g in Craft.Gear do local c = Craft.gearCost(z.Id, g); local sum = 0; for id, n in g.Odds do sum += n; check(Rar[id] ~= nil, "độ hiếm " .. id) end; check(sum == 100 and c.Coins > 0 and c.Ore > 0, "bậc " .. g.Id) end
	check(Gear.SetById[Markets.ById[z.Id].Set].Zone == z.Id, "bộ trang bị thuộc " .. z.Id)
end
for _, w in Weapons.List do check(Zones.ById[Craft.weaponZone(w.Id)] ~= nil, "vùng nâng cấp của " .. w.Id) end
for i = 2, #Weapons.List do check(Weapons.List[i].Level >= Weapons.List[i - 1].Level, "danh sách theo cấp: " .. Weapons.List[i].Id) end

-- ===== 2. Rơi quặng =====
local a, b = U.client("An", { id = 5501 }), T.bot("Binh", { id = 5502 }); local d = T.data(a); local M = a.mod("UI.Manager")
do local raw = a.call; a.call = function(...) E.run(0.1); return raw(...) end end -- máy chủ nhận tối đa 12 lệnh mỗi giây
set(a, "Level", 200); set(a, "Settings", d.Settings); E.run(1); clear()
local function have(x, id) return T.data(x).Items[id] or 0 end
local function kill(def, opts, helper)
	local z = Zones.ById[def.Zone]; local p = T.WM.ground(z.Center.X, z.Center.Y, 3); opts = opts or {}; opts.FloorY = p.Y - 3
	local e = srv(ES.spawn, def, p + V3.new(0, -3, -12), opts); if helper then E.asServer(ES.damage, e, helper.player, e.MaxHp * 0.4) end; E.asServer(ES.damage, e, a.player, 1e15); return e
end
local w1, w2 = Weapons.ByCraft.forest[1], Weapons.ByCraft.forest[2]
local function rich(ore, gem, coins, core, wood, stone) set(a, "Items", { ore_forest = ore, gem_forest = gem, core = core or 0, stone = 0, oakwood = wood or 999, roughstone = stone or 999 }); set(a, "Coins", coins or 1e12) end
if not ui then
for _, z in Zones.List do
	local p = T.WM.ground(z.Center.X, z.Center.Y, 3); a.goto(p); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(0.3); clear(); set(a, "Items", {})
	local mob, drops = Enemies.ByZone[z.Id][1], a.events.OreDrop or 0
	local n = 40; for i = 1, n do kill(mob); if i % 20 == 0 then E.run(0.2) end end; E.run(0.3)
	local got = have(a, Craft.ore(z.Id)); check(got >= 2 and got <= 26, `{z.Id}: {n} quái thường rơi {got} quặng`); check(have(a, Craft.gem(z.Id)) == 0, "quái thường không rơi đá quý"); check((a.events.OreDrop or 0) - drops == got, "mỗi viên một lần báo")
	for _, other in Zones.List do if other ~= z then check(have(a, Craft.ore(other.Id)) == 0, `{z.Id} không rơi quặng {other.Id}`) end end
end
do -- tinh nhuệ, trùm, người cùng góp sức
	local z = Zones.ById.desert; local p = T.WM.ground(z.Center.X, z.Center.Y, 3); a.goto(p); E.run(0.3); clear(); set(a, "Items", {})
	for _ = 1, 10 do kill(Enemies.ByZone.desert[1], { Elite = true }) end; E.run(0.3); local n = have(a, "ore_desert"); check(n >= 30 and n <= 50, `10 quái tinh nhuệ: {n} quặng`)
	for _, x in { { "Normal", 0.3, 0 }, { "Elite", 4, 0.08 }, { "Boss", 10, 1.5 }, { "Room", 4, 0.3 } } do local o, k = 0, 0; for _ = 1, 4000 do local p1, p2 = srv(DR.ore, "desert", x[1], 1); o += p1; k += p2 end; check(math.abs(o / 4000 - x[2]) < 0.12 and math.abs(k / 4000 - x[3]) < 0.04, `trung bình {x[1]}: {o / 4000} quặng, {k / 4000} đá quý`) end
	set(a, "Items", {}); b.goto(p); b.hum().MaxHealth = 1e9; b.hum().Health = 1e9; E.run(0.3); local boss = Enemies.ByZone.desert[#Enemies.ByZone.desert]; kill(boss, nil, b); E.run(0.5)
	check(have(a, "ore_desert") >= 8 and have(a, "ore_desert") <= 12 and have(a, "gem_desert") >= 1 and have(a, "gem_desert") <= 2, `trùm: {have(a, "ore_desert")} quặng, {have(a, "gem_desert")} đá quý`); check(have(b, "ore_desert") >= 8 and have(b, "gem_desert") >= 1, "người góp sức cũng có quặng")
	local found = 0; for _, i in a.last.BossLoot[3] do if i.Kind == "item" and (i.Id == "ore_desert" or i.Id == "gem_desert") then found += 1 end end; check(found == 2, "bảng đồ rơi của trùm có quặng và đá quý")
	-- trong phòng riêng: quái không rơi quặng, trùm rơi ít hơn
	a.call("ModeCreate", "dungeon", "desert", 1); a.call("ModeStart"); set(a, "Items", {}); local fell = 0; for _ = 1, 30 do E.run(0.5); for _, e in ES.List do if e.Group then fell = -1 end end; if fell ~= 0 then break end end; fell = 0
	for _, e in table.clone(ES.List) do if e.Group and not e.Dead and not e.Def.Boss then fell += 1; E.asServer(ES.damage, e, a.player, 1e15) end end; E.run(0.5); check(fell > 0 and have(a, "ore_desert") == 0, `{fell} quái trong phòng riêng không rơi quặng`); a.call("ModeLeave"); E.run(3)
	local most, gems = 0, 0; for _ = 1, 100 do local o, k = srv(DR.ore, "desert", "Room", 1); most = math.max(most, o); gems += k end; check(most <= 5 and gems > 10 and gems < 55, `trùm trong phòng: nhiều nhất {most} quặng, {gems}/100 đá quý`)
end
T.synced(a, "rơi quặng"); errs("rơi quặng"); clear()

-- ===== 3. Chế đồ =====
local c1, c2 = Craft.weaponCost(w1), Craft.weaponCost(w2)
local function no(label, want, ...) local before = { d.Coins, have(a, "ore_forest"), have(a, "gem_forest"), have(a, "core") }; local ok, why = a.call("Craft", ...); check(ok == false and (want == nil or tostring(why):find(want, 1, true)), `{label}: {tostring(ok)} {tostring(why)}`); check(before[1] == d.Coins and before[2] == have(a, "ore_forest") and before[3] == have(a, "gem_forest") and before[4] == have(a, "core"), label .. ": không trừ gì") end
rich(500, 50, nil, 20); a.goto(V3.new(0, 24, 60)); E.run(0.3)
no("ở thị trấn", "Woodland Market", "weapon", w1.Id); no("trang bị ở thị trấn", "market", "gear", "Head", "plain"); T.market(a, "meadow"); no("sai chợ", "Woodland Market", "weapon", w1.Id)
T.market(a, "forest"); no("vũ khí thường", nil, "weapon", "iron"); no("rác", nil, "weapon", "zzz"); no("rác", nil, "weapon", {}); no("rác", nil, "gear", "Head", "zzz"); no("rác", nil, "gear", "zzz", "plain"); no("rác", nil, "gear"); no("rác", nil); no("rác", nil, "pet", "x"); no("rác", nil, {}, 1)
check(select(2, a.call("BuyWeapon", w1.Id)) == "Craft it at the Woodland Market", "không mua được bằng vàng")
rich(c1.Ore - 1, 50, nil, 20); no("thiếu quặng", "Not enough Jade Ore", "weapon", w1.Id); rich(500, c2.Gem - 1, nil, 20); no("thiếu đá quý", "Not enough Heartwood Gem", "weapon", w2.Id); rich(500, 50, nil, c2.Core - 1); no("thiếu Boss Core", "Boss Core", "weapon", w2.Id); rich(500, 50, c1.Coins - 1, 20); no("thiếu vàng", "coins", "weapon", w1.Id); rich(500, 50, nil, 20, c1.Wood - 1); no("thiếu gỗ", "Oak Log", "weapon", w1.Id); rich(500, 50, nil, 20, 999, c1.Stone - 1); no("thiếu đá", "Rough Stone", "weapon", w1.Id)
set(a, "Level", 200); set(a, "Weapon", "wood"); rich(c1.Ore + 3, 0, c1.Coins + 5); local crafted = d.Counters.Crafted
local ok, res = a.call("Craft", "weapon", w1.Id); check(ok and res.Kind == "weapon" and res.Id == w1.Id, "chế vũ khí"); check(d.Weapons[w1.Id] and d.Weapon == w1.Id and have(a, "ore_forest") == 3 and d.Coins == 5, "trừ đúng và cầm luôn"); check(have(a, "oakwood") == 999 - c1.Wood and have(a, "roughstone") == 999 - c1.Stone, "trừ gỗ và đá"); check(d.Counters.Crafted == crafted + 1, "đếm số lần chế")
rich(500, 50, nil, 20); no("đã có", "already", "weapon", w1.Id)
set(a, "Level", 5); ok = a.call("Craft", "weapon", w2.Id); check(ok and d.Weapons[w2.Id] and d.Weapon == w1.Id, "chưa đủ cấp thì chế được nhưng chưa cầm"); check(have(a, "gem_forest") == 50 - c2.Gem and have(a, "core") == 20 - c2.Core and have(a, "ore_forest") == 500 - c2.Ore, "trừ đủ ba loại"); check(a.call("BuyWeapon", w2.Id) == false, "chưa cầm được"); set(a, "Level", 30); check(a.call("BuyWeapon", w2.Id) and d.Weapon == w2.Id, "đủ cấp thì cầm được")
T.synced(a, "chế vũ khí")
-- trang bị: đúng món, đúng bộ, tỉ lệ độ hiếm
for g, grade in Craft.Gear do
	local cost, got, n = Craft.gearCost("forest", grade), {}, 12
	for i = 1, n do
		local slot = Gear.Slots[i % 6 + 1].Id; set(a, "Gear", {}); set(a, "Worn", {}); rich(cost.Ore, cost.Gem, cost.Coins); local yes, r = a.call("Craft", "gear", slot, grade.Id)
		local _, made = next(d.Gear); if not (yes and made and made.Slot == slot and made.Set == "warden" and made.Rarity == r.Rarity and have(a, "ore_forest") == 0 and have(a, "gem_forest") == 0 and d.Coins == 0) then check(false, `chế {slot} {grade.Id}: {tostring(r)}`); break end
		check(grade.Odds[made.Rarity] ~= nil, "không ra độ hiếm ngoài bảng: " .. made.Rarity)
	end
	n = 6000; for _ = 1, n do local id = srv(T.svc("GearService").rollRarity, grade.Odds); got[id] = (got[id] or 0) + 1 end
	for id, want in grade.Odds do local pct = (got[id] or 0) / n * 100; check(math.abs(pct - want) < 2.5, `{grade.Id} {id}: {pct}% so với {want}%`) end; for id in got do check(grade.Odds[id] ~= nil, "không ra độ hiếm ngoài bảng: " .. id) end
end
rich(500, 50); local full = {}; for i = 1, Gear.MaxStorage do full["g" .. i] = { Set = "warden", Slot = "Head", Rarity = "Rare", Lv = 0, Subs = {} } end; set(a, "Gear", full); no("túi đầy", "full", "gear", "Head", "plain"); set(a, "Gear", {})
DS.session(a.player).Trade = {}; no("đang trao đổi", "trade", "gear", "Head", "plain"); DS.session(a.player).Trade = nil
T.synced(a, "chế trang bị"); errs("chế đồ"); check(T.cfg("Achievements").ById.craft.Read(d) == d.Counters.Crafted and d.Counters.Crafted > 20, "thành tựu Ore Smith")

-- ===== 4. Nâng cấp bằng quặng =====
local Upgrade = T.cfg("Upgrade"); set(a, "Weapons", { wood = true, [w1.Id] = true, iron = true }); set(a, "WeaponLv", {}); local plan = Upgrade.weapon(w1.Id, 0); local ok2, why
local function amount(p, id) for _, x in p.Items do if x[1] == id then return x[2] end end return 0 end
local function empty() for _, x in d.Items do if x ~= 0 then return false end end return true end
T.afford(a, plan); check(amount(plan, "ore_forest") >= 5 and amount(plan, "gem_forest") == 0 and amount(plan, "oakwood") == 0, "cấp đầu chỉ cần quặng: " .. amount(plan, "ore_forest")); ok, res = a.call("UpgradeWeapon", w1.Id); check(ok and res == 1 and empty() and d.Coins == 0, "nâng bằng quặng của vùng: " .. tostring(res))
set(a, "WeaponLv", { [w1.Id] = 8 }); plan = Upgrade.weapon(w1.Id, 8); check(amount(plan, "core") > 0 and amount(plan, "gem_forest") > 0 and amount(plan, "oakwood") > 0, "+9 cần đá quý, Boss Core, gỗ")
for _, x in plan.Items do T.afford(a, plan); set(a, { "Items", x[1] }, x[2] - 1); ok2, why = a.call("UpgradeWeapon", w1.Id); check(ok2 == false and tostring(why):find(Items.ById[x[1]].Name, 1, true) and d.Coins == plan.Coins and have(a, x[1]) == x[2] - 1, "thiếu một món thì không trừ gì: " .. tostring(why)) end
T.afford(a, plan); check(a.call("UpgradeWeapon", w1.Id) and empty() and d.WeaponLv[w1.Id] == 9, "đủ thì trừ đúng hết")
for lv = 1, 14 do check(amount(Upgrade.weapon(w1.Id, lv), "ore_forest") > amount(Upgrade.weapon(w1.Id, lv - 1), "ore_forest"), "cấp sau tốn hơn +" .. lv) end
local gear = { Set = "delver", Slot = "Head", Rarity = "Epic", Lv = 0, Subs = {}, Tier = 3 }; set(a, "Gear", { g1 = gear, g2 = { Set = "warden", Slot = "Body", Rarity = "Rare", Lv = 0, Subs = {} } }); check(Craft.gearZone(gear) == Zones.List[3].Id and Craft.gearZone(d.Gear.g2) == "forest" and Craft.gearZone({ Set = "titan", Tier = 7 }) == "crystal" and Craft.gearZone({ Set = "titan", Tier = 11 }) == "sky", "vùng của trang bị")
plan = Upgrade.gear(d.Gear.g2); T.afford(a, plan); set(a, { "Items", "ore_forest" }, 1); ok, why = a.call("EnhanceGear", "g2"); check(ok == false and tostring(why):find("Jade Ore"), "thiếu quặng: " .. tostring(why)); T.afford(a, plan); check(a.call("EnhanceGear", "g2") and d.Gear.g2.Lv == 1 and empty() and d.Coins == 0, "nâng trang bị bằng quặng")
for _, slot in Gear.Slots do for lv = 0, 14 do local p = Upgrade.gear({ Set = "warden", Slot = slot.Id, Rarity = "Rare", Lv = lv, Subs = {} }); check(#p.Items <= 6 and amount(p, "ore_forest") > 0, "giá " .. slot.Id .. lv); for _, x in p.Items do check(Items.ById[x[1]] ~= nil and x[2] == math.floor(x[2]), "món " .. x[1]) end end
	check(amount(Upgrade.gear({ Set = "warden", Slot = slot.Id, Rarity = "Mythic", Lv = 5, Subs = {} }), "ore_forest") > amount(Upgrade.gear({ Set = "warden", Slot = slot.Id, Rarity = "Rare", Lv = 5, Subs = {} }), "ore_forest"), "hiếm hơn thì tốn hơn") end
T.synced(a, "nâng cấp"); errs("nâng cấp"); T.done(); process.exit(0)
end

-- ===== 5. Cửa sổ =====
local function text(root) local out = {}; for _, x in root:GetDescendants() do if D[x].class == "TextLabel" and U.visible(x) then table.insert(out, x.Text) end end; return table.concat(out, "|") end
local function named(root, name) for _, x in root:GetDescendants() do if D[x].name == name and U.visible(x) then return x end end; return nil end
local function client(f) E.asClient(a.player, f) end
local W = M.Windows.Craft; check(W ~= nil, "có cửa sổ Craft"); set(a, "Level", 40); set(a, "Gear", {}); set(a, "Weapons", { wood = true }); set(a, "Weapon", "wood"); rich(200, 20, nil, 9); a.goto(V3.new(0, 24, 60)); E.run(0.5)
client(function() M.open("Craft") end); E.run(1); local s = text(W.Root); check(s:find("Golden Desert", 1, true) ~= nil and s:find(F.weaponName("sungold", "sword"), 1, true) ~= nil or s:find("Sungold", 1, true) ~= nil, "mở đúng vùng hợp cấp: " .. s:sub(1, 160)); check(U.label(named(W.Root, "Craft")):find("Sand Bazaar"), "không ở chợ thì chỉ đường: " .. U.label(named(W.Root, "Craft")))
if L.check then L.check(W.Root) end; U.click(named(W.Root, "Craft")); E.run(0.6); check(not W.IsOpen and a.mod("Controllers.Guide").Track and a.mod("Controllers.Guide").Track.Id == "npc_desert_craft", "bấm thì bám đúng bàn chế đồ của vùng")
T.market(a, "forest"); E.run(0.5)
-- bàn chế đồ trong chợ mở đúng vùng
local prompt; for _, x in E.workspace:GetDescendants() do if D[x].class == "ProximityPrompt" and D[x].props.ObjectText == "Crafting Table" and (D[x].parent.Position - a.root().Position).Magnitude < 60 then prompt = x end end; check(prompt ~= nil, "có bàn chế đồ ở chợ"); E.fire(D[prompt].signals.Triggered, nil, a.player); E.run(1); check(W.IsOpen, "bàn chế đồ mở cửa sổ"); s = text(W.Root)
check(s:find("WARDEN", 1, true) ~= nil and s:find("Jade Ore", 1, true) ~= nil or s:find("Jade", 1, true) ~= nil, "hiện vùng rừng: " .. s:sub(1, 300)); check(U.label(named(W.Root, "Craft")):find("Craft"), "nút Craft: " .. U.label(named(W.Root, "Craft")))
U.click(named(W.Root, "Craft")); E.run(9); check(d.Weapons[w1.Id] == true and d.Weapon == w1.Id, "bấm nút thì chế được vũ khí"); U.click(named(M.Top, "Reveal") or W.Root); E.run(4)
for _, x in M.Top:GetDescendants() do if E.isA(D[x].class, "GuiButton") and U.visible(x) then U.click(x) end end; E.run(2)
if not W.IsOpen then client(function() M.open("Craft", { Zone = "forest" }) end); E.run(1) end; U.click(named(W.Root, "Pick_" .. w1.Id)); E.run(0.3); check(U.label(named(W.Root, "Craft")):find("Owned"), "đã có thì ghi Owned: " .. U.label(named(W.Root, "Craft")))
U.click(named(W.Root, "Pick_Body")); E.run(0.3); s = text(W.Root); check(s:find("70%%") and s:find("Rare"), "ghi tỉ lệ độ hiếm"); U.click(named(W.Root, "Grade_fine")); E.run(0.5); s = text(W.Root); check(s:find("66%%") and s:find("30%%"), "Masterwork ghi tỉ lệ khác"); if L.check then L.check(W.Root) end
local before = T.count(d.Gear); U.click(named(W.Root, "Craft")); E.run(9); check(T.count(d.Gear) == before + 1 and select(2, next(d.Gear)).Slot == "Body", "bấm nút thì chế được giáp"); E.run(3); for _, x in M.Top:GetDescendants() do if E.isA(D[x].class, "GuiButton") and U.visible(x) then U.click(x) end end; E.run(2)
for _, z in Zones.List do client(function() M.open("Craft", { Zone = z.Id }) end); E.run(0.7); s = text(W.Root); check(s:find(Zones.ById[z.Id].Name, 1, true) ~= nil and U.visible(named(W.Root, "Pick_" .. Weapons.ByCraft[z.Id][2].Id)), "mở vùng " .. z.Id) end; U.click(named(W.Root, "meadow")); E.run(0.5); check(named(W.Root, "Pick_copperfang") ~= nil, "bấm cột trái đổi vùng")
-- cửa sổ Gear: ô nguyên liệu và nút nâng cấp
T.rich(a, 999); set(a, "WeaponLv", { [w1.Id] = 7 }); set(a, "Weapon", w1.Id); client(function() M.open("Gear", "Weapon") end); E.run(1); local G = M.Windows.Gear.Root; local b1 = named(G, "Enhance"); local cells = 0; for i = 1, 6 do local cell = named(G, "Need" .. i); if cell and U.visible(cell) then cells += 1 end end; check(b1 and cells == #T.cfg("Upgrade").weapon(w1.Id, 7).Items, "mỗi nguyên liệu một ô: " .. cells); if L.check then L.check(G) end
U.click(b1); E.run(1.2); check(d.WeaponLv[w1.Id] == 8 and have(a, "ore_forest") < 999, "bấm nút thì nâng, trừ quặng"); set(a, { "Items", "ore_forest" }, 1); E.run(0.3); U.click(b1); E.run(1); check(d.WeaponLv[w1.Id] == 8, "thiếu quặng thì không nâng"); set(a, { "Items", "ore_forest" }, 999)
set(a, "Gear", { g2 = { Set = "warden", Slot = "Body", Rarity = "Rare", Lv = 0, Subs = {} } }); client(function() M.open("Gear") end); E.run(1); for _, x in U.buttons(G) do if U.label(x) == "All" then U.click(x) end end; E.run(0.5); U.click(named(G, "Enhance")); E.run(1); check(d.Gear.g2.Lv == 1, "nâng trang bị"); set(a, "Gear", { g2 = { Set = "warden", Slot = "Body", Rarity = "Rare", Lv = Gear.MaxLevel, Subs = {} } }); E.run(0.5); local still = named(G, "Need1"); check(still == nil or not U.visible(still), "tối đa thì ẩn nguyên liệu")
-- túi đồ mở Craft đúng vùng
client(function() M.open("Bag") end); E.run(1); for _, x in U.buttons(M.Windows.Bag.Root) do if U.label(x) == "Jade Ore" then U.click(x) end end; E.run(0.4); for _, x in U.buttons(M.Windows.Bag.Root) do if U.label(x) == "Craft" and D[x].name == "Button" and U.visible(x) then U.click(x); break end end; E.run(1); check(W.IsOpen, "Bag mở Craft"); T.synced(a, "cửa sổ"); errs("cửa sổ")
T.done(); process.exit(0)
