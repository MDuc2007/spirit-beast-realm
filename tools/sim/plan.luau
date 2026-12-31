-- Vẽ nhanh bố cục thế giới từ WorldMap (không dựng khối): lune run plan.luau rồi python3 plan.py ra ảnh
local T = require("./common"); local E = T.E
E.load(require("@lune/process").env.RBXL or "../../build/SpiritBeastRealm.rbxl")
local WM, Z, X = T.mod("ReplicatedStorage.Shared.WorldMap"), T.cfg("Zones"), T.cfg("Explore")
local V2 = E.base.Vector2
local out = {}
local B, C = WM.Bounds, WM.Cell
local t = os.clock()
table.insert(out, string.format("G %d %d %d %d %d", B.X0, B.Z0, (B.X1 - B.X0) // C, (B.Z1 - B.Z0) // C, C))
for iz = B.Z0 // C, B.Z1 // C - 1 do
	local row = {}
	for ix = B.X0 // C, B.X1 // C - 1 do
		local h = WM.cellHeight(ix, iz)
		local x, z = (ix + 0.5) * C, (iz + 0.5) * C
		table.insert(row, if h <= WM.Void then "." elseif h < WM.WaterLevel - 1 then "~" else math.floor(h) .. ":" .. WM.material(x, z, h).Name)
	end
	table.insert(out, table.concat(row, " "))
end
print("tính độ cao", math.floor((os.clock() - t) * 10) / 10, "giây")
local function seg(kind, s, name) table.insert(out, string.format("%s %.1f %.1f %.1f %.1f %s", kind, s.A.X, s.A.Y, s.B.X, s.B.Y, name)) end
for _, r in WM.Roads do seg("R", r.Line, r.Zone and r.Zone.Id or "hub") end
for _, k in WM.Links do seg("B", k, k.From .. "-" .. k.To); print(string.format("đường nối %s-%s dài %d", k.From, k.To, k.Length)) end
for _, d in WM.Docks do seg("B", { A = d.A, B = d.A + d.Dir * d.Length }, "bến-" .. d.Land); print(string.format("bến %s dài %d", d.Land, d.Length)) end
for _, w in WM.Streams do for _, l in w.Lines do seg("S", l, w.Zone) end end
local spots = {}
for _, m in X.List do table.insert(spots, { m.Zone, m.Id, V2.new(m.X, m.Z), WM.Foot[m.Kind] + 2 }) end
for _, z in Z.List do
	table.insert(spots, { z.Id, "camp", z.Camp, 34 }); table.insert(spots, { z.Id, "market", z.Market, 26 }); table.insert(spots, { z.Id, "arena", z.Arena, z.Lair.Radius })
	table.insert(spots, { z.Id, "gate", WM.dungeonGate(z), 14 })
end
for _, s in spots do
	table.insert(out, string.format("P %.1f %.1f %.1f %s", s[3].X, s[3].Y, s[4], s[2]))
	local shore = WM.inland(s[3].X, s[3].Y)
	if shore < s[4] + 12 then print(string.format("  sát hồ hoặc núi viền: %s/%s còn %d", s[1], s[2], shore - s[4])) end
end
-- khoảng hở giữa đường / cầu và công trình
local function dist(s, p) local d = p - s.A; local k = math.clamp(d:Dot(s.Dir), 0, s.Length); return (p - (s.A + s.Dir * k)).Magnitude end
for _, s in spots do
	for _, r in WM.Roads do
		if (r.Any or r.Zone and r.Zone.Id == s[1]) and s[2] ~= "camp" and s[2] ~= "arena" and s[2] ~= "market" then
			local d = dist(r.Line, s[3]) - s[4]
			if d < 12 then print(string.format("  đường gần %s/%s: hở %.0f", s[1], s[2], d)) end
		end
	end
end
for _, w in WM.Streams do for _, l in w.Lines do
	for _, r in WM.Roads do if r.Any or r.Zone and r.Zone.Id == w.Zone then
		for k = 0, l.Length, 6 do local p = l.A + l.Dir * k; local d = dist(r.Line, p) - w.Width; if d < 12 then print(string.format("  đường %s gần sông: hở %.0f ở %d,%d", w.Zone, d, p.X, p.Y)) break end end
	end end
end end
for _, i in WM.Outcrops do
	table.insert(out, string.format("P %d %d %d %s", i.X, i.Z, 20, i.Kind))
	local shore, _, id = WM.inland(i.X, i.Z)
	if shore < 40 then print(string.format("  cảnh lẻ %s %d,%d sát hồ hoặc núi (%s): %d", i.Kind, i.X, i.Z, id, shore)) end
	for _, r in WM.Roads do local d = dist(r.Line, V2.new(i.X, i.Z)); if d < 45 then print(string.format("  cảnh lẻ %s %d,%d gần đường: %d", i.Kind, i.X, i.Z, d)) end end
end
for i, a in WM.Lakes do
	table.insert(out, string.format("P %d %d %d hồ", a.X, a.Z, a.R))
	for _, r in WM.Roads do local d = dist(r.Line, V2.new(a.X, a.Z)) - a.R; if d < 30 then print(string.format("  hồ %s %d,%d gần đường %s: %d", a.Land or "cửa sông", a.X, a.Z, if r.Any then "nối" else r.Zone and r.Zone.Id or "hub", d)) end end
	for _, s in spots do local d = (V2.new(a.X, a.Z) - s[3]).Magnitude - a.R - s[4]; if d < 30 then print(string.format("  hồ %s gần %s/%s: %d", a.Land or "cửa sông", s[1], s[2], d)) end end
	for j, b in WM.Lakes do if j > i then local d = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) - a.R - b.R; if d < 20 then print(string.format("  hai hồ sát nhau %d,%d: %d", a.X, a.Z, d)) end end end
end
require("@lune/fs").writeFile("out_plan.txt", table.concat(out, "\n"))
