-- Màn chọn lối đánh, mở thêm lối đánh, cung thủ và pháp sư đánh được
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3 = E.D, E.base.Vector3
local process = require("@lune/process"); T.boot({ deferred = process.args[1] == "deferred" })
local DS, ES, Heroes, Styles, Skills, check = T.svc("DataService"), T.svc("EnemyService"), T.cfg("Heroes"), T.cfg("Styles"), T.cfg("Skills"), T.check
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function srv(f, ...) local args, out = table.pack(...), nil; E.asServer(function() out = table.pack(f(table.unpack(args, 1, args.n))) end); return table.unpack(out, 1, out.n) end
local function find(root, name) for _, x in root:GetDescendants() do if D[x].name == name then return x end end; return nil end
check(#Heroes.Starters == 3, "có 3 lối đánh"); for _, id in Heroes.Starters do local h = Heroes.ById[id]; check(h.Rarity == "Common" and #Skills.forHero(id) == 4 and #h.Bars == 3, "dữ liệu " .. id) end
for r, list in Heroes.ByRarity do for _, h in list do check(not (type(h) == "table" and h or Heroes.ById[h]).Path, "gacha không có nhân vật khởi đầu " .. r) end end
-- người mới: màn hiện ra, bấm chọn cung
local a = U.client("An", { id = 777, fresh = true }); local M = a.mod("UI.Manager"); E.run(1)
local screen = find(M.Top, "Starter"); check(screen ~= nil and U.visible(screen), "màn chọn hiện")
check(find(screen, "novice") and find(screen, "archer") and find(screen, "wizard"), "đủ 3 thẻ")
for _, bad in { "ronin", "", "zzz", 5 } do check(a.call("ChooseStarter", bad) == false, "từ chối " .. tostring(bad)) end; check(a.call("ChooseStarter") == false, "từ chối nil")
set(a, "Coins", 1e6); check(a.call("UnlockStarter", "archer") ~= true, "không còn lệnh mở thêm bằng vàng"); set(a, "Coins", 100)
local function press(root, name) local n = 0; for _, x in U.buttons(root) do if D[x].name == name then n += 1; U.click(x) end end; return n end
-- bấm thẻ phép rồi quay lại: chưa chọn gì
check(press(find(screen, "wizard"), "Choose") == 1, "nút chọn phép"); E.run(0.5); local box = find(screen, "Confirm"); check(box ~= nil and T.data(a).Starter == "", "hộp hỏi lại hiện, chưa gửi gì")
check(press(box, "No") == 1, "nút quay lại"); E.run(0.3); check(find(screen, "Confirm") == nil and T.data(a).Starter == "", "quay lại được")
check(press(find(screen, "archer"), "Choose") == 1, "nút chọn cung"); E.run(0.5); check(press(find(screen, "Confirm"), "Yes") == 1, "nút đồng ý"); E.run(1.5)
local d = T.data(a); check(d.Starter == "archer" and d.Hero == "archer", "đã chọn cung"); check(T.count(d.Heroes) == 1 and d.Heroes.archer == 0, "chỉ có cung thủ")
check(find(M.Top, "Starter") == nil and find(M.Top, "StarterFlash") == nil, "màn đã đóng"); T.synced(a, "sau khi chọn"); check(a.player:GetAttribute("Hero") == "archer", "đổi hình nhân vật")
check(a.call("ChooseStarter", "wizard") == false and T.data(a).Hero == "archer", "chọn lần hai bị từ chối")
-- hai nhân vật khởi đầu còn lại không mở được nữa
set(a, "Coins", 1e6); check(a.call("UnlockStarter", "wizard") ~= true and T.data(a).Heroes.wizard == nil and T.data(a).Coins == 1e6, "không mua thêm được"); set(a, "Coins", 60000)
-- đánh thường từ xa + 3 chiêu + chiêu cuối
local foe
for _, id in Heroes.Starters do
	set(a, { "Heroes", id }, 0); if T.data(a).Hero ~= id then E.run(3.1); check(a.call("EquipHero", id), "dùng " .. id) end; set(a, "Level", 40); E.asServer(T.svc("ProgressService").refresh, a.player); a.hum().MaxHealth = 1e9; a.hum().Health = 1e9; E.run(1)
	local st = Styles.ById[Heroes.ById[id].Style]; local far = st.Kind == "shot"
	local z = T.cfg("Zones").List[1]; local gap = if far then st.Range - 6 else 8
	local p = T.WM.ground(z.Center.X, z.Center.Y, 3); a.goto(p); E.run(0.3)
	for _, e in table.clone(ES.List) do if not e.Def.Boss and (e.Pos - p).Magnitude < 160 then E.asServer(ES.remove, e) end end
	foe = srv(ES.spawn, T.cfg("Enemies").ByZone.meadow[1], p + V3.new(0, -3, -gap), { FloorY = p.Y - 3 }); foe.MaxHp, foe.BaseHp, foe.Hp = 1e12, 1e12, 1e12; foe.StunUntil = 1e12
	local function dealt(f, wait) local before = foe.Hp; a.root().CFrame = E.base.CFrame.lookAt(p, p + V3.new(0, 0, -1)); foe.Pos = p + V3.new(0, -3, -gap); f(); E.run(wait); return before - foe.Hp end
	local C = a.mod("Controllers.Combat")
	local hit = dealt(function() E.asClient(a.player, function() C.attack() end) end, 1.2); check(hit > 0, `{id} đánh thường ở {gap} stud`)
	print(id, st.Name, "khoảng cách", gap, "sát thương", math.floor(hit))
	for slot, sk in Skills.forHero(id) do
		gap = if sk.Pattern == "nova" or sk.Pattern == "dash" or sk.Pattern == "leap" then 8 elseif sk.Pattern == "rain" or sk.Pattern == "vortex" then sk.Range * 0.8 else math.min(16, sk.Range - 2)
		if sk.Pattern ~= "buff" and sk.Pattern ~= "guard" and sk.Pattern ~= "heal" then local s = DS.session(a.player); s.Skills = {}; table.clear(C.Cooldowns); local got = dealt(function() E.asClient(a.player, function() C.skill(slot) end) end, 3.5); check(got > 0, `{id} chiêu {sk.Name} ({sk.Pattern})`); check(a.last.Skill[2].Ammo == sk.Ammo, `{sk.Name}: client nhận loại đạn {sk.Ammo}`) end
	end
	E.asServer(ES.remove, foe)
end
-- người chơi cũ: giữ nhân vật đang dùng, được tặng thêm lối đánh chọn
local b = T.bot("Binh", { id = 778, fresh = true }); set(b, "Level", 20); set(b, { "Heroes", "ronin" }, 1); b.call("EquipHero", "ronin")
check(b.call("ChooseStarter", "wizard"), "người cũ chọn"); check(T.data(b).Hero == "ronin" and T.data(b).Heroes.wizard == 0 and T.data(b).Heroes.novice == 0, "giữ nguyên nhân vật cũ"); T.synced(b, "người cũ")
-- tên vũ khí theo kiểu đánh
local F = T.mod("ReplicatedStorage.Shared.Formulas"); check(F.weaponName("wood", "archer") == "Wooden Bow" and F.weaponName("iron", "caster") == "Iron Staff" and F.weaponName("iron", "sword") == "Iron Sword", "tên vũ khí")
-- cửa sổ nhân vật: chỉ bày nhân vật khởi đầu của mình và các nhân vật gacha
set(a, { "Heroes" }, { archer = 0 }); set(a, "Hero", "archer"); E.asClient(a.player, function() M.open("Heroes") end); E.run(1)
local seen = {}; for _, x in U.buttons(M.Windows.Heroes.Root) do seen[U.label(x)] = true end
check(seen.Robin and seen.Gale and not seen.Nova and not seen.Rookie, "lưới nhân vật ẩn hai nhân vật khởi đầu kia"); for name in seen do check(not name:find("Unlock"), "không còn nút mở khoá") end
T.done()
