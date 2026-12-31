--[[
	Tìm đường đi bộ trên mặt đất: A* trên lưới ô 24 stud lấy từ WorldMap, tránh hồ, sông, vách núi, thích đường mòn.
	find(from, to) có nghỉ giữa chừng (mỗi khung hình chỉ tính vài ms) nên phải gọi trong một luồng riêng.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Explore = require(ReplicatedStorage.Shared.Config.Explore)
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)

local Router = {}
local CELL = 24
local LIMIT = 9000 -- số ô tối đa mỗi lần tìm
local SLICE = 0.003 -- giây tính liền một mạch
local V3 = Vector3.new
local DIAG = math.sqrt(2)
local STEPS = { { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 }, { 1, 1, DIAG }, { 1, -1, DIAG }, { -1, 1, DIAG }, { -1, -1, DIAG } }

local function key(ix: number, iz: number): number
	return (ix + 2048) * 4096 + iz + 2048
end

-- Độ khó của một chỗ: 0,75 đường mòn, 1 đất trống, cao hơn là nên tránh, nil là không đi được
local function price(x: number, z: number): number?
	if WorldMap.dockAt(x, z) then
		return 0.75
	end
	local shore = WorldMap.inland(x, z)
	local river = WorldMap.waterAt(x, z)
	if shore < 3 then
		return nil
	elseif river and river.Kind == "water" then
		return 12
	elseif river and river.Kind == "lava" then
		return 2
	elseif WorldMap.isRough(x, z) then
		return 4
	end
	for _, mark in Explore.List do -- công trình lớn: đi vòng
		local r = WorldMap.Foot[mark.Kind] or 0
		if (x - mark.X) ^ 2 + (z - mark.Z) ^ 2 < r * r then
			return 3
		end
	end
	local zone = WorldMap.zoneAt(x, z)
	return if zone and not WorldMap.offRoad(zone, x, z, 7) then 0.75 else 1
end

-- Chỗ AUTO vừa kẹt thật (vật cản không có trong WorldMap): tránh một lúc
local bad: { [number]: number } = {}
function Router.avoid(at: Vector3)
	local ix, iz = math.floor(at.X / CELL), math.floor(at.Z / CELL)
	bad[key(ix, iz)] = os.clock() + 90
end
local function blocked(k: number): boolean
	local till = bad[k]
	if till and os.clock() > till then
		bad[k] = nil
		return false
	end
	return till ~= nil
end

local prices: { [number]: number } = {} -- nhớ lại giữa các lần tìm, -1 là không đi được
local heights: { [number]: number } = {}
local function cell(ix: number, iz: number): number
	local k = key(ix, iz)
	local p = prices[k]
	if not p then
		local x, z = (ix + 0.5) * CELL, (iz + 0.5) * CELL
		p = price(x, z) or -1
		prices[k], heights[k] = p, WorldMap.height(x, z)
	end
	return p
end

-- Đi thẳng từ a tới b có ổn không: không chạm biển, nước, vách, không leo dốc đứng
local function clear(a: Vector3, b: Vector3): boolean
	local offset = b - a
	local count = math.ceil(offset.Magnitude / 8)
	local last = WorldMap.height(a.X, a.Z)
	for i = 1, count do
		local p = a + offset * (i / count)
		local cost = price(p.X, p.Z)
		local h = WorldMap.height(p.X, p.Z)
		if i < count and next(bad) and blocked(key(math.floor(p.X / CELL), math.floor(p.Z / CELL))) then
			return false
		end
		if i < count and (not cost or cost > 1) or math.abs(h - last) > 7 then
			return false
		end
		last = h
	end
	return true
end
Router.clear = clear

-- Các điểm rẽ từ sau `from` tới hết `to`. Không tìm ra thì trả về đường thẳng
function Router.find(from: Vector3, to: Vector3): { Vector3 }
	from, to = V3(from.X, 0, from.Z), V3(to.X, 0, to.Z)
	if clear(from, to) then
		return { to }
	end
	local sx, sz = math.floor(from.X / CELL), math.floor(from.Z / CELL)
	local gx, gz = math.floor(to.X / CELL), math.floor(to.Z / CELL)
	local goal = key(gx, gz)
	local first = key(sx, sz)
	local best: { [number]: number }, back: { [number]: number }, shut: { [number]: boolean } = { [first] = 0 }, {}, {}
	-- hàng đợi: đống nhị phân theo tổng quãng đường ước tính
	local heap, size = { { 0, sx, sz } }, 1
	local function push(item)
		size += 1
		local i = size
		while i > 1 do
			local up = i // 2
			if heap[up][1] <= item[1] then
				break
			end
			heap[i] = heap[up]
			i = up
		end
		heap[i] = item
	end
	local function pop()
		local top, last = heap[1], heap[size]
		heap[size] = nil
		size -= 1
		if size > 0 then
			local i = 1
			while true do
				local child = i * 2
				if child > size then
					break
				elseif child < size and heap[child + 1][1] < heap[child][1] then
					child += 1
				end
				if heap[child][1] >= last[1] then
					break
				end
				heap[i] = heap[child]
				i = child
			end
			heap[i] = last
		end
		return top
	end
	local began, seen, found = os.clock(), 0, false
	while size > 0 and seen < LIMIT do
		local item = pop()
		local ix, iz = item[2], item[3]
		local here = key(ix, iz)
		if shut[here] then
			continue
		end
		if here == goal then
			found = true
			break
		end
		shut[here] = true
		seen += 1
		if os.clock() - began > SLICE then
			task.wait()
			began = os.clock()
		end
		cell(ix, iz)
		for _, step in STEPS do
			local nx, nz = ix + step[1], iz + step[2]
			local there = key(nx, nz)
			if shut[there] then
				continue
			end
			local p = cell(nx, nz)
			if p < 0 then
				if there ~= goal then
					continue
				end
				p = 1
			end
			if blocked(there) then
				p += 14
			end
			-- đi chéo không được cắt qua góc biển
			if step[3] > 1 and (cell(nx, iz) < 0 or cell(ix, nz) < 0) then
				continue
			end
			local climb = math.abs(heights[there] - heights[here])
			local total = best[here] + step[3] * p + (if climb > 9 then climb * 0.6 else 0)
			if total < (best[there] or math.huge) then
				best[there], back[there] = total, here
				local dx, dz = math.abs(nx - gx), math.abs(nz - gz)
				push({ total + (math.max(dx, dz) + (DIAG - 1) * math.min(dx, dz)) * 0.75, nx, nz })
			end
		end
	end
	if not found then
		return { to }
	end
	local cells = { to }
	local at = back[goal]
	while at and at ~= first do
		table.insert(cells, 1, V3((at // 4096 - 2048 + 0.5) * CELL, 0, (at % 4096 - 2048 + 0.5) * CELL))
		at = back[at]
	end
	-- kéo thẳng: bỏ các điểm giữa nếu đi tắt được, nhìn trước tối đa 14 điểm
	local out, stand, i = {}, from, 1
	while i <= #cells do
		local far = i
		for j = math.min(#cells, i + 14), i + 1, -1 do
			if clear(stand, cells[j]) then
				far = j
				break
			end
		end
		if os.clock() - began > SLICE then
			task.wait()
			began = os.clock()
		end
		stand = cells[far]
		table.insert(out, stand)
		i = far + 1
	end
	return out
end

return Router
