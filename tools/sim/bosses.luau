-- Chiêu của trùm vùng và màn ra mắt. dùng: lune run bosses.luau [live|deferred]
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3 = E.D, E.base.Vector3
local process, wall = require("@lune/process"), os.clock(); local deferred = process.args[1] == "deferred" -- LOUD=1: in tiến độ
T.boot({ deferred = deferred }); T.calm()
local check, WM = T.check, T.WM
local ES, BS, DS, PS = T.svc("EnemyService"), T.svc("BossService"), T.svc("DataService"), T.svc("ProgressService")
local Kits, Zones, Hazard, WS = T.cfg("BossSkills"), T.cfg("Zones"), T.mod("ReplicatedStorage.Shared.Hazard"), T.svc("WeatherService")
T.svc("EventService").run = function() return true end
local flat = V3.new(1, 0, 1)
local BOSSES = { slimeking = "meadow", elder = "forest", pharaoh = "desert", icequeen = "snow", dragon = "volcano", voidlord = "crystal", mirewitch = "swamp", shogun = "sakura", thunderroc = "thunder", archon = "sky" }
local ORDER = if process.env.ONLY then process.env.ONLY:split(",") else { "slimeking", "elder", "pharaoh", "icequeen", "dragon", "voidlord" }
local seen = 0
local function errs(where) for i = seen + 1, #E.errors do print(`! {where}: {E.errors[i]}`) end; seen = #E.errors end
local function text(root) local out = {}; for _, x in root:GetDescendants() do if D[x].class == "TextLabel" and D[x].props.Text and U.visible(x) then table.insert(out, D[x].props.Text) end end; return table.concat(out, " | ") end
local function bossOf(id) for _, e in ES.List do if e.Def.Id == id and not e.Group and not e.Event then return e end end; return nil end
local function set(b, level) E.asServer(DS.set, b.player, "Level", level); E.asServer(PS.refresh, b.player); E.run(0.2); b.hum().Health = b.hum().MaxHealth end
local function spot(id, angle, r) local z = Zones.ById[BOSSES[id]]; return WM.ground(z.Arena.X + math.cos(angle) * r, z.Arena.Y + math.sin(angle) * r, 3) end

-- 1. Số liệu: mỗi trùm từ ba chiêu mới, có chiêu nổi giận, không đòn nào hạ gục người đúng cấp trong một nhịp
for _, id in ORDER do
	local kit = Kits.Kits[id]; check(kit and #kit.Skills >= 3, "đủ chiêu " .. id); local two = false
	for _, s in kit.Skills do two = two or s.Phase == 2; check((s.Cap or Kits.Cap) < 0.6, "đòn không hạ gục ngay " .. id .. "." .. s.Id); check(s.Count ~= nil and s.Hp ~= nil or s.Warn >= 0.9, "báo trước đủ lâu " .. id .. "." .. s.Id) end
	check(two, "có chiêu nổi giận " .. id)
end
-- Hình: hitsIn khớp với covers
local rng = E.base.Random and E.base.Random.new(7) or nil; local function rnd(a, b) return a + math.random() * (b - a) end
local shapes = {
	{ Kind = "circle", Pos = V3.zero, Radius = 12, At = 1 }, { Kind = "ring", Pos = V3.zero, Inner = 14, Radius = 40, At = 1, Last = 2 }, { Kind = "arena", Pos = V3.zero, Radius = 46, Safe = { V3.new(20, 0, 0), V3.new(-20, 0, 9) }, SafeRadius = 8, At = 2 },
	{ Kind = "line", Pos = V3.zero, Dir = V3.new(1, 0, 0), Length = 40, Width = 7, Count = 3, At = 1, Last = 5, Spin = 0.5 }, { Kind = "line", Pos = V3.zero, Dir = V3.new(0, 0, 1), Both = true, Length = 40, Width = 7, At = 1 },
	{ Kind = "cone", Pos = V3.zero, Dir = V3.new(0, 0, -1), Radius = 42, Angle = 0.3, At = 1, Last = 2, Spin = -1 }, { Kind = "cone", Pos = V3.zero, Dir = V3.new(0, 0, -1), Radius = 42, Angle = 0.4, Count = 4, At = 1 },
}
local bad = 0
for _, s in shapes do for _ = 1, 150 do
	local p = V3.new(rnd(-50, 50), 3, rnd(-50, 50)); local first
	for t = s.At, Hazard.ends(s), 0.02 do if Hazard.covers(s, p, t) then first = t; break end end
	local said = Hazard.hitsIn(s, p, 0); if (first == nil) ~= (said == nil) and not (said and said > Hazard.ends(s) - 0.03) or first and said and math.abs(first - said) > 0.05 then bad += 1 end
end end
check(bad <= 4, "giờ trúng khớp hình quét: lệch " .. bad)

-- 2. Hai người trong sân: a có client đầy đủ và né theo Danger, b đứng yên
local a = U.client("An", { id = 951 }); local b = T.bot("Binh", { id = 952 }); local cl = { b }
for i = 1, 1 do cl[i + 1] = T.bot("Dan" .. i, { id = 960 + i }) end
local Danger, Tele, Fx, Net, ER = a.mod("Controllers.Danger"), a.mod("Controllers.Telegraphs"), a.mod("Controllers.BossFx"), T.mod("ReplicatedStorage.Shared.Net"), a.mod("Controllers.EnemyRenderer")
local packs = {}; E.asClient(a.player, function() E.require(E.clientCtx[a.player], E.find("ReplicatedStorage.Shared.Net")).on("BossSkill", function(p) table.insert(packs, { T = E.now, P = p }) end) end)
local function quiet(e) e.NextAttack = 1e12; e.Speed = 0 end
local function asClient(fn, ...) local args, out = { ... }, nil; E.asClient(a.player, function() out = fn(table.unpack(args)) end); return out end
local lastHop, floorY = 0, 0
-- bước né: chạy 20 stud/giây tới Danger.safe, nhảy qua sóng
local function dodge(dt)
	local r = a.root(); local p = r.Position; local wait = asClient(Danger.at, p); local hop = asClient(Danger.hop, p)
	local y = nil
	if hop and hop < 0.22 and E.now - lastHop > 0.7 then lastHop = E.now end
	local air = E.now - lastHop; if air < 0.62 then y = 7.2 * 4 * (air / 0.62) * (1 - air / 0.62) end
	local to = if wait and wait < 1.6 then asClient(Danger.safe, p) else nil
	local q = p; if to then local d = (to - p) * flat; if d.Magnitude > 0.3 then q = p + d.Unit * math.min(20 * dt, d.Magnitude) end end
	local g = WM.height(q.X, q.Z) + 3 + (y or 0); r.CFrame = E.base.CFrame.new(q.X, g, q.Z)
end
local hits = { a = 0, b = 0 }
for _, id in if process.env.SCENE then {} else ORDER do
	local zone = Zones.ById[BOSSES[id]]
	if WS.List[zone.Id] then T.storm(zone.Id) end
	local e = bossOf(id); check(e ~= nil and e.Brain ~= nil and e.Lair ~= nil, "trùm có bộ não " .. id); quiet(e); e.Brain.Next = 1e12
	for _, m in { a, table.unpack(cl) } do set(m, e.Def.Level) end
	E.asServer(ES.damage, e, a.player, 1); a.goto(spot(id, 0.4, 24)); for i, m in cl do m.goto(spot(id, i * 2.1, 12 + i * 8)) end; E.run(1)
	do local phase = not deferred -- bản live thử số của lúc nổi giận, bản deferred thử số thường
		e.Brain.Rage = phase
		for _, skill in Kits.Kits[id].Skills do
			local name = `{id}.{skill.Id}{if phase then "+" else ""}`
			table.clear(packs); for _, m in { a, table.unpack(cl) } do m.hum().Health = m.hum().MaxHealth end
			local before, drops = {}, {}; for i, m in cl do before[i] = m.hum().Health; drops[i] = {} end
			local ahp, ahit, worst = a.hum().Health, 0, 0
			e.Pos = e.Home; e.Part.CFrame = E.base.CFrame.new(e.Home); quiet(e); E.asServer(BS.cast, e, skill); e.Brain.Next = 1e12
			local stop, fired = E.now + 16, false
			local still = {}; for i, m in cl do still[i] = m.root().Position end
			while E.now < stop do
				e.Brain.Next = 1e12; e.NextAttack = 1e12
				E.step(); dodge(E.dt)
				for i, m in cl do local h = m.hum().Health; if h < before[i] - 0.5 then table.insert(drops[i], E.now); worst = math.max(worst, (before[i] - h) / m.hum().MaxHealth); if h < m.hum().MaxHealth * 0.75 then m.hum().Health = m.hum().MaxHealth; h = m.hum().MaxHealth end end; before[i] = h; if (m.root().Position - still[i]).Magnitude > 0.5 then m.goto(still[i]) end end
				local h = a.hum().Health; if h < ahp - 0.5 then ahit += 1; if h < a.hum().MaxHealth * 0.75 then a.hum().Health = a.hum().MaxHealth; h = a.hum().MaxHealth end end; ahp = h
				if not e.Brain.Thread and #BS.Hazards == 0 and #e.Brain.Minions == 0 then if fired then break end; fired = true; E.run(0.2) end
			end
			check(e.Brain.Thread == nil and e.Casting == nil, "chiêu kết thúc " .. name)
			local said, count = false, 0; for _, x in packs do said = said or x.P.Say == skill.Name; count += #(x.P.Shapes or {}) end
			check(said, "có tên chiêu " .. name); if not (skill.Hp and skill.Id ~= "echoes") then check(count > 0, "có báo đòn " .. name) end
			-- người đứng yên trúng đúng lúc và đúng chỗ client được báo
			for i in cl do
				for _, at in if skill.Id == "split" or skill.Id == "risen" then {} else drops[i] do -- thạch con tự đánh, không tính
					local why = false
					for _, x in packs do for _, s in x.P.Shapes or {} do local t = at - x.T; if t > s.At - 0.2 and t < Hazard.ends(s) + 0.35 then if s.Kind == "wave" then why = why or math.abs(((still[i] - s.Pos) * flat).Magnitude - Hazard.front(s, t)) < 9 else for back = -0.05, 0.35, 0.05 do why = why or Hazard.covers(s, still[i], math.min(math.max(t - back, s.At), Hazard.ends(s))) end end end end end
					local note = ""; if not why then for _, x in packs do for _, s in x.P.Shapes or {} do local v = (still[i] - s.Pos) * flat; note ..= string.format(" [%s t=%.2f At=%.2f Last=%.2f cách %.1f lệch %.3f]", s.Kind, at - x.T, s.At, s.Last or 0, v.Magnitude, math.atan2(v.Z, v.X) - Hazard.turn(s, at - x.T)) end end end
					check(why, `đòn trúng ngoài hình báo {name} người {i}{note}`)
				end
				-- và mọi đòn một nhịp phủ lên chỗ đứng đều trúng
				for _, x in packs do for _, s in x.P.Shapes or {} do if (s.Last or 0) == 0 and s.Kind ~= "wave" and Hazard.covers(s, still[i], s.At) and math.abs(s.Pos.Y - still[i].Y) < 12 then
					local got = false; for _, at in drops[i] do got = got or math.abs(at - x.T - s.At) < 0.5 end; check(got, `đứng trong hình mà không trúng {name} người {i}`) end end end
				hits.b += #drops[i] / #cl
			end
			check(worst < 0.62, `một nhịp không quá nặng {name}: {math.floor(worst * 100)}%`)
			hits.a += ahit; if ahit > 1 then print(`  né {name}: trúng {ahit}, người đứng yên trúng {#drops[1]}/{#drops[2]}`) end
			errs(name); if process.env.LOUD then print(name, os.clock() - wall) end
		end
	end
	E.asServer(BS.reset, e); e.Hp = e.MaxHp; e.Part:SetAttribute("Hp", e.MaxHp); for _, m in { a, table.unpack(cl) } do m.goto(WM.ground(20, 60, 3)) end; E.run(1); if WS.List[zone.Id] then E.asServer(WS.finish, zone.Id) end; e.Speed = 10
end
print(`trúng đòn cả sáu trùm: né theo Danger {hits.a}, đứng yên {math.floor(hits.b)}`)
check(process.env.SCENE or process.env.ONLY or hits.b > 10, "đứng yên thì trúng nhiều: " .. hits.b); check(process.env.SCENE or process.env.ONLY or hits.a < hits.b * 0.15, `né được phần lớn: {hits.a} / {hits.b}`)
if not process.env.ONLY and not process.env.SCENE then for _, fx in { "splash", "jelly", "roots", "thorns", "vine", "tomb", "sunbeam", "scarabs", "judgement", "icicle", "shards", "icewall", "zero", "breath", "firebomb", "firetrail", "geyser", "firering", "rift", "blackhole", "implode", "voidray", "horizon" } do check((Fx.Fired[fx] or 0) > 0, "diễn cảnh " .. fx) end end
E.run(3); check(#Tele.Live == 0, "gỡ hết hình báo đòn: " .. #Tele.Live)

-- 3. Hình vẽ khớp số liệu, vòng tròn cũ vẫn chạy
asClient(Tele.draw, { Kind = "circle", Pos = a.root().Position - V3.new(0, 3, 0), Radius = 13, At = 1 }, E.base.Color3.new(1, 0, 0)); E.run(0.2)
local wide = 0; for _, p in Tele.Live[1].Parts do wide = math.max(wide, p.Part.Size.Y) end; check(math.abs(wide - 26) < 0.01, "đĩa báo đúng cỡ: " .. wide); E.run(1.5); check(#Tele.Live == 0, "hết giờ thì gỡ")
local here = a.root().Position; E.asServer(Net.fireAll, "Telegraph", here - V3.new(0, 3, 0), 14, 1.4, E.base.Color3.new(1, 0, 0)); E.run(0.3); check(#Tele.Live == 1 and (asClient(Danger.at, here) or 9) < 1.2, "vòng cũ có trong Danger"); local safe = asClient(Danger.safe, here); check(safe and ((safe - here) * flat).Magnitude > 14, "Danger.safe ra ngoài vòng"); check(asClient(Danger.at, here + V3.new(30, 0, 0)) == nil, "ngoài vòng thì an toàn"); E.run(2); check(asClient(Danger.at, here) == nil, "nổ xong thì hết nguy hiểm")

-- 4. Màn ra mắt
local Scene, M = a.mod("Controllers.BossScene"), a.mod("UI.Manager"); local cam = E.workspace.CurrentCamera; local Cam = E.Enum.CameraType
for _, m in cl do E.leave(m.player) end; b = T.bot("Binh2", { id = 970 })
for _, id in ORDER do
	local zone = Zones.ById[BOSSES[id]]; a.goto(WM.ground(20, 60, 3)); E.run(1)
	for _ = 1, 20 do local h, k = a.hum(), b.hum(); if h and h.Health > 0 and k and k.Health > 0 then break end; E.run(0.5) end -- vừa gục thì chờ hồi sinh
	if WS.List[zone.Id] then T.storm(zone.Id); E.run(3) end -- trồi lên xong hẳn rồi mới thử bước vào
	local e = bossOf(id); if process.env.SCENE then print(id, e.Hp, e.MaxHp, e.EngagedAt, e.Returning, next(e.Damagers)) end; for _, m in { a, b } do set(m, e.Def.Level); m.hum().MaxHealth = 1e7; m.hum().Health = 1e7 end; local n = Scene.Played[id] or 0
	local way = WM.LairFront[zone.Id]; local ang = math.atan2(way.Y, way.X)
	cam.CameraType = Cam.Custom; a.goto(spot(id, ang, zone.Lair.Radius + 14)); E.run(1.5); check((Scene.Played[id] or 0) == n, "ngoài sân thì chưa diễn " .. id)
	a.goto(spot(id, ang, zone.Lair.Radius - 6)); E.run(1.1)
	check(Scene.Played[id] == n + 1 and Scene.Playing ~= nil, `bước vào thì diễn {id}: máy chủ mời {a.events.BossScene or 0} lần, máu {e.Part:GetAttribute("Hp")}/{e.MaxHp}, người {math.floor(a.hum().Health)}, diễn {Scene.Played[id]}/{n + 1}`); check(cam.CameraType == Cam.Scriptable and a.root().Anchored and not M.Hud.Enabled, "máy quay riêng, nhân vật đứng yên, ẩn thanh " .. id); E.run(1.4); check(text(M.Scene):find(e.Def.Name, 1, true) ~= nil, "tên trùm hiện lớn: " .. text(M.Scene))
	local hp = a.hum().Health; E.asServer(function() for _, info in { { Player = a.player, Humanoid = a.hum(), Pos = a.root().Position } } do ES.hurt(e, info, 1e5) end end); check(a.hum().Health == hp, "đang xem thì không mất máu " .. id); check(e.Target ~= a.player, "trùm chưa nhắm người đang xem " .. id)
	E.run(2.4); check(Scene.Playing == nil and cam.CameraType == Cam.Custom and not a.root().Anchored and M.Hud.Enabled, "xong thì trả lại mọi thứ " .. id); check(not BS.inScene(a.player), "máy chủ biết đã xem xong " .. id); check(M.Scene:FindFirstChild("BossTitle") == nil, "gỡ lớp phủ " .. id)
	for _, v in ER.List do if v.Def.Id == id then check(v.Reach == nil, "trả thanh máu trùm " .. id) end end
	-- ra vào ngay: không diễn lại
	a.goto(spot(id, ang, zone.Lair.Radius + 20)); E.run(1); a.goto(spot(id, ang, zone.Lair.Radius - 6)); E.run(1.2); check(Scene.Played[id] == n + 1, "ra vào ngay thì không diễn lại " .. id); errs("màn ra mắt " .. id)
	-- trận đang diễn ra: người vào sau vào thẳng
	E.asServer(ES.damage, e, a.player, e.MaxHp * 0.2); a.goto(spot(id, 0, 20)); b.goto(spot(id, ang, zone.Lair.Radius + 20)); E.run(0.6); local got = b.events.BossScene or 0; b.goto(spot(id, ang, zone.Lair.Radius - 6)); E.run(1); check((b.events.BossScene or 0) == got, "đang đánh dở thì vào thẳng " .. id)
	-- mọi người bỏ đi: trùm về chỗ, hồi đầy, lần vào sau diễn lại
	a.goto(WM.ground(20, 60, 3)); b.goto(WM.ground(24, 60, 3)); if WS.List[zone.Id] then WS.List[zone.Id].End = E.workspace:GetServerTimeNow() + 500 end; E.run(18); e = bossOf(id); check(e and e.Hp < e.MaxHp * 0.9 and not e.Dead, `bỏ đi hoặc gục thì trùm giữ nguyên máu {id}: {e and e.Hp / e.MaxHp}`); if e then e.IdleAt, e.HitAt = E.now - T.cfg("BossSkills").Keep - 1, -1e9 end; E.run(60, nil, function() return bossOf(id).Hp == bossOf(id).MaxHp end); E.run(1); e = bossOf(id); check(e and e.Hp == e.MaxHp and not e.Returning and next(e.Damagers) == nil, `bỏ đi thì trùm hồi đầy {id}: {e and e.Hp / e.MaxHp}`)
	a.goto(spot(id, ang, zone.Lair.Radius - 6)); b.goto(spot(id, ang + 0.1, zone.Lair.Radius - 6)); E.run(1.2); check(Scene.Played[id] == n + 2, "trận mới thì diễn lại " .. id); check((b.events.BossScene or 0) == got + 1, "cả hai người vào cùng lúc đều xem " .. id)
	-- bấm bỏ qua
	asClient(function() Scene.Skip() end); E.run(0.5); check(Scene.Playing == nil and not a.root().Anchored and not BS.inScene(a.player), "bỏ qua được " .. id); errs("luật màn ra mắt " .. id)
	a.goto(WM.ground(20, 60, 3)); b.goto(WM.ground(24, 60, 3)); E.run(0.5); if WS.List[zone.Id] then E.asServer(WS.finish, zone.Id) end; E.run(1)
end

if process.env.ONLY and process.env.ONLY ~= "slimeking" then T.done(); process.exit(0) end
-- 5. Trận thật với vua slime: tự ra chiêu, nổi giận dưới nửa máu, tay sai, hạ gục dọn sạch
local e = bossOf("slimeking"); set(a, 12); a.hum().MaxHealth = 1e7; a.hum().Health = 1e7; a.goto(spot("slimeking", 0.5, 16)); E.run(1); if Scene.Skip then asClient(function() Scene.Skip() end) end; E.run(0.3); E.asServer(ES.damage, e, a.player, 1)
table.clear(packs); for _ = 1, 40 do E.run(1); a.goto(spot("slimeking", 0.5, 16)); a.hum().Health = 1e7 end
local kinds = {}; for _, x in packs do if x.P.Say then kinds[x.P.Say] = true end end; check(T.count(kinds) >= 3, "tự dùng nhiều chiêu: " .. T.count(kinds)); check(not kinds["Bouncing Decree"], "chưa nổi giận thì chưa có chiêu cuối")
E.asServer(ES.damage, e, a.player, e.Hp - e.MaxHp * 0.45); E.run(0.6); check(e.Brain.Rage and e.Part:GetAttribute("Rage") == true, "dưới nửa máu thì nổi giận"); check(text(M.Top):find("The King is boiling", 1, true) ~= nil, "có báo nổi giận: " .. text(M.Top)); table.clear(packs); local first; for _ = 1, 16 do E.run(0.5); a.goto(spot("slimeking", 0.5, 16)); a.hum().Health = 1e7; for _, x in packs do if x.P.Say and not first then first = x.P.Say end end end; check(first == "Bouncing Decree", "chiêu nổi giận ra trước: " .. tostring(first))
local kills = T.data(a).Stats and T.data(a).Stats.Kills; e.Casting = nil; if e.Brain.Thread then pcall(task.cancel, e.Brain.Thread); e.Brain.Thread = nil end; e.Brain.Next = 1e12; E.asServer(BS.cast, e, Kits.ById["slimeking.split"]); e.Brain.Next = 1e12; E.run(1.6); local mob; for _, m in e.Brain.Minions do mob = m.Mob end; check(mob ~= nil, "gọi thạch con"); local xp, coins = T.data(a).Xp, T.data(a).Coins
if mob then E.asServer(ES.damage, mob, a.player, 1e12); E.run(0.5); check(mob.Dead and T.data(a).Xp == xp and T.data(a).Coins == coins, "tay sai không cho thưởng"); check(T.data(a).Stats == nil or T.data(a).Stats.Kills == kills, "tay sai không tính hạ") end
local left = T.count(e.Brain.Minions); check(left >= 2, "còn thạch con: " .. left); local hp0 = e.Hp; E.run(13); check(e.Hp > hp0, "thạch con nhập lại thì trùm hồi máu"); E.asServer(BS.cast, e, Kits.ById["slimeking.bounce"]); E.run(1.5); check(#BS.Hazards > 0, "đang có sóng"); E.asServer(ES.damage, e, a.player, 1e15); E.run(0.5); check(e.Dead and #BS.Hazards == 0 and #e.Brain.Minions == 0, `hạ trùm thì dọn sạch đòn và tay sai: {e.Dead} {e.Hp} {#BS.Hazards} {#e.Brain.Minions}`); E.run(1); check(#Tele.Live == 0, "client cũng gỡ hình"); errs("trận thật")
check(#E.errors == 0, "không lỗi script"); check(#E.warns == 0, "không cảnh báo: " .. tostring(E.warns[1])); T.done()
