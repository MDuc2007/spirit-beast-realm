-- Hiệu ứng, chuyển động, chiêu thức, pet, quái, thời tiết: chạy hết mọi nhánh trên client giả và kiểm tra không rò rỉ khối
local T = require("./common")
local U = require("./uitools")
local E = T.E
local check, V3, D = T.check, E.base.Vector3, E.D
local hook; E.Methods.Workspace.Raycast = function(_, o, d) return if hook then hook(o, d) else nil end
local PART = require("@lune/process").args[2]; local function want(part) return PART == nil or PART == part end -- chạy riêng: c_fx live heroes | forms | rest
T.boot({ deferred = require("@lune/process").args[1] == "deferred" }); T.calm()
local DS, PS, ES, CS, Pvp = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"), T.svc("CharacterService"), T.svc("PvpService")
local Net = T.mod("ReplicatedStorage.Shared.Net")
local Zones, Heroes, Skills, Styles, Elements, Enemies, Events = T.cfg("Zones"), T.cfg("Heroes"), T.cfg("Skills"), T.cfg("Styles"), T.cfg("Elements"), T.cfg("Enemies"), T.cfg("Events")
local En, RS, WS = E.Enum, E.game:GetService("ReplicatedStorage"), E.workspace
T.svc("EventService").run = function() return true end
local a = U.client("An", { id = 777 })
local b = T.bot("Binh")
local function server(f, ...) return E.asServer(f, ...) end
local function on(f) local out; E.asClient(a.player, function() out = table.pack(f()) end); return table.unpack(out, 1, out.n) end
local function errs(label) local n = #E.errors + #E.warns; check(n == 0, `{label}: {#E.errors} lỗi, {#E.warns} cảnh báo`); if n > 0 then print(E.errors[1], E.warns[1]) end; return n end
local C = {} for _, name in { "Pixels", "Effects", "SkillFx", "Motion", "MotionClips", "Combat", "EnemyRenderer", "PetRenderer", "Ambience", "Guide", "Themes" } do C[name] = a.mod("Controllers." .. name) end
local Px = C.Pixels
local function counts() local x = table.pack(on(Px.count)); return x[1], x[2], x[3], x[4] end
local peak, waitPeak = 0, 0
local function run(sec) local stop = E.now + sec; while E.now < stop do E.step(); local l, _, w = counts(); peak = math.max(peak, l); waitPeak = math.max(waitPeak, w) end end
local function attachments() local n = 0; for _, x in WS:FindFirstChild("Terrain"):GetChildren() do if x.Name == "Number" then n += 1 end end; return n end
local function clearEnemies() server(function() for _, e in table.clone(ES.List) do ES.remove(e) end end) end
local meadow = Zones.ById.meadow
local field = T.WM.ground(meadow.Center.X, meadow.Center.Y, 3)
errs("khởi động")

-- ===== Chuẩn bị =====
server(function()
	for _, x in { a, b } do DS.set(x.player, "Level", 200); DS.set(x.player, "Weapon", "katana"); PS.refresh(x.player) end
	DS.set(a.player, "Coins", 1e8); DS.set(a.player, "Gems", 1e5)
end)
clearEnemies(); a.goto(field); b.goto(field + V3.new(30, 0, 0)); run(2)
server(function() DS.session(a.player).Skills = {} end)

-- quái đông máu đứng yên để làm bia
local slime = Enemies.ByZone.meadow[1]
local dummies = {}
local function dummy(offset, def, opts) local e; server(function() local at = field + offset; e = ES.spawn(def or slime, V3.new(at.X, at.Y - 3, at.Z), opts or {}) end); return e end
local function refill() for _, e in dummies do server(function() e.BaseHp = 1e15; e.MaxHp = 1e15; e.Hp = 1e15 end) end end
for i = 1, 4 do dummies[i] = dummy(V3.new(-6 + i * 3, 0, -9 - i)) end
refill(); run(1.5)
check(T.count(C.EnemyRenderer.List) == 4, "vẽ đủ 4 bia: " .. T.count(C.EnemyRenderer.List)); errs("quái trồi lên")

-- ===== 12 nhân vật x cả chuỗi đòn x 4 chiêu =====
local swings, casts, patterns, combos, ults, shots, noClip = 0, 0, {}, {}, 0, 0, {}
on(function()
	C.Effects.Swung:Connect(function(p, step) if p == a.player then swings += 1; combos[step] = true end end)
	C.SkillFx.Ultimate:Connect(function(_, name) ults += 1 end)
end)
Net = T.mod("ReplicatedStorage.Shared.Net"); local fireAll = Net.fireAll
Net.fireAll = function(name, p, info, ...) if name == "Skill" and p == a.player then casts += 1; patterns[info.Pattern .. "/" .. info.Element] = true end; return fireAll(name, p, info, ...) end
local heaviest, heavyName, load = 0, "", {}
if want("heroes") then
for _, hero in Heroes.List do
	server(function() DS.set(a.player, { "Heroes", hero.Id }, 5); DS.set(a.player, "Hero", hero.Id); PS.refresh(a.player) end); server(CS.applyHero, a.player)
	run(1); a.goto(field); refill(); run(0.3)
	check(a.player:GetAttribute("Hero") == hero.Id, "đổi sang " .. hero.Id)
	local style = Styles.ById[hero.Style]
	-- cả chuỗi đòn đánh thường, đủ nhịp kết
	table.clear(combos)
	for i = 1, #style.Combo do
		check(C.MotionClips[style.Id .. i] ~= nil, `thiếu tư thế {style.Id}{i}`)
		local before = swings
		local stop = E.now + 2.5
		while swings == before and E.now < stop do on(C.Combat.attack); run(1 / 30) end
		check(on(function() return C.Motion.playing(a.player) end) ~= nil, `{hero.Id} nhịp {i} không có tư thế`)
		a.hum().Health = a.hum().MaxHealth
	end
	run(1.3); check(T.count(combos) == #style.Combo, `{hero.Id} ({style.Id}): {T.count(combos)}/{#style.Combo} nhịp`)
	for slot, skill in Skills.forHero(hero.Id) do
		a.goto(field); refill(); server(function() DS.session(a.player).Skills = {} end); table.clear(C.Combat.Cooldowns)
		local before, u, lost = casts, ults, Px.Dropped; peak = 0
		check(on(function() return C.Combat.skill(slot) end) == true, `{hero.Id} chiêu {slot} không bấm được`)
		run(1.2); if skill.Duration then run(math.min(skill.Duration, 3)) end
		check(casts == before + 1, `{hero.Id} chiêu {slot} {skill.Name}: server không phát`)
		if skill.Index == 4 or slot == 4 then check(ults == u + 1, `{hero.Id} chiêu cuối {skill.Name} không báo Ultimate`) end
		table.insert(load, { peak, Px.Dropped - lost, `{hero.Id}/{skill.Name}` }); if peak > heaviest then heaviest, heavyName = peak, `{hero.Id}/{skill.Name}` end
		a.hum().Health = a.hum().MaxHealth
	end
	if errs(hero.Id) > 0 then table.clear(E.errors); table.clear(E.warns) end
	local _, total = counts(); check(total <= Px.Cap, `{hero.Id}: vượt trần {total}`)
end
print(`12 nhân vật: {swings} đòn, {casts} chiêu, {ults} chiêu cuối, {T.count(patterns)} cặp dạng/hệ, nặng nhất {heavyName} {heaviest} khối`)

table.sort(load, function(x, y) return x[2] + x[1] / 1000 > y[2] + y[1] / 1000 end); for i = 1, if require("@lune/process").env.ALL then #load else 14 do print("  tải", load[i][3], load[i][1], "mất", load[i][2]) end
end

-- mọi dạng chiêu x mọi hệ, do người chơi khác tung
local forms, mix = {}, 0
if want("forms") then
for _, hero in Heroes.List do for _, skill in Skills.forHero(hero.Id) do forms[skill.Pattern] = skill end end
check(T.count(forms) == 19, "đủ 19 dạng chiêu: " .. T.count(forms))
b.goto(field + V3.new(8, 0, 6)); run(0.5)
for pattern, skill in forms do
	for _, element in Elements.List do
		server(Net.fireAll, "Skill", b.player, { Pattern = pattern, Name = "Test", Element = element.Id, Color = element.Color, Range = skill.Range or 24, Width = skill.Width or 10, Radius = skill.Radius or 14, Hits = skill.Hits or 1, Duration = skill.Duration and math.min(2, skill.Duration) or 1, Arc = skill.Arc, Cast = skill.Cast, Targets = { dummies[1].Id, dummies[2].Id, a.player } }, b.root().Position, V3.new(0, 0, -1))
		mix += 1; run(0.5)
	end
	run(1); if errs("dạng " .. pattern) > 0 then table.clear(E.errors); table.clear(E.warns) end
end
-- chiêu tự ngắm: không trúng ai, đích sát chân và đích xa nhất
for _, v in { { "volley", { Range = 60 } }, { "chain", { Range = 50 } }, { "chain", { Range = 50, Targets = {} } }, { "rain", { Cast = 4 } }, { "rain", { Cast = 60 } }, { "vortex", { Range = 4 } }, { "vortex", { Range = 60 } }, { "leap", { Range = 4 } }, { "leap", { Range = 60 } }, { "cone", { Arc = 120 } }, { "fissure", { Range = 60 } }, { "boomerang", { Range = 40 } }, { "flurry", { Range = 24 } }, { "turret", { Cast = 4 } }, { "turret", { Cast = 60 } } } do
	local skill = forms[v[1]]; local info = { Pattern = v[1], Name = skill.Name, Element = "Light", Range = 24, Width = 10, Radius = skill.Radius or 14, Hits = skill.Hits or 1, Duration = skill.Duration and math.min(2, skill.Duration) or 1 }
	for k, x in v[2] do info[k] = x end; peak = 0; server(Net.fireAll, "Skill", b.player, info, b.root().Position, V3.new(0, 0, -1)); run(1.5); check(peak > 40, `{v[1]} không đích chỉ có {peak} khối`); run(2)
	if errs("ngắm " .. v[1]) > 0 then table.clear(E.errors); table.clear(E.warns) end
end
-- mọi kiểu đánh của người khác, có và không có mục tiêu
for _, style in Styles.List do for i = 1, #style.Combo do for _, list in { {}, { dummies[1].Id, dummies[2].Id, a.player } } do server(Net.fireAll, "Swing", b.player, i, style.Id, if style.Kind == "shot" then list else nil); run(0.25) end end end
errs("đòn của người khác"); print(`{mix} cặp dạng x hệ do người khác tung`)
end

if want("rest") then
if PART then local hero = Heroes.List[#Heroes.List]; server(function() DS.set(a.player, { "Heroes", hero.Id }, 5); DS.set(a.player, "Hero", hero.Id); PS.refresh(a.player) end); server(CS.applyHero, a.player); run(1); b.goto(field + V3.new(8, 0, 6)); a.goto(field); refill(); run(0.5) end -- như thể vừa chạy xong hai phần trước
-- ===== Lướt =====
a.goto(field); run(1.8); local used = 0
on(function() C.Combat.DashUsed:Connect(function() used += 1 end) end)
local UIS = E.game:GetService("UserInputService")
local function key(k) E.fire(D[UIS].signals.InputBegan, nil, { KeyCode = En.KeyCode[k], UserInputType = En.UserInputType.Keyboard }, false) end
local from = a.root().Position; check(C.Combat.DashReady == true, "sẵn sàng lướt"); key("Q"); run(1 / 30); check(C.Combat.DashReady == false and used == 1, "phím Q lướt"); run(0.4)
local gone = ((a.root().Position - from) * V3.new(1, 0, 1)).Magnitude; check(gone > 17 and gone < 27, "quãng lướt: " .. gone); print("quãng lướt", gone)
check(on(C.Combat.dash) == false, "đang hồi thì không lướt được"); run(1.4); check(C.Combat.DashReady == true, "hồi xong sau 1.6 giây"); check(a.root():FindFirstChild("Glide") == nil, "gỡ lực lướt")
-- quệt vào vật bị hất lên lúc đang lướt: vận tốc đi lên bị giữ lại, không ngã nhào, xong thì trả lại trạng thái
do local r, h = a.root(), a.player.Character.Humanoid; local FALL = En.HumanoidStateType.FallingDown; on(C.Combat.dash); run(1 / 30); check(h:GetStateEnabled(FALL) == false, "đang lướt thì không ngã nhào")
	local top = 0; for _ = 1, 20 do if r:FindFirstChild("Glide") then r.AssemblyLinearVelocity = V3.new(0, 140, 0); r.AssemblyAngularVelocity = V3.new(20, 0, 20) end; run(1 / 60); if r:FindFirstChild("Glide") == nil then break end; top = math.max(top, r.AssemblyLinearVelocity.Y) end
	run(0.2); check(r.AssemblyLinearVelocity.Y <= 8.01, "lướt xong không bị hất lên: " .. r.AssemblyLinearVelocity.Y); check(r.AssemblyAngularVelocity.Magnitude < 0.01, "lướt xong không lộn vòng"); check(h:GetStateEnabled(FALL) == true, "trả lại trạng thái ngã"); run(1.6) end
-- có tường thì dừng trước tường
from = a.root().Position; local n = a.root().CFrame.LookVector; hook = function(o, d) local t = (from + n * 9 - o):Dot(n) / math.max(1e-6, d.Unit:Dot(n)); if t >= 0 and t <= d.Magnitude then return { Distance = t, Normal = -n, Position = o + d.Unit * t } end return nil end
on(C.Combat.dash); run(0.4); gone = ((a.root().Position - from) * V3.new(1, 0, 1)).Magnitude; check(gone < 9 and gone > 3, "dừng trước tường: " .. gone); print("lướt gặp tường cách 9:", gone); hook = nil
-- nút DASH trên màn hình: có chữ, bấm là lướt, bong bóng nhắc biến mất sau lần đầu
do local btn, tip for _, x in a.gui():GetDescendants() do if D[x].name == "Dash" and D[x].class == "TextButton" then btn = x elseif D[x].name == "DashTip" then tip = x end end
	run(1.8); check(btn ~= nil, "có nút DASH"); check(tip == nil, "đã lướt rồi thì không còn nhắc"); local words = {}; for _, x in btn:GetDescendants() do if D[x].class == "TextLabel" then words[D[x].props.Text or ""] = true end end
	check(words.DASH and words.Q, "nút ghi DASH và phím Q"); check(btn.Size.X.Offset >= 64, "nút to bằng nút chiêu"); local was = used; for _, s in { "Activated" } do E.asClient(a.player, function() E.fire(D[btn].signals[s], nil) end) end; run(0.3); check(used == was + 1, "bấm nút thì lướt") end
errs("lướt")
-- nhảy đôi, đáp đất
on(function() a.hum():ChangeState(En.HumanoidStateType.Freefall) end); E.fire(D[UIS].signals.JumpRequest, nil); run(0.1); check(on(function() return C.Motion.playing(a.player) end) == "flip", "lộn vòng khi nhảy đôi"); run(0.8)
a.root().AssemblyLinearVelocity = V3.new(0, -70, 0); run(0.1); a.root().AssemblyLinearVelocity = V3.zero; run(0.1); check(on(function() return C.Motion.playing(a.player) end) == "land", "nhún khi đáp đất"); run(1); errs("nhảy")
-- Transform trở về mặc định khi đứng yên lâu, không cộng dồn
a.root().AssemblyLinearVelocity = V3.zero; run(3)
local waist; for _, x in a.player.Character:GetDescendants() do if x.Name == "Waist" and x.ClassName == "Motor6D" then waist = x end end
local rx, ry, rz = waist.Transform:ToEulerAnglesXYZ(); check(math.abs(rx) + math.abs(ry) + math.abs(rz) < 0.15, `khớp eo không trôi: {rx} {ry} {rz}`)
-- thiếu khớp và R6: không lỗi
do
	local j = {}; for _, x in b.player.Character:GetDescendants() do if x.ClassName == "Motor6D" then table.insert(j, x) end end
	for i, x in j do if i % 2 == 0 then x:Destroy() end end; server(Net.fireAll, "Swing", b.player, 1, "sword"); run(0.5)
	for _, x in b.player.Character:GetDescendants() do if x.ClassName == "Motor6D" then x:Destroy() end end; run(2); server(Net.fireAll, "Swing", b.player, 3, "dancer"); run(0.5); errs("thiếu khớp")
end

-- ===== Pet lao vào đánh =====
T.market(a, "meadow"); for i = 1, 4 do a.call("Hatch", "meadow", 3); run(0.1) end; a.call("EquipBestPets"); a.goto(field); refill(); run(1.5)
on(C.Combat.attack); run(0.7); check(on(function() return C.PetRenderer.fighting(a.player) end), "pet lao vào con mồi"); run(2)
-- hết quái thì về, rồi rảnh rỗi tới lúc ngủ
clearEnemies(); run(4); check(not on(function() return C.PetRenderer.fighting(a.player) end), "pet quay về khi hết quái"); run(32)
on(function() C.Effects.levelUp(a.player) end); run(2); errs("pet")

-- ===== Quái: hiệu ứng hệ, trúng đòn, chết, trùm =====
local e = dummy(V3.new(0, 0, -10)); run(1.2)
local part = WS.Enemies:FindFirstChild(tostring(e.Id)); local view = C.EnemyRenderer.List[part]; check(view ~= nil, "có hình quái")
for _, kind in { "burn", "slow", "stun", "mark", "push" } do server(Net.fireAll, "Status", e.Id, kind, 1); run(0.3); server(Net.fireAll, "Status", a.player, kind, 1, if kind == "push" then V3.new(9, 0, 0) else nil); run(0.4) end
run(1.6); check(view.Tints.burn == nil and view.Tints.slow == nil, "gỡ màu hiệu ứng khi hết giờ"); errs("hiệu ứng hệ")
from = a.root().Position; run(0.5); server(Net.fireAll, "Status", a.player, "push", 0.35, V3.new(0, 0, 9)); run(0.6); gone = (a.root().Position - from).Z; check(gone > 6 and gone < 12, "bị gió đẩy lùi: " .. gone); print("gió đẩy", gone)
for r = -1, 1 do server(Net.fire, a.player, "Hits", { { e.Id, 1234, r == 1, r } }); run(0.3) end
check(attachments() > 0, "có số sát thương")
server(function() ES.damage(e, a.player, 1e15) end); run(0.35); check(view.Dying ~= nil and D[view.Rig.Model].destroyed == true, "chết thì vỡ thành khối"); run(1.2); check(C.EnemyRenderer.List[part] == nil, "dọn hình quái"); errs("quái chết")
local boss; for _, def in Enemies.List do if def.Boss and def.Zone == "meadow" then boss = def end end
local g = dummy(V3.new(0, 0, -22), boss); run(0.4); part = WS.Enemies:FindFirstChild(tostring(g.Id)); view = C.EnemyRenderer.List[part]; check(view and view.Entrance == true, "trùm có màn xuất hiện"); run(2.2); check(view.Entrance == nil and view.Pop == 1, "trùm lên hẳn")
g.StunUntil = E.now + 2; run(0.3); server(Net.fireAll, "Telegraph", part.Position, 20, 1.4, boss.C); run(0.7); check(view.Slam ~= nil and view.Wind > 0.3, "trùm lấy đà trước cú dậm"); run(1.5)
server(function() ES.damage(g, a.player, g.MaxHp * 0.4) end); run(0.2); check(view.Stage == 1 and view.Roar > 0, "gầm ở mốc 66%"); server(function() ES.damage(g, a.player, g.MaxHp * 0.35) end); run(1.2); check(view.Stage == 2, "nổi giận ở mốc 33%")
a.hum().Health = 1e9; run(6); server(function() ES.damage(g, a.player, 1e15) end); run(1.6); check(C.EnemyRenderer.List[part] == nil, "trùm chết và được dọn"); errs("trùm")
for _, def in Enemies.List do local x = dummy(V3.new(math.random(-14, 14), 0, -16), def, { Elite = math.random() < 0.3 and not def.Boss }); run(0.35); server(function() ES.damage(x, a.player, 1e15) end); run(0.12) end
run(2); errs("mọi loại quái sinh và chết"); clearEnemies(); run(1)

-- ===== Đấu người =====
a.goto(field); b.goto(field + V3.new(6, 0, 0)); a.call("PvpToggle"); b.call("PvpToggle"); b.hum().Health = b.hum().MaxHealth; run(1.4)
local hp = b.hum().Health; on(C.Combat.attack); run(1); check(b.hum().Health < hp, "ngắm được người chơi bật PvP"); for r = -1, 1 do server(Net.fire, a.player, "PvpHit", b.player, 99, r == 0, r); server(Net.fire, a.player, "PvpHit", a.player, 50, true, 0); run(0.2) end; errs("đấu người")
server(Net.fireAll, "LevelUp", a.player, 20); server(Net.fire, a.player, "Loot", field, 5000, 300, 5); run(3.5); errs("đồng vàng, lên cấp")

-- ===== Thời tiết và sự kiện =====
local lowPeak, seen = 0, {}
for _, z in Zones.List do
	a.goto(T.WM.ground(z.Center.X, z.Center.Y, 4)); a.hum().Health = 1e9; clearEnemies(); run(6); seen[C.Ambience.Weather or "-"] = true; lowPeak = math.max(lowPeak, (counts()))
	check(C.Ambience.Weather == z.Weather, `{z.Id}: thời tiết {C.Ambience.Weather}`)
end
print("thời tiết", T.count(seen), "nhiều nhất", lowPeak, "khối"); check(lowPeak <= 110, "thời tiết nhẹ: " .. lowPeak); errs("thời tiết")
a.goto(T.WM.ground(meadow.Center.X, meadow.Center.Y, 4)); run(1)
local Http, Lighting = E.game:GetService("HttpService"), E.game:GetService("Lighting")
for _, def in Events.List do
	RS:SetAttribute("WorldEvent", Http:JSONEncode({ Id = def.Id, Name = def.Name, Color = "ffffff", Desc = "", StartedAt = 0, EndsAt = 1e12, Zone = "meadow", X = meadow.Center.X, Z = meadow.Center.Y }))
	run(4); check(C.Ambience.Event == def.Id, "bầu trời sự kiện " .. def.Id)
	if def.Id == "bloodmoon" then check(math.abs((Lighting.ClockTime - 0.2 + 12) % 24 - 12) < 0.5, "trăng máu ban đêm: " .. Lighting.ClockTime); check(WS:FindFirstChild("Moon") ~= nil, "có mặt trăng pixel") end
end
errs("sự kiện"); RS:SetAttribute("WorldEvent", nil); run(4); check(C.Ambience.Event == nil and WS:FindFirstChild("Moon") == nil, "hết sự kiện thì trả bầu trời")

end

-- ===== Rò rỉ =====
clearEnemies(); a.goto(V3.new(0, 24, 60)); run(14)
local live, total, waiting, sources = counts()
print(`cuối: đang bay {live}, tổng khối {total}/{Px.Cap}, chờ {waiting}, nguồn phát {sources}; cao nhất chờ {waitPeak}`)
check(total <= Px.Cap, "kho khối có trần"); check(waiting == 0, "không còn hạt chờ: " .. waiting); check(sources == 0, "không còn nguồn phát: " .. sources); check(live <= 12, "gần như không còn hạt: " .. live)
local px, other = 0, 0; for _, x in WS.Effects:GetChildren() do if x.Name == "Px" then px += 1 else other += 1 end end
check(px == total, `thư mục Effects khớp kho: {px}/{total}`); check(other <= 12, "Highlight dùng chung có trần: " .. other); check(attachments() == 0, "dọn hết số sát thương: " .. attachments())
check(#WS.EnemyViews:GetChildren() == T.count(C.EnemyRenderer.List), "EnemyViews khớp danh sách"); check(a.player.Character:FindFirstChild("Rage") == nil, "gỡ hào quang")
local lights = 0; for _, x in WS:FindFirstChild("Terrain"):GetChildren() do if x.Name == "PixelLight" then lights += 1 end end; check(lights <= 5, "đèn chớp có trần: " .. lights)
errs("cuối"); T.done()
