--!native
--[[
	Thế giới mở, một khối đất liền không có biển: thị trấn ở góc đông nam, sáu vùng quái trải chéo lên tây bắc, giữa các vùng
	là đất hoang đi bộ được, mang phong cảnh của vùng gần nhất. Dãy núi viền quanh thế giới (BORDER). Mỗi vùng có một hồ lớn với bến câu.
	Rìa mỗi vùng lồi lõm theo Zones.Coast, đường mòn quanh co theo Zones.Trail và LINKS.
	Mặt đất làm từ ô vuông CELL stud, cao thấp theo từng bậc 1 stud nên trông như pixel.
	Hàm xác định (deterministic): server dựng khối, client/AI tra độ cao, không cần raycast.
]]
local Explore = require(script.Parent.Config.Explore)
local Zones = require(script.Parent.Config.Zones)

local WorldMap = {}

WorldMap.Base = 20
WorldMap.WaterLevel = 12
WorldMap.Void = 2 -- ô có độ cao này nằm ngoài dãy núi viền, không dựng gì
WorldMap.LakeBed = 5
WorldMap.HubLand = 166 -- bán kính phần đất chính của thị trấn
local G, SHIFT = Zones.Grow, Zones.Shift
local SX, SZ = SHIFT.X, SHIFT.Y
WorldMap.Cell = 8 * G -- bội số của 4 để khớp lưới nước của Terrain
do
	local low, high = Zones.at(-2560, -3328), Zones.at(448, 448)
	WorldMap.Bounds = { X0 = low.X, X1 = high.X, Z0 = low.Y, Z1 = high.Y } -- khung chứa mọi vùng đất, bội số của Cell
end

local noise, sqrt, abs, clamp, floor, min, max = math.noise, math.sqrt, math.abs, math.clamp, math.floor, math.min, math.max
local BASE, VOID, BED, CELL = WorldMap.Base, WorldMap.Void, WorldMap.LakeBed, WorldMap.Cell
local PLAIN = 40 -- khoảng thoải xuống nước tính từ mép hồ

-- Nhiễu theo khung gốc, wave = bước sóng: phóng to thế giới thì đồi núi, bờ biển phóng theo
local function grain(x: number, z: number, wave: number, seed: number): number
	return noise((x - SX) / G / wave, (z - SZ) / G / wave, seed)
end

local function smooth(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local volcano = Zones.place(Zones.ById.volcano, 230, 0)
WorldMap.VolcanoPeak = volcano
local PX, PZ = volcano.X, volcano.Y

-- ===== Các vùng đất =====
-- Ốc đảo nhỏ giữa đất hoang, mang phong cảnh của vùng Zone nhưng không có quái
WorldMap.Isles = {
	{ Id = "cove", Zone = "meadow", X = 120, Z = -590, R = 66, Chest = { -10, -30 }, Name = "Smuggler's Cove" },
	{ Id = "frost", Zone = "snow", X = -1190, Z = -1660, R = 62, Chest = { 2, -36 }, Name = "Frostbite Hollow" },
}
-- Cảnh lẻ giữa đất hoang. Chest = giấu một rương của vùng đó
WorldMap.Outcrops = {
	{ Kind = "grove", X = -760, Z = -345, Chest = "forest" }, { Kind = "palm", X = -1330, Z = -250, Chest = "desert" },
	{ Kind = "ember", X = -1640, Z = -620, Chest = "volcano" }, { Kind = "gem", X = -1840, Z = -1640, Chest = "crystal" },
	{ Kind = "grove", X = -170, Z = -345 }, { Kind = "arch", X = -960, Z = 90 }, { Kind = "arch", X = -690, Z = -960 },
	{ Kind = "iceberg", X = -400, Z = -1330 }, { Kind = "iceberg", X = -640, Z = -1580 }, { Kind = "grove", X = -20, Z = -880 },
	{ Kind = "grove", X = 130, Z = -300 }, { Kind = "palm", X = -330, Z = 210 }, { Kind = "arch", X = 120, Z = -430 },
	{ Kind = "ember", X = -1760, Z = -1260 }, { Kind = "gem", X = -1210, Z = -2080 }, { Kind = "iceberg", X = -1330, Z = -1420 },
	{ Kind = "grave", X = -1240, Z = -2290, Chest = "swamp" }, { Kind = "torii", X = -470, Z = -1790, Chest = "sakura" },
	{ Kind = "rod", X = 130, Z = -2420, Chest = "thunder" }, { Kind = "halo", X = -520, Z = -3080, Chest = "sky" },
	{ Kind = "torii", X = -60, Z = -1660 }, { Kind = "grave", X = -940, Z = -1850 }, { Kind = "rod", X = -420, Z = -2560 }, { Kind = "halo", X = -1240, Z = -2700 },
	{ Kind = "palm", X = -1480, Z = -330 }, { Kind = "arch", X = -1450, Z = -1080 },
}
for _, list in { WorldMap.Isles, WorldMap.Outcrops } :: { any } do
	for _, spot in list do
		local at = Zones.at(spot.X, spot.Z)
		spot.X, spot.Z = at.X, at.Y
	end
end
-- Mỗi vùng đất: tâm X, Z và bán kính rìa đất theo từng hướng 5 độ
local STEPS = 72
WorldMap.Lands = {} :: { any }
local landById: { [string]: any } = {}
local function land(id: string, zone, x: number, z: number, sway: number, k: number, edge: (number) -> number)
	local shore, far = {}, 0
	for i = 0, STEPS do
		shore[i] = edge(i % STEPS / STEPS * 2 * math.pi)
		far = max(far, shore[i])
	end
	local l = { Id = id, Zone = zone, X = x, Z = z, Shore = shore, Far = far, Sway = sway, K = k }
	table.insert(WorldMap.Lands, l)
	landById[id] = l
end
-- nối mượt giữa 12 hệ số bờ biển
local function coast(list: { number }, a: number): number
	local t = a / (math.pi / 6)
	local i = floor(t)
	return lerp(list[i % 12 + 1], list[(i + 1) % 12 + 1], smooth(0, 1, t - i))
end
-- thị trấn
land("hub", nil, 0, 0, 0.5, 1, function(a)
	return WorldMap.HubLand * coast({ 1.02, 1.14, 1.5, 1.16, 1.06, 1.12, 1, 1.02, 1.14, 1, 1.34, 1.08 }, a)
end)
for _, zone in Zones.List do
	land(zone.Id, zone, zone.X, zone.Z, 1, G, function(a)
		local d = Vector2.new(math.cos(a), math.sin(a))
		return coast(zone.Coast, a) / sqrt((d:Dot(zone.Dir) / zone.Long) ^ 2 + (d:Dot(zone.Side) / zone.Wide) ^ 2)
	end)
end
for i, isle in WorldMap.Isles do
	land(isle.Id, Zones.ById[isle.Zone], isle.X, isle.Z, 0.6, 1, function(a)
		return isle.R * (1 + 0.12 * math.cos(3 * a + i) + 0.08 * math.cos(2 * a + i * 2))
	end)
end

-- Segment: { A, B (Vector2), Length, Dir }
local function segment(a: Vector2, b: Vector2)
	local dir = (b - a).Unit
	-- các số lẻ ở sau để tính nhanh, không phải đọc qua Vector2
	return {
		A = a, B = b, Length = (b - a).Magnitude, Dir = dir, AX = a.X, AZ = a.Y, DX = dir.X, DZ = dir.Y,
		X0 = min(a.X, b.X), X1 = max(a.X, b.X), Z0 = min(a.Y, b.Y), Z1 = max(a.Y, b.Y),
	}
end

-- Điểm (x, z) có thể nằm cách đoạn thẳng dưới r stud không (loại nhanh bằng khung bao)
local function close(s, x: number, z: number, r: number): boolean
	return x > s.X0 - r and x < s.X1 + r and z > s.Z0 - r and z < s.Z1 + r
end

-- Khoảng cách tới đoạn thẳng và vị trí dọc theo đoạn (stud, chưa kẹp)
local function along(s, x: number, z: number): (number, number)
	local dx, dz, ux, uz = x - s.AX, z - s.AZ, s.DX, s.DZ
	local t = dx * ux + dz * uz
	local c = clamp(t, 0, s.Length)
	return sqrt((dx - ux * c) ^ 2 + (dz - uz * c) ^ 2), t
end

-- Khoảng cách từ rìa của riêng một vùng đất vào trong, theo khung gốc (chia cho K của vùng đất)
local function depthIn(l, x: number, z: number): number
	local dx, dz = x - l.X, z - l.Z
	local t = math.atan2(dz, dx) / (2 * math.pi) % 1 * STEPS
	local i = floor(t)
	return (lerp(l.Shore[i % STEPS], l.Shore[i % STEPS + 1], t - i) - sqrt(dx * dx + dz * dz)) / l.K
end

-- ===== Dãy núi viền thế giới =====
-- Đường gấp khúc khép kín theo khung gốc, đi cùng chiều kim đồng hồ trên bản đồ
local BORDER = {
	{ 170, 190 }, { -330, 340 }, { -820, 330 }, { -1040, 170 }, { -1330, -90 }, { -1620, -240 }, { -1830, -480 }, { -2210, -510 }, { -2470, -740 }, { -2490, -1070 },
	{ -2330, -1260 }, { -2030, -1400 }, { -1960, -1640 }, { -1960, -2360 }, { -1730, -2490 }, { -1460, -2510 }, { -1330, -2650 }, { -1360, -2960 }, { -1200, -3210 },
	{ -760, -3270 }, { -400, -3190 }, { -150, -3240 }, { 170, -3110 }, { 290, -2760 }, { 220, -2400 }, { 330, -2130 }, { 310, -1830 }, { 120, -1580 }, { -60, -1440 },
	{ -80, -1180 }, { 110, -900 }, { 330, -760 }, { 350, -430 }, { 260, -190 },
}
WorldMap.Border = {} :: { Vector2 }
local rimX: { number }, rimZ: { number } = {}, {}
for i, p in BORDER do
	WorldMap.Border[i] = Zones.at(p[1], p[2])
	rimX[i], rimZ[i] = WorldMap.Border[i].X, WorldMap.Border[i].Y
end
-- Khoảng cách tới đường viền theo khung gốc, dương = bên trong
local function rimAt(x: number, z: number): number
	local best, inside = math.huge, false
	local ax, az = rimX[#rimX], rimZ[#rimZ]
	for i, bx in rimX do
		local bz = rimZ[i]
		local dx, dz = bx - ax, bz - az
		local t = clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = min(best, (x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
		if (az > z) ~= (bz > z) and x < (z - az) / dz * dx + ax then
			inside = not inside
		end
		ax, az = bx, bz
	end
	return sqrt(best) / G * (if inside then 1 else -1)
end
-- Tính trước theo ô 64 stud: chỗ ở xa đường viền thì lấy luôn giá trị của ô (lệch không quá SPAN)
local SPAN = 46 / G
local coarse: { [number]: number } = {}
local function border(x: number, z: number): number
	local ix, iz = floor(x / 64), floor(z / 64)
	local key = (ix + 1024) * 2048 + iz + 1024
	local d = coarse[key]
	if not d then
		d = rimAt((ix + 0.5) * 64, (iz + 0.5) * 64)
		coarse[key] = d
	end
	if d - SPAN > 130 then
		return d - SPAN
	elseif d + SPAN < -20 then
		return d + SPAN
	end
	return rimAt(x, z)
end
WorldMap.border = border
WorldMap.Range = 62 -- từ đường viền vào chừng này là vách núi không đi được

-- ===== Hồ =====
-- { X, Z, R (stud) }: hồ có bến câu và hồ ở cửa sông, điền ở phần bến và phần sông
WorldMap.Lakes = {} :: { any }
-- Khoảng cách tới mép hồ gần nhất (stud, âm = dưới nước), tối đa 200
local function lakeShore(x: number, z: number): number
	local best = 200
	for _, lake in WorldMap.Lakes do
		local dx, dz = x - lake.X, z - lake.Z
		if abs(dx) < lake.R + 210 and abs(dz) < lake.R + 210 then
			best = min(best, sqrt(dx * dx + dz * dz) - lake.R)
		end
	end
	return if best < 190 then best + noise(x / 27, z / 27, 2.2) * 9 else best
end
WorldMap.lakeShore = lakeShore

-- Eo đất nối hai vùng, điền ở phần LINKS: { A, B = vùng đất, Line, Width = nửa bề rộng }
local necks: { any } = {}
local SEAM = 70 -- hai bên ranh giới, phong cảnh hoà vào nhau trong quãng này

-- Độ sâu tính từ rìa vùng vào trong theo khung gốc (1 = Zones.Grow stud thật, thị trấn và ốc đảo 1 = 1 stud; âm = đất hoang bên ngoài),
-- vùng gần nhất, mã vùng đất. Gần ranh giới hai vùng trả thêm vùng bên kia và tỉ lệ pha (0 .. 0.5)
local function survey(x: number, z: number): (number, any, string, any, number)
	local best, owner = -math.huge, WorldMap.Lands[1]
	local second, rival = -math.huge, nil
	for _, l in WorldMap.Lands do
		local d = depthIn(l, x, z)
		if l.Id == "volcano" then
			d = max(d, 160 - sqrt((x - PX) ^ 2 + (z - PZ) ^ 2) / G)
		elseif l.K == 1 and d < 0 then
			d /= G -- bên ngoài đo cùng thước với các vùng khác
		end
		if d > best then
			second, rival = best, owner
			best, owner = d, l
		elseif d > second then
			second, rival = d, l
		end
	end
	local other, mix, joined = nil, 0, -60
	for i, neck in necks do
		local d, t = along(neck.Line, x, z)
		if neck.Width + 40 - d / G < joined then
			continue
		end
		local depth = neck.Width + noise(t / G / 64, i * 7.7, 3.1) * 34 - d / G
		if depth > joined then
			joined = depth
			local lead = depthIn(neck.A, x, z) - depthIn(neck.B, x, z) + grain(x, z, 27, 9.4) * 46 + grain(x, z, 11, 4.9) * 24
			owner, other = if lead >= 0 then neck.A else neck.B, if lead >= 0 then neck.B else neck.A
			mix = 0.5 * (1 - smooth(0, SEAM, abs(lead)))
		end
	end
	if joined > -60 then
		-- hợp mềm để góc giữa eo đất và rìa vùng lượn tròn
		local k = max(54 - abs(best - joined), 0) / 54
		best = max(best, joined) + k * k * 13.5
	elseif rival and best < 10 and best - second < SEAM + 40 then
		-- đất hoang giữa hai vùng: ranh giới lởm chởm, phong cảnh pha vào nhau
		local lead = best - second + (grain(x, z, 27, 9.4) * 46 + grain(x, z, 11, 4.9) * 24) * smooth(-10, 40, -best)
		if lead < 0 then
			owner, rival = rival, owner
		end
		other, mix = rival, 0.5 * (1 - smooth(0, SEAM, abs(lead)))
	end
	return best + (if owner.K == 1 then noise(x / 46, z / 46, 5.7) else grain(x, z, 46, 5.7)) * 16 * owner.Sway, owner.Zone, owner.Id, other, mix
end
-- Nhớ kết quả của điểm vừa hỏi: một ô thường được hỏi liền vài lần
local lastX, lastZ = math.huge, math.huge
local memo: { any } = {}
local function edge(x: number, z: number): (number, any, string, any, number)
	if x ~= lastX or z ~= lastZ then
		local depth, zone, id, other, mix = survey(x, z)
		lastX, lastZ = x, z
		memo[1], memo[2], memo[3], memo[4], memo[5] = depth, zone, id, other, mix
	end
	return memo[1], memo[2], memo[3], memo[4], memo[5]
end
WorldMap.edge = edge

-- Khoảng cách tới chỗ không đi bộ được gần nhất, mép hồ hoặc chân núi viền (stud, âm = trong hồ hoặc trong núi), vùng, mã vùng đất
local function inland(x: number, z: number): (number, any, string)
	local _, zone, id = edge(x, z)
	return min(lakeShore(x, z), (border(x, z) - WorldMap.Range) * G), zone, id
end
WorldMap.inland = inland
function WorldMap.openAt(x: number, z: number): number
	return min(lakeShore(x, z), (border(x, z) - WorldMap.Range) * G)
end

-- ===== Đường =====
-- Tuyến nối hai vùng: mỗi bên là chuỗi điểm { T, P } rẽ ra từ đường mòn, điểm cuối hướng sang vùng kia.
-- Thị trấn dùng { góc } = cổng ở góc đó, ốc đảo dùng { góc, cách tâm }. Neck = nửa bề rộng dải đất bằng hai bên đường.
local LINKS: { any } = {
	{ "hub", "meadow", { { 210 } }, { { -150, 0 } }, Neck = 70 },
	{ "hub", "cove", { { 330 } }, { { 100, 22 } }, Neck = 50 },
	{ "meadow", "forest", { { -30, 24 } }, { { -150, 0 }, { -182, 0 } }, Neck = 84 },
	{ "forest", "desert", { { -150, 0 }, { -182, 0 } }, { { -150, 0 } }, Neck = 80 },
	{ "desert", "snow", { { -26, 20 }, { -56, 100 } }, { { -150, 0 }, { -184, 0 } }, Neck = 76 },
	{ "desert", "volcano", { { 34, -16 }, { 50, 96 } }, { { -150, 0 }, { -180, 0 } }, Neck = 80 },
	{ "snow", "crystal", { { -84, -12 }, { -70, -110 } }, { { -150, 0 }, { -182, 0 } }, Neck = 80 },
	{ "crystal", "swamp", { { -84, -16 }, { -66, 104 } }, { { -150, 0 }, { -182, 0 } }, Neck = 80 },
	{ "swamp", "sakura", { { 34, -12 }, { 54, 100 } }, { { -150, 0 }, { -182, 0 } }, Neck = 80 },
	{ "sakura", "thunder", { { 34, 12 }, { 50, -100 } }, { { -150, 0 }, { -182, 0 } }, Neck = 80 },
	{ "thunder", "sky", { { -26, -22 }, { -20, -100 } }, { { -150, 0 }, { -182, 0 } }, Neck = 80 },
	{ "snow", "frost", { { -84, -12 }, { -70, -110 } }, { { 58, 22 } }, Neck = 50 },
}
-- Bến câu ở hồ: từ điểm { T, P } trên đường mòn đi theo hướng { dọc trục, ngang } ra khỏi vùng, hồ nằm ở đó. Ốc đảo dùng góc.
local PIERS: { any } = {
	{ "meadow", { 28, -12 }, { 0.12, 1 } },
	{ "forest", { -150, 0 }, { -0.3, 1 } },
	{ "desert", { 34, -16 }, { 0.2, -1 } },
	{ "snow", { 36, -14 }, { 0.2, 1 } },
	{ "volcano", { 34, -10 }, { 0.1, -1 } },
	{ "crystal", { 36, -12 }, { 0.1, -1 } },
	{ "swamp", { 34, -12 }, { 0.05, -1 } },
	{ "sakura", { 34, 12 }, { 0.1, 1 } },
	{ "thunder", { 34, 12 }, { 0.1, 1 } },
	{ "sky", { 34, 12 }, { 0.1, -1 } },
	{ "cove", 200 },
	{ "frost", 200 },
}
local GATE = 118 -- cổng thị trấn cách tâm

WorldMap.Roads = {} -- đường mòn: { Zone (nil = thị trấn), Line, Any = đường nối vùng, chạy qua mọi vùng }
WorldMap.Links = {} -- mọi tuyến đi bộ giữa hai vùng: { From, To = mã vùng đất, Zone = vùng ở đầu xa, Neck, A, B, Length, Dir }
WorldMap.HubExits = {} -- { Angle, Zone, Isle = ốc đảo nếu cổng dẫn tới đó } các cổng của thị trấn
WorldMap.Trails = {} :: { [string]: { Vector2 } } -- đường mòn trại -> đấu trường của từng vùng
WorldMap.LairFront = {} :: { [string]: Vector2 } -- hướng từ tâm sân boss ra lối vào
local function road(zone, points: { Vector2 }, any: boolean?)
	for i = 1, #points - 1 do
		if (points[i + 1] - points[i]).Magnitude > 4 then
			table.insert(WorldMap.Roads, { Zone = zone, Line = segment(points[i], points[i + 1]), Any = any } :: any)
		end
	end
end
-- Con đường có chạy trong vùng này không
local function serves(r, zone): boolean
	return r.Any or r.Zone == zone
end
for _, zone in Zones.List do
	local points = { zone.Camp }
	for _, p in zone.Trail do
		table.insert(points, Zones.place(zone, p[1], p[2]))
	end
	table.insert(points, zone.Arena)
	WorldMap.Trails[zone.Id] = points
	WorldMap.LairFront[zone.Id] = (points[#points - 1] - zone.Arena).Unit
	road(zone, points)
	road(zone, { zone.Camp, zone.Market })
end
-- đi từ a về phía b tới gần rìa vùng: chỗ đặt cổng chào
local function landing(a: Vector2, b: Vector2): Vector2
	local dir, t = (b - a).Unit, 0
	while edge(a.X + dir.X * t, a.Y + dir.Y * t) > 44 do
		t += 2
	end
	return a + dir * t
end
for _, link in LINKS do
	local ends = {}
	for i = 1, 2 do
		local l, points = landById[link[i]], {}
		for _, p in link[i + 2] do
			if l.Id == "hub" then
				local a = math.rad(p[1])
				table.insert(points, Vector2.new(math.cos(a), math.sin(a)) * GATE)
			elseif l.K == 1 then
				local a = math.rad(p[1])
				table.insert(points, Vector2.new(l.X, l.Z) + Vector2.new(math.cos(a), math.sin(a)) * p[2])
			else
				table.insert(points, Zones.place(l.Zone, p[1], p[2]))
			end
		end
		ends[i] = points
	end
	local a, b = ends[1][#ends[1]], ends[2][#ends[2]]
	local s: any = segment(landing(a, b), landing(b, a))
	s.From, s.To = link[1], link[2]
	s.Zone = landById[s.To].Zone
	s.Neck = link.Neck * G
	table.insert(WorldMap.Links, s)
	road(nil, { a, b }, true) -- vùng nào đường chạy qua cũng san phẳng
	table.insert(ends[1], s.A)
	table.insert(ends[2], s.B)
	s.Walk = { ends[1], ends[2] } -- hai nhánh đường dẫn ra rìa vùng, từ đường mòn
	for i = 1, 2 do
		road(landById[link[i]].Zone, ends[i])
	end
	if s.From == "hub" then
		local angle = link[3][1][1]
		local out = Vector2.new(math.cos(math.rad(angle)), math.sin(math.rad(angle)))
		road(nil, { out * 60, out * GATE })
		local isle = nil
		for _, spot in WorldMap.Isles do
			isle = if spot.Id == s.To then spot else isle
		end
		table.insert(WorldMap.HubExits, { Angle = angle, Zone = s.Zone, Isle = isle })
	end
end
-- dải đất nối chỉ có tác dụng sau khi mọi đầu tuyến đã tính xong theo rìa vùng gốc
for _, s in WorldMap.Links do
	table.insert(necks, { A = landById[s.From], B = landById[s.To], Width = s.Neck / G, Line = segment(s.A - s.Dir * 30 * G, s.B + s.Dir * 30 * G) })
end
lastX = math.huge

-- ===== Hồ và bến câu =====
-- Docks: { Land, A = gốc bến trên bờ, Dir = hướng ra hồ, Side, Length, Width, Head = { Length, Half } phần đầu bến rộng ra, Level }
WorldMap.Docks = {} :: { any }
WorldMap.DockOf = {} :: { [string]: any }
local LEVEL = 17
local function pier(id: string, a: Vector2, dir: Vector2, length: number, width: number, head: { Length: number, Half: number })
	local dock = { Land = id, A = a, Dir = dir, Side = Vector2.new(-dir.Y, dir.X), Length = length, Width = width, Head = head, Level = LEVEL }
	table.insert(WorldMap.Docks, dock)
	WorldMap.DockOf[id] = dock
end
-- thị trấn: đi thẳng từ quảng trường ra hồ theo góc 0
table.insert(WorldMap.Lakes, { X = 248, Z = 0, R = 76, Land = "hub" })
pier("hub", Vector2.new(136, 0), Vector2.new(1, 0), 90, 12, { Length = 14, Half = 26 })
road(nil, { Vector2.new(96, 0), Vector2.new(130, 0) })
for _, spec in PIERS do
	local l = landById[spec[1]]
	local from, dir
	if spec[3] then
		from = Zones.place(l.Zone, spec[2][1], spec[2][2])
		dir = (l.Zone.Dir * spec[3][1] + l.Zone.Side * spec[3][2]).Unit
	else
		from, dir = Vector2.new(l.X, l.Z), Vector2.new(math.cos(math.rad(spec[2])), math.sin(math.rad(spec[2])))
	end
	local rim = 0
	while depthIn(l, from.X + dir.X * rim, from.Y + dir.Y * rim) > (if l.K == 1 then 0 else 10) do
		rim += 2
	end
	local radius = if l.K == 1 then 54 else 64
	local center = from + dir * (rim + radius)
	table.insert(WorldMap.Lakes, { X = center.X, Z = center.Y, R = radius, Land = l.Id })
	local function shore(t: number): number
		return lakeShore(from.X + dir.X * t, from.Y + dir.Y * t)
	end
	local t = max(0, rim - 60)
	while shore(t) > 34 do
		t += 2
	end
	local a, length = from + dir * t, 50
	while shore(t + length) > -30 do
		length += 2
	end
	pier(spec[1], a, dir, length, 10, { Length = 12, Half = 17 })
	road(l.Zone, { from, a - dir * 4 })
end

-- Vị trí so với bến: dọc bến (0 = gốc) và lệch ngang
local function onPier(dock, x: number, z: number): (number, number)
	local dx, dz = x - dock.A.X, z - dock.A.Y
	return dx * dock.Dir.X + dz * dock.Dir.Y, dx * dock.Side.X + dz * dock.Side.Y
end
-- Bến có mặt ván phủ lên (x, z), nới ra thêm grow stud
function WorldMap.dockAt(x: number, z: number, grow: number?): (any, number, number)
	local more = grow or 0
	for _, dock in WorldMap.Docks do
		local t, s = onPier(dock, x, z)
		if t >= -more and t <= dock.Length + more and abs(s) <= more + (if t > dock.Length - dock.Head.Length - more then dock.Head.Half else dock.Width / 2) then
			return dock, t, s
		end
	end
	return nil, 0, 0
end
function WorldMap.onDock(x: number, z: number): boolean
	return WorldMap.dockAt(x, z) ~= nil
end
local function pierPoint(dock, t: number, s: number): Vector2
	return dock.A + dock.Dir * t + dock.Side * s
end
WorldMap.pierPoint = pierPoint

-- ===== Nền phẳng cho công trình =====
-- Bán kính chiếm đất của từng loại địa danh
WorldMap.Foot = {
	windmill = 15, circle = 20, tower = 14, bigtree = 24, shrine = 18, ruins = 20, pyramid = 40, oasis = 25, bones = 28,
	ship = 26, gate = 18, altar = 20, nest = 19, spire = 18, skyisle = 22,
	graveyard = 22, witchhut = 18, pagoda = 20, rods = 20, temple = 24,
} :: { [string]: number }

-- Cổng phụ bản của vùng
function WorldMap.dungeonGate(zone): Vector2
	return zone.Camp + zone.Dir * 74 + zone.Side * 44
end

local pads = {} -- { X, Z, R, Zone (nil = giữa đất hoang), Level (tính lần đầu) }
for _, mark in Explore.List do
	table.insert(pads, { X = mark.X, Z = mark.Z, R = WorldMap.Foot[mark.Kind] + 6, Zone = mark.Zone, Level = nil :: number? })
end
for _, zone in Zones.List do
	local gate = WorldMap.dungeonGate(zone)
	table.insert(pads, { X = gate.X, Z = gate.Y, R = 20, Zone = zone.Id, Level = nil :: number? })
	table.insert(pads, { X = zone.Market.X, Z = zone.Market.Y, R = Zones.MarketRadius + 2, Zone = zone.Id, Level = WorldMap.Base :: number? }) -- khu chợ
end

WorldMap.Lighthouse = Vector2.new(214, -150) -- tháp đèn bên hồ thị trấn
table.insert(pads, { X = WorldMap.Lighthouse.X, Z = WorldMap.Lighthouse.Y, R = 24, Zone = nil, Level = WorldMap.Base :: number? })
for _, spot in WorldMap.Outcrops do
	table.insert(pads, { X = spot.X, Z = spot.Z, R = 20, Zone = nil, Level = nil :: number? })
end

-- ===== Sông =====
-- Toạ độ (T, P) như địa danh: T dọc theo trục vùng tính từ tâm, P lệch ngang. Sông bắt đầu từ thác trên mỏm đá rồi chảy vào một hồ ở rìa vùng.
-- Kind: "water" bơi được | "ice" mặt băng đi được | "lava" dung nham (đi được, chỉ để ngắm)
-- Hào khu boss còn có "slime" (thạch) và "void" (hư không), đều đi được.
WorldMap.Mesa = 44 -- độ cao mỏm đá đầu nguồn
local HALF_MESA = CELL * 2.5
local function stream(zoneId: string, kind: string, width: number, points: { { number } }, spring: boolean?)
	local zone = Zones.ById[zoneId]
	local list = {}
	for i, p in points do
		list[i] = Zones.place(zone, p[1], p[2])
	end
	local w: any = { Zone = zoneId, Kind = kind, Width = width * G, Points = list, Lines = {}, Spring = nil }
	if spring then
		-- mỏm đá thẳng hàng với lưới ô; thác đổ theo trục gần hướng chảy nhất
		local c = Vector2.new((floor(list[1].X / CELL) + 0.5) * CELL, (floor(list[1].Y / CELL) + 0.5) * CELL)
		local d = list[2] - c
		local axis = if abs(d.X) > abs(d.Y) then Vector2.new(math.sign(d.X), 0) else Vector2.new(0, math.sign(d.Y))
		w.Spring = { X = c.X, Z = c.Y, Axis = axis }
		list[1] = c + axis * (HALF_MESA + CELL / 2)
	end
	for i = 1, #list - 1 do
		table.insert(w.Lines, segment(list[i], list[i + 1]))
	end
	return w
end
WorldMap.Streams = {
	stream("meadow", "water", 9, { { 142, -108 }, { 102, -108 }, { 72, -128 }, { 25, -152 }, { -30, -168 }, { -85, -186 }, { -120, -214 }, { -144, -240 } }, true),
	stream("meadow", "water", 15, { { -108, -72 }, { -98, -78 } }),
	stream("forest", "water", 9, { { 158, 128 }, { 110, 128 }, { 80, 142 }, { 48, 176 }, { 20, 204 }, { 2, 240 } }, true),
	stream("forest", "water", 14, { { -120, -82 }, { -112, -90 } }),
	stream("snow", "ice", 18, { { -124, -84 }, { -108, -94 } }),
	stream("volcano", "lava", 9, { { 150, 118 }, { 104, 118 }, { 76, 150 }, { 56, 196 }, { 44, 236 } }, true),
	stream("crystal", "water", 9, { { 150, 122 }, { 102, 128 }, { 70, 156 }, { 44, 186 }, { 32, 236 } }, true),
	stream("crystal", "water", 15, { { -118, -84 }, { -108, -90 } }),
	stream("swamp", "water", 15, { { -112, -92 }, { -98, -100 } }),
	stream("sakura", "water", 14, { { -116, 90 }, { -104, 96 } }),
	stream("thunder", "water", 9, { { 150, -122 }, { 124, -134 }, { 106, -160 }, { 98, -196 }, { 94, -236 } }, true),
	stream("sky", "water", 9, { { 150, 122 }, { 104, 128 }, { 74, 156 }, { 48, 188 }, { 36, 236 } }, true),
} :: { any }
for _, w in WorldMap.Streams do
	if w.Spring then
		-- cửa sông: kéo dòng chảy ra tới rìa vùng rồi đặt hồ ở đó
		local last = w.Lines[#w.Lines]
		local l, t = landById[w.Zone], last.Length
		while depthIn(l, last.A.X + last.Dir.X * t, last.A.Y + last.Dir.Y * t) > 8 do
			t += 2
		end
		local radius = 48
		local center = last.A + last.Dir * (t + radius * 0.8)
		w.Lines[#w.Lines] = segment(last.A, center)
		table.insert(WorldMap.Lakes, { X = center.X, Z = center.Y, R = radius })
	end
end

-- Dòng nước gần nhất của vùng và khoảng cách tới mép nước theo khung gốc (âm = ở trong lòng nước)
local function nearStream(zoneId: string, x: number, z: number): (any, number)
	local best, dist = nil, math.huge
	for _, w in WorldMap.Streams do
		if w.Zone == zoneId then
			for _, line in w.Lines do
				if dist < math.huge and not close(line, x, z, dist * G + w.Width) then
					continue
				end
				local d = (along(line, x, z) - w.Width) / G
				if d < dist then
					best, dist = w, d
				end
			end
		end
	end
	return best, dist + grain(x, z, 21, 3.3) * 3
end

-- Độ cao tự nhiên (chưa san nền). rough = núi, dùng ô lớn hơn
-- depth: độ sâu tính từ rìa vùng (edge), âm là đất hoang
local function wild(x: number, z: number, depth: number, zone, id: string?): (number, boolean)
	local h, rough = BASE, false
	if not zone then
		return h + clamp(grain(x, z, 60, 7.3) * 9, -1, 6) * smooth(10, 70, -depth), false -- quanh thị trấn
	end
	if zone and id ~= zone.Id then
		return h + clamp(grain(x, z, 40, 7.3) * 6, -1, 4), false -- ốc đảo
	end
	if zone then
		h += clamp((grain(x, z, 150, 7.3) * 1.1 + grain(x, z, 52, 2.1) * 0.4) * zone.Amp * 0.62, -4, 14)
		if zone.Id == "desert" then
			-- đụn cát uốn sóng
			h += max(0, math.sin((x * 0.8 + z * 0.6) / 17 + grain(x, z, 70, 8.8) * 4)) * 5
		else
			-- đồi tròn
			h += smooth(0.08, 0.5, grain(x, z, 84, 4.4)) * 10
		end
		if h > BASE then
			h = lerp(BASE, h, 0.3 + 0.7 * max(smooth(12, 84, depth), smooth(16, 90, -depth))) -- đồi thấp dần ở rìa vùng rồi cao lại ngoài đất hoang
		end

		-- dãy núi chắn phía sau vùng
		local dx, dz = (x - zone.Center.X) / G, (z - zone.Center.Y) / G
		local long = zone.Long / G
		local out = (dx * zone.Dir.X + dz * zone.Dir.Y) / max(1, sqrt(dx * dx + dz * dz))
		local rim = smooth(0.25, 0.7, out) * (1 - smooth(30, 66, depth)) * smooth(6, 22, depth)
		local vd = sqrt((x - PX) ^ 2 + (z - PZ) ^ 2) / G
		rim *= smooth(160, 200, vd) -- chân núi lửa chỉ là bãi đá thoai thoải
		if zone.Id == "snow" then
			-- đảo tuyết: mỗi khoảng giữa hai khe là một đỉnh nhọn dốc đều bốn phía
			local wave = (math.atan2(dx * -zone.Dir.Y + dz * zone.Dir.X, dx * zone.Dir.X + dz * zone.Dir.Y) * long / 18.2 + zone.Index * 1.7) / (2 * math.pi)
			local across = abs(wave % 1 - 0.5) * 3
			local deep = if depth < 34 then (34 - depth) / 27 else (depth - 34) / 46
			local cone = max(0, 1 - sqrt(across * across + deep * deep) - grain(x, z, 26, 5.7) * 0.14)
			local tall = 52 + 34 * abs(math.sin(floor(wave) * 2.4 + 0.7))
			h += smooth(0.2, 0.5, out) * cone * tall
			rough = cone > 0.05 and out > 0.3
			rim = 0
		end
		if rim > 0.02 then
			-- cứ khoảng 100 stud có một khe núi thông ra đất hoang
			local angle = math.atan2(dx * -zone.Dir.Y + dz * zone.Dir.X, dx * zone.Dir.X + dz * zone.Dir.Y)
			rim *= 1 - smooth(-0.1, 0.4, math.cos(angle * long / 16.2 + zone.Index * 1.7))
		end
		if rim > 0.02 then
			h += rim * zone.Rim * (22 + 60 * abs(grain(x, z, 66, 9.1)))
			rough = true
		end

		if vd < 135 then
			local cone = (1 - smooth(18, 135, vd)) * 140
			if vd < 32 then
				cone -= (1 - smooth(12, 32, vd)) * 44
			end
			h = max(h, BASE + cone)
			rough = rough or cone > 4
		end
	end
	return h, rough
end

-- Toạ độ trong khu boss: khoảng cách tới tâm sân, và đang nằm trên lối vào (rộng gate stud mỗi bên) hay không
local function lairAt(zone, x: number, z: number, gate: number): (number, boolean)
	local dx, dz = x - zone.Arena.X, z - zone.Arena.Y
	local front = WorldMap.LairFront[zone.Id]
	return sqrt(dx * dx + dz * dz), dx * front.X + dz * front.Y > 0 and abs(dz * front.X - dx * front.Y) < gate
end

-- Độ cao liên tục trước khi chia bậc. Giá trị thứ ba: ô nằm trên nền phẳng của công trình
local function surface(x: number, z: number): (number, boolean, boolean)
	local rim = border(x, z)
	if rim < -14 then
		return VOID, false, false
	end
	local depth, zone, id, other, mix = edge(x, z)
	local shore = lakeShore(x, z)
	local h, rough = wild(x, z, depth, zone, id)
	if mix > 0.02 then
		-- hai bên ranh giới dốc thoải vào nhau
		h = lerp(h, (wild(x, z, depth, other.Zone, other.Id)), mix)
		rough = rough and mix < 0.12
	end
	local flat = false
	-- bãi quanh hồ thoải dần xuống nước, núi lùi ra xa
	if shore < 100 then
		local near = 1 - smooth(44, 100, shore)
		h = lerp(h, BASE, near)
		rough = rough and near < 0.3
		if shore < PLAIN then
			h = lerp(WorldMap.WaterLevel - 1, h, smooth(-4, PLAIN, shore))
		end
	end
	for _, pad in pads do
		local wide = pad.R + 34
		if abs(x - pad.X) > wide or abs(z - pad.Z) > wide then
			continue
		end
		local d = if not pad.Zone or zone and pad.Zone == zone.Id then sqrt((x - pad.X) ^ 2 + (z - pad.Z) ^ 2) else math.huge
		if d < pad.R + 34 then
			if not pad.Level then
				local ps, pz, pid = edge(pad.X, pad.Z)
				-- cạnh đường, trại hay đấu trường thì cùng độ cao với chúng, còn lại theo địa hình
				local at = Vector2.new(pad.X, pad.Z)
				local low = not pad.Zone or not WorldMap.offRoad(zone, pad.X, pad.Z, pad.R + 32) or (zone.Camp - at).Magnitude < pad.R + 60 or (zone.Arena - at).Magnitude < pad.R + zone.Lair.Radius + 26
				pad.Level = if low then BASE else floor(clamp((wild(pad.X, pad.Z, ps, pz, pid)), BASE - 1, BASE + 20) + 0.5)
			end
			local f = 1 - smooth(pad.R + 3, pad.R + 34, d)
			h = lerp(h, pad.Level :: number, f)
			rough = rough and f < 0.4
			flat = flat or f == 1
		end
	end
	-- bờ sông, bờ hồ thoải về mặt bằng
	if zone and shore > 4 then
		local w, d = nearStream(zone.Id, x, z)
		if w and d < 26 then
			local bank = lerp(WorldMap.WaterLevel + 2, BASE, smooth(10, 40, shore))
			local f = 1 - smooth(6, 26, d)
			h = lerp(h, bank, f)
			rough = rough and f < 0.35
		end
		-- mỏm đá đầu nguồn: vách dựng đứng
		for _, stream in WorldMap.Streams do
			local s = if stream.Zone == zone.Id then stream.Spring else nil
			if s and max(abs(x - s.X), abs(z - s.Z)) <= HALF_MESA and min(abs(x - s.X), abs(z - s.Z)) <= HALF_MESA - CELL then
				return WorldMap.Mesa, false, true
			end
		end
	end
	-- san phẳng đường đi, trại và đấu trường boss
	local f = 0
	for _, road in WorldMap.Roads do
		if close(road.Line, x, z, 34) and serves(road, zone) then
			f = max(f, 1 - smooth(12, 34, (along(road.Line, x, z))))
		end
	end
	if zone then
		f = max(f, 1 - smooth(36, 66, sqrt((x - zone.Camp.X) ^ 2 + (z - zone.Camp.Y) ^ 2)))
		f = max(f, 1 - smooth(zone.Lair.Radius + 3, zone.Lair.Radius + 34, sqrt((x - zone.Arena.X) ^ 2 + (z - zone.Arena.Y) ^ 2)))
	end
	if f > 0 then
		h = lerp(h, BASE, f)
		rough = rough and f < 0.5
		flat = flat or f == 1
	end
	-- vành đá quanh khu boss: cao thấp theo từng tảng, chừa lối vào
	local ridge = zone and zone.Lair.Ridge
	if ridge then
		local d, way = lairAt(zone, x, z, 24)
		if d > ridge[1] and d < ridge[2] and not way then
			local top = BASE + ridge[3] * (0.45 + 0.9 * abs(grain(x, z, 19, 6.6)) * 2)
			if top > h then
				h, rough, flat = top, true, false
			end
		end
	end
	if shore < 0 then
		h = lerp(BED, h, smooth(-24, -4, shore))
	end
	-- dãy núi viền thế giới
	local foot = rim + grain(x, z, 44, 6.1) * 18
	if foot < 88 then
		local tall = BASE + 62 + 88 * abs(grain(x, z, 58, 9.1)) + 26 * grain(x, z, 23, 1.9)
		local up = lerp(h, tall, 1 - smooth(18, 88, foot))
		if up > h + 1 then
			h, rough, flat = up, true, false
		end
	end
	return h, rough, flat
end

local function onPad(x: number, z: number): boolean
	for _, pad in pads do
		if (x - pad.X) ^ 2 + (z - pad.Z) ^ 2 < (pad.R + 2) ^ 2 then
			return true
		end
	end
	return false
end

-- Hồ dung nham trên đảo núi lửa: thấp hơn mặt đất một bậc
local function lavaPool(zone, x: number, z: number): boolean
	return zone ~= nil and zone.Id == "volcano" and grain(x, z, 34, 11.5) > 0.44 and not onPad(x, z)
		and (x - zone.Camp.X) ^ 2 + (z - zone.Camp.Y) ^ 2 > 44 ^ 2 and (x - zone.Arena.X) ^ 2 + (z - zone.Arena.Y) ^ 2 > zone.Lair.Radius ^ 2 and WorldMap.offRoad(zone, x, z, 12)
end

-- Lòng sông tại tâm ô: { đáy, mặt nước, loại } hoặc nil
local function channel(x: number, z: number): (number?, number?, string?)
	local _, zone = edge(x, z)
	local shore = lakeShore(x, z)
	if not zone or shore < 12 then
		return nil, nil, nil
	end
	-- hào quanh sân boss, thấp hơn mặt đất hai bậc và đi được
	local moat = zone.Lair.Moat
	if moat then
		local d, way = lairAt(zone, x, z, 18)
		if d > moat[1] and d < moat[2] and not way then
			return BASE - 2, BASE - 2, moat[3]
		end
	end
	for _, w in WorldMap.Streams do
		local s = if w.Zone == zone.Id then w.Spring else nil
		if s then
			local dx, dz = x - s.X, z - s.Z
			local out, side = dx * s.Axis.X + dz * s.Axis.Y, abs(dx * s.Axis.Y) + abs(dz * s.Axis.X)
			if max(abs(dx), abs(dz)) <= HALF_MESA then
				if out > -CELL * 1.25 and side < CELL * 0.625 then
					return WorldMap.Mesa - 3, WorldMap.Mesa - 2, w.Kind
				end
				return nil, nil, nil
			end
		end
	end
	local w, d = nearStream(zone.Id, x, z)
	if not w or d > 0 then
		return nil, nil, nil
	end
	if w.Kind ~= "water" then
		return if shore > 36 then 18 else 14, if shore > 36 then 18 else 14, w.Kind
	end
	if shore > 36 then
		return 15, 18, w.Kind
	end
	return 12, 14, w.Kind
end

-- ===== Lưới ô vuông =====
local wet: { [number]: any } = {} -- { Top = mặt nước, Kind }
local heights: { [number]: number } = {}
-- surface ở tâm khối n x n ô chứa ô này, nhớ lại vì nhiều ô hỏi chung một khối
local blocks: { [number]: { any } } = {}
local function blockAt(ix: number, iz: number, n: number): (number, boolean, boolean)
	local bx, bz = floor(ix / n), floor(iz / n)
	local key = ((bx + 512) * 1024 + bz + 512) * 8 + n
	local item = blocks[key]
	if not item then
		item = { surface((bx + 0.5) * n * CELL, (bz + 0.5) * n * CELL) }
		blocks[key] = item
	end
	return item[1], item[2], item[3]
end

local WILD = -20 -- ra khỏi rìa vùng chừng này là đất hoang, dùng khối lớn cho nhẹ
local function cellHeight(ix: number, iz: number): number
	local key = (ix + 512) * 1024 + iz + 512
	local h = heights[key]
	if h then
		return h
	end
	local x, z = (ix + 0.5) * CELL, (iz + 0.5) * CELL
	if border(x, z) < -14 then
		heights[key] = VOID
		return VOID
	end
	local bed, top, kind = channel(x, z)
	if bed then
		wet[key] = { Top = top, Kind = kind }
		heights[key] = bed
		return bed
	end
	if border(x, z) < WorldMap.Range - 12 then
		-- dãy núi viền: chỉ để nhìn, khối 4x4 ô và bậc 8 stud
		local peak = blockAt(ix, iz, 4)
		h = max(BASE + 4, floor(peak / 8 + 0.5) * 8 + 4)
		heights[key] = h :: number
		return h :: number
	end
	local y, rough, flat = surface(x, z)
	h = floor(y + 0.5)
	if not flat then
		-- núi dùng ô 2x2 và bậc 4 stud cho ra khối lớn
		local by, brough, bflat = blockAt(ix, iz, 2)
		local depth, zone = edge(x, z)
		if rough and zone and zone.Id == "snow" then
			h = floor(y / 4 + 0.5) * 4 -- đỉnh tuyết giữ ô nhỏ cho dốc mịn
		elseif brough and not bflat and by > BASE + 3 then
			h = floor(by / 4 + 0.5) * 4
		elseif rough then
			h = floor(min(y, max(by, BASE + 3)) + 0.5)
		elseif depth < WILD and not bflat and y > WorldMap.WaterLevel + 5 and by > WorldMap.WaterLevel + 5 then
			-- càng xa vùng khối càng lớn
			local wide = if depth < -50 then blockAt(ix, iz, 4) else by
			h = max(BASE, BASE + floor((wide - BASE) * 0.42 / 2 + 0.5) * 2) -- bậc 2 stud, đồi thoai thoải để đi bộ và cưỡi thú qua được
		end
		local now = h :: number
		if now > WorldMap.WaterLevel + 4 and now < 34 and lavaPool(zone, x, z) then
			h = now - 1
		end
	end
	-- đáy hồ gộp thành bậc lớn cho nhẹ
	local deep: number = h
	if deep < WorldMap.WaterLevel - 1 and deep > VOID then
		local wide = surface((ix // 2 * 2 + 1) * CELL, (iz // 2 * 2 + 1) * CELL)
		h = if wide > 7.5 then WorldMap.WaterLevel - 4 else BED
	elseif deep == WorldMap.WaterLevel then
		h = deep - 1 -- tránh mặt cát trùng mặt nước
	end
	heights[key] = h :: number
	return h :: number
end
WorldMap.cellHeight = cellHeight

-- Sông hồ tại toạ độ: { Top = mặt nước, Kind } hoặc nil
function WorldMap.waterAt(x: number, z: number): any
	local ix, iz = floor(x / CELL), floor(z / CELL)
	cellHeight(ix, iz)
	return wet[(ix + 512) * 1024 + iz + 512]
end

-- Vách núi: không đặt quái, cây hay rương ở đây
function WorldMap.isRough(x: number, z: number): boolean
	local _, rough = surface(x, z)
	return rough
end

-- Mặt đất
function WorldMap.land(x: number, z: number): number
	return cellHeight(floor(x / CELL), floor(z / CELL))
end

-- Chỗ đứng được: mặt bến, mặt đất hoặc mặt nước
function WorldMap.height(x: number, z: number): number
	local river = WorldMap.waterAt(x, z)
	local h = max(WorldMap.land(x, z), if river then river.Top else WorldMap.WaterLevel)
	local dock = WorldMap.dockAt(x, z)
	if dock then
		return max(h, dock.Level)
	end
	return h
end

-- Vùng tại toạ độ (đất hoang tính cho vùng gần nhất), nil = thị trấn và đất quanh đó
function WorldMap.zoneAt(x: number, z: number)
	local _, zone = edge(x, z)
	return zone
end
-- Đứng dưới hồ không
function WorldMap.lakeAt(x: number, z: number): boolean
	return WorldMap.land(x, z) < WorldMap.WaterLevel
end

function WorldMap.material(x: number, z: number, h: number): Enum.Material
	local depth, zone = edge(x, z)
	local px, pz = x, z -- chỗ lấy mẫu loại đất: đất hoang lấy theo khối 4x4 ô cho các mảng liền nhau
	if depth < WILD then
		px, pz = (floor(x / CELL / 4) + 0.5) * 4 * CELL, (floor(z / CELL / 4) + 0.5) * 4 * CELL
		local _, near = edge(px, pz)
		zone = near
	end
	local shore = lakeShore(x, z)
	local river = WorldMap.waterAt(x, z)
	if river and zone then
		return if river.Kind == "lava" then Enum.Material.CrackedLava elseif river.Kind == "ice" then Enum.Material.Ice elseif river.Kind == "slime" then Enum.Material.Glass elseif river.Kind == "void" then Enum.Material.ForceField elseif zone.Id == "crystal" then Enum.Material.Limestone else Enum.Material.Mud
	end
	if h <= WorldMap.WaterLevel + 2 or shore < 22 and h <= WorldMap.WaterLevel + 5 then
		return if zone and zone.Id == "volcano" then Enum.Material.Basalt elseif zone and zone.Id == "snow" then Enum.Material.Glacier else Enum.Material.Sand
	end
	for _, road in WorldMap.Roads do
		if close(road.Line, x, z, 9) and serves(road, zone) and along(road.Line, x, z) < 9 then
			return if zone then zone.Path else Enum.Material.Cobblestone
		end
	end
	if not zone then
		return if h > 62 then Enum.Material.Snow elseif h > 44 then Enum.Material.Rock else Enum.Material.Grass
	end
	if zone.Id == "volcano" then
		local vd = sqrt((x - PX) ^ 2 + (z - PZ) ^ 2) / G
		if vd < 26 or (vd < 130 and abs(grain(x, z, 30, 1.7)) < 0.06 and not onPad(x, z)) or h < 34 and lavaPool(zone, x, z) then
			return Enum.Material.CrackedLava
		end
	end
	if h > 44 then
		if zone.Id == "snow" then
			return Enum.Material.Snow
		end
		return if zone.Id == "volcano" then Enum.Material.Basalt elseif h > 62 then Enum.Material.Snow else Enum.Material.Rock
	end
	if zone.Id ~= "volcano" and grain(px, pz, 34, 11.5) > (if depth < WILD then 0.52 else 0.4) then
		return zone.Patch
	end
	return zone.Material
end

-- Cách xa mọi con đường ít nhất d stud
function WorldMap.offRoad(zone, x: number, z: number, d: number): boolean
	for _, road in WorldMap.Roads do
		if close(road.Line, x, z, d) and serves(road, zone) and along(road.Line, x, z) < d then
			return false
		end
	end
	return true
end

-- Khu vực an toàn: thị trấn, các trại và khu chợ
function WorldMap.isSafe(x: number, z: number): boolean
	local r = x * x + z * z
	if r < WorldMap.HubLand ^ 2 then
		return true
	elseif r < 280 ^ 2 then
		local depth, _, id = edge(x, z)
		return id == "hub" and depth > 0
	end
	for _, zone in Zones.List do
		if (x - zone.Camp.X) ^ 2 + (z - zone.Camp.Y) ^ 2 < 34 ^ 2 or (x - zone.Market.X) ^ 2 + (z - zone.Market.Y) ^ 2 < (Zones.MarketRadius + 6) ^ 2 then
			return true
		end
	end
	return false
end

function WorldMap.ground(x: number, z: number, offset: number?): Vector3
	return Vector3.new(x, WorldMap.height(x, z) + (offset or 0), z)
end

-- ===== Dẫn đường giữa các vùng =====
-- Mã vùng đất tại toạ độ (đất hoang tính cho vùng gần nhất)
local function landAt(x: number, z: number): string
	local dock = WorldMap.dockAt(x, z)
	if dock then
		return dock.Land
	end
	local _, _, id = edge(x, z)
	return id
end
WorldMap.landAt = landAt

-- Đi thẳng tới đích, vướng hồ thì vòng qua phía gần hơn
local straight = false -- đang tính cho Router: không vòng hồ, Router tự tìm lối
local function across(x: number, z: number, tx: number, tz: number): (number, number)
	if straight or (x - tx) ^ 2 + (z - tz) ^ 2 < 4 then
		return tx, tz
	end
	local line = segment(Vector2.new(x, z), Vector2.new(tx, tz))
	local block, first = nil, math.huge
	for _, lake in WorldMap.Lakes do
		local d, t = along(line, lake.X, lake.Z)
		local home = sqrt((x - lake.X) ^ 2 + (z - lake.Z) ^ 2)
		if d < lake.R + 18 and t > 0 and t < first and home > lake.R + 10 and (tx - lake.X) ^ 2 + (tz - lake.Z) ^ 2 > (lake.R + 18) ^ 2 then
			block, first = lake, t
		end
	end
	if not block then
		return tx, tz
	end
	local c = Vector2.new(block.X, block.Z)
	local off = line.A + line.Dir * clamp(first, 0, line.Length) - c
	local out = if off.Magnitude > 1 then off.Unit else Vector2.new(-line.Dir.Y, line.Dir.X)
	local p = c + out * (block.R + 44)
	return p.X, p.Y
end

-- Số chặng đường từ mỗi vùng tới goal
local reach: { [string]: { [string]: number } } = {}
local function hops(goal: string): { [string]: number }
	local dist = reach[goal]
	if dist then
		return dist
	end
	dist = { [goal] = 0 }
	reach[goal] = dist
	local queue, head = { goal }, 1
	while queue[head] do
		local id = queue[head]
		head += 1
		for _, s in WorldMap.Links do
			local other = if s.From == id then s.To elseif s.To == id then s.From else nil
			if other and not dist[other] then
				dist[other] = dist[id] + 1
				table.insert(queue, other)
			end
		end
	end
	return dist
end

-- Tuyến nối vùng đang đứng trên đó; hai tuyến chồng nhau thì lấy tuyến gần hơn
local function linkAt(x: number, z: number): (any, number)
	local best, at, near = nil, 0, math.huge
	for _, s in WorldMap.Links do
		local d, t = along(s, x, z)
		if d < s.Neck and d < near and t >= 0 and t <= s.Length then
			best, at, near = s, t, d
		end
	end
	return best, at
end

-- Điểm cần đi bộ tới tiếp theo để đến (tx, tz): theo đường nối các vùng, tránh hồ
function WorldMap.waypoint(x: number, z: number, tx: number, tz: number): (number, number)
	local here, goal = landAt(x, z), landAt(tx, tz)
	local on, t = linkAt(x, z)
	local mine, mt, ms = WorldMap.dockAt(x, z)
	local toward, tt, ts = WorldMap.dockAt(tx, tz)

	-- bến câu: vào ra theo trục giữa
	if mine and mine ~= toward then
		local p = if abs(ms) > 3 then pierPoint(mine, mt, 0) else pierPoint(mine, -14, 0)
		return p.X, p.Y
	elseif toward and mine then
		local wide = toward.Length - toward.Head.Length
		if abs(ts - ms) > 3 and mt < wide + 2 then
			local p = pierPoint(toward, if tt > wide then wide + 6 else tt, if abs(ms) > 3 or tt > wide then 0 else ts)
			return p.X, p.Y
		end
		return tx, tz
	elseif toward and here == goal and not on then
		local mouth = pierPoint(toward, -14, 0)
		local gt, gs = onPier(toward, x, z)
		if gt < -16 or abs(gs) > 3 then
			return across(x, z, mouth.X, mouth.Y)
		end
		local p = pierPoint(toward, max(tt, 4), 0)
		return p.X, p.Y
	end

	if on and here == goal and (on.From == goal or on.To == goal) and linkAt(tx, tz) ~= on then
		-- vừa qua ranh giới vùng mà còn trên đường nối: đi hết đường đã, cắt ngang thì lại lọt sang vùng kia
		local rest = if on.From == goal then t else on.Length - t
		if rest > 20 then
			local exit = if on.From == goal then on.A else on.B
			return across(x, z, exit.X, exit.Y)
		end
	end
	if here == goal or (tx - x) ^ 2 + (tz - z) ^ 2 < 200 ^ 2 then
		return across(x, z, tx, tz)
	end
	local dist = hops(goal)
	local at = Vector2.new(x, z)
	if on then
		-- đang trên đường nối: đi về đầu gần đích hơn
		local back = dist[on.From] < dist[on.To]
		local left = if back then t else on.Length - t
		-- đã về tới đầu đường bên vùng đang đứng thì rẽ sang tuyến khác luôn, không lùi thêm
		if left > 2 and not (left < 60 and here == (if back then on.From else on.To) and here ~= goal) then
			local exit = if back then on.A - on.Dir * 14 else on.B + on.Dir * 14
			return across(x, z, exit.X, exit.Y)
		end
	end
	local best, bestDist = nil, math.huge
	for _, s in WorldMap.Links do
		local from = if here == s.From then s.A elseif here == s.To then s.B else nil
		local far = if here == s.From then s.To else s.From
		if from and dist[far] < dist[here] then
			local d = (from - at).Magnitude
			if d < bestDist then
				best, bestDist = from + (if here == s.From then s.Dir else -s.Dir) * 6, d
			end
		end
	end
	if best then
		return across(x, z, best.X, best.Y)
	end
	return across(x, z, tx, tz)
end

-- Như waypoint nhưng trong cùng một vùng thì chỉ thẳng tới đích của chặng, dù có hồ chắn giữa
function WorldMap.stop(x: number, z: number, tx: number, tz: number): (number, number)
	straight = true
	local px, pz = WorldMap.waypoint(x, z, tx, tz)
	straight = false
	return px, pz
end

return WorldMap
