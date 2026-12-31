-- Nâng cấp chiêu: giá, trần, gói tin sai, sát thương và hồi chiêu thật trên máy chủ, PvP, lưu dữ liệu, cửa sổ Skills (máy tính, điện thoại)
-- skills live | skills deferred | skills live phone | skills fx (tung mọi chiêu ở cấp MAX, đếm khối; HERO=, LV= để xem riêng)
local T = require("./common"); local U = require("./uitools"); local L = require("./layout"); local E = T.E
local process = require("@lune/process"); local fx, phone = process.args[1] == "fx", process.args[2] == "phone"
if phone then T.preboot = true end
T.boot({ deferred = process.args[1] == "deferred" })
local D, check, V3 = E.D, T.check, E.base.Vector3
if phone then local UIS = E.game:GetService("UserInputService"); D[UIS].props.TouchEnabled = true; D[UIS].props.KeyboardEnabled = false end
E.workspace.CurrentCamera.ViewportSize = if phone then E.base.Vector2.new(812, 375) else E.base.Vector2.new(1280, 720)
local DS, PS, ES, CS, Pvp = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"), T.svc("CharacterService"), T.svc("PvpService")
local F, SL, Skills, Heroes, Net = T.mod("ReplicatedStorage.Shared.Formulas"), T.cfg("SkillLevels"), T.cfg("Skills"), T.cfg("Heroes"), T.mod("ReplicatedStorage.Shared.Net")
T.svc("EventService").run = function() return true end
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local a, b
local function up(...) E.run(0.3); return a.call("UpgradeSkill", ...) end -- nghỉ một nhịp để không chạm giới hạn gói tin
local function clear() E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end) end
local function errs(label) check(#E.errors == 0, `không lỗi script sau {label}: {E.errors[1]}`) end
local meadow = T.cfg("Zones").ById.meadow; local field = T.WM.ground(meadow.Center.X, meadow.Center.Y, 3)
local function lvs(n) return { ["1"] = n, ["2"] = n, ["3"] = n, ["4"] = n } end
clear()

-- ===== Tung hết chiêu ở cấp MAX: hiện hình thêm mà không vượt trần khối =====
if fx then
	a = U.client("An", { id = 777 }); local C = {}; for _, n in { "Pixels", "Combat" } do C[n] = a.mod("Controllers." .. n) end
	local Px, peak, load = C.Pixels, 0, {}
	local function on(f) local out; E.asClient(a.player, function() out = table.pack(f()) end); return table.unpack(out, 1, out.n) end
	local function run(sec) local stop = E.now + sec; while E.now < stop do E.step(); peak = math.max(peak, (on(Px.count))) end end
	set(a, "Level", 200); a.goto(field); E.run(1); local foes = {}
	for i = 1, 4 do local at = field + V3.new(-6 + i * 3, -3, -9 - i); E.asServer(function() foes[i] = ES.spawn(T.cfg("Enemies").ByZone.meadow[1], at, {}) end) end
	local env = process.env
	for _, h in Heroes.List do if not env.HERO or env.HERO == h.Id then
		set(a, { "Heroes", h.Id }, 5); set(a, "Hero", h.Id); set(a, { "SkillLv", h.Id }, lvs(tonumber(env.LV) or 10)); E.asServer(PS.refresh, a.player); E.asServer(CS.applyHero, a.player); run(0.8)
		for slot, s in Skills.forHero(h.Id) do
			a.goto(field); a.hum().Health = a.hum().MaxHealth; for _, e in foes do e.BaseHp, e.MaxHp, e.Hp = 1e15, 1e15, 1e15 end
			E.asServer(function() DS.session(a.player).Skills = {} end); table.clear(C.Combat.Cooldowns); local lost = Px.Dropped; peak = 0
			check(on(function() return C.Combat.skill(slot) end) == true, `{h.Id} chiêu {slot} không bấm được`); run(1.4); if s.Duration then run(math.min(s.Duration, 3)) end
			table.insert(load, { peak, Px.Dropped - lost, `{h.Id}/{s.Name}` })
		end
		errs(h.Id); table.clear(E.errors)
	end end
	table.sort(load, function(x, y) return x[2] * 1000 + x[1] > y[2] * 1000 + y[1] end); local lost = 0
	for i, x in load do lost += x[2]; check(x[1] <= Px.Cap, `{x[3]} vượt trần {x[1]}`); if i <= 12 then print("  tải MAX", x[3], x[1], "mất", x[2]) end end
	check(lost <= 60, `hình chính bị bỏ {lost} khối`); print(`{#load} chiêu cấp MAX, bỏ {lost} khối của hình chính`)
	clear(); a.goto(V3.new(0, 24, 60)); run(12); local live, total, waiting, sources = on(Px.count); check(live <= 12 and waiting == 0 and sources == 0 and total <= Px.Cap, `dọn sạch: {live} {total} {waiting} {sources}`); check(#E.warns == 0, `cảnh báo {E.warns[1]}`)
	T.done(); return
end

-- ===== 1. Công thức =====
for _, h in Heroes.List do for slot = 1, 4 do
	local base, last = Skills.forHero(h.Id)[slot], SL.of(h.Id, slot, 1); local label = `{h.Id}/{base.Name}`
	for k, v in base do check(last[k] == v, `{label} cấp 1 giữ nguyên {k}`) end
	for lv = 2, SL.MaxLevel do
		local s = SL.of(h.Id, slot, lv); check(s.Cooldown < last.Cooldown and s.Cooldown >= base.Cooldown * 0.849, `{label} Lv.{lv} hồi {last.Cooldown} -> {s.Cooldown}`)
		check(not s.Mult or s.Mult > last.Mult, `{label} Lv.{lv} mạnh hơn`); check(not s.Heal or s.Heal >= last.Heal and s.Heal <= 1, `{label} hồi máu`); check(not s.Reduce or s.Reduce > last.Reduce and s.Reduce < 0.95, `{label} khiên {s.Reduce}`)
		check(s.Fair <= 1 and s.Fair > 0.7, `{label} hệ số PvP {s.Fair}`); local c, st, co = SL.cost(h.Id, lv - 1, 100); local c0, st0 = 0, 0; if lv > 2 then c0, st0 = SL.cost(h.Id, lv - 2, 100) end
		check(c > c0 and st >= st0 and (co > 0) == (lv >= SL.CoreFrom), `{label} giá Lv.{lv}: {c} {st} {co}`); last = s
	end
end end
for _, bad in { "x", 0 / 0, -3, 99, {}, true } do local lv = SL.level({ SkillLv = { novice = { ["1"] = bad } } }, "novice", 1); check(lv >= 1 and lv <= 10, `dữ liệu lạ {bad} -> {lv}`) end
check(SL.level({}, "novice", 1) == 1 and SL.rank(1) == 1 and SL.rank(4) == 2 and SL.rank(7) == 3 and SL.rank(10) == 4, "bậc theo cấp")

-- ===== 2. Hành động UpgradeSkill =====
a = U.client("An", { id = 777 }); b = T.bot("Binh", { id = 778 })
E.run(3); check(next(T.data(a).SkillLv) == nil, "người mới chưa nâng gì"); set(a, "Level", 60); set(a, "Coins", 1e9); set(a, "Items", { stone = 9999, core = 999 }); E.asServer(PS.refresh, a.player); E.run(0.5)
local c0, i0 = T.data(a).Coins, T.data(a).Items.stone
for _, bad in { { nil, 1 }, { 5, 1 }, { {}, 1 }, { "khong_co", 1 }, { "saint", 1 }, { "novice" }, { "novice", 0 }, { "novice", 5 }, { "novice", -1 }, { "novice", 1.5 }, { "novice", 0 / 0 }, { "novice", math.huge }, { "novice", "1" }, { "novice", {} }, { "novice", true } } do
	local ok, why = up(bad[1], bad[2]); check(ok == false and type(why) == "string" and not why:find("fast"), `từ chối {bad[1]} {bad[2]}: {ok} {why}`)
end
check(T.data(a).Coins == c0 and T.data(a).Items.stone == i0 and next(T.data(a).SkillLv) == nil, "gói tin sai không trừ gì")
set(a, "Items", {}); check(select(2, up("novice", 1)) == "Not enough upgrade stones", "thiếu đá"); set(a, "Items", { stone = 9999 })
set(a, "Coins", 5); check(select(2, up("novice", 1)) == "Not enough coins" and T.data(a).Items.stone == 9999, "thiếu vàng không mất đá"); set(a, "Coins", 1e9)
set(a, "Level", 5); check(up("novice", 4) == false, "chiêu chưa mở"); check(select(2, up("novice", 1)) == "Reach Lv.6 to upgrade this skill", "cần cấp 6"); set(a, "Level", 6); check(up("novice", 1) == true, "đủ cấp thì nâng được"); set(a, "Level", 60)
local power = F.combatPower(T.data(a), 0)
for lv = 3, SL.MaxLevel do
	if lv == SL.CoreFrom then check(up("novice", 1) == false, "Lv.7 cần Boss Core"); set(a, "Items", { stone = 9999, core = 99 }) end
	local coins, stones, cores = SL.cost("novice", lv - 1, 60); local d = T.data(a); local x, y, z = d.Coins, d.Items.stone, d.Items.core or 0
	local ok, got = up("novice", 1); check(ok and got == lv, `lên Lv.{lv}: {got}`); d = T.data(a); check(x - d.Coins == coins and y - d.Items.stone == stones and z - (d.Items.core or 0) == cores, `trừ đúng giá Lv.{lv}`)
end
check(select(2, up("novice", 1)) == "Already at max level", "tới trần thì dừng"); E.run(0.3); check(a.last.Announce and tostring(a.last.Announce[1]):find("mastered Blade Wave", 1, true) ~= nil, "báo cả máy chủ khi MAX: " .. tostring(a.last.Announce and a.last.Announce[1]))
check(F.combatPower(T.data(a), 0) > power, "lực chiến tăng"); check(up("novice", 3), "nâng ô 3"); T.synced(a, "sau khi nâng")
set(a, { "Heroes", "saint" }, 0); check(up("saint", 2) == false and SL.level(T.data(a), "saint", 2) == 1, "nhân vật chưa luyện (cấp 1) thì chưa nâng được chiêu"); set(a, { "HeroLv", "saint" }, { Level = 60, Xp = 0, StatPoints = 0, Stats = { Power = 0, Vitality = 0, Agility = 0, Luck = 0 }, Weapon = "wood" }); check(up("saint", 2), "nâng nhân vật không dùng, đủ cấp riêng"); check(SL.level(T.data(a), "novice", 1) == 10 and SL.level(T.data(a), "saint", 2) == 2 and SL.level(T.data(a), "saint", 1) == 1, "mỗi nhân vật riêng")
-- hai yêu cầu cùng lúc với tiền chỉ đủ một lần
do
	local coins, stones = SL.cost("novice", 1, 60); set(a, "Coins", coins); set(a, "Items", { stone = stones, core = 0 }); local remotes, wins = E.find("ReplicatedStorage.Remotes"), 0
	for _ = 1, 3 do E.asClient(a.player, function() if remotes.Call:InvokeServer("UpgradeSkill", "novice", 2) == true then wins += 1 end end) end; E.run(1)
	check(wins == 1 and SL.level(T.data(a), "novice", 2) == 2 and T.data(a).Coins == 0, `bấm dồn chỉ ăn một lần: {wins}`)
end
errs("UpgradeSkill")

-- ===== 3. Sát thương, hồi chiêu, gói tin trên máy chủ =====
set(b, "Level", 60); set(b, "Stats", { Power = 50, Vitality = 500, Agility = 0, Luck = 0 }); E.asServer(PS.refresh, b.player); E.run(0.5); b.goto(field); E.run(0.3)
local foe; E.asServer(function() local def = table.clone(T.cfg("Enemies").Golden); def.Boss, def.Element, def.Zone = true, "Neutral", "meadow"; foe = ES.spawn(def, field + V3.new(0, -3, -9), { Hp = 1e12 }) end)
local sent; local all = Net.fireAll; Net.fireAll = function(name, p, info, ...) if name == "Skill" and p == b.player then sent = info end; return all(name, p, info, ...) end
local hits = {}; local one = Net.fire; Net.fire = function(p, name, list, ...) if p == b.player and name == "Hits" then for _, h in list do if not h[3] then table.insert(hits, h[2]) end end end; return one(p, name, list, ...) end
local function measure(lv)
	set(b, { "SkillLv", "novice" }, lvs(lv)); table.clear(hits); local wait
	for _ = 1, 30 do E.asServer(function() DS.session(b.player).Skills = {} end); foe.Hp = foe.MaxHp; b.goto(V3.new(foe.Pos.X, field.Y, foe.Pos.Z + 8)); b.hum().Health = b.hum().MaxHealth; b.send("UseSkill", 1, V3.new(0, 0, -1), 8); local t0 = E.now; E.run(0.7); wait = (DS.session(b.player).Skills[1] or 0) - t0 end
	local sum = 0; for _, x in hits do sum += x end; return sum / math.max(1, #hits), wait, #hits
end
local d1, w1, n1 = measure(1); check(sent and sent.Lv == 1 and sent.Range == 46, "gói tin cấp 1"); local d10, w10, n10 = measure(10); check(sent.Lv == 10 and sent.Range == 52.9 and sent.Width > 9, `gói tin cấp 10: {sent.Lv} {sent.Range} {sent.Width}`)
check(n1 >= 12 and n10 >= 12, `đủ mẫu {n1} {n10}`); check(math.abs(d10 / d1 - 1.72) < 0.1, `sát thương x{d10 / d1}, cần 1.72`); check(math.abs(w10 / w1 - 0.865) < 0.03, `hồi chiêu {w1} -> {w10}`); print(`Lv.1 -> Lv.10: sát thương x{d10 / d1}, hồi {w1} -> {w10} giây`)
-- bấm sớm hơn thời gian hồi mới thì máy chủ bỏ qua
E.asServer(function() DS.session(b.player).Skills = {} end); sent = nil; b.send("UseSkill", 1, V3.new(0, 0, -1), 8); E.run(0.3); check(sent ~= nil, "tung được"); sent = nil; b.send("UseSkill", 1, V3.new(0, 0, -1), 8); E.run(0.3); check(sent == nil, "đang hồi thì không tung")
-- chiêu cường hoá và khiên kéo dài hơn
set(b, { "Heroes", "berserker" }, 0); set(b, "Hero", "berserker"); E.asServer(PS.refresh, b.player); E.asServer(CS.applyHero, b.player); set(b, { "SkillLv", "berserker" }, lvs(10)); E.run(0.5)
for slot, s in Skills.forHero("berserker") do if s.Pattern == "buff" then E.asServer(function() DS.session(b.player).Skills = {} end); b.send("UseSkill", slot, V3.new(0, 0, -1), 8); E.run(0.3); local rage = DS.session(b.player).Rage; check(rage and rage.Bonus > s.Bonus and rage.Fair > s.Bonus and rage.Fair < rage.Bonus and rage.Until - E.now > s.Duration, `cuồng nộ {rage and rage.Bonus}`) end end
set(b, "Hero", "novice"); E.asServer(PS.refresh, b.player); E.asServer(CS.applyHero, b.player); E.asServer(function() DS.session(b.player).Rage = nil end); clear(); E.run(0.5)
-- PvP chỉ hưởng nửa phần cộng: đọc hệ số đưa cho PvpService.strike
do
	local mults = {}; local real = Pvp.strike; Pvp.strike = function(p, foe_, mult, ...) table.insert(mults, mult); return real(p, foe_, mult, ...) end
	a.call("PvpToggle"); b.call("PvpToggle"); E.run(1); local got = {}
	for i, lv in { 1, 10 } do set(b, { "SkillLv", "novice" }, lvs(lv)); table.clear(mults); E.asServer(function() DS.session(b.player).Skills = {} end); a.goto(field + V3.new(0, 0, -7)); b.goto(field); a.hum().Health = a.hum().MaxHealth; E.run(0.1); b.send("UseSkill", 1, V3.new(0, 0, -1), 8); E.run(1); got[i] = mults[1] end
	check(got[1] and got[2] and math.abs(got[2] / got[1] - 1.36) < 0.01, `PvP Lv.10 x{got[1] and got[2] and got[2] / got[1]}, cần 1.36`); Pvp.strike = real
end
errs("đánh thật")

-- ===== 4. Lưu và vào lại =====
set(b, "SkillLv", { novice = { ["1"] = 10, ["3"] = 4 }, berserker = { ["2"] = 7 } }); E.run(20); E.leave(b.player); E.run(4); b = T.bot("Binh", { id = 778 }); E.run(1); local d = T.data(b)
check(SL.level(d, "novice", 1) == 10 and SL.level(d, "novice", 2) == 1 and SL.level(d, "novice", 3) == 4 and SL.level(d, "berserker", 2) == 7, "vào lại còn nguyên cấp chiêu"); T.synced(b, "vào lại")

-- ===== 5. Cửa sổ Skills =====
local M = a.mod("UI.Manager"); local function client(f, ...) E.asClient(a.player, f, ...) end
local function find(root, name) for _, x in root:GetDescendants() do if D[x].name == name and U.visible(x) then return x end end; return nil end
local function texts(root) local out = {}; for _, x in root:GetDescendants() do if D[x].class == "TextLabel" and U.visible(x) and (D[x].props.Text or "") ~= "" then table.insert(out, D[x].props.Text) end end; return table.concat(out, "|") end
-- chữ tràn khỏi ô, chữ đè chữ, thẻ lọt ra ngoài màn hình
local function neat(root, label)
	E.dirty = true; L.run(); local list = {}; local screen = E.workspace.CurrentCamera.ViewportSize
	for _, x in root:GetDescendants() do local n = D[x]; if n.class == "TextLabel" and U.visible(x) and n.abs and (n.props.Text or "") ~= "" and n.name ~= "Run" then -- Run: đoạn chữ Glyphs vẽ lại cho nhãn có emoji
		local r, wrap = n.abs, L.get(n, "TextWrapped", false); local w, h = L.textSize(n, r.s, r.w); local cut = n.props.TextTruncate ~= nil
		if not cut and not L.get(n, "TextScaled", false) and (if wrap then h > r.h * 1.15 else w > r.w * 1.12 + 2) then check(false, `{label}: chữ tràn "{n.props.Text}" {w // 1}x{h // 1} trong {r.w // 1}x{r.h // 1}`) end
		w = math.min(w, r.w); local ax, ay = L.get(n, "TextXAlignment", E.Enum.TextXAlignment.Center).Name, L.get(n, "TextYAlignment", E.Enum.TextYAlignment.Center).Name; h = math.min(h, r.h)
		table.insert(list, { T = n.props.Text, X = if ax == "Left" then r.x elseif ax == "Right" then r.x + r.w - w else r.x + (r.w - w) / 2, Y = if ay == "Top" then r.y else r.y + (r.h - h) / 2, W = w, H = h })
	end end
	for i, p in list do
		check(p.X > -2 and p.Y > -2 and p.X + p.W < screen.X + 2 and p.Y + p.H < screen.Y + 2, `{label}: "{p.T}" ngoài màn hình`)
		for k = i + 1, #list do local q = list[k]; local ox, oy = math.min(p.X + p.W, q.X + q.W) - math.max(p.X, q.X), math.min(p.Y + p.H, q.Y + q.H) - math.max(p.Y, q.Y); if ox > 4 and oy > math.min(p.H, q.H) * 0.3 then check(false, `{label}: "{p.T}" đè "{q.T}"`) end end
	end
	return #list
end
for _, h in Heroes.List do set(a, { "Heroes", h.Id }, 0) end; set(a, "SkillLv", { novice = { ["1"] = 10, ["2"] = 3, ["3"] = 6 } }); set(a, "Level", 60); set(a, "Coins", 1e8); set(a, "Items", { stone = 500, core = 9 }); E.run(4)
client(function() M.open("Skills") end); E.run(1.6); local win = M.Windows.Skills; check(M.Current ~= nil and find(win.Root, "Skill4") ~= nil, "mở được cửa sổ")
check(texts(find(win.Root, "Skill1")):find("MAX", 1, true) ~= nil and texts(find(win.Root, "Skill2")):find("Lv.3/10", 1, true) ~= nil, "thẻ ghi cấp: " .. texts(find(win.Root, "Skill2"))); check(neat(win.Root, "novice") > 40, "có đủ chữ")
local skin = texts(find(win.Root, "Skill2")); U.click(find(find(win.Root, "Skill2"), "Upgrade")); E.run(2.5); check(SL.level(T.data(a), "novice", 2) == 4, "bấm nút nâng được"); check(texts(find(win.Root, "Skill2")) ~= skin and texts(find(win.Root, "Skill2")):find("Lv.4/10", 1, true) ~= nil, "thẻ cập nhật")
U.click(find(find(win.Root, "Skill1"), "Upgrade")); E.run(1); check(SL.level(T.data(a), "novice", 1) == 10, "đã MAX thì nút không làm gì"); set(a, "Coins", 1); E.run(0.3); U.click(find(find(win.Root, "Skill2"), "Upgrade")); E.run(1); check(SL.level(T.data(a), "novice", 2) == 4, "thiếu vàng thì không lên"); set(a, "Coins", 1e8)
for i, h in Heroes.List do -- mọi nhân vật, cấp chiêu rải đủ các bậc
	set(a, { "SkillLv", h.Id }, { ["1"] = i % 10 + 1, ["2"] = (i + 3) % 10 + 1, ["3"] = (i + 6) % 10 + 1, ["4"] = 9 }); client(function() M.open("Skills", h.Id) end); E.run(0.7); check(texts(win.Root):find(h.Name, 1, true) ~= nil, "xem được " .. h.Name); neat(win.Root, h.Id)
end
local nameNow = texts(win.Root); U.click(find(win.Root, "Next")); E.run(0.6); check(texts(win.Root) ~= nameNow, "nút đổi nhân vật"); set(a, "Level", 1); E.run(0.5); neat(win.Root, "chưa mở"); check(texts(win.Root):find("Unlocks at", 1, true) ~= nil, "chiêu chưa mở ghi cấp"); set(a, "Level", 60)
client(function() M.open("Heroes") end); E.run(1.2); local go = find(M.Windows.Heroes.Root, "Skills"); check(go ~= nil, "nút Skills trong Heroes"); if go then U.click(go); E.run(1); check(M.Current == win, "nút Skills mở bảng chiêu") end; client(function() if M.Current then M.close() end end); E.run(0.8)
client(function() M.open("Menu") end); E.run(1.2); check(texts(M.Windows.Menu.Root):find("Skills", 1, true) ~= nil, "Menu có Skills"); client(function() M.close() end); E.run(0.8)
set(a, "Hero", "novice"); set(a, "SkillLv", { novice = { ["1"] = 10, ["2"] = 7, ["3"] = 4 } }); E.asServer(PS.refresh, a.player); E.run(1); local s1, s4 = find(M.Hud, "Skill1"), find(M.Hud, "Skill4"); check(s1 and s4 and texts(s1):find("MAX", 1, true) ~= nil and texts(s4):find("MAX", 1, true) == nil, "HUD có dấu bậc: " .. (s1 and texts(s1) or "-"))
errs("cửa sổ"); check(#E.warns == 0, `cảnh báo: {E.warns[1]}`); T.done()
