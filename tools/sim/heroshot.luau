-- Xuất nhân vật để xem: mô hình trưng bày (<id>), người thật đứng yên (<id>@av), đang chạy (<id>@run), chân kia (<id>@run2), mang cánh trang bị (<id>@wing)
-- dùng: RBXL=... ../bin/lune run heroshot.luau [id...]   rồi cd ../art && node shot.mjs 'zoom~hero~novice,novice@av~2'
local E = require("./engine"); local D, isA = E.D, E.isA
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
E.load(process.env.RBXL or "../../build/SpiritBeastRealm.rbxl")
local function mod(p) return E.require(E.serverCtx, E.find("ReplicatedStorage.Shared." .. p)) end
local HM, GM, Heroes, Weapons = mod("Models.HeroModels"), mod("Models.GearModels"), mod("Config.Heroes"), mod("Config.Weapons")
local V3, CF, I = E.base.Vector3, E.base.CFrame, E.base.Instance
local function r3(n) return math.floor(n * 1000 + 0.5) / 1000 end
local function part(p, group)
	if (p.Transparency or 0) >= 0.99 then return nil end
	local cf, s, c = p.CFrame, p.Size, p.Color
	local out = { 0, p.Material and p.Material.Name or "Plastic", r3(p.Transparency or 0), math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
	for _, v in { cf:GetComponents() } do table.insert(out, r3(v)) end
	for _, v in { s.X, s.Y, s.Z } do table.insert(out, r3(v)) end
	table.insert(out, group or "body"); return out
end
local BODY = { { "UpperTorso", 2, 1.6, 1, 0, 0.2 }, { "LowerTorso", 2, 0.4, 1, 0, -0.8 }, { "Head", 1.2, 1.2, 1.2, 0, 1.6 },
	{ "LeftUpperArm", 1, 1.17, 1, -1.5, 0.4 }, { "LeftLowerArm", 1, 1.05, 1, -1.5, -0.3 }, { "LeftHand", 1, 0.3, 1, -1.5, -0.95 }, { "RightUpperArm", 1, 1.17, 1, 1.5, 0.4 }, { "RightLowerArm", 1, 1.05, 1, 1.5, -0.3 }, { "RightHand", 1, 0.3, 1, 1.5, -0.95 },
	{ "LeftUpperLeg", 1, 1.2, 1, -0.5, -1.3 }, { "LeftLowerLeg", 1, 1.2, 1, -0.5, -2.1 }, { "LeftFoot", 1, 0.3, 1, -0.5, -2.85 }, { "RightUpperLeg", 1, 1.2, 1, 0.5, -1.3 }, { "RightLowerLeg", 1, 1.2, 1, 0.5, -2.1 }, { "RightFoot", 1, 0.3, 1, 0.5, -2.85 } }
local PIV = { UpperTorso = { nil, 0, -0.6 }, Head = { "UpperTorso", 0, 1 }, UpperArm = { "UpperTorso", 1.5, 0.76 }, LowerArm = { "UpperArm", 1.5, 0.05 }, Hand = { "LowerArm", 1.5, -0.8 }, UpperLeg = { nil, 0.5, -0.9 }, LowerLeg = { "UpperLeg", 0.5, -1.75 }, Foot = { "LowerLeg", 0.5, -2.7 } }
local RUN = { UpperTorso = { -10, 8, 0 }, Head = { 4, -6, 0 }, RightUpperArm = { 50 }, RightLowerArm = { 45 }, LeftUpperArm = { -42 }, LeftLowerArm = { 30 }, RightUpperLeg = { -32 }, RightLowerLeg = { -28 }, LeftUpperLeg = { 48 }, LeftLowerLeg = { -52 } }
local RUN2 = {}; for k, v in RUN do RUN2[(k:gsub("Left", "?"):gsub("Right", "Left"):gsub("?", "Right"))] = v end
local REAL = if fs.isFile("data/cloth.json") then serde.decode("json", fs.readFile("data/cloth.json")) else {} -- góc thật do clothshot.luau ghi
local CLOTH = { Cape = -38, Cape2 = -14, Scarf = -55, Scarf2 = -14, ScarfB = -45, ScarfB2 = -14, Hair = -26, Hair2 = -12, HairL = -28, HairR = -28, HairL2 = -10, HairR2 = -10, TailL = -34, TailR = -34, Tail = -20, Front = 26, Veil = -20 }
local function avatar(id, pose, back, weapon)
	local h = Heroes.ById[id]; local ch = I.new("Model"); ch.Name = "Av"; ch.Parent = E.workspace
	local made, rest = {}, {}
	for _, d in BODY do local p = I.new("Part"); p.Name = d[1]; p.Size = V3.new(d[2], d[3], d[4]); p.CFrame = CF.new(d[5], d[6], 0); p.Anchored = true; p.Color = if d[1]:find("Leg") or d[1]:find("Foot") then h.Pants elseif d[1] == "Head" then h.Skin else h.Shirt; p.Material = E.Enum.Material.SmoothPlastic; p.Parent = ch; made[d[1]] = p; rest[p] = p.CFrame end
	HM.dress(ch, id, back, weapon)
	if pose then
		local done = {}
		local function solve(name)
			if done[name] then return done[name] end
			local side = name:match("^Left") or name:match("^Right") or ""; local base = name:sub(#side + 1); local q = PIV[base]; local out = CF.new()
			if q then local s = if side == "Left" then -1 else 1; local up = if q[1] then solve(if PIV[q[1]] and (q[1]:find("Arm") or q[1]:find("Leg")) then side .. q[1] else q[1]) else CF.new(); local P = CF.new(q[2] * s, q[3], 0); local r = pose[name] or { 0 }; out = up * P * E.base.CFrame.Angles(math.rad(r[1] or 0), math.rad(r[2] or 0), math.rad(r[3] or 0)) * P:Inverse() end
			done[name] = out; return out
		end
		for name, p in made do p.CFrame = solve(name) * rest[p] end
		for _, x in ch.Costume:GetDescendants() do local n = x:GetAttribute("Cloth"); local real = n and REAL[id] and REAL[id].run[n]; if n and (real or CLOTH[n]) then for _, w in x:GetChildren() do if D[w].class == "Weld" then w.C0 = if real then CF.new(table.unpack(real)) else x:GetAttribute("Rest") * E.base.CFrame.Angles(math.rad(CLOTH[n]), 0, 0) end end end end
	end
	local list = {}; for _, x in ch:GetDescendants() do if isA(D[x].class, "BasePart") then local q = part(x); if q then q[8] += 3; table.insert(list, q) end end end
	local count, invisible = 0, 0; for _, x in ch.Costume:GetDescendants() do if isA(D[x].class, "BasePart") then if x.Transparency >= 1 then invisible += 1 else count += 1 end end end
	ch:Destroy(); return { parts = list, piv = {}, count = count, invisible = invisible }
end
local path = "../art/data/models.json"; local all = serde.decode("json", fs.readFile(path)); local ids = process.args; if #ids == 0 then ids = {}; for _, h in Heroes.List do table.insert(ids, h.Id) end end
for _, id in ids do
	local r = HM.rig(id); local of, piv = {}, {}
	for name, j in r.Joints do piv[name] = { j.Pivot.Position.X, j.Pivot.Position.Y, j.Pivot.Position.Z }; for _, it in j.Welds do of[it.Weld.Part1] = name end end
	local list = {}; for _, p in r.Model:GetChildren() do if p ~= r.Root and isA(D[p].class, "BasePart") then local q = part(p, of[p]); if q then table.insert(list, q) end end end
	all.hero[id] = { parts = list, piv = piv, style = Heroes.ById[id].Style }
	local av = avatar(id); all.hero[id .. "@av"] = av; all.hero[id .. "@run"] = avatar(id, RUN); all.hero[id .. "@run2"] = avatar(id, RUN2); all.hero[id .. "@wing"] = avatar(id, nil, "frostlord")
	print(`{id}: trưng bày {#list} khối, avatar {av.count} khối hiện + {av.invisible} khối ẩn`)
end
fs.writeFile(path, serde.encode("json", all)); process.exit(0)
