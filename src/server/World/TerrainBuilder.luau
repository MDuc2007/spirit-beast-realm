--!native
--[[
	Mặt đất dạng khối vuông. Mỗi bậc độ cao là các tấm lớn gộp từ nhiều ô cùng loại đất; tấm thấp được phép chạy
	ngầm dưới đất cao hơn nên số khối ít mà không hở. Vách núi gồm lớp phủ mỏng ở trên và các vỉa đá xếp lớp ở dưới.
	Sông, hồ dùng nước của Roblox Terrain để bơi được. Ngoài dãy núi viền không dựng gì, chỉ có tường vô hình.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Build = require(script.Parent.Build)

local TerrainBuilder = {}

local CELL, BOUNDS = WorldMap.Cell, WorldMap.Bounds
local N = 512 -- lệch chỉ số ô cho khoá luôn dương
local LIMIT = 24 -- cạnh dài nhất của một tấm (ô)
local W = 4096
local BED = 8 -- bề dày một vỉa đá
local rgb = Color3.fromRGB
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

-- Loại đất (WorldMap.material) -> { màu, chất liệu thật }
local LOOK = {
	[M.Grass] = { rgb(104, 186, 78), M.Grass }, [M.LeafyGrass] = { rgb(62, 136, 74), M.Grass }, [M.Ground] = { rgb(158, 198, 86), M.Grass },
	[M.Mud] = { rgb(128, 94, 64), M.Ground }, [M.Sand] = { rgb(250, 222, 158), M.Sand }, [M.Sandstone] = { rgb(228, 172, 106), M.Sandstone },
	[M.Snow] = { rgb(246, 250, 255), M.Snow }, [M.Glacier] = { rgb(170, 218, 246), M.Glacier }, [M.Ice] = { rgb(190, 222, 242), M.Ice },
	[M.Basalt] = { rgb(92, 78, 88), M.Basalt }, [M.CrackedLava] = { rgb(255, 112, 36), M.Neon }, [M.Rock] = { rgb(146, 146, 154), M.Rock },
	[M.Slate] = { rgb(132, 100, 190), M.Slate }, [M.Limestone] = { rgb(178, 134, 226), M.Limestone }, [M.Pavement] = { rgb(210, 192, 240), M.Pavement },
	[M.Cobblestone] = { rgb(192, 184, 170), M.Cobblestone },
	-- bốn vùng cuối: rêu đầm lầy, bùn rêu, đường ván; cỏ anh đào, cánh hoa, đá lát; đá cao nguyên, cỏ xám, sỏi; cẩm thạch, mây, gạch vàng
	[M.Fabric] = { rgb(84, 122, 78), M.Grass }, [M.Leather] = { rgb(96, 98, 66), M.Ground }, [M.Cardboard] = { rgb(140, 116, 84), M.Ground },
	[M.Carpet] = { rgb(136, 194, 98), M.Grass }, [M.Plaster] = { rgb(248, 182, 206), M.Grass }, [M.Brick] = { rgb(218, 208, 196), M.Cobblestone },
	[M.Concrete] = { rgb(112, 126, 150), M.Rock }, [M.Granite] = { rgb(112, 146, 124), M.Grass }, [M.Pebble] = { rgb(176, 180, 192), M.Cobblestone },
	[M.Marble] = { rgb(240, 238, 232), M.Marble }, [M.Salt] = { rgb(186, 222, 160), M.Grass }, [M.CeramicTiles] = { rgb(240, 208, 132), M.Pavement },
	-- hào khu boss: thạch của King Slime, hư không của Void Lord
	[M.Glass] = { rgb(84, 204, 255), M.Glass }, [M.ForceField] = { rgb(112, 44, 206), M.Neon },
}
-- Ba màu vỉa đá xen kẽ của từng đảo + chất liệu
local ROCK = {
	hub = { rgb(158, 146, 130), rgb(134, 122, 112), rgb(178, 164, 142), M.Rock },
	meadow = { rgb(158, 146, 130), rgb(134, 122, 112), rgb(178, 164, 142), M.Rock },
	forest = { rgb(124, 122, 118), rgb(100, 104, 100), rgb(142, 136, 124), M.Slate },
	desert = { rgb(220, 154, 96), rgb(190, 116, 74), rgb(240, 192, 130), M.Sandstone },
	snow = { rgb(150, 168, 194), rgb(132, 150, 180), rgb(170, 188, 210), M.Slate },
	volcano = { rgb(82, 68, 78), rgb(64, 52, 62), rgb(104, 80, 82), M.Basalt },
	crystal = { rgb(108, 84, 160), rgb(86, 66, 134), rgb(136, 106, 192), M.Slate },
	swamp = { rgb(86, 92, 78), rgb(70, 74, 66), rgb(104, 108, 88), M.Slate },
	sakura = { rgb(152, 136, 142), rgb(130, 114, 124), rgb(178, 158, 160), M.Rock },
	thunder = { rgb(92, 104, 134), rgb(74, 84, 114), rgb(114, 128, 158), M.Slate },
	sky = { rgb(226, 220, 208), rgb(206, 196, 180), rgb(242, 236, 224), M.Marble },
}

local function block(parent: Instance, size: Vector3, position: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = "Ground"
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = Build.tint(color, material)
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanTouch = false
	part.Parent = parent
	return part
end
local function deco(part: Part): Part
	part.CanCollide = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- Phủ các ô trong list bằng ít hình chữ nhật nhất: mỗi lượt lấy tấm phủ được nhiều ô mới nhất.
-- Tấm được trải qua mọi ô mà free(key) cho phép; want(key): ô còn cần phủ.
local ORDERS = { { 1, 3, 2, 4 }, { 2, 4, 1, 3 } } -- nới hết trục X trước hoặc hết trục Z trước
local function cover(list: { number }, free: (number) -> boolean, want: (number) -> boolean, emit: (number, number, number, number, number) -> ())
	local function grow(key: number, order: { number }): (number, number, number, number, number)
		local x0, x1, z0, z1 = 0, 0, 0, 0
		local function open(side: number): boolean
			if side == 1 or side == 3 then
				if x1 - x0 >= LIMIT then
					return false
				end
				local x = if side == 1 then x1 + 1 else x0 - 1
				local base = key + x * W
				for z = z0, z1 do
					if not free(base + z) then
						return false
					end
				end
				if side == 1 then
					x1 = x
				else
					x0 = x
				end
			else
				if z1 - z0 >= LIMIT then
					return false
				end
				local z = if side == 2 then z1 + 1 else z0 - 1
				for x = x0, x1 do
					if not free(key + x * W + z) then
						return false
					end
				end
				if side == 2 then
					z1 = z
				else
					z0 = z
				end
			end
			return true
		end
		for _, side in order do
			while open(side) do
			end
		end
		local gain = 0
		for x = x0, x1 do
			local base = key + x * W
			for z = z0, z1 do
				if want(base + z) then
					gain += 1
				end
			end
		end
		return gain, x0, x1, z0, z1
	end
	-- xếp ô theo số ô phủ được; lấy ra thì tính lại, còn đứng đầu mới dựng
	local buckets: { [number]: { number } }, top = {}, 0
	local function push(key: number, gain: number)
		local bucket = buckets[gain]
		if bucket then
			table.insert(bucket, key)
		else
			buckets[gain] = { key }
		end
		top = math.max(top, gain)
	end
	local function best(key: number): (number, number, number, number, number)
		local g, x0, x1, z0, z1 = 0, 0, 0, 0, 0
		for _, order in ORDERS do
			local g2, a0, a1, b0, b1 = grow(key, order)
			if g2 > g then
				g, x0, x1, z0, z1 = g2, a0, a1, b0, b1
			end
		end
		return g, x0, x1, z0, z1
	end
	local function run()
		while top > 0 do
			local bucket = buckets[top]
			local key = bucket and table.remove(bucket)
			if not key then
				top -= 1
			elseif want(key) then
				local g, x0, x1, z0, z1 = best(key)
				if g >= top then
					emit(key, x0, x1, z0, z1)
				else
					push(key, g)
				end
			end
		end
	end
	-- gieo từ các ô ở góc mảng trước (ô giữa mảng cho cùng một tấm), rồi vét phần còn sót
	for _, key in list do
		if not want(key - 1) and not want(key - W) or not want(key + 1) and not want(key + W) then
			push(key, (best(key)))
		end
	end
	run()
	for _, key in list do
		if want(key) then
			push(key, (best(key)))
			run()
		end
	end
end

function TerrainBuilder.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Ground"
	folder.Parent = root
	local rng = Random.new(7)
	local built = 0
	local function pace()
		built += 1
		if built % 400 == 0 then
			task.wait()
		end
	end

	-- 1. Đọc độ cao + loại đất từng ô, bỏ qua phần ngoài thế giới
	local height, kind, levels = {}, {}, {}
	local wets: { number }, pools: { number } = {}, {}
	for ix = BOUNDS.X0 // CELL, BOUNDS.X1 // CELL - 1 do
		for iz = BOUNDS.Z0 // CELL, BOUNDS.Z1 // CELL - 1 do
			local h = WorldMap.cellHeight(ix, iz)
			if h > WorldMap.Void then
				local key = (ix + N) * W + iz + N
				local x, z = (ix + 0.5) * CELL, (iz + 0.5) * CELL
				height[key] = h
				kind[key] = WorldMap.material(x, z, h)
				levels[h] = levels[h] or {}
				table.insert(levels[h], key)
				if WorldMap.waterAt(x, z) then
					table.insert(wets, key)
				elseif h < WorldMap.WaterLevel then
					table.insert(pools, key)
				end
			end
		end
	end
	local function at(key: number, dx: number, dz: number): (number, number)
		return (key // W - N + dx) * CELL, (key % W - N + dz) * CELL
	end
	local function lowest(key: number): number
		-- ô ngoài thế giới: không ai thấy vách phía đó nên không cần lấp
		return math.min(height[key + 1] or math.huge, height[key - 1] or math.huge, height[key + W] or math.huge, height[key - W] or math.huge)
	end
	local function rocks(key: number)
		local zone = WorldMap.zoneAt(at(key, 0.5, 0.5))
		return ROCK[if zone then zone.Id else "hub"]
	end
	-- đáy của vỉa đá chứa độ cao y (các vỉa bắt đầu từ 4, 12, 20...)
	local function seam(y: number): number
		return math.floor((y - 4) / BED) * BED + 4
	end
	local function strata(key: number, a0: number, a1: number, b0: number, b1: number, low: number, high: number)
		local look, index = rocks(key), seam(low + 0.01) // BED
		local jut = if index % 2 == 1 then 0.9 else 0 -- vỉa nhô ra thụt vào
		local x, z = at(key, (a0 + a1 + 1) / 2, (b0 + b1 + 1) / 2)
		local color: Color3 = look[index % 3 + 1] :: any
		block(folder, V((a1 - a0 + 1) * CELL + jut, high - low, (b1 - b0 + 1) * CELL + jut), V(x, (low + high) / 2, z),
			color:Lerp(if rng:NextNumber() < 0.5 then WHITE else BLACK, rng:NextNumber() * 0.06), look[4] :: any)
		pace()
	end

	-- 2. Lớp mặt của từng bậc
	local seams: { [number]: { number } } = {} -- vỉa đá cần lấp: đáy vỉa -> các ô lộ vách
	for level, all in levels do
		local done, groups = {}, {}
		for _, key in all do
			local group = groups[kind[key]]
			if group then
				table.insert(group, key)
			else
				groups[kind[key]] = { key }
			end
		end
		for material: Enum.Material, list in groups do
			local function want(k: number): boolean
				return height[k] == level and kind[k] == material and not done[k]
			end
			cover(list, function(k)
				local h = height[k]
				return h ~= nil and (h > level or h == level and kind[k] == material and not done[k])
			end, want, function(key, x0, x1, z0, z1)
				-- co lại quanh các ô thuộc bậc này, tìm đáy đủ sâu để không hở vách
				local a0, a1, b0, b1, bottom = math.huge, -math.huge, math.huge, -math.huge, level - 1
				for x = x0, x1 do
					for z = z0, z1 do
						local k = key + x * W + z
						if height[k] == level then
							done[k] = true
							a0, a1, b0, b1 = math.min(a0, x), math.max(a1, x), math.min(b0, z), math.max(b1, z)
							bottom = math.min(bottom, lowest(k))
						end
					end
				end
				bottom -= 1
				local look = LOOK[material]
				local x, z = at(key, (a0 + a1 + 1) / 2, (b0 + b1 + 1) / 2)
				local size = V((a1 - a0 + 1) * CELL, 0, (b1 - b0 + 1) * CELL)
				-- bậc cao sáng hơn bậc thấp + lệch tông nhẹ; cát sát nước sẫm hơn
				local tone = math.clamp((level - WorldMap.Base) * 0.011, -0.08, 0.12) + (rng:NextNumber() - 0.5) * 0.06
				if material == M.Sand and level <= WorldMap.WaterLevel + 1 then
					tone -= 0.12
				end
				local color: Color3 = look[1] :: any
				color = if tone > 0 then color:Lerp(WHITE, tone) else color:Lerp(BLACK, -tone)
				local real: Enum.Material = look[2] :: any
				local drop = level - 1 - bottom
				if drop < 5 or real == M.Sand or real == M.Neon or level <= WorldMap.WaterLevel then
					-- lệch rất nhỏ để hai vách trùng nhau không nhấp nháy; dòng dung nham nhô khỏi vách đá
					local grow = if real == M.Neon and drop >= 4 then 1.6 else (level % 5) * 0.012
					block(folder, size + V(grow, level - bottom, grow), V(x, (level + bottom) / 2, z), color, real)
					pace()
					return
				end
				-- vách: lớp phủ mỏng nhô ra ngoài (tuyết trên núi dày hơn), dưới là đất hoặc đá
				local lip = if material == M.Snow and level >= 26 then 3 else 1.4
				block(folder, size + V(0.8, lip, 0.8), V(x, level - lip / 2, z), color, real)
				pace()
				if WorldMap.border(x, z) < WorldMap.Range - 12 then
					-- núi viền thế giới: một khối đá liền, không chia vỉa
					block(folder, size + V(0, level - lip - bottom, 0), V(x, (level - lip + bottom) / 2, z), rocks(key)[level // 8 % 3 + 1] :: any, rocks(key)[4] :: any)
					pace()
					return
				elseif level < 24 then
					block(folder, size + V(0, level - 1.4 - bottom, 0), V(x, (level - 1.4 + bottom) / 2, z), rgb(134, 100, 70), M.Ground)
					pace()
					return
				end
				local low = seam(level - lip - 0.1)
				strata(key, a0, a1, b0, b1, math.max(low, bottom), level - lip)
				if bottom < low then
					for dx = a0, a1 do
						for dz = b0, b1 do
							local k = key + dx * W + dz
							if height[k] == level then
								local s = low - BED
								while s + BED > lowest(k) - 1 and s >= -BED do
									seams[s] = seams[s] or {}
									table.insert(seams[s], k)
									s -= BED
								end
							end
						end
					end
				end
			end)
		end
	end

	-- 3. Vỉa đá của vách núi, gộp xuyên lòng núi
	for low, list in seams do
		local top = low + BED
		local need = {}
		for _, key in list do
			need[key] = true
		end
		cover(list, function(k)
			local h = height[k]
			return h ~= nil and h - 1.5 >= top
		end, function(k)
			return need[k] == true
		end, function(key, x0, x1, z0, z1)
			for x = x0, x1 do
				for z = z0, z1 do
					need[key + x * W + z] = nil
				end
			end
			strata(key, x0, x1, z0, z1, math.max(low, 0), top)
		end)
	end

	-- 4. Hồ, sông, thác
	local terrain = workspace.Terrain
	terrain:Clear()
	terrain.WaterColor = rgb(24, 146, 196)
	terrain.WaterTransparency = 0.55
	terrain.WaterReflectance = 0.6
	terrain.WaterWaveSize = 0.16
	terrain.WaterWaveSpeed = 8
	-- hồ: gộp các ô liền nhau theo trục Z
	local filled = {}
	local pool = {}
	for _, key in pools do
		pool[key] = true
	end
	for _, key in pools do
		if not filled[key] then
			local n = 0
			while pool[key + n] and not filled[key + n] do
				filled[key + n] = true
				n += 1
			end
			local x, z = at(key, 0.5, n / 2)
			terrain:FillBlock(CF(x, WorldMap.WaterLevel / 2 + 2, z), V(CELL, WorldMap.WaterLevel - 4, n * CELL), M.Water)
		end
	end
	-- tường vô hình dọc đường viền, phòng khi có người trèo được lên núi
	local list = WorldMap.Border
	for i, a in list do
		local b = list[i % #list + 1]
		local mid, along = (a + b) / 2, b - a
		local wall = block(folder, V(8, 700, along.Magnitude + 8), V(mid.X, 300, mid.Y), rgb(255, 255, 255), M.SmoothPlastic)
		wall.Name = "Edge"
		wall.CFrame = CFrame.lookAt(V(mid.X, 300, mid.Y), V(b.X, 300, b.Y))
		wall.Transparency, wall.CastShadow, wall.CanQuery = 1, false, false
	end
	TerrainBuilder.water(folder, terrain, height, wets, at)
	return built
end

-- Đổ nước vào lòng sông và dựng màn nước ở chỗ mực nước tụt xuống
function TerrainBuilder.water(folder: Instance, terrain: any, height: { [number]: number }, wets: { number }, at: (number, number, number) -> (number, number))
	local function info(key: number)
		return WorldMap.waterAt(at(key, 0.5, 0.5))
	end
	local filled = {}
	for _, key in wets do
		local w = info(key)
		if w.Kind == "water" and not filled[key] then
			-- gộp các ô liền nhau theo trục Z
			local n = 0
			while true do
				local k = key + n
				local other = height[k] and info(k)
				if not other or other.Top ~= w.Top or other.Kind ~= "water" or filled[k] then
					break
				end
				filled[k] = true
				n += 1
			end
			local bottom = if w.Top > 24 then w.Top - 2 else WorldMap.WaterLevel
			local x, z = at(key, 0.5, n / 2)
			terrain:FillBlock(CF(x, (w.Top + bottom) / 2, z), V(CELL, w.Top - bottom, n * CELL), M.Water)
		end
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local k = key + d[1] * W + d[2]
			local other = height[k] and info(k)
			local low = if other then other.Top elseif (height[k] or 0) < WorldMap.WaterLevel then WorldMap.WaterLevel else nil
			if low and low < w.Top and w.Kind ~= "ice" then
				TerrainBuilder.fall(folder, V(select(1, at(key, 0.5 + d[1] / 2, 0.5)), 0, select(2, at(key, 0.5, 0.5 + d[2] / 2))), V(d[1], 0, d[2]), low, w.Top, w.Kind == "lava")
			end
		end
	end
end

-- Màn nước (hoặc dung nham) rộng một ô, đổ từ top xuống low theo hướng dir
function TerrainBuilder.fall(folder: Instance, edge: Vector3, dir: Vector3, low: number, top: number, lava: boolean)
	local side = V(math.abs(dir.Z), 0, math.abs(dir.X))
	local k = CELL / 8 -- kích thước dưới đây ghi theo ô 8 stud
	local tall = top - low
	local function sheet(offset: number, width: number, thick: number, y0: number, y1: number, out: number, color: Color3, material: Enum.Material, clear: number)
		local part = block(folder, side * width * k + dir * dir * thick + V(0, y1 - y0, 0), edge + side * offset * k + dir * out + V(0, (y0 + y1) / 2, 0), color, material)
		part.Name = "Fall"
		part.Transparency = clear
		return deco(part)
	end
	if lava then
		sheet(0, 7.4, 1.6, low - 0.5, top + 0.2, 0.6, rgb(255, 110, 36), M.Neon, 0)
		sheet(-1.6, 1.4, 0.6, low, top, 1.6, rgb(255, 196, 84), M.Neon, 0)
		sheet(1.8, 1, 0.6, low, top - 1, 1.6, rgb(255, 170, 60), M.Neon, 0)
		if tall > 8 then
			sheet(0, 9, 5, low - 0.4, low + 0.5, 4, rgb(255, 206, 96), M.Neon, 0)
		end
		return
	end
	sheet(0, 7.8, 1, low - 1, top + 0.1, 0.4, rgb(120, 206, 238), M.Glass, 0.35)
	if tall < 8 then
		sheet(0, 7, 1.6, low - 0.2, low + 0.35, 1.6, rgb(244, 252, 255), M.SmoothPlastic, 0.25)
		return
	end
	for i = -1, 1 do
		sheet(i * 2.5 + 0.3, 0.9 + (i % 2) * 0.5, 0.5, low, top - (i % 2) * 0.6, 1.1, rgb(240, 251, 255), M.SmoothPlastic, 0.25)
	end
	sheet(0, 8, 1.4, top - 0.6, top + 0.3, 0.2, rgb(236, 250, 255), M.SmoothPlastic, 0.2)
	-- bọt trắng dưới chân thác
	for i = -1, 1 do
		sheet(i * 2.9, 2.6, 2.6, low - 0.6, low + 1.1 - math.abs(i) * 0.4, 2.2, rgb(250, 254, 255), M.SmoothPlastic, 0.12)
	end
	local foam = sheet(0, 11, 5, low - 0.2, low + 0.2, 4.4, rgb(236, 250, 255), M.SmoothPlastic, 0.4)
	Build.emitter(foam, "smoke_main.dds", rgb(240, 250, 255), {
		Rate = 10, Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(50, 50),
		Size = NumberSequence.new(2.4, 5), Transparency = NumberSequence.new(0.7, 1), LightEmission = 0.3,
	})
end

return TerrainBuilder
