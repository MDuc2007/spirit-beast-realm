--!native
--[[
	Thế giới mở: thị trấn ở góc đông nam, qua một cây cầu là dải đất liền gồm đồng cỏ, rừng, sa mạc, tuyết nối nhau
	bằng các eo đất. Núi lửa, vực pha lê và hai đảo nhỏ nằm riêng giữa biển, chỉ tới được bằng thuyền từ các bến cảng.
	Bờ biển mỗi vùng lồi lõm theo Zones.Coast, đường mòn quanh co theo Zones.Trail và LINKS.
	Mặt đất làm từ ô vuông CELL stud, cao thấp theo từng bậc 1 stud nên trông như pixel.
	Hàm xác định (deterministic): server dựng khối, client/AI tra độ cao, không cần raycast.
]]
local Explore = require(script.Parent.Config.Explore)
local Zones = require(script.Parent.Config.Zones)

local WorldMap = {}

WorldMap.Base = 20
WorldMap.WaterLevel = 12
WorldMap.SeaFloor = 2
WorldMap.HubLand = 166 -- bán kính phần đất chính của thị trấn
local G, SHIFT = Zones.Grow, Zones.Shift
WorldMap.Cell = 8 * G -- bội số của 4 để khớp lưới nước của Terrain
do
	local low, high = Zones.at(-2560, -2496), Zones.at(448, 448)
	WorldMap.Bounds = { X0 = low.X, X1 = high.X, Z0 = low.Y, Z1 = high.Y } -- khung chứa mọi vùng đất, bội số của Cell
end
WorldMap.BridgeWidth = 16

local noise, sqrt, abs, clamp, floor, min, max = math.noise, math.sqrt, math.abs, math.clamp, math.floor, math.min, math.max
local BASE, FLOOR, CELL = WorldMap.Base, WorldMap.SeaFloor, WorldMap.Cell
local PLAIN = 40 -- khoảng thoải xuống nước tính từ mép bờ

-- Nhiễu theo khung gốc, wave = bước sóng: phóng to thế giới thì đồi núi, bờ biển phóng theo
local function grain(x: number, z: number, wave: number, seed: number): number
	return noise((x - SHIFT.X) / G / wave, (z - SHIFT.Y) / G / wave, seed)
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

-- ===== Các vùng đất =====
-- Đảo nhỏ giữa biển, mang phong cảnh của vùng Zone nhưng không có quái. Chỉ đi thuyền tới được.
WorldMap.Isles = {
	{ Id = "cove", Zone = "meadow", X = 120, Z = -590, R = 66, Chest = { -10, -30 }, Name = "Smuggler's Cove" },
	{ Id = "frost", Zone = "snow", X = -1190, Z = -1660, R = 62, Chest = { 2, -36 }, Name = "Frostbite Isle" },
}
-- Đảo hoang giữa biển. Chest = giấu một rương của vùng đó
WorldMap.Islets = {
	{ Kind = "grove", X = -700, Z = -345, Chest = "forest" }, { Kind = "palm", X = -1230, Z = -130, Chest = "desert" },
	{ Kind = "ember", X = -1700, Z = -470, Chest = "volcano" }, { Kind = "gem", X = -1960, Z = -1640, Chest = "crystal" },
	{ Kind = "palm", X = -170, Z = -345 }, { Kind = "arch", X = -960, Z = 170 }, { Kind = "arch", X = -640, Z = -1010 },
	{ Kind = "iceberg", X = -380, Z = -1330 }, { Kind = "iceberg", X = -640, Z = -1760 }, { Kind = "palm", X = -20, Z = -930 },
	{ Kind = "grove", X = 330, Z = -270 }, { Kind = "palm", X = -290, Z = 290 }, { Kind = "arch", X = 300, Z = -760 },
	{ Kind = "ember", X = -1700, Z = -1180 }, { Kind = "gem", X = -1130, Z = -2130 }, { Kind = "iceberg", X = -1430, Z = -1420 },
	{ Kind = "palm", X = -1560, Z = -90 }, { Kind = "ember", X = -2330, Z = -540 }, { Kind = "arch", X = -1500, Z = -1000 },
	{ Kind = "gem", X = -1990, Z = -2230 }, { Kind = "iceberg", X = -780, Z = -2160 },
}
for _, list in { WorldMap.Isles, WorldMap.Islets } :: { any } do
	for _, spot in list do
		local at = Zones.at(spot.X, spot.Z)
		spot.X, spot.Z = at.X, at.Y
	end
end
-- Mỗi vùng đất: tâm X, Z và bán kính bờ biển theo từng hướng 5 độ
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
-- thị trấn: bãi biển phía nam, mũi hải đăng phía đông nam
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
	return { A = a, B = b, Length = (b - a).Magnitude, Dir = (b - a).Unit }
end

-- Khoảng cách tới đoạn thẳng và vị trí dọc theo đoạn (stud, chưa kẹp)
local function along(s, x: number, z: number): (number, number)
	local dx, dz = x - s.A.X, z - s.A.Y
	local t = dx * s.Dir.X + dz * s.Dir.Y
	local c = clamp(t, 0, s.Length)
	return sqrt((dx - s.Dir.X * c) ^ 2 + (dz - s.Dir.Y * c) ^ 2), t
end

-- Khoảng cách từ bờ của riêng một vùng đất vào trong, theo khung gốc (chia cho K của vùng đất)
local function depthIn(l, x: number, z: number): number
	local dx, dz = x - l.X, z - l.Z
	local t = math.atan2(dz, dx) / (2 * math.pi) % 1 * STEPS
	local i = floor(t)
	return (lerp(l.Shore[i % STEPS], l.Shore[i % STEPS + 1], t - i) - sqrt(dx * dx + dz * dz)) / l.K
end

-- Eo đất nối hai vùng, điền ở phần LINKS: { A, B = vùng đất, Line, Width = nửa bề rộng }
local necks: { any } = {}
local SEAM = 70 -- hai bên ranh giới, phong cảnh hoà vào nhau trong quãng này

-- Độ sâu tính từ mép bờ vào trong theo khung gốc (1 = Zones.Grow stud thật, thị trấn và đảo nhỏ 1 = 1 stud; âm = ngoài biển), vùng chứa điểm đó, mã vùng đất.
-- Gần ranh giới hai vùng liền nhau trả thêm vùng bên kia và tỉ lệ pha (0 .. 0.5)
local function inland(x: number, z: number): (number, any, string?, any, number)
	local best, owner = -math.huge, nil
	for _, l in WorldMap.Lands do
		local dx, dz = x - l.X, z - l.Z
		if dx * dx + dz * dz < (l.Far + 60 * l.K) ^ 2 then
			local d = depthIn(l, x, z)
			if d > best then
				best, owner = d, l
			end
		end
	end
	local dv = 160 - sqrt((x - volcano.X) ^ 2 + (z - volcano.Y) ^ 2) / G
	if dv > best then
		best, owner = dv, landById.volcano
	end
	local other, mix, joined = nil, 0, -60
	for i, neck in necks do
		local d, t = along(neck.Line, x, z)
		local depth = neck.Width + noise(t / G / 64, i * 7.7, 3.1) * 34 - d / G
		if depth > joined then
			joined = depth
			local lead = depthIn(neck.A, x, z) - depthIn(neck.B, x, z) + grain(x, z, 27, 9.4) * 46 + grain(x, z, 11, 4.9) * 24
			owner, other = if lead >= 0 then neck.A else neck.B, if lead >= 0 then neck.B else neck.A
			mix = 0.5 * (1 - smooth(0, SEAM, abs(lead)))
		end
	end
	if joined > -60 then
		-- hợp mềm để góc giữa eo đất và bờ biển lượn tròn
		local k = max(54 - abs(best - joined), 0) / 54
		best = max(best, joined) + k * k * 13.5
	end
	if not owner then
		return -math.huge, nil, nil, nil, 0
	end
	return best + (if owner.K == 1 then noise(x / 46, z / 46, 5.7) else grain(x, z, 46, 5.7)) * 16 * owner.Sway, owner.Zone, owner.Id, other, mix
end
-- Dùng cho bản đồ: khoảng cách vào bờ và mã vùng đất
WorldMap.inland = inland

-- ===== Đường và cầu =====
-- Tuyến nối hai vùng: mỗi bên là chuỗi điểm { T, P } rẽ ra từ đường mòn, điểm cuối hướng sang bờ kia.
-- Thị trấn dùng { góc } = cổng ở góc đó. Neck = nửa bề rộng eo đất nối liền hai vùng, không có thì bắc cầu.
-- Vùng không có tên ở đây là đảo riêng, phải đi thuyền.
local LINKS: { any } = {
	{ "hub", "meadow", { { 210 } }, { { -150, 0 } } },
	{ "meadow", "forest", { { -30, 24 } }, { { -150, 0 }, { -182, 0 } }, Neck = 84 },
	{ "forest", "desert", { { -150, 0 }, { -182, 0 } }, { { -150, 0 } }, Neck = 80 },
	{ "desert", "snow", { { -26, 20 }, { -56, 100 } }, { { -150, 0 }, { -184, 0 } }, Neck = 76 },
}
-- Bến cảng: từ điểm { T, P } trên đường mòn đi theo hướng { dọc trục, ngang } ra tới biển. Đảo nhỏ dùng góc.
local PIERS: { any } = {
	{ "meadow", { 28, -12 }, { 0.12, 1 } },
	{ "forest", { -150, 0 }, { -0.3, 1 } },
	{ "desert", { 34, -16 }, { 0.2, -1 } },
	{ "snow", { -22, 26 }, { -0.25, -1 } },
	{ "volcano", { -150, 0 }, { -1, -0.1 } },
	{ "crystal", { -150, 0 }, { -1, 0.1 } },
	{ "cove", 118 },
	{ "frost", 40 },
}
local GATE = 118 -- cổng thị trấn cách tâm

WorldMap.Roads = {} -- đường mòn: { Zone (nil = thị trấn), Line }
WorldMap.Links = {} -- mọi tuyến đi bộ giữa hai vùng: { From, To = mã vùng đất, Zone = vùng cho kiểu cầu, Neck?, A, B, Length, Dir }
WorldMap.Bridges = {} -- riêng các tuyến phải bắc cầu
WorldMap.HubExits = {} -- { Angle, Zone } các cổng của thị trấn
WorldMap.Trails = {} :: { [string]: { Vector2 } } -- đường mòn trại -> đấu trường của từng vùng
WorldMap.LairFront = {} :: { [string]: Vector2 } -- hướng từ tâm sân boss ra lối vào
local function road(zone, points: { Vector2 })
	for i = 1, #points - 1 do
		if (points[i + 1] - points[i]).Magnitude > 4 then
			table.insert(WorldMap.Roads, { Zone = zone, Line = segment(points[i], points[i + 1]) } :: any)
		end
	end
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
-- đi từ a về phía b tới khi gần mép bờ thì đặt đầu cầu
local function landing(a: Vector2, b: Vector2): Vector2
	local dir, t = (b - a).Unit, 0
	while inland(a.X + dir.X * t, a.Y + dir.Y * t) > PLAIN + 4 do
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
			else
				table.insert(points, Zones.place(l.Zone, p[1], p[2]))
			end
		end
		ends[i] = if #points > 0 then points else { Vector2.new(l.X, l.Z) }
	end
	local a, b = ends[1][#ends[1]], ends[2][#ends[2]]
	local s: any = segment(landing(a, b), landing(b, a))
	s.From, s.To = link[1], link[2]
	s.Zone = landById[s.To].Zone
	s.Neck = link.Neck and link.Neck * G
	table.insert(WorldMap.Links, s)
	if s.Neck then
		-- hai vùng cùng san phẳng con đường chạy qua eo đất
		for i = 1, 2 do
			road(landById[link[i]].Zone, { a, b })
		end
	else
		table.insert(WorldMap.Bridges, s)
	end
	table.insert(ends[1], s.A)
	table.insert(ends[2], s.B)
	s.Walk = { ends[1], ends[2] } -- hai nhánh đường dẫn tới cầu, từ đường mòn ra bờ
	for i = 1, 2 do
		road(landById[link[i]].Zone, ends[i])
	end
	if s.From == "hub" then
		local angle = link[3][1][1]
		local out = Vector2.new(math.cos(math.rad(angle)), math.sin(math.rad(angle)))
		road(nil, { out * 60, out * GATE })
		table.insert(WorldMap.HubExits, { Angle = angle, Zone = s.Zone })
	end
end
-- eo đất chỉ có tác dụng sau khi mọi đầu tuyến đã tính xong theo bờ biển gốc
for _, s in WorldMap.Links do
	if s.Neck then
		table.insert(necks, { A = landById[s.From], B = landById[s.To], Width = s.Neck / G, Line = segment(s.A - s.Dir * 30 * G, s.B + s.Dir * 30 * G) })
	end
end

-- ===== Bến cảng =====
-- Docks: { Land, A = gốc bến trên bờ, Dir = hướng ra biển, Side, Length, Width, Head = { Length, Half } phần đầu bến rộng ra, Level }
WorldMap.Docks = {} :: { any }
WorldMap.DockOf = {} :: { [string]: any }
local LEVEL = 17
local function pier(id: string, a: Vector2, dir: Vector2, length: number, width: number, head: { Length: number, Half: number })
	local dock = { Land = id, A = a, Dir = dir, Side = Vector2.new(-dir.Y, dir.X), Length = length, Width = width, Head = head, Level = LEVEL }
	table.insert(WorldMap.Docks, dock)
	WorldMap.DockOf[id] = dock
end
-- thị trấn: đi thẳng từ quảng trường ra biển theo góc 0
WorldMap.Dock = { From = 136, To = 226, Width = 12, Level = LEVEL, Dir = Vector2.new(1, 0) }
pier("hub", Vector2.new(136, 0), Vector2.new(1, 0), 90, 12, { Length = 14, Half = 26 })
road(nil, { WorldMap.Dock.Dir * 96, WorldMap.Dock.Dir * 130 })
for _, spec in PIERS do
	local l = landById[spec[1]]
	local from, dir
	if spec[3] then
		from = Zones.place(l.Zone, spec[2][1], spec[2][2])
		dir = (l.Zone.Dir * spec[3][1] + l.Zone.Side * spec[3][2]).Unit
	else
		from, dir = Vector2.new(l.X, l.Z), Vector2.new(math.cos(math.rad(spec[2])), math.sin(math.rad(spec[2])))
	end
	local function shore(t: number): number
		return (inland(from.X + dir.X * t, from.Y + dir.Y * t))
	end
	local t = 0
	while shore(t) > 34 do
		t += 2
	end
	local a, length = from + dir * t, 50
	while shore(t + length) > -36 do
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
-- Bến tàu có mặt ván phủ lên (x, z), nới ra thêm grow stud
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

-- Độ cao mặt cầu tại vị trí dọc t
function WorldMap.deck(length: number, t: number): number
	-- cầu dài thì vồng cao cho thuyền chui qua
	return BASE + 1 + floor(math.sin(clamp(t / length, 0, 1) * math.pi) * clamp(length / 9, 4, 14) + 0.5)
end

function WorldMap.bridgeAt(x: number, z: number)
	for _, s in WorldMap.Bridges do
		local d, t = along(s, x, z)
		if d < WorldMap.BridgeWidth / 2 and t >= 0 and t <= s.Length then
			return s, t
		end
	end
	return nil, 0
end

-- ===== Nền phẳng cho công trình =====
-- Bán kính chiếm đất của từng loại địa danh
WorldMap.Foot = {
	windmill = 15, circle = 20, tower = 14, bigtree = 24, shrine = 18, ruins = 20, pyramid = 40, oasis = 25, bones = 28,
	ship = 26, gate = 18, altar = 20, nest = 19, spire = 18, skyisle = 22,
} :: { [string]: number }

-- Cổng phụ bản của vùng
function WorldMap.dungeonGate(zone): Vector2
	return zone.Camp + zone.Dir * 74 + zone.Side * 44
end

local pads = {} -- { X, Z, R, Zone, Level (tính lần đầu) }
for _, mark in Explore.List do
	table.insert(pads, { X = mark.X, Z = mark.Z, R = WorldMap.Foot[mark.Kind] + 6, Zone = mark.Zone, Level = nil :: number? })
end
for _, zone in Zones.List do
	local gate = WorldMap.dungeonGate(zone)
	table.insert(pads, { X = gate.X, Z = gate.Y, R = 20, Zone = zone.Id, Level = nil :: number? })
	table.insert(pads, { X = zone.Market.X, Z = zone.Market.Y, R = Zones.MarketRadius + 2, Zone = zone.Id, Level = WorldMap.Base :: number? }) -- khu chợ
end

-- ===== Sông, hồ =====
-- Toạ độ (T, P) như địa danh: T dọc theo trục vùng tính từ tâm, P lệch ngang. Sông bắt đầu từ thác trên mỏm đá rồi chảy ra biển.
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
} :: { any }

-- Dòng nước gần nhất của đảo và khoảng cách tới mép nước theo khung gốc (âm = ở trong lòng nước)
local function nearStream(zoneId: string, x: number, z: number): (any, number)
	local best, dist = nil, math.huge
	for _, w in WorldMap.Streams do
		if w.Zone == zoneId then
			for _, line in w.Lines do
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
local function wild(x: number, z: number, shore: number, zone, id: string?): (number, boolean)
	local h, rough = BASE, false
	if zone and id ~= zone.Id then
		return h + clamp(grain(x, z, 40, 7.3) * 6, -1, 4), false -- đảo chặng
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
			h = lerp(BASE, h, 0.3 + 0.7 * smooth(12, 84, shore)) -- đồi thấp dần ra biển, luôn có bãi thoải
		end

		-- dãy núi chắn phía ngoài khơi
		local dx, dz = (x - zone.Center.X) / G, (z - zone.Center.Y) / G
		local long = zone.Long / G
		local out = (dx * zone.Dir.X + dz * zone.Dir.Y) / max(1, sqrt(dx * dx + dz * dz))
		local rim = smooth(0.25, 0.7, out) * (1 - smooth(30, 66, shore)) * smooth(6, 22, shore)
		local vd = sqrt((x - volcano.X) ^ 2 + (z - volcano.Y) ^ 2) / G
		rim *= smooth(160, 200, vd) -- chân núi lửa chỉ là bãi đá thoai thoải
		if zone.Id == "snow" then
			-- đảo tuyết: mỗi khoảng giữa hai khe là một đỉnh nhọn dốc đều bốn phía
			local wave = (math.atan2(dx * -zone.Dir.Y + dz * zone.Dir.X, dx * zone.Dir.X + dz * zone.Dir.Y) * long / 18.2 + zone.Index * 1.7) / (2 * math.pi)
			local across = abs(wave % 1 - 0.5) * 3
			local deep = if shore < 34 then (34 - shore) / 27 else (shore - 34) / 46
			local cone = max(0, 1 - sqrt(across * across + deep * deep) - grain(x, z, 26, 5.7) * 0.14)
			local tall = 52 + 34 * abs(math.sin(floor(wave) * 2.4 + 0.7))
			h += smooth(0.2, 0.5, out) * cone * tall
			rough = cone > 0.05 and out > 0.3
			rim = 0
		end
		if rim > 0.02 then
			-- cứ khoảng 100 stud bờ biển có một khe núi thông ra biển để lên bờ được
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
	local shore, zone, id, other, mix = inland(x, z)
	if shore < -26 then
		return FLOOR, false, false
	end
	local h, rough = wild(x, z, shore, zone, id)
	if mix > 0.02 then
		-- hai bên ranh giới dốc thoải vào nhau
		h = lerp(h, (wild(x, z, shore, other.Zone, other.Id)), mix)
		rough = rough and mix < 0.12
	end
	local flat = false
	-- bãi biển thoải dần xuống nước
	if shore < PLAIN and not rough then
		h = lerp(WorldMap.WaterLevel - 1, h, smooth(-4, PLAIN, shore))
	end
	if zone then
		for _, pad in pads do
			local d = if pad.Zone == zone.Id then sqrt((x - pad.X) ^ 2 + (z - pad.Z) ^ 2) else math.huge
			if d < pad.R + 34 then
				if not pad.Level then
					local ps, pz, pid = inland(pad.X, pad.Z)
					-- cạnh đường, trại hay đấu trường thì cùng độ cao với chúng, còn lại theo địa hình
					local at = Vector2.new(pad.X, pad.Z)
					local low = not WorldMap.offRoad(zone, pad.X, pad.Z, pad.R + 32) or (zone.Camp - at).Magnitude < pad.R + 60 or (zone.Arena - at).Magnitude < pad.R + zone.Lair.Radius + 26
					pad.Level = if low then BASE else floor(clamp((wild(pad.X, pad.Z, ps, pz, pid)), BASE - 1, BASE + 20) + 0.5)
				end
				local f = 1 - smooth(pad.R + 3, pad.R + 34, d)
				h = lerp(h, pad.Level :: number, f)
				rough = rough and f < 0.4
				flat = flat or f == 1
			end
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
		if road.Zone == zone then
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
	-- đất dưới cầu và hai đầu cầu không nhô quá mặt cầu
	if h > BASE then
		for _, bridge in WorldMap.Bridges do
			local d = along(bridge, x, z)
			local half = WorldMap.BridgeWidth / 2
			if d < half + 26 then
				local keep = smooth(half + 8, half + 26, d)
				h = lerp(BASE, h, keep)
				rough = rough and keep > 0.5
				flat = flat or keep == 0
			end
		end
	end
	return lerp(FLOOR, h, smooth(-24, -4, shore)), rough, flat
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
	local shore, zone = inland(x, z)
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
local function cellHeight(ix: number, iz: number): number
	local key = (ix + 512) * 1024 + iz + 512
	local h = heights[key]
	if h then
		return h
	end
	local x, z = (ix + 0.5) * CELL, (iz + 0.5) * CELL
	local bed, top, kind = channel(x, z)
	if bed then
		wet[key] = { Top = top, Kind = kind }
		heights[key] = bed
		return bed
	end
	local y, rough, flat = surface(x, z)
	h = floor(y + 0.5)
	if not flat then
		-- núi dùng ô 2x2 và bậc 4 stud cho ra khối lớn
		local by, brough, bflat = surface((floor(ix / 2) + 0.5) * 2 * CELL, (floor(iz / 2) + 0.5) * 2 * CELL)
		local _, zone = inland(x, z)
		if rough and zone and zone.Id == "snow" then
			h = floor(y / 4 + 0.5) * 4 -- đỉnh tuyết giữ ô nhỏ cho dốc mịn
		elseif brough and not bflat and by > BASE + 3 then
			h = floor(by / 4 + 0.5) * 4
		elseif rough then
			h = floor(min(y, max(by, BASE + 3)) + 0.5)
		end
		local now = h :: number
		if now > WorldMap.WaterLevel + 4 and now < 34 and lavaPool(zone, x, z) then
			h = now - 1
		end
	end
	-- đáy biển gộp thành bậc lớn cho nhẹ
	local deep: number = h
	if deep < WorldMap.WaterLevel - 1 and deep > FLOOR then
		local wide = surface((ix // 2 * 2 + 1) * CELL, (iz // 2 * 2 + 1) * CELL)
		h = if wide > 5 then WorldMap.WaterLevel - 4 else FLOOR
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

-- Mặt đất (không tính cầu)
function WorldMap.land(x: number, z: number): number
	return cellHeight(floor(x / CELL), floor(z / CELL))
end

-- Chỗ đứng được: mặt cầu, cầu cảng, mặt đất hoặc mặt nước
function WorldMap.height(x: number, z: number): number
	local river = WorldMap.waterAt(x, z)
	local h = max(WorldMap.land(x, z), if river then river.Top else WorldMap.WaterLevel)
	local dock = WorldMap.dockAt(x, z)
	if dock then
		return max(h, dock.Level)
	end
	local s, t = WorldMap.bridgeAt(x, z)
	return if s then max(h, WorldMap.deck(s.Length, t)) else h
end

-- Vùng tại toạ độ, nil = thị trấn / ngoài biển / trên cầu
function WorldMap.zoneAt(x: number, z: number)
	local shore, zone = inland(x, z)
	return if shore > -10 then zone else nil
end

function WorldMap.material(x: number, z: number, h: number): Enum.Material
	local shore, zone = inland(x, z)
	local river = WorldMap.waterAt(x, z)
	if river and zone then
		return if river.Kind == "lava" then Enum.Material.CrackedLava elseif river.Kind == "ice" then Enum.Material.Ice elseif river.Kind == "slime" then Enum.Material.Glass elseif river.Kind == "void" then Enum.Material.ForceField elseif zone.Id == "crystal" then Enum.Material.Limestone else Enum.Material.Mud
	end
	if h <= WorldMap.WaterLevel + 2 or shore < 22 and h <= WorldMap.WaterLevel + 5 then
		return if zone and zone.Id == "volcano" then Enum.Material.Basalt elseif zone and zone.Id == "snow" then Enum.Material.Glacier else Enum.Material.Sand
	end
	for _, road in WorldMap.Roads do
		if road.Zone == zone and along(road.Line, x, z) < 9 then
			return if zone then zone.Path else Enum.Material.Cobblestone
		end
	end
	if not zone then
		return Enum.Material.Grass
	end
	if zone.Id == "volcano" then
		local vd = sqrt((x - volcano.X) ^ 2 + (z - volcano.Y) ^ 2) / G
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
	if zone.Id ~= "volcano" and grain(x, z, 34, 11.5) > 0.4 then
		return zone.Patch
	end
	return zone.Material
end

-- Cách xa mọi con đường ít nhất d stud
function WorldMap.offRoad(zone, x: number, z: number, d: number): boolean
	for _, road in WorldMap.Roads do
		if road.Zone == zone and along(road.Line, x, z) < d then
			return false
		end
	end
	return true
end

-- Cách xa mọi cây cầu (kể cả phần trên bờ) ít nhất d stud
function WorldMap.offBridge(x: number, z: number, d: number): boolean
	for _, bridge in WorldMap.Bridges do
		if along(bridge, x, z) < d then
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
		local shore, _, id = inland(x, z)
		return id == "hub" and shore > 0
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
local function islandOf(x: number, z: number): string?
	local dock = WorldMap.dockAt(x, z)
	if dock then
		return dock.Land
	end
	local shore, _, id = inland(x, z)
	return if shore < -10 then nil else id
end

WorldMap.landAt = islandOf -- mã vùng đất tại toạ độ, nil = ngoài biển

-- Đi trong cùng một vùng: thẳng tới đích, vướng vịnh biển thì vòng qua giữa vùng
local function blocked(x: number, z: number, tx: number, tz: number): boolean
	local dx, dz = tx - x, tz - z
	local dist = sqrt(dx * dx + dz * dz)
	for t = 20, dist - 20, 10 do
		if inland(x + dx * t / dist, z + dz * t / dist) < 19 then
			return true
		end
	end
	return false
end
local straight = false -- đang tính cho Router: không vòng qua giữa vùng, Router tự tìm lối
local function across(id: string?, x: number, z: number, tx: number, tz: number): (number, number)
	local l = id and landById[id]
	if l and not straight and (x - l.X) ^ 2 + (z - l.Z) ^ 2 > 20 ^ 2 and blocked(x, z, tx, tz) then
		return l.X, l.Z
	end
	return tx, tz
end

-- Độ dài đường đi từ mỗi vùng tới goal, tính bằng số chặng: qua cầu hay eo đất là 1, xuống hoặc rời thuyền là 10 (đi bộ được thì đi bộ)
local BOARD = 10
local reach: { [string]: { [string]: number } } = {}
local function hops(goal: string): { [string]: number }
	local dist = reach[goal]
	if dist then
		return dist
	end
	dist = { [goal] = 0 }
	reach[goal] = dist
	local function relax(a: string, b: string, cost: number): boolean
		if dist[a] and dist[a] + cost < (dist[b] or math.huge) then
			dist[b] = dist[a] + cost
			return true
		end
		return false
	end
	local busy = true
	while busy do
		busy = false
		for _, s in WorldMap.Links do
			busy = relax(s.From, s.To, 1) or relax(s.To, s.From, 1) or busy
		end
		for _, dock in WorldMap.Docks do
			busy = relax(dock.Land, "sea", BOARD) or relax("sea", dock.Land, BOARD) or busy
		end
	end
	return dist
end

-- Đi bộ từ vùng này sang vùng kia có phải lên thuyền không
function WorldMap.needBoat(from: string?, to: string?): boolean
	if not from or not to or from == to then
		return false
	end
	local dist = hops(to)
	for _ = 1, 12 do
		if from == to then
			return false
		end
		local next
		for _, s in WorldMap.Links do
			local other = if s.From == from then s.To elseif s.To == from then s.From else nil
			if other and math.abs(dist[from] - dist[other] - 1) < 0.01 then
				next = other
			end
		end
		if not next then
			return true
		end
		from = next
	end
	return true
end

-- Tuyến cầu hoặc eo đất đang đứng trên đó
local function linkAt(x: number, z: number): (any, number)
	for _, s in WorldMap.Links do
		local d, t = along(s, x, z)
		if d < (s.Neck or WorldMap.BridgeWidth / 2) and t >= 0 and t <= s.Length then
			return s, t
		end
	end
	return nil, 0
end

-- Điểm cần đi bộ tới tiếp theo để đến (tx, tz) mà không lao xuống biển.
-- Đích ở đảo khác thì dẫn ra đầu bến cảng gần nhất, phần còn lại đi thuyền (SeaMap.route).
function WorldMap.waypoint(x: number, z: number, tx: number, tz: number): (number, number)
	local here, goal = islandOf(x, z), islandOf(tx, tz)
	local on, t = linkAt(x, z)
	local mine, mt, ms = WorldMap.dockAt(x, z)
	local toward, tt, ts = WorldMap.dockAt(tx, tz)

	if goal and here and here ~= goal and WorldMap.DockOf[here] and hops(goal)[here] then
		-- chặng kế tiếp là ra biển: đích tạm là đầu bến của vùng đang đứng
		local dist, walk = hops(goal), false
		for _, s in WorldMap.Links do
			local other = if s.From == here then s.To elseif s.To == here then s.From else nil
			walk = walk or other ~= nil and abs(dist[here] - dist[other :: string] - 1) < 0.01
		end
		if not walk then
			toward = WorldMap.DockOf[here]
			tt, ts = toward.Length - 4, 0
			local p = pierPoint(toward, tt, ts)
			tx, tz, goal = p.X, p.Y, here
		end
	end

	-- bến cảng: vào ra theo trục giữa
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
			return across(here, x, z, mouth.X, mouth.Y)
		end
		local p = pierPoint(toward, max(tt, 4), 0)
		return p.X, p.Y
	end

	if not goal or here == goal and (not on or on.Neck and not blocked(x, z, tx, tz)) then
		return across(here, x, z, tx, tz)
	end
	local dist = hops(goal)
	if on then
		-- đi hết cầu rồi mới rẽ
		local back = (dist[on.From] or math.huge) < (dist[on.To] or math.huge)
		if (if back then t else on.Length - t) > 2 then
			local exit = if back then on.A - on.Dir * 14 else on.B + on.Dir * 14
			return exit.X, exit.Y
		end
	end
	if here == goal then
		return across(here, x, z, tx, tz)
	end
	local best, bestDist = nil, math.huge
	for _, s in WorldMap.Links do
		local near, far, entry = nil, nil, nil
		if here == s.From then
			near, far, entry = s.From, s.To, s.A
		elseif here == s.To then
			near, far, entry = s.To, s.From, s.B
		end
		local gate = if near and (dist[far] or math.huge) < (dist[near] or math.huge) then entry elseif not here then (if (s.A - Vector2.new(x, z)).Magnitude < (s.B - Vector2.new(x, z)).Magnitude then s.A else s.B) else nil
		if gate then
			local d = (gate - Vector2.new(x, z)).Magnitude
			if d < bestDist then
				best, bestDist = gate + (if gate == s.A then s.Dir else -s.Dir) * 6, d
			end
		end
	end
	if best then
		return across(here, x, z, best.X, best.Y)
	end
	return tx, tz
end

-- Như waypoint nhưng trong cùng một vùng thì chỉ thẳng tới đích của chặng, dù có vịnh biển hay hồ chắn giữa
function WorldMap.stop(x: number, z: number, tx: number, tz: number): (number, number)
	straight = true
	local px, pz = WorldMap.waypoint(x, z, tx, tz)
	straight = false
	return px, pz
end

return WorldMap
