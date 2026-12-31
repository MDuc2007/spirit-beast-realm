-- Chụp khung hình hiệu ứng thành JSON để xem bằng three.js. dùng: fxshot <lab|swings|skills|misc> <hero...>
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, isA, V3, CF = E.D, E.isA, E.base.Vector3, E.base.CFrame
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local OUT = "../view/data/"
-- ===== lab: chạy nhanh, không dựng cả game. fxshot lab <nhân vật...> : 4 chiêu; fxshot lab @tên : hàm trong fxlab.luau (nếu có) =====
-- LV= cấp chiêu, ONLY= lọc tên, TIMES= mốc chụp, SIDE=1 nhìn bên, HILL=1, PHONE=1, LOAD=1 chỉ in số khối và dải sáng cao nhất
local env = process.env
local function r3(n) return math.floor(n * 100 + 0.5) / 100 end
local function comps(cf) local o = {}; for _, v in { cf:GetComponents() } do table.insert(o, math.floor(v * 1000 + 0.5) / 1000) end; return o end
-- mọi Beam đang bật: hai đầu, độ cong, bề rộng, chuỗi màu và độ trong
local function beams()
	local out = {}
	for _, x in E.workspace:FindFirstChild("Terrain"):GetDescendants() do if x.ClassName == "Beam" and x.Enabled and x.Attachment0 and x.Attachment1 then
		local col, tr = {}, {}; for _, k in x.Color.Keypoints do table.insert(col, { r3(k.Time), math.floor(k.Value.R * 255), math.floor(k.Value.G * 255), math.floor(k.Value.B * 255) }) end; for _, k in x.Transparency.Keypoints do table.insert(tr, { r3(k.Time), r3(k.Value) }) end
		if math.max(x.Width0, x.Width1) > 0.01 then table.insert(out, { a = comps(x.Attachment0.WorldCFrame), b = comps(x.Attachment1.WorldCFrame), c0 = r3(x.CurveSize0), c1 = r3(x.CurveSize1), w0 = r3(x.Width0), w1 = r3(x.Width1), col = col, tr = tr, le = x.LightEmission, seg = x.Segments, z = x.ZOffset }) end
	end end
	return out
end
if process.args[1] == "lab" then
	E.dt = 1 / 60; E.load(env.RBXL or "../../build/SpiritBeastRealm.rbxl"); local y0 = 40; local HILL = env.HILL == "1"
	local function height(x, z) return if HILL then y0 + math.sin(x / 7) * 1.6 + math.cos(z / 9) * 1.4 else y0 end; E.ground = height
	E.asServer(function() E.require(E.serverCtx, E.find("ReplicatedStorage.Shared.Net")) end); E.step(1 / 60); local player = E.join("An", { id = 777 }); local ctx = E.clientCtx[player]; local function get(path) return E.require(ctx, E.find(path)) end
	get("ReplicatedStorage.Shared.WorldMap").height = height
	local C = {}; for _, n in { "Pixels", "Effects", "Shapes", "Themes", "SkillFx" } do C[n] = get("StarterPlayer.StarterPlayerScripts.Client.Controllers." .. n) end
	local Heroes, SL, HM = get("ReplicatedStorage.Shared.Config.Heroes"), get("ReplicatedStorage.Shared.Config.SkillLevels"), get("ReplicatedStorage.Shared.Models.HeroModels")
	if env.PHONE == "1" then C.Pixels.Density = 0.6 end
	local field = V3.new(0, y0 + 2.9, 500); local shots, root, EYE, LOOK = {}, nil, V3.new(2.5, 8.5, 17), V3.new(0, 1.5, -8); if env.SIDE == "1" then EYE, LOOK = V3.new(38, 20, 14), V3.new(0, 4, -16) end
	if env.FAR == "1" then EYE, LOOK = V3.new(6, 16, 30), V3.new(0, 4, -12) end
	local function dress(id) E.asClient(player, function() if player.Character then player.Character:Destroy() end; local rig = HM.rig(id, "katana"); local m = rig.Model; m.Name = "An"; root = E.create("Part", "HumanoidRootPart"); root.Size = V3.new(2, 2, 1); root.Transparency = 1; root.Anchored = true; root.CFrame = CF.new(field); root.Parent = m; local at = rig.Root.CFrame; local move = CF.new(field) * at:Inverse(); if rig.Root.Position.Y ~= field.Y then for _, p in m:GetDescendants() do if isA(D[p].class, "BasePart") and p ~= root and not D[p].weld then p.CFrame = move * p.CFrame end end end; m.Parent = E.workspace; player.Character = m; player:SetAttribute("Hero", id); player:SetAttribute("Skin", id) end) end
	local eyeAt; local cam = E.workspace.CurrentCamera
	local function part(p) local tr = p.Transparency or 0; if tr >= 0.98 then return nil end; local cf, s, c = p.CFrame, p.Size, p.Color; if math.abs(cf.Y) > 2000 then return nil end
		local o = { if p.Material == E.Enum.Material.Neon then 1 else 0, r3(tr), math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) }; for _, v in { cf:GetComponents() } do table.insert(o, r3(v)) end; for _, v in { s.X, s.Y, s.Z } do table.insert(o, r3(v)) end; local sh = p.Shape; table.insert(o, if sh == E.Enum.PartType.Ball then 1 elseif sh == E.Enum.PartType.Cylinder then 2 elseif sh == E.Enum.PartType.Wedge then 3 else 0); return o end
	local function snap(label) local list = {}; for _, r in { player.Character, E.workspace.Effects } do for _, x in r:GetDescendants() do if isA(D[x].class, "BasePart") then local q = part(x); if q then table.insert(list, q) end end end end; table.insert(shots, { label = label, parts = list, beams = beams(), eye = { eyeAt.X, eyeAt.Y, eyeAt.Z }, look = { field.X + LOOK.X, field.Y + LOOK.Y, field.Z + LOOK.Z }, y = y0, hill = HILL }) end
	local function on(f, ...) E.asClient(player, f, ...) end
	local peak, bpeak = 0, 0
	local mover
	local function wait(t) local stop = E.now + t - 1e-6; while E.now < stop do E.step(1 / 60); on(function() if mover then mover() end; peak = math.max(peak, (C.Pixels.count())); if C.Pixels.beams then bpeak = math.max(bpeak, (C.Pixels.beams())) end end) end end
	E.follow = nil; cam.CameraType = E.Enum.CameraType.Scriptable; eyeAt = field + EYE; cam.CFrame = CF.lookAt(eyeAt, field + LOOK)
	local TIMES; if env.TIMES then TIMES = {}; for x in string.gmatch(env.TIMES, "[%d%.]+") do table.insert(TIMES, tonumber(x)) end end
	local FOES = { V3.new(-4, 0, -14), V3.new(3, 0, -19), V3.new(-1, 0, -25) }; C.Effects.Find = function(i) return field + FOES[(i - 1) % 3 + 1] end
	for _, id in { table.unpack(process.args, 2) } do
		if string.sub(id, 1, 1) == "@" then
			dress("novice"); local demo = require("./fxlab")[string.sub(id, 2)]; local job = demo({ C = C, V = V3, CF = CF, Color3 = E.base.Color3, Feet = field - V3.new(0, 2.9, 0), At = field, on = on }); local last = 0; on(job.Run)
			for _, t in TIMES or job.Times or { 0.05, 0.12, 0.24, 0.42 } do wait(t - last); last = t; snap(`{id} {t}s`) end; wait(2); continue
		end
		dress(id)
		for slot = 1, 4 do
			local sk = SL.of(id, slot, tonumber(env.LV) or 1); if env.ONLY and not string.find(sk.Name, env.ONLY) then continue end
			local info = {}; for k, v in sk do info[k] = v end; info.Lv = tonumber(env.LV) or 1; info.Hits = info.Hits or 1; info.Targets = if env.MISS then {} else { 1, 2, 3, 1, 2, 3, 1, 2, 3 }; if info.Targets[1] then for i = #info.Targets, (info.Hits or 1) + 1, -1 do info.Targets[i] = nil end end
			mover = nil; peak, bpeak = 0, 0; root.CFrame = CF.new(field); on(C.SkillFx.cast, player, info, field, V3.new(0, 0, -1))
			if info.Pattern == "leap" then local i, range = 0, info.Range; mover = function() i = math.min(33, i + 1); root.CFrame = CF.new(field + V3.new(0, math.sin(i / 33 * math.pi) * 16, -range * i / 33)) end elseif info.Pattern == "dash" then local i = 0; mover = function() i = math.min(12, i + 1); root.CFrame = CF.new(field + V3.new(0, 0, -info.Range * i / 12)) end end
			local dropped, last = C.Pixels.Dropped, 0; for _, t in TIMES or (if sk.Duration and sk.Duration > 1 then { 0.12, 0.4, 0.9, math.min(sk.Duration, 3) + 0.2 } else { 0.12, 0.24, 0.42, 1.1 }) do wait(t - last); last = t; if not env.LOAD then snap(`{id} {sk.Name} [{sk.Pattern}] {t}s`) end end; wait((if sk.Duration then math.min(sk.Duration, 3) + 1 else 1.4) + 1.2)
			local live, _, waiting, sources = 0, 0, 0, 0; on(function() live, _, waiting, sources = C.Pixels.count() end); print(string.format("%-34s khối %3d  dải %2d  mất %d  còn %d/%d/%d", id .. "/" .. sk.Name, peak, bpeak, C.Pixels.Dropped - dropped, live, waiting, sources))
		end
	end
	for _, e in E.errors do print("LỖI", e) end; for i, w in E.warns do if i < 6 then print("CẢNH BÁO", w) end end
	if #shots > 0 then fs.writeFile(OUT .. "lab.json", serde.encode("json", shots)) end; process.exit(0)
end
T.boot({}); local DS, PS, ES, CS = T.svc("DataService"), T.svc("ProgressService"), T.svc("EnemyService"), T.svc("CharacterService")
T.svc("EventService").run = function() return true end
local a = U.client("An", { id = 777 }); local Heroes, Skills, Styles, Enemies, Zones = T.cfg("Heroes"), T.cfg("Skills"), T.cfg("Styles"), T.cfg("Enemies"), T.cfg("Zones")
local C = {} for _, n in { "Pixels", "Effects", "SkillFx", "Motion", "Combat", "EnemyRenderer", "Ambience" } do C[n] = a.mod("Controllers." .. n) end
local function server(f, ...) return E.asServer(f, ...) end
local function on(f) local out; E.asClient(a.player, function() out = table.pack(f()) end); return table.unpack(out, 1, out.n) end
-- mặt đất phẳng để dễ nhìn
-- HILL=1: mặt đất gợn sóng để xem hiệu ứng có bị chìm không. PHONE=1: mật độ hạt của điện thoại
local HILL = env.HILL == "1"
local y0 = 40; local function ground(x, z) return if HILL then y0 + math.sin(x / 7) * 1.6 + math.cos(z / 9) * 1.4 else y0 end; T.WM.height = function(x, z) return ground(x, z) end; a.mod("Controllers.Themes"); E.require(a.ctx, E.find("ReplicatedStorage.Shared.WorldMap")).height = function(x, z) return ground(x, z) end; E.ground = function() return y0 end
if env.PHONE == "1" then C.Pixels.Density = 0.6 end
C.Ambience.Weather = "x"; for _, z in Zones.List do z.Weather = "x" end; for _, z in E.require(a.ctx, E.find("ReplicatedStorage.Shared.Config.Zones")).List do z.Weather = "x" end
server(function() for _, e in table.clone(ES.List) do ES.remove(e) end; DS.set(a.player, "Level", 200); DS.set(a.player, "Weapon", "katana") end)
local field = V3.new(0, y0 + 3, 500)
local PIV = { Waist = V3.new(0, -0.6, 0), Neck = V3.new(0, 1, 0), RightShoulder = V3.new(1, 0.76, 0), RightElbow = V3.new(1.5, 0.05, 0), RightWrist = V3.new(1.5, -0.8, 0), LeftShoulder = V3.new(-1, 0.76, 0), LeftElbow = V3.new(-1.5, 0.05, 0), LeftWrist = V3.new(-1.5, -0.8, 0), RightHip = V3.new(0.5, -0.9, 0), RightKnee = V3.new(0.5, -1.75, 0), RightAnkle = V3.new(0.5, -2.7, 0), LeftHip = V3.new(-0.5, -0.9, 0), LeftKnee = V3.new(-0.5, -1.75, 0), LeftAnkle = V3.new(-0.5, -2.7, 0), Root = V3.new(0, -0.8, 0) }
local function fk(ch)
	local J = {}; for _, x in ch:GetDescendants() do if x.ClassName == "Motor6D" then J[x.Part1] = x end end
	local delta, rest = {}, {}
	local function solve(p) if delta[p] then return delta[p] end; local j = J[p]; if not j then return CF.new() end; local P = CF.new(PIV[j.Name]); delta[p] = solve(j.Part0) * P * j.Transform * P:Inverse(); return delta[p] end
	for p in J do local w = D[p].weld and D[D[p].weld]; if w and w.name == "Motor" then w.rest = w.rest or w.props.C0; w.props.C0 = solve(p) * w.rest end end
	local tool, hand = ch:FindFirstChildOfClass("Tool"), ch:FindFirstChild("RightHand"); local h = tool and tool:FindFirstChild("Handle")
	if h then h.CFrame = hand.CFrame * CF.new(0, -0.15, 0) * E.base.CFrame.Angles(math.rad(-90), 0, 0) * (tool.Grip or CF.new()):Inverse() end
end
local function part(p) local tr = p.Transparency or 0; if tr >= 0.98 then return nil end; local cf, s, c = p.CFrame, p.Size, p.Color; if math.abs(cf.Y) > 2000 then return nil end
	local o = { if p.Material == E.Enum.Material.Neon then 1 else 0, r3(tr), math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) }; for _, v in { cf:GetComponents() } do table.insert(o, r3(v)) end; for _, v in { s.X, s.Y, s.Z } do table.insert(o, r3(v)) end; local sh = p.Shape; table.insert(o, if sh == E.Enum.PartType.Ball then 1 elseif sh == E.Enum.PartType.Cylinder then 2 elseif sh == E.Enum.PartType.Wedge then 3 else 0); return o end
local shots = {}
local function snap(label, eye, look)
	fk(a.player.Character); local list = {}
	for _, root in { a.player.Character, E.workspace.Effects, E.workspace.EnemyViews, E.workspace.PetViews, E.workspace:FindFirstChild("Moon"), E.workspace:FindFirstChild("Loot"), (function() for _, m in E.workspace:GetChildren() do if m.Name:match("^Room_") then return m end end; return nil end)() } do if root then for _, x in root:GetDescendants() do if isA(D[x].class, "BasePart") then local q = part(x); if q then table.insert(list, q) end end end end end
	local at = a.root().Position; table.insert(shots, { label = label, parts = list, eye = { at.X + eye.X, at.Y + eye.Y, at.Z + eye.Z }, look = { at.X + look.X, at.Y + look.Y, at.Z + look.Z }, beams = beams(), y = y0, hill = HILL })
end
local function wait(t) local stop = E.now + t - 1e-6; while E.now < stop do E.step(1 / 60) end end
local function hero(id) server(function() DS.set(a.player, { "Heroes", id }, 5); local lv = tonumber(env.LV); DS.set(a.player, { "SkillLv", id }, if lv then { ["1"] = lv, ["2"] = lv, ["3"] = lv, ["4"] = lv } else {}); DS.set(a.player, "Hero", id); PS.refresh(a.player) end); server(CS.applyHero, a.player); E.run(1); server(CS.equipWeapon, a.player); a.goto(field); a.root().CFrame = CF.lookAt(field, field + V3.new(0, 0, -1)); E.run(1) end
local mode = process.args[1]; local ids = { table.unpack(process.args, 2) }; if #ids == 0 then for _, h in Heroes.List do table.insert(ids, h.Id) end end
local foe; if mode ~= "swings" then for i = 1, 3 do server(function() foe = ES.spawn(Enemies.ByZone.meadow[1], V3.new(-5 + i * 3, y0, 500 - 12 - i * 3), { FloorY = y0 }); foe.BaseHp, foe.MaxHp, foe.Hp = 1e15, 1e15, 1e15; foe.StunUntil = 1e9 end) end; E.run(2) end
if mode == "swings" then
	for _, id in ids do
		hero(id); local st = Styles.ById[Heroes.ById[id].Style]
		for i = 1, #st.Combo do
			E.run(0); on(C.Combat.attack); local g = a.root():FindFirstChild("Glide"); if g then g:Destroy() end
			local iv = 1 / (T.cfg("Weapons").ById.katana.Speed * st.Speed); local ts = { 0.06, 0.13, 0.22 }; local last = 0
			for _, t in ts do wait(t - last); last = t; snap(`{st.Id} {i} {t}s`, V3.new(5, 7, 11), V3.new(0, 0, -3)) end; wait(math.max(0.02, iv - last))
		end
	end
elseif mode == "bossloot" then
	hero(ids[1] or "archer"); E.run(1)
	server(T.mod("ReplicatedStorage.Shared.Net").fire, a.player, "BossLoot", a.root().Position + V3.new(0, 3, -12), "slimeking", { { Kind = "pet", Id = T.cfg("Pets").List[4].Id, Name = "Pet", Rarity = "Legendary" }, { Kind = "weapon", Id = "royaljelly", Rarity = "Rare" }, { Kind = "gear", Set = T.cfg("Gear").Sets[1].Id, Slot = "Head", Name = "Traveler Helmet", Rarity = "Epic" }, { Kind = "item", Id = "gearticket", Amount = 1, Rarity = "Rare" }, { Kind = "item", Id = "stone", Amount = 5, Rarity = "Common" }, { Kind = "item", Id = "hppotion", Amount = 3, Rarity = "Common" } })
	local last = 0; for _, t in { 0.35, 0.8, 1.6, 2.4, 2.8, 3.1 } do wait(t - last); last = t; snap("boss loot " .. t, V3.new(6, 9, 13), V3.new(0, 1, -9)) end
elseif mode == "show" then
	-- ngồi thiền AFK, cột sáng quay trúng, đổi nhân vật, vũ khí phát sáng theo bậc
	hero(ids[1] or "voidking"); a.player:SetAttribute("Afk", true); a.root().Anchored = true; local held = a.player.Character:FindFirstChild("Weapon"); if held then held:Destroy() end; E.run(3); snap("afk trước", V3.new(-3, 1, -9), V3.new(0, 0, 0)); snap("afk bên", V3.new(9, 2, -2), V3.new(0, 0, 0)); a.player:SetAttribute("Afk", nil); a.root().Anchored = false; server(CS.equipWeapon, a.player); E.run(2)
	local fire = T.mod("ReplicatedStorage.Shared.Net").fireAll
	local last = 0; for i = 2, math.max(2, #ids) do server(fire, "Showcase", a.player, "summon", ids[i] or "emperor"); last = 0; for _, t in { 0.4, 0.8, 1.3, 1.9 } do wait(t - last); last = t; snap(`{ids[i] or "emperor"} {t}`, V3.new(16, 12, 38), V3.new(0, 13, 0)) end; E.run(3) end; if #ids > 2 then ids = {}; end
	server(fire, "Showcase", a.player, "hero", ids[1] or "voidking"); last = 0; for _, t in { 0.2, 0.35, 0.6 } do wait(t - last); last = t; snap("đổi nhân vật " .. t, V3.new(8, 6, 13), V3.new(0, 0, 0)) end; E.run(2)
	for _, lv in { 0, 5, 10, 15 } do server(function() DS.set(a.player, { "WeaponLv", T.data(a).Weapon }, lv) end); server(CS.equipWeapon, a.player); E.run(0.5); fk(a.player.Character); wait(1); snap("vũ khí +" .. lv, V3.new(5, 2, -7), V3.new(0, 0, 0)) end
elseif mode == "rooms" then
	-- khiên và vùng nổ của raid; cửa, mũi tên, rương của dungeon
	server(function() for _, e in table.clone(ES.List) do ES.remove(e) end end); hero(ids[1] or "voidking"); local function room() return DS.session(a.player).Room end
	local function foes() local out = {}; for _, e in ES.List do if e.Group and not e.Dead then table.insert(out, e) end end; return out end
	a.call("ModeCreate", "raid", "leviathan"); a.call("ModeStart"); E.run(4); local b = foes()[1]; b.StunUntil = 1e9; E.run(1); snap("raid", V3.new(4, 14, -6), V3.new(0, 6, 64)); server(ES.damage, b, a.player, b.MaxHp * 0.36); E.run(1.2); snap("khiên", V3.new(4, 14, 14), V3.new(0, 10, 64))
	for _, e in foes() do if e ~= b then server(ES.damage, e, a.player, 1e15) end end; E.run(0.3); snap("vỡ khiên", V3.new(4, 14, 14), V3.new(0, 10, 64)); local o = room().Origin; server(function() DS.set(a.player, "Stats", { Power = 1, Vitality = 9e5, Agility = 0, Luck = 0 }); PS.refresh(a.player) end); a.goto(room().Entry + V3.new(0, 3, 0)); E.run(0.3)
	server(T.mod("ReplicatedStorage.Shared.Net").fire, a.player, "Blast", o, 80, { o + V3.new(34, 0.2, -30), o + V3.new(-40, 0.2, 10) }, 15, 3.2, b.Def.C); local last = 0; for _, t in { 0.3, 1.8, 2.9, 3.3, 3.5 } do wait(t - last); last = t; a.goto(room().Entry + V3.new(0, 3, 0)); snap("nổ cả sân " .. t, V3.new(0, 52, 2), V3.new(0, 0, 62)) end
	a.call("ModeLeave"); E.run(5); a.call("ModeCreate", "dungeon", "desert", 1); a.call("ModeStart"); E.run(5.5); snap("dungeon, cửa khoá", V3.new(3, 9, -9), V3.new(0, 2, 30))
	for _ = 1, 40 do for _, e in foes() do server(ES.damage, e, a.player, 1e15) end; if room().Goal then break end; E.run(0.25) end; wait(0.4); local g = room().Goal - a.root().Position; local u = V3.new(g.X, 0, g.Z).Unit; snap("cửa đang mở", u * -9 + V3.new(0, 9, 0), u * 30); wait(1); snap("mũi tên", u * -9 + V3.new(0, 9, 0), u * 30)
	for i = 2, 5 do local cell = room().Layout.Cells[i]; if i > 2 then for _ = 1, 40 do for _, e in foes() do server(ES.damage, e, a.player, 1e15) end; if room().Goal then break end; E.run(0.25) end end; a.goto(room().Goal + V3.new(0, 3, 6)); E.run(3)
		if cell.Kind == "treasure" then a.goto(cell.Center + V3.new(0, 3, -13)); for _, e in foes() do server(ES.damage, e, a.player, 1e15) end; for _ = 1, 30 do if cell.Chest:GetAttribute("Open") then break end; E.step(1 / 60) end; wait(0.12); snap("rương mở 0.1", V3.new(6, 6, -8), V3.new(0, -1, 13)); wait(0.35); snap("rương mở 0.5", V3.new(6, 6, -8), V3.new(0, -1, 13)); break end end
elseif mode == "aim" then
	-- vạch ngắm: các tấm SurfaceGui đổi thành khối mỏng để vẽ được. Mỗi mục: nhân vật, ô chiêu, điểm ngắm, chỗ đặt máy quay
	local function strip(list, cf, x, z, c, tr) local p = E.base.Instance and E.base.Instance.new("Part") or Instance.new("Part"); p.Anchored = true; p.Size = V3.new(x, 0.06, z); p.CFrame = cf; p.Color = c; p.Transparency = tr; p.Material = E.Enum.Material.Neon; p.Parent = E.workspace.Effects; table.insert(list, p) end
	for _, job in { { "novice", 1, V3.new(4, 0, -16) }, { "archer", 2, V3.new(-6, 0, -40) }, { "wizard", 4, V3.new(10, 0, -26) }, { "novice", 2, V3.new(0, 0, -9) } } do
		hero(job[1]); server(function() DS.session(a.player).Skills = {} end); table.clear(C.Combat.Cooldowns); a.goto(field); C.Combat.pointer = function() return field + job[3] end; E.run(0.5); on(function() C.Combat.hold(job[2]) end); wait(0.1); local made = {}
		for _, plate in E.workspace.Reticle:GetChildren() do if plate.Position.Y > -400 then
			local frame, cf, s = plate:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("Frame"), plate.CFrame, plate.Size; local edge = frame:FindFirstChildOfClass("UIStroke"); local w = edge.Thickness / 8 * 1.4
			if frame:FindFirstChildOfClass("UICorner").CornerRadius.Scale > 0 then local r, n = s.X / 2, 48; for i = 1, n do strip(made, cf * E.base.CFrame.Angles(0, i / n * math.pi * 2, 0) * CF.new(0, 0.05, -r), r * 2 * math.pi / n * 1.02, w, edge.Color, edge.Transparency) end
				for i = -7, 7 do local z = i / 7.5 * r; strip(made, cf * CF.new(0, 0, z), 2 * math.sqrt(r * r - z * z), r / 7.5, frame.BackgroundColor3, frame.BackgroundTransparency) end
			else strip(made, cf, s.X, s.Z, frame.BackgroundColor3, frame.BackgroundTransparency); for _, k in { -1, 1 } do strip(made, cf * CF.new(k * s.X / 2, 0.03, 0), w, s.Z, edge.Color, edge.Transparency); strip(made, cf * CF.new(0, 0.03, k * s.Z / 2), s.X, w, edge.Color, edge.Transparency) end end end end
		local sk = Skills.forHero(job[1])[job[2]]; snap(`{sk.Name}: {T.mod("ReplicatedStorage.Shared.Aim").label(sk)}`, V3.new(5, 17, 21), V3.new(0, 0, -13)); for _, p in made do p:Destroy() end; on(C.Combat.cancel)
	end
elseif mode == "skills" then
	-- LV=10 xem ở cấp chiêu khác, ONLY=tên chiêu, TIMES=0.3,0.6 đổi mốc chụp, SIDE=1 nhìn từ bên hông
	local TIMES; if env.TIMES then TIMES = {}; for x in string.gmatch(env.TIMES, "[%d%.]+") do table.insert(TIMES, tonumber(x)) end end
	local EYE, LOOK = V3.new(2.5, 8.5, 17), V3.new(0, 1.5, -8); if env.SIDE == "1" then EYE, LOOK = V3.new(38, 20, 14), V3.new(0, 4, -16) end
	for _, id in ids do
		hero(id)
		for slot, sk in Skills.forHero(id) do
			if env.ONLY and not string.find(sk.Name, env.ONLY) then continue end
			a.goto(field); a.root().CFrame = CF.lookAt(field, field + V3.new(0, 0, -1)); server(function() DS.session(a.player).Skills = {} end); table.clear(C.Combat.Cooldowns); E.run(0.8); on(function() return C.Combat.skill(slot) end)
			local last = 0; for _, t in (if TIMES then TIMES elseif sk.Duration and sk.Duration > 1 then { 0.12, 0.4, 0.9, math.min(sk.Duration, 3) + 0.2 } else { 0.12, 0.24, 0.42, 1.1 }) do wait(t - last); last = t; snap(`{id} {sk.Name} [{sk.Pattern}] {t}s`, EYE, LOOK) end; E.run(if sk.Duration then math.min(sk.Duration, 3) + 1 else 1.4)
		end
	end
else
	hero(ids[1] or "novice")
	on(function() C.Effects.levelUp(a.player) end); local last = 0; for _, t in { 0.2, 0.45, 0.7, 1.1 } do wait(t - last); last = t; snap("level up " .. t, V3.new(12, 9, 16), V3.new(0, 6, 0)) end; E.run(2)
	on(C.Combat.dash); for i = 1, 3 do wait(0.07); snap("dash " .. i, V3.new(16, 7, 8), V3.new(0, 0, 2)) end; E.run(2)
	on(function() C.Effects.telegraph(field + V3.new(0, -3, -14), 18, 1.4, E.base.Color3.fromRGB(255, 80, 60)) end); for _, t in { 0.4, 0.7, 0.4 } do wait(t); snap("telegraph", V3.new(18, 18, 18), V3.new(0, 0, -10)) end; E.run(1.5)
	local boss; for _, d in Enemies.List do if d.Boss and d.Zone == "meadow" then boss = d end end; local b; server(function() b = ES.spawn(boss, V3.new(0, y0, 480), { FloorY = y0 }); b.StunUntil = 1e9 end); for _, t in { 0.5, 0.4, 0.5, 0.5 } do wait(t); snap("boss entrance", V3.new(16, 12, 14), V3.new(0, 4, -18)) end
	server(function() ES.damage(b, a.player, 1e15) end); for _, t in { 0.3, 0.27, 0.2, 0.3 } do wait(t); snap("boss death", V3.new(16, 12, 14), V3.new(0, 4, -18)) end; E.run(1)
	a.goto(field); E.run(0.5); local ids2 = {}; for _, e in ES.List do table.insert(ids2, e.Id) end; for i, k in { "burn", "slow", "stun" } do server(T.mod("ReplicatedStorage.Shared.Net").fireAll, "Status", ids2[i], k, 3) end; wait(0.8); snap("burn slow stun", V3.new(4, 5, -6), V3.new(1, 0, -17)); server(T.mod("ReplicatedStorage.Shared.Net").fireAll, "Status", ids2[1], "mark", 3); wait(0.4); snap("mark", V3.new(4, 5, -6), V3.new(1, 0, -17))
	server(T.mod("ReplicatedStorage.Shared.Net").fire, a.player, "Loot", field + V3.new(0, 0, -8), 5000, 0, 4); wait(0.35); snap("loot", V3.new(8, 6, 8), V3.new(0, 0, -6))
end
for _, e in E.errors do print(e) end
fs.writeFile(OUT .. `{mode}_{table.concat(process.args, "_", 2)}{if env.LV then "_lv" .. env.LV else ""}.json`, serde.encode("json", shots)); print(#shots, "khung"); process.exit(0)
