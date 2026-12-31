--!native
--[[
	Cỏ, hoa, lá rụng, gợn cát, vệt tuyết, khe nứt, mép đường sờn, bọt sóng ven bờ. Chỉ vẽ quanh camera của từng máy bằng một nhóm khối dùng lại,
	nên server không tốn khối nào và máy yếu vẽ ít hơn. Vị trí tính từ toạ độ nên đi rồi quay lại vẫn y nguyên.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Explore = require(Shared.Config.Explore)
local Look = require(Shared.Look)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local M = Enum.Material
local sin, cos, floor, pi = math.sin, math.cos, math.floor, math.pi
local STEP = 4 -- mỗi ô 4 stud có nhiều nhất một khóm
local WATER = WorldMap.WaterLevel
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

local Foliage = {}

type Piece = { Size: Vector3, CFrame: CFrame, Color: Color3, Material: Enum.Material, Clear: number?, Round: boolean? }

-- Màu và chất liệu thấy được của từng loại đất (theo World/TerrainBuilder), để vụn đất ở ranh giới hợp màu
local GROUND: { [Enum.Material]: { any } } = {
	[M.Grass] = { rgb(112, 189, 87), M.Grass }, [M.LeafyGrass] = { rgb(72, 142, 83), M.Grass }, [M.Ground] = { rgb(163, 201, 94), M.Grass },
	[M.Mud] = { rgb(136, 104, 75), M.Ground }, [M.Sand] = { rgb(250, 222, 158), M.Sand }, [M.Sandstone] = { rgb(229, 175, 112), M.Sandstone },
	[M.Snow] = { rgb(246, 250, 255), M.Snow }, [M.Glacier] = { rgb(170, 218, 246), M.Glacier }, [M.Ice] = { rgb(190, 222, 242), M.Ice },
	[M.Basalt] = { rgb(112, 99, 108), M.Basalt }, [M.Rock] = { rgb(157, 157, 164), M.Rock }, [M.Slate] = { rgb(144, 116, 196), M.Slate },
	[M.Limestone] = { rgb(182, 140, 227), M.Limestone }, [M.Pavement] = { rgb(210, 192, 240), M.Pavement }, [M.Cobblestone] = { rgb(197, 190, 177), M.Cobblestone },
}
local GREEN = { rgb(122, 204, 88), rgb(150, 220, 98), rgb(98, 178, 76) }
-- Fill: tỉ lệ ô có khóm. Kinds: { cách vẽ, trọng số } cộng dồn tới 1
local STYLE: { [string]: any } = {
	hub = { Fill = 0.52, Blade = GREEN, Stone = rgb(170, 168, 172), Kinds = { { "patch", 0.2 }, { "grass", 0.68 }, { "flower", 0.92 }, { "stone", 1 } } },
	meadow = { Fill = 0.74, Blade = GREEN, Stone = rgb(168, 164, 160), Kinds = { { "patch", 0.22 }, { "grass", 0.58 }, { "tall", 0.72 }, { "flower", 0.94 }, { "stone", 1 } } },
	forest = { Fill = 0.76, Blade = { rgb(78, 156, 82), rgb(104, 178, 88), rgb(60, 132, 74) }, Stone = rgb(130, 132, 128), Kinds = { { "patch", 0.18 }, { "grass", 0.4 }, { "fern", 0.6 }, { "leaves", 0.82 }, { "shroom", 0.9 }, { "flower", 0.94 }, { "stone", 1 } } },
	desert = { Fill = 0.5, Blade = { rgb(206, 178, 104), rgb(186, 156, 88), rgb(222, 196, 124) }, Stone = rgb(212, 160, 104), Kinds = { { "ripple", 0.62 }, { "patch", 0.74 }, { "grass", 0.86 }, { "stone", 1 } } },
	snow = { Fill = 0.46, Blade = { rgb(150, 176, 170), rgb(186, 208, 206), rgb(128, 156, 154) }, Stone = rgb(150, 166, 192), Kinds = { { "drift", 0.6 }, { "patch", 0.74 }, { "grass", 0.84 }, { "stone", 1 } } },
	volcano = { Fill = 0.5, Stone = rgb(78, 66, 76), Kinds = { { "crack", 0.16 }, { "patch", 0.7 }, { "stone", 0.92 }, { "shard", 1 } }, Shard = { rgb(255, 122, 44), rgb(70, 56, 74) } },
	crystal = { Fill = 0.56, Blade = { rgb(188, 150, 246), rgb(150, 112, 220), rgb(214, 180, 255) }, Stone = rgb(120, 96, 176), Kinds = { { "patch", 0.32 }, { "grass", 0.6 }, { "shard", 0.84 }, { "stone", 1 } }, Shard = { rgb(120, 230, 255), rgb(236, 130, 220), rgb(178, 120, 250) } },
}
local PETALS = { rgb(255, 122, 152), rgb(255, 214, 84), rgb(252, 250, 255), rgb(178, 146, 255), rgb(255, 150, 80), rgb(116, 170, 250) }
local LEAVES = { rgb(196, 122, 62), rgb(222, 164, 74), rgb(150, 92, 58), rgb(116, 150, 72) }

local function hash(x: number, z: number, k: number): number
	local n = sin(x * 127.1 + z * 311.7 + k * 74.7) * 43758.5453
	return n - floor(n)
end

-- Khóm tại ô (gx, gz); nil nếu ô trống hoặc là công trình
local function tuft(gx: number, gz: number): { Piece }?
	local x, z = (gx + 0.2 + hash(gx, gz, 1) * 0.6) * STEP, (gz + 0.2 + hash(gx, gz, 2) * 0.6) * STEP
	local cell = WorldMap.Cell
	local h = WorldMap.land(x, z)
	local list: { Piece } = {}
	local base = 0
	local function add(dx: number, y: number, dz: number, size: Vector3, turn: CFrame, color: Color3, material: Enum.Material?, clear: number?)
		table.insert(list, { Size = size, CFrame = CF(x + dx, base + y, z + dz) * turn, Color = color, Material = material or M.SmoothPlastic, Clear = clear })
	end
	-- phía mép ô gần nhất theo hai trục
	local mx, mz = (gx % 2) * 2 - 1, (gz % 2) * 2 - 1

	if h < WATER then
		-- bọt trắng nơi sóng chạm bờ
		base = WATER + 0.06
		for _, d in { { mx, 0 }, { 0, mz } } do
			if WorldMap.land(x + d[1] * STEP, z + d[2] * STEP) > WATER and not WorldMap.dockAt(x, z) then
				local ex, ez = (gx + 0.5 + d[1] * 0.5) * STEP - x, (gz + 0.5 + d[2] * 0.5) * STEP - z
				local w, k = 0.6 + hash(gx, gz, 7) * 0.7, hash(gx, gz, 8)
				local far = 1.7 + k * 0.9
				local turn = A(0, if d[1] ~= 0 then pi / 2 else 0, 0)
				add(ex - d[1] * w * 0.5, 0, ez - d[2] * w * 0.5, V(4.1, 0.12, w), turn, rgb(250, 254, 255), nil, 0.15)
				add(ex - d[1] * far, -0.02, ez - d[2] * far, V(2 + k * 1.6, 0.1, 0.3), turn, rgb(226, 246, 252), nil, 0.4)
			end
		end
		return if #list > 0 then list else nil
	end
	-- không để khóm thò ra mép bậc đất
	x = math.clamp(x, x // cell * cell + 1, x // cell * cell + cell - 1)
	z = math.clamp(z, z // cell * cell + 1, z // cell * cell + cell - 1)
	local zone = WorldMap.zoneAt(x, z)
	local id = if zone then zone.Id elseif WorldMap.landAt(x, z) == "hub" then "hub" else nil
	local style = id and STYLE[id]
	local ground = WorldMap.material((x // cell + 0.5) * cell, (z // cell + 0.5) * cell, h) -- xét ở tâm ô như lúc dựng đất
	if not style or WorldMap.waterAt(x, z) or ground == M.CrackedLava then
		return nil
	end
	base = h
	local here = Vector2.new(x, z)
	local bare = false -- chỗ chỉ trải vụn phẳng, không mọc gì
	if zone then
		if (here - zone.Market).Magnitude < Zones.MarketRadius + 2 or (here - zone.Arena).Magnitude < zone.Lair.Radius - 6 or WorldMap.bridgeAt(x, z) then
			return nil
		end
		bare = (here - zone.Camp).Magnitude < 33 or not WorldMap.offRoad(zone, x, z, 9)
		for _, mark in Explore.ByZone[zone.Id] do
			if (here - Vector2.new(mark.X, mark.Z)).Magnitude < WorldMap.Foot[mark.Kind] * 0.9 then
				return nil
			end
		end
	else
		local r = math.sqrt(x * x + z * z)
		if r < 58 then
			return nil
		end
		-- tránh đường ra cổng, ruộng, nhà, các quầy và bến cảng
		for i = 0, 11 do
			local a = i * pi / 6
			local t, s = x * cos(a) + z * sin(a), math.abs(-x * sin(a) + z * cos(a))
			if t > 0 and s < (if i == 7 or i == 9 then 9 elseif r > 150 then 0 elseif i == 0 then 14 elseif i % 2 == 1 or r < 112 then 26 else 0) then
				return nil
			end
		end
	end
	local look = GROUND[ground]

	-- mép hai loại đất: vụn của bên này lấn sang bên kia cho đường thẳng thành sờn
	if look then
		for i, d in { { mx, 0 }, { 0, mz } } do
			local nx, nz = (x // cell + 0.5 + d[1]) * cell, (z // cell + 0.5 + d[2]) * cell
			local other = WorldMap.material(nx, nz, WorldMap.land(nx, nz))
			local mine = GROUND[other]
			if mine and other ~= ground and WorldMap.land(nx, nz) == h and not WorldMap.waterAt(nx, nz) then
				local k = hash(gx, gz, 10 + i)
				local ex, ez = (gx + 0.5 + d[1] * 0.5) * STEP - x, (gz + 0.5 + d[2] * 0.5) * STEP - z
				local along = (hash(gx, gz, 12 + i) - 0.5) * 1.6
				local wide = 1.6 + k * 2
				local tone = (mine[1] :: Color3):Lerp(if k > 0.5 then WHITE else BLACK, 0.05)
				add(ex - d[1] * 0.3 + math.abs(d[2]) * along, -0.03 + k * 0.03, ez - d[2] * 0.3 + math.abs(d[1]) * along, V(wide, 0.14, 1.5 + hash(gx, gz, 14 + i) * 1.8), A(0, (k - 0.5) * 0.24, 0), tone, mine[2])
				if k > 0.6 then
					add(ex - d[1] * 1.7 - math.abs(d[2]) * along, -0.01, ez - d[2] * 1.7 - math.abs(d[1]) * along, V(0.9 + k * 0.5, 0.14, 0.9), CF(), tone, mine[2])
				end
			end
		end
	end

	local group = math.noise(x / 38, z / 38, 4.4) -- chỗ rậm chỗ thưa
	if hash(gx, gz, 3) > style.Fill * (1 + group * 0.9) then
		return if #list > 0 then list else nil
	end
	local k5, k6, turn = hash(gx, gz, 5), hash(gx, gz, 6), hash(gx, gz, 9) * 2 * pi
	local soil: Color3 = if look then look[1] else style.Stone

	local function patch(tone: Color3, w: number, d: number, material: any)
		if not Look.Pixel then -- vệt đất tròn
			local size = (w + d) / 2
			add(0, -0.02 + k5 * 0.02, 0, V(0.12, size, size), A(0, 0, pi / 2), tone, material)
			add(cos(turn) * size * 0.4, -0.02 + k6 * 0.02, -sin(turn) * size * 0.4, V(0.11, size * 0.8, size * 0.8), A(0, 0, pi / 2), tone, material)
			list[#list].Round, list[#list - 1].Round = true, true
			return
		end
		add(0, -0.02 + k5 * 0.02, 0, V(w, 0.12, d), A(0, (k6 - 0.5) * 0.2, 0), tone, material)
		add(cos(turn) * w * 0.36, -0.02 + k6 * 0.02, -sin(turn) * w * 0.36, V(w * 0.7, 0.11, d * 1.3), A(0, (k5 - 0.5) * 0.2, 0), tone, material)
	end
	local function stones()
		local s = 0.6 + k6 * 0.8
		add(0, s * 0.2, 0, V(s, s * 0.62, s * 0.8), A(0.1, turn, 0.14), style.Stone, M.Slate)
		add(s * 0.8, s * 0.1, 0.3, V(s * 0.6, s * 0.4, s * 0.6), A(0, turn + 1, 0.1), style.Stone:Lerp(rgb(20, 16, 40), 0.14), M.Slate)
		if k5 > 0.5 then
			add(-s * 0.6, 0.06, s * 0.7, V(s * 0.4, 0.26, s * 0.36), A(0, turn + 2, 0), style.Stone:Lerp(WHITE, 0.14), M.Slate)
		end
	end
	if bare or not (zone == nil or ground == zone.Material or ground == zone.Patch) then
		-- đường, trại, bãi biển: vệt đất đậm nhạt, sỏi lẻ
		if look and k5 < 0.6 then
			patch(soil:Lerp(if k6 > 0.5 then WHITE else BLACK, 0.05 + k6 * 0.04), 2 + k6 * 2.4, 1.6 + k5 * 2, look[2])
		elseif not bare and h > WATER + 1 or k5 > 0.9 then
			stones()
		end
		return if #list > 0 then list else nil
	end

	-- lá cỏ mọc toả, ngả ra ngoài
	local function blades(n: number, tall: number, spread: number)
		for i = 0, n - 1 do
			local a = turn + i * 2.4
			local reach, high = spread * (0.35 + (i % 3) * 0.32), tall * (1 - (i % 3) * 0.2)
			add(cos(a) * reach, high * 0.44, sin(a) * reach, V(0.3, high, 0.16), A(0, -a - pi / 2, 0) * A(-0.12 - (i % 3) * 0.13, 0, 0), style.Blade[(i + floor(k6 * 9)) % #style.Blade + 1], M.Grass)
		end
	end
	local roll, kind = hash(gx, gz, 4), "stone"
	for _, entry in style.Kinds do
		if roll < entry[2] then
			kind = entry[1]
			break
		end
	end
	if kind == "patch" then
		patch(soil:Lerp(if group > 0 then WHITE else rgb(20, 30, 50), 0.07 + k5 * 0.06), 2.6 + k6 * 2.6, 2 + k5 * 2.4, if look then look[2] else M.Slate)
	elseif kind == "grass" then
		blades(4, 0.9 + k5 * 0.7, 0.8)
	elseif kind == "tall" then
		blades(5, 1.9 + k5 * 0.9, 0.9)
		add(0.2, 2.3 + k5 * 0.6, 0.1, V(0.26, 0.7, 0.26), A(0.1, turn, 0.2), rgb(226, 206, 128))
	elseif kind == "flower" then
		-- cùng một bãi thì cùng một loài hoa
		local kindOf = floor(hash(x // 24, z // 24, 21) * #PETALS) + 1
		local petal, tall = PETALS[if k6 > 0.8 then kindOf % #PETALS + 1 else kindOf], 1 + k5 * 0.8
		add(0, tall / 2, 0, V(0.16, tall, 0.16), A(0.06, turn, 0.06), style.Blade[3], M.Grass)
		if kindOf == 4 or kindOf == 6 then
			-- bông chùm đứng
			add(0, tall + 0.4, 0, V(0.42, 1, 0.42), A(0, turn, 0.06), petal)
			add(0.5, tall * 0.7, 0.3, V(0.34, 0.8, 0.34), A(0, turn, -0.1), petal:Lerp(WHITE, 0.2))
			add(0.5, tall * 0.2, 0.3, V(0.14, tall * 0.5, 0.14), A(0, turn, 0), style.Blade[3], M.Grass)
		else
			add(0, tall, 0, V(1.05, 0.2, 0.42), A(0.16, turn, 0), petal)
			add(0, tall + 0.02, 0, V(0.42, 0.2, 1.05), A(0.16, turn, 0), petal:Lerp(WHITE, 0.14))
			add(0, tall + 0.14, 0, V(0.36, 0.2, 0.36), A(0.16, turn, 0), if petal == PETALS[2] then rgb(206, 120, 60) else PETALS[2])
		end
		add(0.24, 0.28, 0, V(0.7, 0.12, 0.26), A(0, turn, 0.5), style.Blade[1], M.Grass)
	elseif kind == "fern" then
		for i = 0, 5 do
			local a = turn + i * pi / 3
			local long = 1.5 + (i % 2) * 0.5
			add(cos(a) * long * 0.5, 0.75 + (i % 2) * 0.2, sin(a) * long * 0.5, V(long, 0.12, 0.5), A(0, -a, 0) * A(0, 0, 0.42 + (i % 2) * 0.16), style.Blade[i % 2 + 1], M.Grass)
		end
	elseif kind == "leaves" then
		for i = 0, 3 do
			local a = turn + i * 1.9
			add(cos(a) * (0.5 + i * 0.35), 0.08 + i * 0.01, sin(a) * (0.5 + i * 0.35), V(0.7, 0.08, 0.42), A(0.06, a * 2, 0.08), LEAVES[(i + floor(k6 * 7)) % #LEAVES + 1])
		end
	elseif kind == "shroom" then
		local cap = if k6 > 0.5 then rgb(226, 92, 84) else rgb(238, 170, 96)
		for i = 0, 1 do
			local s = 1 - i * 0.36
			if not Look.Pixel then
				for _, ring in { { 0.36, 0.8, 0.34, rgb(244, 234, 214) }, { 0.86, 0.4, 1.1, cap }, { 1.1, 0.24, 0.7, cap:Lerp(WHITE, 0.3) } } :: { { any } } do
					add(i * 0.8, ring[1] * s, i * 0.5, V(ring[2] * s, ring[3] * s, ring[3] * s), A(0, 0, pi / 2), ring[4])
					list[#list].Round = true
				end
				continue
			end
			add(i * 0.8, 0.36 * s, i * 0.5, V(0.34 * s, 0.8 * s, 0.34 * s), A(0, turn, 0), rgb(244, 234, 214))
			add(i * 0.8, 0.86 * s, i * 0.5, V(1.1 * s, 0.4 * s, 1.1 * s), A(0, turn, 0), cap)
			add(i * 0.8, 1.1 * s, i * 0.5, V(0.66 * s, 0.24 * s, 0.66 * s), A(0, turn + 0.6, 0), cap:Lerp(WHITE, 0.3))
		end
	elseif kind == "ripple" or kind == "drift" then
		-- gợn cát, vệt tuyết: các dải song song theo hướng gió
		local wind = 0.5 + math.noise(x / 90, z / 90, 8.1) * 1.2
		for i = -1, 1 do
			local long = 2.6 + hash(gx, gz, 16 + i) * 2.2
			local tone = if kind == "ripple" then soil:Lerp(if i == 0 then rgb(255, 246, 214) else rgb(206, 146, 92), if i == 0 then 0.5 else 0.2) else (if i == 0 then WHITE else rgb(206, 224, 246))
			add(-sin(wind) * i * 1 + i * 0.4, 0.02, cos(wind) * i * 1, V(long, 0.16 + (i % 2) * 0.05, 0.36), A(0, -wind, 0), tone, if look then look[2] else nil)
		end
	elseif kind == "crack" then
		-- khe nứt gấp khúc: viền đen, ruột đỏ
		local px, pz, a = 0, 0, turn
		for i = 0, 1 do
			local long = 1.4 + hash(gx, gz, 17 + i) * 2
			local qx, qz = px + cos(a) * long / 2, pz + sin(a) * long / 2
			add(qx, 0.01, qz, V(long + 0.5, 0.12, 0.8), A(0, -a, 0), rgb(52, 42, 50), M.Basalt)
			add(qx, 0.03, qz, V(long, 0.13, 0.24), A(0, -a, 0), if k6 > 0.4 then rgb(255, 116, 40) else rgb(196, 62, 34), M.Neon)
			px, pz, a = px + cos(a) * long, pz + sin(a) * long, a + (k5 - 0.5) * 1.5 + 0.2
		end
	elseif kind == "shard" then
		for i = 0, 2 do
			local a, tall = turn + i * 2.1, (1.1 + k5 * 0.8) * (1 - i * 0.25)
			add(cos(a) * i * 0.35, tall * 0.4, sin(a) * i * 0.35, V(0.36, tall, 0.36), A(0, -a, 0) * A(0, 0.7, -0.12 - i * 0.2), style.Shard[(i + floor(k6 * 5)) % #style.Shard + 1], if i == 0 then M.Neon else M.Glass)
		end
	else
		stones()
	end
	return list
end

-- Nhớ lại các ô đã tính
local cache: { [number]: any } = {}
local stored = 0
local function at(gx: number, gz: number): { Piece }?
	local key = (gx + 2048) * 4096 + gz + 2048
	local found = cache[key]
	if found == nil then
		if stored > 12000 then
			table.clear(cache)
			stored = 0
		end
		found = tuft(gx, gz) or false
		cache[key] = found
		stored += 1
	end
	return found or nil
end

-- Khối cỏ hoa trong bán kính r quanh (x, z), gần trước xa sau, nhiều nhất limit khối. Ngoài nửa bán kính chỉ giữ phần lớn của khóm
function Foliage.around(x: number, z: number, r: number, limit: number?): { Piece }
	local spots, list = {}, {}
	local n = math.ceil(r / STEP)
	local cx, cz = x // STEP, z // STEP
	for dx = -n, n do
		for dz = -n, n do
			local d = dx * dx + dz * dz
			if d <= n * n then
				local pieces = at(cx + dx, cz + dz)
				if pieces then
					table.insert(spots, { d, pieces })
				end
			end
		end
	end
	table.sort(spots, function(a, b)
		return a[1] < b[1]
	end)
	local near, most = (n * 0.55) ^ 2, limit or math.huge
	for _, spot in spots do
		for i, piece in spot[2] :: { Piece } do
			if #list >= most then
				return list
			elseif i <= 3 or spot[1] < near then
				table.insert(list, piece)
			end
		end
	end
	return list
end

-- Số khối và bán kính vẽ của máy
function Foliage.budget(touch: boolean): (number, number)
	return if touch then 260 else 900, if touch then 36 else 64
end

function Foliage.start()
	local touch = UserInputService.TouchEnabled
	local limit, radius = Foliage.budget(touch)
	local folder = Instance.new("Folder")
	folder.Name = "Foliage"
	folder.Parent = Workspace
	local pool, used, owner = {}, {}, {} -- khối, mảnh đang mang, mảnh -> khối
	local last: Vector3? = nil

	local function refresh(x: number, z: number)
		local want, keep = Foliage.around(x, z, radius, limit), {}
		for i = 1, #want do
			keep[want[i]] = true
		end
		local spare = {}
		for i, part in pool do
			local piece = used[i]
			if not piece or not keep[piece] then
				if piece then
					owner[piece] = nil
					used[i] = nil
				end
				table.insert(spare, i)
			end
		end
		for piece in keep do
			if owner[piece] then
				continue
			end
			local i = table.remove(spare)
			if not i then
				i = #pool + 1
				local part = Instance.new("Part")
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
				part.Parent = folder
				pool[i] = part
			end
			local part = pool[i]
			part.Size, part.Color, part.Material, part.CFrame = piece.Size, piece.Color, piece.Material, piece.CFrame
			part.Shape = if piece.Round then Enum.PartType.Cylinder else Enum.PartType.Block
			part.Transparency = piece.Clear or 0
			used[i], owner[piece] = piece, i
		end
		-- khối thừa cất xuống dưới đáy biển
		for _, i in spare do
			pool[i].CFrame = CF(0, -200, 0)
		end
	end

	task.spawn(function()
		while true do
			task.wait(0.35)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local p = root.Position
				if not last or (V(p.X, 0, p.Z) - last).Magnitude > 7 then
					last = V(p.X, 0, p.Z)
					refresh(p.X, p.Z)
				end
			end
		end
	end)
end

return Foliage
