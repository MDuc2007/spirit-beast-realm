-- Xuất mô hình (theo nhóm khớp) và bối cảnh từng vùng để dựng ảnh quảng bá.
local T = require("./common"); local E = T.E; local D, isA = E.D, E.isA
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local OUT = "../art/data/"
local function r3(n) return math.floor(n * 1000 + 0.5) / 1000 end
local function g(p, k, def) local ok, v = pcall(function() return p[k] end); if ok and v ~= nil then return v end; return def end
local function shape(p)
	for _, c in D[p].children do if D[c].class == "SpecialMesh" and g(c, "MeshType") == E.Enum.MeshType.Sphere then return 1 end end
	local s = g(p, "Shape"); local n = s and s.Name or "Block"
	return if n == "Ball" then 1 elseif n == "Cylinder" then 2 elseif n == "Wedge" then 3 else 0
end
local function part(p, group)
	local tr = g(p, "Transparency", 0); if tr >= 0.99 then return nil end
	local cf, s, c = p.CFrame, p.Size, p.Color
	local out = { shape(p), g(p, "Material", E.Enum.Material.Plastic).Name, r3(tr), math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
	for _, v in { cf:GetComponents() } do table.insert(out, r3(v)) end
	for _, v in { s.X, s.Y, s.Z } do table.insert(out, r3(v)) end
	if group then table.insert(out, group) end
	return out
end
local modelsOnly = process.args[1] == "models"
if modelsOnly then E.load(process.env.RBXL or "../../build/SpiritBeastRealm.rbxl") else T.boot({}); E.run(1.5) end
if process.args[1] == "models" then
	local function M(n) return T.mod("ReplicatedStorage.Shared.Models." .. n) end
	local HM, GM, EM, PM = M("HeroModels"), M("GearModels"), M("EnemyModels"), M("PetModels")
	local out = { hero = {}, weapon = {}, enemy = {}, pet = {}, egg = {} }
	local function kids(r) local l = {}; for _, x in r.Model:GetChildren() do if x ~= r.Root and isA(D[x].class, "BasePart") then table.insert(l, x) end end; return l end
	for _, h in T.cfg("Heroes").List do for _, w in T.cfg("Weapons").List do local list = {}; for _, p in kids((GM.weapon(w.Id, 0.95, h.Style))) do table.insert(list, part(p, "weapon")) end; out.weapon[w.Id .. ":" .. h.Style] = list end end
	for _, w in T.cfg("Weapons").List do local list = {}; for _, p in kids((GM.weapon(w.Id, 0.95))) do table.insert(list, part(p, "weapon")) end; out.weapon[w.Id] = list end
	local function joints(r)
		local of, piv = {}, {}
		for name, j in r.Joints do piv[name] = { j.Pivot.Position.X, j.Pivot.Position.Y, j.Pivot.Position.Z }; for _, it in j.Welds do of[it.Weld.Part1] = name end end
		local list = {}; for _, p in kids(r) do local q = part(p, of[p] or "body"); if q then table.insert(list, q) end end
		return { parts = list, piv = piv }
	end
	for _, h in T.cfg("Heroes").List do out.hero[h.Id] = joints(HM.rig(h.Id)); out.hero[h.Id].style = h.Style end
	out.item = {}; for _, e in T.cfg("Items").List do out.item[e.Id] = joints(M("ItemModels").rig(e.Id)) end
	out.gear = {}; for id in T.cfg("Gear").SetById do for _, k in T.cfg("Gear").Slots do out.gear[id .. "=" .. k.Id] = joints(GM.gear(id, k.Id)) end end
	for _, e in T.cfg("Enemies").List do local j = joints(EM.rig(e)); j.scale = e.Scale; out.enemy[e.Id] = j end
	for _, p in T.cfg("Pets").List do out.pet[p.Id] = joints(PM.rig(p.Id, 0, 1)) end
	for _, e in T.cfg("Pets").Eggs do out.egg[e.Id] = joints(PM.egg(e, 1)) end
	fs.writeFile(OUT .. "models.json", serde.encode("json", out)); print("mô hình xong")
else
	local WM, Zones = T.WM or T.mod("ReplicatedStorage.Shared.WorldMap"), T.cfg("Zones")
	for _, id in process.args do
		local z = Zones.ById[id]; local cx, cz = 0, 0
		if z then local c = z.Center; cx, cz = c.X, c.Y end
		local list = {}
		for _, x in E.workspace:FindFirstChild("World"):GetDescendants() do
			if isA(D[x].class, "BasePart") and D[x].class ~= "Terrain" and (x.Position - E.base.Vector3.new(cx, x.Position.Y, cz)).Magnitude < (if id == "all" then 9999 else 640) then local q = part(x); if q then table.insert(list, q) end end
		end
		fs.writeFile(OUT .. "env_" .. id .. ".json", serde.encode("json", { dir = if z then { z.Dir.X, z.Dir.Y } else { 0, 1 }, side = if z then { z.Side.X, z.Side.Y } else { -1, 0 }, arena = if z then { z.Arena.X, z.Arena.Y } else { 0, 0 }, parts = list, cx = cx, cz = cz }))
		print(id, #list, "khối")
	end
end
process.exit(0)
