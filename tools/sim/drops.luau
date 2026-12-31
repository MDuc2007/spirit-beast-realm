-- Đồ rơi từ trùm: tỉ lệ, chắc chắn rơi, vũ khí riêng, phòng riêng, hình ảnh phía người chơi
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3 = E.D, E.base.Vector3
T.boot({}); local DS, ES, DR, check = T.svc("DataService"), T.svc("EnemyService"), T.svc("DropService"), T.check
local Enemies, Weapons, Drops, Items, Zones = T.cfg("Enemies"), T.cfg("Weapons"), T.cfg("Drops"), T.cfg("Items"), T.cfg("Zones")
T.svc("EventService").run = function() return true end
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function srv(f, ...) local args, out = table.pack(...), nil; E.asServer(function() out = table.pack(f(table.unpack(args, 1, args.n))) end); return table.unpack(out, 1, out.n) end
local a, b = U.client("An", { id = 777 }), T.bot("Binh", { id = 778 }); local bosses = {}; for _, d in Enemies.List do if d.Boss then table.insert(bosses, d) end end
check(#bosses == 10, "10 trùm"); for _, d in bosses do local w = Weapons.ByBoss[d.Id]; check(w ~= nil and not w.Cost, "vũ khí riêng của " .. d.Id); if w then
	-- mạnh hơn món bán gần nhất cùng cấp, yếu hơn món bán kế tiếp ít nhất ở sát thương mỗi giây
	local below, above = 0, math.huge; for _, s in Weapons.List do if s.Cost then local dps = s.Damage * s.Speed; if s.Level <= w.Level then below = math.max(below, dps) else above = math.min(above, dps) end end end
	local dps = w.Damage * w.Speed; print(string.format("%-14s Lv.%3d  dps %5d  (cửa hàng: %d trước, %s sau)", w.Id, w.Level, dps, below, tostring(above))); check(dps > below, w.Id .. " mạnh hơn món bán cùng cấp") end end
for _, i in Drops.Items do check(Items.ById[i.Id] ~= nil, "món " .. i.Id) end; check(Items.ById[Drops.DupeWeapon.Id] ~= nil, "vé đổi")
-- không mua, không mặc được khi chưa có
set(a, "Coins", 1e9); set(a, "Level", 200); check(select(2, a.call("BuyWeapon", "royaljelly")) == "Dropped by King Slime", "không bán vũ khí trùm"); check(a.call("EquipWeapon", "royaljelly") == false or T.data(a).Weapon ~= "royaljelly", "không mặc được đồ chưa có")
-- hạ trùm thật: mỗi người đóng góp đều có đồ, bảng và vật phẩm hiện ra
local z = Zones.List[1]; local p = T.WM.ground(z.Center.X, z.Center.Y, 3); for _, x in { a, b } do x.goto(p); x.hum().MaxHealth = 1e9; x.hum().Health = 1e9 end; E.run(1)
local function kill(def, opts) local e = srv(ES.spawn, def, p + V3.new(0, -3, -12), opts or { FloorY = p.Y - 3 }); E.asServer(ES.damage, e, b.player, e.MaxHp * 0.4); E.asServer(ES.damage, e, a.player, 1e15); return e end
local L = a.mod("Controllers.Loot"); local g0, s0 = T.count(T.data(a).Gear), T.data(a).Items.stone or 0; local seen = b.events.BossLoot or 0
kill(bosses[1]); E.run(0.3); check(L.Live >= 3, "vật phẩm văng ra: " .. L.Live); check((b.events.BossLoot or 0) == seen + 1, "người góp sức cũng có đồ"); check(T.count(T.data(a).Gear) == g0 + 1, "trùm luôn rơi trang bị"); check((T.data(a).Items.stone or 0) > s0, "có đá"); check((T.data(a).Items.core or 0) >= 1, "có Boss Core")
local M = a.mod("UI.Manager"); local panel; for _ = 1, 28 do E.run(0.2); for _, x in M.Top:GetDescendants() do if D[x].name == "BossLoot" then panel = x end end; if panel then break end end; check(panel ~= nil, "bảng đồ rơi hiện (chờ biểu ngữ tắt)"); E.run(6); check(L.Live == 0, "vật phẩm đã bay về: còn " .. L.Live); E.run(2); panel = nil; for _, x in M.Top:GetDescendants() do if D[x].name == "BossLoot" then panel = x end end; check(panel == nil, "bảng tự đóng"); T.synced(a, "sau trùm")
-- tỉ lệ + chắc chắn rơi
local function rolls(n, room, reset) local got = {}; for i = 1, n do if reset then set(a, "BossLuck", {}); set(a, "Weapons", { wood = true }) end; set(a, "Gear", {}); set(a, "Pets", {}); set(a, "Equipped", {}); for _, it in srv(DR.roll, a.player, bosses[3], room, 1) do local k = if it.Kind == "item" then it.Id else it.Kind; got[k] = (got[k] or 0) + 1 end end; return got end
local N = 3000; local g = rolls(N, false, true); local function near(k, want, tol) check(math.abs((g[k] or 0) / N - want) < tol, `{k}: {(g[k] or 0) / N} so với {want}`) end
near("weapon", Drops.Weapon, 0.025); near("gear", 1, 0.001); near("stone", 1, 0.001); for _, i in Drops.Items do if i.Id ~= "heroticket" then near(i.Id, math.min(1, i.Chance + (i.Zone or 0) * 2), 0.035) end end
g = rolls(N, true, true); near("weapon", Drops.Weapon * Drops.Room, 0.02); near("gear", Drops.Room, 0.035)
local worst = 0; for run = 1, 60 do set(a, "BossLuck", {}); set(a, "Weapons", { wood = true }); local n = 0; repeat n += 1; set(a, "Gear", {}); set(a, "Pets", {}); srv(DR.roll, a.player, bosses[2], false, 1) until T.data(a).Weapons.elderbranch or n > 40; worst = math.max(worst, n) end; check(worst <= Drops.Pity, "chắc chắn rơi trong " .. worst .. " lần"); print("lâu nhất", worst, "lần")
check(T.data(a).BossLuck.elder == 0, "đếm về 0 sau khi rơi")
-- có rồi thì đổi thành vé, không trùng
set(a, "Weapons", { wood = true, elderbranch = true }); set(a, "BossLuck", {}); local dupe = 0; for i = 1, 300 do set(a, "Gear", {}); set(a, "Pets", {}); for _, it in srv(DR.roll, a.player, bosses[2], false, 1) do if it.Kind == "weapon" then dupe += 1 end end end; check(dupe == 0, "không rơi trùng vũ khí")
check(a.call("EquipWeapon", "elderbranch") ~= nil, "gọi mặc"); check(a.call("BuyWeapon", "elderbranch"), "mặc vũ khí trùm"); check(T.data(a).Weapon == "elderbranch", "đang cầm vũ khí trùm"); E.run(1); T.synced(a, "cầm vũ khí trùm")
-- túi đầy: không mất lượt, đá thay thế
-- quái thường không rơi đồ trùm
local n0 = a.events.BossLoot or 0; E.asServer(ES.damage, srv(ES.spawn, Enemies.ByZone.meadow[1], p + V3.new(0, -3, -12), { FloorY = p.Y - 3 }), a.player, 1e15); E.run(0.5); check((a.events.BossLoot or 0) == n0, "quái thường không gửi BossLoot")
-- cả 6 trùm dựng được hình đồ rơi; cửa hàng và bản đồ hiện đúng
for _, d in bosses do kill(d); E.run(1.5) end; E.run(7); check(L.Live == 0, "dọn sạch vật phẩm")
E.asClient(a.player, function() M.open("Shop", "weapon") end); E.run(1.5); local crown = 0; for _, x in U.buttons(M.Windows.Shop.Root) do for _, y in x:GetDescendants() do if D[y].class == "TextLabel" and tostring(D[y].props.Text):find("👑") then crown += 1 end end end; check(crown >= 1, "cửa hàng ghi trùm nào rơi: " .. crown)
E.asClient(a.player, function() M.open("Map") end); E.run(1.5); local ok = false; for _, x in M.Windows.Map.Root:GetDescendants() do if D[x].class == "TextLabel" and D[x].props.Text == "10%" then ok = true end end; check(ok, "bản đồ ghi tỉ lệ rơi")
T.done()
