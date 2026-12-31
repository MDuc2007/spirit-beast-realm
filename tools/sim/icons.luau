-- vẽ bảng biểu tượng để xem thử
local T = require("./common")
local E = T.E
local D, isA = E.D, E.isA
local fs, serde = require("@lune/fs"), require("@lune/serde")
E.load(require("@lune/process").env.RBXL)
local Icons = E.require(E.serverCtx, E.find("ReplicatedStorage.Shared.Models.IconModels"))
local V3, CF = E.base.Vector3, E.base.CFrame
local kids, i, total = {}, 0, 0
local names = {}
for id in Icons.Icons do table.insert(names, id) end
table.sort(names)
for _, id in names do
	local tint = if not Icons.Icons[id].Ink then E.base.Color3.fromRGB(90, 214, 255) else nil
	local rig = Icons.rig(id, tint)
	local parts = {}
	for _, p in rig.Model:GetDescendants() do if isA(D[p].class, "BasePart") and (D[p].props.Transparency or 0) < 0.99 then
		local cf, s = p.CFrame, p.Size
		local out = { 0, p.Material.Name, 0, math.floor(p.Color.R * 255), math.floor(p.Color.G * 255), math.floor(p.Color.B * 255) }
		for _, v in { cf:GetComponents() } do table.insert(out, v) end
		for _, v in { s.X, s.Y, s.Z } do table.insert(out, v) end
		table.insert(parts, out) end end
	total += #parts
	local cf, size = rig.Model:GetBoundingBox()
	local ext = math.max(size.X, size.Y)
	local ang = 0.3
	local dir = V3.new(math.sin(ang), 0.16, -math.cos(ang)).Unit
	local cam = CF.lookAt(cf.Position + dir * (ext / 2 / math.tan(math.rad(15)) * 1.08), cf.Position)
	local x, y = 20 + (i % 10) * 124, 14 + (i // 10) * 132
	table.insert(kids, { c = "ViewportFrame", n = id, x = x, y = y, w = 100, h = 100, z = 1, bg = { 30, 26, 52 }, ba = 1, r = 8, rot = 0, k = {}, vp = { parts = parts, cam = { cam:GetComponents() }, fov = 30 } })
	table.insert(kids, { c = "TextLabel", n = "t", x = x, y = y + 102, w = 100, h = 18, z = 1, bg = { 0, 0, 0 }, ba = 0, rot = 0, k = {}, t = `{id} {#parts}`, ts = 13, tc = { 255, 255, 255 }, ta = 1, ax = "Center", ay = "Center" })
	table.insert(kids, { c = "ViewportFrame", n = id, x = x + 78, y = y + 78, w = 24, h = 24, z = 1, bg = { 60, 52, 92 }, ba = 1, rot = 0, k = {}, vp = { parts = parts, cam = { cam:GetComponents() }, fov = 30 } })
	i += 1
end
print(#names, "biểu tượng, trung bình", total / #names, "khối")
fs.writeFile("../view/data/icons.json", serde.encode("json", { w = 1270, h = 700, ui = { { n = "x", o = 1, k = kids } } }))
