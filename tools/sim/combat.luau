-- Kiểu đánh, chiêu, hệ nguyên tố của mọi nhân vật
local T = require("./common")
local E = T.E
T.boot({})
local DS, PS, ES, CS = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"), T.svc("CharacterService")
local check, V3 = T.check, E.base.Vector3
local Enemies, Heroes, Skills, Styles, Elements = T.cfg("Enemies"), T.cfg("Heroes"), T.cfg("Skills"), T.cfg("Styles"), T.cfg("Elements")
local Zones, Events = T.cfg("Zones"), T.cfg("Events")
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local function clearAll() E.asServer(function() for _, e in table.clone(ES.List) do ES.remove(e) end end) end
clearAll(); T.svc("EventService").run = function() return true end -- không cho sự kiện đổi hệ số trong lúc đo
local function def(boss, element) local d = table.clone(Enemies.Golden); d.Boss, d.Element, d.Zone = boss, element, "meadow"; return d end
local function dummy(pos, boss, element, hp) local e; E.asServer(function() e = ES.spawn(def(boss, element), pos, { Hp = hp or 1e9 }) end); return e end
local spots = {}
for _, z in Zones.List do table.insert(spots, z.Center); table.insert(spots, z.Arena) end
for _, z in Zones.List do table.insert(spots, z.Center + (z.Center - z.Arena).Unit * 85) end -- thêm chỗ khi nhiều hơn 12 nhân vật
-- tần suất sự kiện: đẩy ra xa để không đổi hệ số trong lúc đo
local bots = {}
for i, hero in Heroes.List do
	local b = T.bot(hero.Name)
	b.hero, b.spot, b.skills, b.swings, b.casts = hero, T.WM.ground(spots[i].X, spots[i].Y, 3), Skills.forHero(hero.Id), {}, {}
	E.asServer(function()
		local d = DS.get(b.player)
		DS.set(b.player, { "Heroes", hero.Id }, 0); DS.set(b.player, "Level", 100); DS.set(b.player, "Weapon", "frost")
		DS.set(b.player, "Stats", { Power = 150, Vitality = 3000, Agility = 50, Luck = 0 })
		DS.set(b.player, "Hero", hero.Id); PS.refresh(b.player); CS.applyHero(b.player)
	end)
	table.insert(bots, b)
end
E.run(1)
for _, b in bots do b.goto(b.spot) end
E.run(0.5)
-- 1. mỗi chiêu một lần, kiểm tra gói tin Skill và số lần trúng
local tapped = {}
local Net = T.mod("ReplicatedStorage.Shared.Net")
local realAll, realOne = Net.fireAll, Net.fire
Net.fireAll = function(name, ...) if name == "Skill" or name == "Status" then table.insert(tapped, { name, ... }) end; return realAll(name, ...) end
Net.fire = function(p, name, ...) if name == "Swing" or name == "Status" or name == "Hits" then table.insert(tapped, { name, p, ... }) end; return realOne(p, name, ...) end
for _, b in bots do b.target = dummy(b.spot + V3.new(7, 0, 0), true, "Neutral") end
for slot = 1, 4 do
	for _, b in bots do b.before = b.target.Hp; b.send("UseSkill", slot, V3.new(1, 0, 0), 7) end
	E.run(7)
	for _, b in bots do
		local s = b.skills[slot]
		local seen; for _, t in tapped do if t[1] == "Skill" and t[2] == b.player and t[3].Name == s.Name then seen = t end end
		check(seen ~= nil, `{b.name}: có sự kiện chiêu {s.Name}`)
		if seen then
			local p = seen[3]; check(p.Pattern == s.Pattern and p.Element == b.hero.Element and p.Color ~= nil and typeof(seen[4]) == "Vector3", `{b.name}: gói tin {s.Name}`)
			if s.Pattern == "volley" or s.Pattern == "chain" then check(p.Targets and #p.Targets == s.Hits, `{b.name}: {s.Name} gửi đủ mục tiêu`) end
		end
		if s.Mult then check(b.target.Hp < b.before, `{b.name}: {s.Name} gây sát thương`) end
	end
end
-- 2. sát thương mỗi giây: một mục tiêu (trùm) rồi nhóm 5 con
local function measure(seconds)
	for _, b in bots do E.D[b.player].cd = nil; E.asServer(function() DS.session(b.player).Skills = {}; DS.session(b.player).Rage = nil end) end
	local t0 = E.now
	while E.now - t0 < seconds do
		for _, b in bots do
			if b.root() then
				local first = b.list[1]
				local d = first.Pos - b.root().Position
				if d.Magnitude > 9 then b.goto(first.Pos - V3.new(6, -3, 0)); d = V3.new(1, 0, 0) end
				local s = DS.session(b.player)
				if E.now >= (s.NextSwing or 0) then b.send("Attack", d) end
				for slot = 1, 4 do if E.now >= ((s.Skills or {})[slot] or 0) then b.send("UseSkill", slot, d, d.Magnitude); break end end
			end
		end
		E.step()
	end
end
for _, b in bots do b.list = { b.target }; b.h0 = b.target.Hp end
measure(60)
local D, F = {}, T.mod("ReplicatedStorage.Shared.Formulas")
for _, b in bots do
	b.single = (b.h0 - b.target.Hp) / 60
	b.base = F.damage(DS.get(b.player), 0)
end
clearAll(); E.run(0.3)
for _, b in bots do b.list = {}; for i = 1, 5 do local a = i * 1.256; table.insert(b.list, dummy(b.spot + V3.new(9 + math.cos(a) * 4, 0, math.sin(a) * 4), false, "Neutral")) end; b.goto(b.spot) end
measure(60)
for _, b in bots do local s = 0; for _, e in b.list do s += e.MaxHp - e.Hp end; b.group = s / 60 end
local by = {}
for _, b in bots do local r = b.hero.Rarity; by[r] = by[r] or {}; table.insert(by[r], b) end
for _, r in { "Common", "Rare", "Epic", "Legendary", "Mythic" } do
	local lo, hi, glo, ghi = math.huge, 0, math.huge, 0
	for _, b in by[r] or {} do
		print(string.format("%-10s %-14s đơn %7.0f (x%.2f đòn gốc/giây)  nhóm %7.0f", r, b.name, b.single, b.single / b.base, b.group))
		lo, hi, glo, ghi = math.min(lo, b.single), math.max(hi, b.single), math.min(glo, b.group), math.max(ghi, b.group)
	end
	print(string.format("   %s: chênh đơn %.2f, nhóm %.2f", r, hi / lo, ghi / glo))
	check(hi / lo <= 2, `{r}: sát thương đơn chênh {hi / lo}`); check(ghi / glo <= 2.2, `{r}: sát thương nhóm chênh {ghi / glo}`)
end
clearAll()
-- 3. nhịp combo đúng theo kiểu đánh
for _, b in bots do
	local style, top, ids, wrong = Styles.ById[b.hero.Style], 0, false, 0
	for _, t in tapped do if t[1] == "Swing" and t[3] == b.player then top = math.max(top, t[4]); if t[5] ~= style.Id then wrong += 1 end; if t[6] and t[2] == b.player and #t[6] == style.Shots then ids = true end end end
	check(wrong == 0, `{b.name}: gửi sai kiểu đánh {wrong} lần`); check(top == #style.Combo, `{b.name}: combo {top}/{#style.Combo}`)
	if style.Kind == "shot" then check(ids, `{b.name}: người bắn nhận được danh sách mục tiêu`) end
end
-- 4. hệ số khắc hệ và hiệu ứng
check(Elements.multiplier("Fire", "Nature") == 1.3 and Elements.multiplier("Nature", "Fire") == 0.8 and Elements.multiplier("Light", "Dark") == 1.3 and Elements.multiplier("Fire", "Earth") == 1, "bảng khắc hệ")
local function bot(id) for _, b in bots do if b.hero.Id == id then return b end end end
local function statuses(id) local out = {}; for _, t in tapped do local who, kind = t[1] == "Status" and t[3], t[4]; if t[1] == "Status" and t[2] == id then kind = t[3]; out[kind] = true elseif who == id then out[kind] = true end end; return out end
local function cast(b, slot, element, boss)
	E.run(0.3); b.goto(b.spot); E.run(0.2); table.clear(tapped)
	E.asServer(function() DS.session(b.player).Skills = {} end)
	local e = dummy(b.spot + V3.new(8, 0, 0), boss or false, element or "Neutral"); b.send("UseSkill", slot, V3.new(1, 0, 0), 8); return e
end
local function relation(b) for _, t in tapped do if t[1] == "Hits" and t[2] == b.player and t[3][1][3] ~= nil and t[3][1][4] ~= 0 then return t[3][1][4] end end; return 0 end
local z = bot("berserker"); local e = cast(z, 2, "Nature"); E.run(1); check(relation(z) == 1, "Fire > Nature báo +1"); check(statuses(e.Id).burn, "báo hiệu ứng cháy")
local h = e.Hp; E.run(1.2); check(e.Hp < h, "cháy theo thời gian"); E.run(3); h = e.Hp; E.run(1.5); check(e.Hp == h, "cháy tự tắt"); clearAll()
e = cast(z, 2, "Ice"); E.run(1); check(relation(z) == -1, "Fire < Ice báo -1"); clearAll()
z = bot("icemage"); e = cast(z, 2); E.run(0.6); check(e.Slow and e.Slow.Until > E.now and statuses(e.Id).slow, "Ice làm chậm"); clearAll()
z = bot("thief"); e = cast(z, 2); E.run(0.6); check(e.StunUntil and e.StunUntil > E.now and statuses(e.Id).stun, "Earth làm choáng"); local p0 = e.Pos; E.run(0.3); check((e.Pos - p0).Magnitude < 0.01, "choáng thì đứng yên"); clearAll()
e = cast(z, 2, nil, true); E.run(0.6); check(e.StunUntil == nil, "trùm miễn choáng"); clearAll()
z = bot("ronin"); e = cast(z, 1); p0 = e.Pos; E.run(0.25); check((e.Pos - z.spot).Magnitude > 13 and statuses(e.Id).push, "Wind đẩy lùi " .. (e.Pos - z.spot).Magnitude); clearAll()
z = bot("ronin"); e = cast(z, 3); E.run(1.5); check((e.Pos - z.spot).Magnitude < 24, "hố hút không đẩy ra"); clearAll()
z = bot("assassin"); e = cast(z, 1); E.run(0.6); check(e.Mark and e.Mark.Until > E.now, "Dark đánh dấu"); h = e.Hp; E.asServer(function() ES.damage(e, z.player, 1000) end); check(math.abs(h - e.Hp - 1150) <= 1, "đánh dấu nhận thêm 15%"); clearAll()
z = bot("druid"); set(z, "Stats", { Power = 150, Vitality = 0, Agility = 0, Luck = 0 }); E.asServer(PS.refresh, z.player); E.run(0.2); z.hum().Health = z.hum().MaxHealth * 0.3; h = z.hum().Health; e = cast(z, 1); E.run(0.6); check(z.hum().Health > h + z.hum().MaxHealth * 0.05, "Nature hút máu"); clearAll()
z = bot("saint"); z.hum().Health = z.hum().MaxHealth * 0.3; h = z.hum().Health; e = cast(z, 1); E.run(0.3); check(z.hum().Health > h + z.hum().MaxHealth * 0.029, "Light hồi máu"); clearAll()
z = bot("dragoon"); e = cast(z, 3); E.run(0.3); check(CS.guard(z.player) == 0.5 and z.player:GetAttribute("GuardUntil") > E.epoch + E.now, "khiên giảm nửa sát thương"); E.run(7); check(CS.guard(z.player) == 1, "khiên hết hạn"); clearAll()
z = bot("berserker"); e = cast(z, 4); E.run(0.3); check((z.player:GetAttribute("RageUntil") or 0) > E.epoch + E.now, "cuồng nộ công bố thời hạn"); clearAll()
-- đòn kết mới gây hiệu ứng
z = bot("icemage"); E.run(1.5); z.goto(z.spot); e = dummy(z.spot + V3.new(8, 0, 0), true, "Neutral"); local first; for i = 1, 3 do z.send("Attack", V3.new(1, 0, 0)); E.run(0.3); if i == 2 then first = e.Slow end; E.run(0.2) end; check(first == nil and e.Slow ~= nil, "chỉ đòn kết gây hiệu ứng"); clearAll()
-- không có mục tiêu vẫn không lỗi
for slot = 1, 4 do for _, b in bots do E.asServer(function() DS.session(b.player).Skills = {} end); b.send("UseSkill", slot); b.send("Attack") end; E.run(1.5) end
E.run(6); T.done()
