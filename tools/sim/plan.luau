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
		table.insert(row, if h < WM.WaterLevel - 1 then "." else math.floor(h) .. ":" .. WM.material(x, z, h).Name)
	end
	table.insert(out, table.concat(row, " "))
end
print("tính độ cao", math.floor((os.clock() - t) * 10) / 10, "giây")
local function seg(kind, s, name) table.insert(out, string.format("%s %.1f %.1f %.1f %.1f %s", kind, s.A.X, s.A.Y, s.B.X, s.B.Y, name)) end
for _, r in WM.Roads do seg("R", r.Line, r.Zone and r.Zone.Id or "hub") end
for _, b in WM.Bridges do seg("B", b, b.From .. "-" .. b.To); print(string.format("cầu %s-%s dài %d", b.From, b.To, b.Length)) end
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
	if shore < s[4] + 12 then print(string.format("  sát biển: %s/%s còn %d", s[1], s[2], shore - s[4])) end
end
-- khoảng hở giữa đường / cầu và công trình
local function dist(s, p) local d = p - s.A; local k = math.clamp(d:Dot(s.Dir), 0, s.Length); return (p - (s.A + s.Dir * k)).Magnitude end
for _, s in spots do
	for _, r in WM.Roads do
		if r.Zone and r.Zone.Id == s[1] and s[2] ~= "camp" and s[2] ~= "arena" and s[2] ~= "market" then
			local d = dist(r.Line, s[3]) - s[4]
			if d < 12 then print(string.format("  đường gần %s/%s: hở %.0f", s[1], s[2], d)) end
		end
	end
	for _, b in WM.Bridges do local d = dist(b, s[3]) - s[4]; if d < 14 then print(string.format("  cầu %s-%s gần %s/%s: hở %.0f", b.From, b.To, s[1], s[2], d)) end end
end
for _, w in WM.Streams do for _, l in w.Lines do
	for _, r in WM.Roads do if r.Zone and r.Zone.Id == w.Zone then
		for k = 0, l.Length, 6 do local p = l.A + l.Dir * k; local d = dist(r.Line, p) - w.Width; if d < 12 then print(string.format("  đường %s gần sông: hở %.0f ở %d,%d", w.Zone, d, p.X, p.Y)) break end end
	end end
	for _, b in WM.Bridges do for k = 0, l.Length, 6 do local p = l.A + l.Dir * k; if dist(b, p) < w.Width + 12 then print(string.format("  cầu %s-%s gần sông %s ở %d,%d", b.From, b.To, w.Zone, p.X, p.Y)) break end end end
end end
for _, i in WM.Islets do
	table.insert(out, string.format("P %d %d %d %s", i.X, i.Z, if i.Kind == "arch" then 22 else 20, i.Kind))
	local shore, _, id = WM.inland(i.X, i.Z)
	if shore > -58 then print(string.format("  đảo hoang %s %d,%d sát %s: %d", i.Kind, i.X, i.Z, id or "?", shore)) end
	for _, b in WM.Bridges do local d = dist(b, V2.new(i.X, i.Z)); if d < 55 then print(string.format("  đảo hoang %s %d,%d gần cầu %s-%s: %d", i.Kind, i.X, i.Z, b.From, b.To, d)) end end
end
for i, a in WM.Bridges do for j, b in WM.Bridges do if j > i then
	for k = 0, a.Length, 6 do local p = a.A + a.Dir * k; if dist(b, p) < 26 then print(string.format("  hai cầu %s-%s và %s-%s chạm nhau ở %d,%d", a.From, a.To, b.From, b.To, p.X, p.Y)) break end end
end end end
require("@lune/fs").writeFile("out_plan.txt", table.concat(out, "\n"))
