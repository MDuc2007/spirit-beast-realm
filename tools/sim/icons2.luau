-- Vẽ bảng biểu tượng mượt (src/client/UI/Icons) để xem thử:  RBXL=<file> ../bin/lune run icons2.luau [mã...]  rồi  cd ../view && node shot.mjs icons2
local T = require("./common")
local E = T.E
local D = E.D
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
E.load(process.env.RBXL)
local Icons = E.require(E.serverCtx, E.find("StarterPlayer.StarterPlayerScripts.Client.UI.Icons"))
local Old = E.require(E.serverCtx, E.find("ReplicatedStorage.Shared.Models.IconModels")).Icons
local Items = E.require(E.serverCtx, E.find("ReplicatedStorage.Shared.Config.Items"))
local C3 = E.base.Color3
for id in Old do if not Icons.has(id) then print("THIẾU", id) end end
for id in Items.ById do if not Icons.has("item/" .. id) then print("THIẾU item/" .. id) end end
local function hex(c) return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) } end
local count = 0
local function icon(id, x, y, size, tint)
	local root = E.base.Instance.new("Frame")
	Icons.draw(root, id, tint)
	local out = { c = "Frame", n = id, x = x, y = y, w = size, h = size, z = 2, bg = { 0, 0, 0 }, ba = 0, rot = 0, k = {} }
	count = 0
	for _, f in root:GetChildren() do
		count += 1
		local p, s = f.Position, f.Size
		local w, h = s.X.Scale * size, s.Y.Scale * size
		local n: any = { c = "Frame", n = "I", x = p.X.Scale * size - w / 2, y = p.Y.Scale * size - h / 2, w = w, h = h, z = f.ZIndex, bg = hex(f.BackgroundColor3), ba = 1 - (f.BackgroundTransparency or 0), rot = f.Rotation, k = {} }
		for _, c in f:GetChildren() do
			if D[c].class == "UICorner" then n.r = c.CornerRadius.Scale * math.min(w, h)
			elseif D[c].class == "UIGradient" then local g = {}; for _, k in c.Color.Keypoints do table.insert(g, { k.Time, hex(k.Value) }) end; n.g = { g, c.Rotation } end
		end
		table.insert(out.k, n)
	end
	return out
end
local PATTERN = { wave = 1, nova = 1, rain = 1, beam = 1, buff = 1, heal = 1, dash = 1, leap = 1, vortex = 1, zone = 1, volley = 1, chain = 1, orbit = 1, guard = 1, cone = 1, fissure = 1, boomerang = 1, flurry = 1, turret = 1 }
local t0 = os.clock(); for _, id in Icons.list() do local r = E.base.Instance.new("Frame"); Icons.draw(r, id) end; print("vẽ hết một lượt", os.clock() - t0)
local names = if #process.args > 0 then process.args else Icons.list()
local kids, sum, most, worst = {}, 0, 0, ""
local COLS = 11
for i, id in names do
	local x, y = 14 + (i - 1) % COLS * 126, 10 + (i - 1) // COLS * 160
	table.insert(kids, { c = "Frame", n = "p", x = x, y = y, w = 118, h = 154, z = 1, bg = { 38, 34, 68 }, ba = 1, r = 10, rot = 0, k = {} })
	table.insert(kids, icon(id, x + 4, y + 4, 92)); sum += count
	if count > 55 then print("nhiều khung:", id, count) end
	if count > most then most, worst = count, id end
	table.insert(kids, { c = "TextLabel", n = "t", x = x, y = y + 137, w = 118, h = 14, z = 3, bg = { 0, 0, 0 }, ba = 0, rot = 0, k = {}, t = `{id} {count}`, ts = 11, tc = { 255, 255, 255 }, ta = 1, ax = "Center", ay = "Center" })
	table.insert(kids, icon(id, x + 84, y + 103, 28))
	table.insert(kids, { c = "Frame", n = "b", x = x + 4, y = y + 101, w = 36, h = 34, z = 1, bg = { 240, 236, 226 }, ba = 1, r = 6, rot = 0, k = {} })
	table.insert(kids, icon(id, x + 6, y + 102, 32))
	table.insert(kids, icon(id, x + 46, y + 102, 32, if PATTERN[id] then C3.fromRGB(255, 96, 60) else nil))
end
print(#names, "biểu tượng, trung bình", string.format("%.1f", sum / #names), "khung, nhiều nhất", most, worst)
fs.writeFile("../view/data/icons2.json", serde.encode("json", { w = 1400, h = math.ceil(#names / COLS) * 160 + 16, ui = { { n = "x", o = 1, k = kids } } }))
