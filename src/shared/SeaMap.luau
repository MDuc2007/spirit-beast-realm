--!native
--[[
	Biển: chỗ nào thuyền đi được, tìm đường biển tới một bến, chỗ hạ thuyền, chỗ lên bờ.
	Tính từ WorldMap nên máy chủ và máy người chơi cho cùng một kết quả, không cần raycast.
]]
local WorldMap = require(script.Parent.WorldMap)
local Zones = require(script.Parent.Config.Zones)

local SeaMap = {}

local WATER, DEEP = WorldMap.WaterLevel, WorldMap.WaterLevel - 4 -- đáy cao hơn DEEP là quá nông
local floor, sqrt, cos, sin = math.floor, math.sqrt, math.cos, math.sin
local V2 = Vector2.new

-- ===== Vật cản hình tròn trên mặt nước: đảo hoang, hải đăng, thuyền neo, trụ cầu =====
SeaMap.Lighthouse = V2(cos(math.rad(-4)) * 352, sin(math.rad(-4)) * 352)
-- Thuyền lớn đứng yên để ngắm: { X, Z, góc quay (độ), kiểu }. Mũi thuyền hướng -Z khi góc = 0
SeaMap.Ships = {
	{ X = -330, Z = 150, Yaw = 35, Style = "trader" },
	{ X = -520, Z = -1190, Yaw = 200, Style = "pirate" },
	{ X = -1420, Z = -760, Yaw = 80, Style = "trader" },
	{ X = -1900, Z = -1380, Yaw = 300, Style = "pirate" },
}
for _, ship in SeaMap.Ships do
	local at = Zones.at(ship.X, ship.Z)
	ship.X, ship.Z = at.X, at.Y
end
local BUCKET = 64
local reefs: { [number]: { any } } = {}
local function bucket(ix: number, iz: number): number
	return (ix + 512) * 1024 + iz + 512
end
local function reef(x: number, z: number, r: number)
	local item = { x, z, r }
	for ix = floor((x - r - 8) / BUCKET), floor((x + r + 8) / BUCKET) do
		for iz = floor((z - r - 8) / BUCKET), floor((z + r + 8) / BUCKET) do
			local key = bucket(ix, iz)
			reefs[key] = reefs[key] or {}
			table.insert(reefs[key], item)
		end
	end
end
for _, islet in WorldMap.Islets do
	if islet.Kind == "arch" then
		-- hai chân vòm, ở giữa chui lọt
		reef(islet.X - 15, islet.Z, 8)
		reef(islet.X + 15, islet.Z, 8)
	else
		reef(islet.X, islet.Z, if islet.Kind == "grove" then 16.5 else 14.5)
	end
end
reef(SeaMap.Lighthouse.X, SeaMap.Lighthouse.Y, 21)
for _, ship in SeaMap.Ships do
	local a = math.rad(ship.Yaw)
	for _, t in { -22, -11, 0, 11 } do
		reef(ship.X + sin(a) * t, ship.Z + cos(a) * t, 7)
	end
end
for x = 165, 217, 13 do -- hai tàu lớn neo hai bên bến thị trấn
	reef(x, 19.5, 7)
	reef(x, -19.5, 7)
end
for _, s in WorldMap.Bridges do
	-- cứ ba cọc lan can có một cặp trụ cắm xuống biển (xem World/Bridges)
	local count = floor(s.Length / 27)
	for i = 0, count, 3 do
		local at = s.A + s.Dir * (i / count * s.Length)
		for _, side in { -6, 6 } do
			reef(at.X - s.Dir.Y * side, at.Y + s.Dir.X * side, 3)
		end
	end
end

-- Một điểm trên mặt nước có đủ sâu và trống không
function SeaMap.open(x: number, z: number, grow: number?): boolean
	if WorldMap.land(x, z) > DEEP then
		return false
	end
	local more = grow or 0
	local near = reefs[bucket(floor(x / BUCKET), floor(z / BUCKET))]
	if near then
		for _, item in near do
			if (item[1] - x) ^ 2 + (item[2] - z) ^ 2 < (item[3] + more) ^ 2 then
				return false
			end
		end
	end
	if WorldMap.dockAt(x, z, 1 + more) then
		return false
	end
	-- gầm cầu phải cao hơn đầu người lái
	local bridge, t = WorldMap.bridgeAt(x, z)
	return not bridge or WorldMap.deck(bridge.Length, t) >= WATER + 14
end

-- Cả thân thuyền dài length, rộng width đặt tại (x, z), mũi theo (dx, dz)
function SeaMap.fits(x: number, z: number, dx: number, dz: number, length: number, width: number): boolean
	local bow, side = length / 2, width / 2
	for _, p in { { 0, 0 }, { bow, 0 }, { -bow, 0 }, { bow * 0.55, side }, { bow * 0.55, -side }, { -bow * 0.8, side }, { -bow * 0.8, -side } } do
		if not SeaMap.open(x + dx * p[1] - dz * p[2], z + dz * p[1] + dx * p[2]) then
			return false
		end
	end
	return true
end

local function inBounds(x: number, z: number): boolean
	local b = WorldMap.Bounds
	return x > b.X0 - 60 and x < b.X1 + 120 and z > b.Z0 - 60 and z < b.Z1 + 60 -- mặt nước còn trải rộng thêm rất xa
end
SeaMap.inBounds = inBounds

-- Dời thuyền từ (x, z) đi (mx, mz). Vướng bờ thì trượt men theo bờ. Trả về vị trí mới và phần quãng đường đi được
local TURNS = { 0, 18, -18, 36, -36, 56, -56, 76, -76 }
function SeaMap.slide(x: number, z: number, mx: number, mz: number, dx: number, dz: number, length: number, width: number): (number, number, number)
	for _, deg in TURNS do
		local a = math.rad(deg)
		local c, s = cos(a), sin(a)
		local k = if deg == 0 then 1 else c * 0.85
		local nx, nz = x + (mx * c - mz * s) * k, z + (mx * s + mz * c) * k
		if inBounds(nx, nz) and SeaMap.fits(nx, nz, dx, dz, length, width) then
			return nx, nz, k
		end
	end
	return x, z, 0
end

-- Có nước sâu quanh đây không (để hiện nút gọi thuyền)
function SeaMap.nearWater(x: number, z: number): boolean
	if SeaMap.open(x, z) then
		return true
	end
	for i = 0, 7 do
		local a = i * math.pi / 4
		for r = 16, 32, 16 do
			if SeaMap.open(x + cos(a) * r, z + sin(a) * r) then
				return true
			end
		end
	end
	return false
end

-- Chỗ hạ thuyền gần (x, z) nhất: vị trí và hướng mũi quay ra khơi. taken(x, z) = chỗ đã có thuyền khác
function SeaMap.launch(x: number, z: number, length: number, width: number, taken: ((number, number) -> boolean)?): (Vector2?, Vector2?)
	local function good(p: Vector2, dir: Vector2): boolean
		return SeaMap.fits(p.X, p.Y, dir.X, dir.Y, length, width) and not (taken and taken(p.X, p.Y))
	end
	-- đứng trên bến: xếp thuyền quanh đầu bến
	local dock = WorldMap.dockAt(x, z, 6)
	if dock then
		local reach = dock.Head.Half + width / 2 + 3
		for _, spot in { { dock.Length + length / 2 + 3, 0 }, { dock.Length - 4, reach }, { dock.Length - 4, -reach }, { dock.Length + length / 2 + 3, 16 }, { dock.Length + length / 2 + 3, -16 }, { dock.Length + length * 1.5 + 6, 0 } } do
			local p = WorldMap.pierPoint(dock, spot[1], spot[2])
			if good(p, dock.Dir) then
				return p, dock.Dir
			end
		end
	end
	for r = 0, 60, 5 do
		for i = 0, if r == 0 then 0 else 15 do
			local a = i * math.pi / 8
			local p = V2(x + cos(a) * r, z + sin(a) * r)
			if SeaMap.open(p.X, p.Y) then
				local dir = if r > 0 then V2(cos(a), sin(a)) else V2(0, -1)
				-- quay mũi về phía thoáng nhất
				for _, turn in { 0, 90, -90, 180 } do
					local t = math.rad(turn)
					local d = V2(dir.X * cos(t) - dir.Y * sin(t), dir.X * sin(t) + dir.Y * cos(t))
					if good(p, d) then
						return p, d
					end
				end
			end
		end
	end
	return nil, nil
end

-- Chỗ đứng khô ráo gần nhất để rời thuyền: ưu tiên bến, rồi tới bãi cát. nil = đang ở giữa biển
function SeaMap.shore(x: number, z: number, range: number): Vector3?
	for _, dock in WorldMap.Docks do
		local head = WorldMap.pierPoint(dock, dock.Length - 4, 0)
		if (head - V2(x, z)).Magnitude < range + 10 then
			local d = V2(x, z) - head
			local side = math.clamp(d:Dot(dock.Side), -dock.Head.Half + 4, dock.Head.Half - 4)
			local p = WorldMap.pierPoint(dock, dock.Length - 5, side)
			return Vector3.new(p.X, dock.Level, p.Y)
		end
	end
	for r = 6, range, 4 do
		for i = 0, 15 do
			local a = i * math.pi / 8
			local px, pz = x + cos(a) * r, z + sin(a) * r
			local h = WorldMap.land(px, pz)
			if h > WATER and h <= WATER + 9 and not WorldMap.isRough(px, pz) then
				return Vector3.new(px, WorldMap.height(px, pz), pz)
			end
		end
	end
	-- đảo hoang không nằm trong địa hình: mặt đảo cao hơn nước 3 stud
	for _, islet in WorldMap.Islets do
		if islet.Kind ~= "arch" then
			local to = V2(islet.X - x, islet.Z - z)
			if to.Magnitude < range + 14 then
				local p = V2(islet.X, islet.Z) - (if to.Magnitude > 1 then to.Unit else V2(0, 1)) * 8
				return Vector3.new(p.X, WATER + 3, p.Y)
			end
		end
	end
	return nil
end

-- ===== Tìm đường biển: loang trên lưới ô lớn từ bến đích, mỗi đích tính một lần =====
local GRID = 40
local COLS = floor((WorldMap.Bounds.X1 - WorldMap.Bounds.X0) / GRID) + 6
local ROWS = floor((WorldMap.Bounds.Z1 - WorldMap.Bounds.Z0) / GRID) + 6
local ORIGIN = V2(WorldMap.Bounds.X0 - 2 * GRID, WorldMap.Bounds.Z0 - 2 * GRID)
local function centre(col: number, row: number): (number, number)
	return ORIGIN.X + (col + 0.5) * GRID, ORIGIN.Y + (row + 0.5) * GRID
end
local free: { [number]: boolean } = {}
local function sea(col: number, row: number): boolean
	if col < 0 or row < 0 or col >= COLS or row >= ROWS then
		return false
	end
	local key = row * COLS + col
	local known = free[key]
	if known == nil then
		local x, z = centre(col, row)
		known = WorldMap.inland(x, z) < -44 and SeaMap.open(x, z, 12)
		free[key] = known
	end
	return known
end
local DIRS = { { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 }, { 1, 1, 1.414 }, { 1, -1, 1.414 }, { -1, 1, 1.414 }, { -1, -1, 1.414 } }
local fields: { [string]: { [number]: number } } = {}
local function field(id: string, goal: Vector2): { [number]: number }
	local dist = fields[id]
	if dist then
		return dist
	end
	dist = {}
	fields[id] = dist
	local gc, gr = floor((goal.X - ORIGIN.X) / GRID), floor((goal.Y - ORIGIN.Y) / GRID)
	local queue: { number }, head = {}, 1
	for dc = -2, 2 do
		for dr = -2, 2 do
			if sea(gc + dc, gr + dr) then
				local x, z = centre(gc + dc, gr + dr)
				local key = (gr + dr) * COLS + gc + dc
				dist[key] = (V2(x, z) - goal).Magnitude / GRID
				table.insert(queue, key)
			end
		end
	end
	-- loang có sửa lại khi gặp đường ngắn hơn: lưới nhỏ nên đủ nhanh
	while queue[head] do
		local key = queue[head]
		head += 1
		local col, row = key % COLS, key // COLS
		for _, d in DIRS do
			local c, r = col + d[1], row + d[2]
			if sea(c, r) and (d[3] == 1 or sea(col + d[1], row) and sea(col, row + d[2])) then
				local k, cost = r * COLS + c, dist[key] + d[3]
				if cost < (dist[k] or math.huge) - 1e-6 then
					dist[k] = cost
					table.insert(queue, k)
				end
			end
		end
	end
	return dist
end

local function clear(x: number, z: number, tx: number, tz: number): boolean
	local dx, dz = tx - x, tz - z
	local d = sqrt(dx * dx + dz * dz)
	for t = 12, d, 12 do
		local px, pz = x + dx * t / d, z + dz * t / d
		if WorldMap.inland(px, pz) > -36 or not SeaMap.open(px, pz, 9) then
			return false
		end
	end
	return true
end

-- Đầu bến phía biển, nơi thuyền cập vào
function SeaMap.berth(id: string): Vector2?
	local dock = WorldMap.DockOf[id]
	return if dock then WorldMap.pierPoint(dock, dock.Length + 22, 0) else nil
end

-- Điểm thuyền nên hướng tới tiếp theo để cập bến của vùng id. Giá trị thứ hai: quãng đường biển còn lại (ước lượng)
function SeaMap.route(x: number, z: number, id: string): (Vector2?, number)
	local goal = SeaMap.berth(id)
	if not goal then
		return nil, 0
	end
	local straight = (goal - V2(x, z)).Magnitude
	if straight < 60 or clear(x, z, goal.X, goal.Y) then
		return goal, straight
	end
	local dist = field(id, goal)
	local col, row = floor((x - ORIGIN.X) / GRID), floor((z - ORIGIN.Y) / GRID)
	local best, key = math.huge, nil
	for dc = -2, 2 do
		for dr = -2, 2 do
			local k = (row + dr) * COLS + col + dc
			local cx, cz = centre(col + dc, row + dr)
			local d = if sea(col + dc, row + dr) and dist[k] then dist[k] + (V2(cx, cz) - V2(x, z)).Magnitude / GRID * 1.2 else math.huge
			if d < best and not clear(x, z, cx, cz) then
				d += 1000 -- khuất sau vật cản: chỉ dùng khi không còn ô nào khác
			end
			if d < best then
				best, key = d, k
			end
		end
	end
	if not key then
		return goal, straight
	end
	-- đi theo lưới xa nhất có thể mà vẫn nhìn thẳng thấy
	local left = best % 1000 * GRID
	local target: Vector2?
	for _ = 1, 40 do
		local cx, cz = centre(key % COLS, key // COLS)
		if target and (target - V2(x, z)).Magnitude > GRID / 2 and not clear(x, z, cx, cz) then -- còn trong ô của mình thì nhắm luôn ô kế, không thì thuyền lùi tới lùi lui quanh tâm ô
			break
		end
		target = V2(cx, cz)
		local c, r = key % COLS, key // COLS
		local low, next = dist[key], nil
		for _, d in DIRS do
			local k = (r + d[2]) * COLS + c + d[1]
			if sea(c + d[1], r + d[2]) and (dist[k] or math.huge) < low and (d[3] == 1 or sea(c + d[1], r) and sea(c, r + d[2])) then
				low, next = dist[k], k
			end
		end
		if not next then
			break
		end
		key = next
	end
	return target, left
end

-- Bến gần (x, z) nhất
function SeaMap.nearestDock(x: number, z: number): (any, number)
	local best, dist = nil, math.huge
	for _, dock in WorldMap.Docks do
		local d = (WorldMap.pierPoint(dock, dock.Length, 0) - V2(x, z)).Magnitude
		if d < dist then
			best, dist = dock, d
		end
	end
	return best, dist
end

-- Điểm ngẫu nhiên giữa biển để thả đồ trôi, cách bờ và vật cản
function SeaMap.randomPoint(rng: Random): Vector2?
	local b = WorldMap.Bounds
	for _ = 1, 40 do
		local x, z = rng:NextNumber(b.X0 + 60, b.X1 - 40), rng:NextNumber(b.Z0 + 60, b.Z1 - 60)
		local shore = WorldMap.inland(x, z)
		if shore < -60 and SeaMap.open(x, z, 14) then
			return V2(x, z)
		end
	end
	return nil
end

return SeaMap
