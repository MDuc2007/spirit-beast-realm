--[[
	Giác quan đi đường của AUTO: nhìn trước mặt bằng tia, biết chỗ nào nhảy qua được, chỗ nào phải vòng; rơi xuống nước thì tìm bờ và bật lên bờ.
	Không tự đi: AutoFight hỏi steer mỗi nhịp để sửa điểm cần tới.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldMap = require(ReplicatedStorage.Shared.WorldMap)

local Pilot = {}
local V3 = Vector3.new
local flat = V3(1, 0, 1)
local LOOK = 9 -- nhìn trước chừng này stud
local BODY = 1.2 -- bán kính quả cầu dò, xấp xỉ nửa thân người
local HOP, FLIP = 6, 11 -- bậc cao tới chừng này: nhảy một lần, nhảy hai lần
local TURNS = { 28, 52, 78, 104, 132 } -- độ, thử dần sang bên
local side, sideUntil = 1, 0 -- đang vòng về bên nào; giữ một lúc cho khỏi lắc qua lắc lại

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local listedAt = 0
local function refresh()
	local now = os.clock()
	if now - listedAt < 1 and now >= listedAt then
		return
	end
	listedAt = now
	local ignore: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
end

local function turn(dir: Vector3, degrees: number): Vector3
	local a = math.rad(degrees)
	local c, s = math.cos(a), math.sin(a)
	return V3(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c)
end

-- Còn trống bao xa theo dir ở độ cao high trên mặt chân (dốc thoải không tính là vật cản)
local function free(feet: Vector3, dir: Vector3, high: number, reach: number): number
	local hit = Workspace:Spherecast(feet + V3(0, high, 0), BODY, dir * reach, params)
	return if hit and hit.Normal.Y < 0.6 then hit.Distance else reach
end

local function feetOf(humanoid: Humanoid, root: BasePart): Vector3
	return root.Position - V3(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end

--[[
	Điểm nên đi tới để đến step mà không đâm vào vật cản, và cú nhảy cần làm: nil, "jump" (một lần), "flip" (nhảy hai lần).
	Trước mặt trống thì trả lại đúng step.
]]
function Pilot.steer(humanoid: Humanoid, root: BasePart, step: Vector3): (Vector3, string?)
	local to = (step - root.Position) * flat
	local far = to.Magnitude
	if far < 1.5 then
		return step, nil
	end
	refresh()
	local dir, feet = to.Unit, feetOf(humanoid, root)
	local reach = math.min(far, LOOK)
	local ahead = free(feet, dir, 2.6, reach)
	if ahead >= reach then
		return step, nil
	end
	-- bậc, đá, hàng rào thấp: tới sát rồi nhảy qua
	local over = ahead + 2.5
	local hop = if free(feet, dir, HOP + BODY, over) >= over then "jump" elseif free(feet, dir, FLIP + BODY, over) >= over then "flip" else nil
	if hop == "jump" then
		return step, if ahead < 4.5 then hop else nil
	end
	-- tường, nhà, cây to: chọn hướng trống lệch ít nhất, ưu tiên bên đang vòng
	local now = os.clock()
	if now > sideUntil then
		side = if free(feet, turn(dir, 45), 2.6, LOOK) >= free(feet, turn(dir, -45), 2.6, LOOK) then 1 else -1
	end
	for _, sign in { side, -side } do
		for _, degrees in TURNS do
			local way = turn(dir, degrees * sign)
			if free(feet, way, 2.6, LOOK) >= LOOK then
				side, sideUntil = sign, now + 1.2
				return root.Position + way * LOOK, nil
			end
		end
	end
	return step, if hop and ahead < 4.5 then hop else "jump"
end

-- Tự dò đường ra khỏi góc kẹt: A* trên lưới 5 stud quanh người, thử từng bước bằng quả cầu dò, nên thấy cả những vật mà bản đồ không ghi.
-- Trả về các điểm cần đi qua (tới goal, hoặc tới mép vùng dò ở phía thuận nhất), nil khi bị vây kín. Có nghỉ giữa chừng
local GRID, WIDE = 5, 11
function Pilot.detour(humanoid: Humanoid, root: BasePart, goal: Vector3): { any }?
	refresh()
	local feet = feetOf(humanoid, root)
	local open = feet.Y < 280 -- ngoài thế giới thì độ cao theo mặt đất; trong phòng thì sàn phẳng
	local function spot(ix: number, iz: number): Vector3
		local x, z = feet.X + ix * GRID, feet.Z + iz * GRID
		return V3(x, if open then WorldMap.height(x, z) else feet.Y, z)
	end
	local function left(p: Vector3): number
		return ((goal - p) * flat).Magnitude
	end
	local nodes: { [number]: any } = {}
	local function id(ix: number, iz: number): number
		return (ix + 64) * 128 + iz + 64
	end
	local start = { X = 0, Z = 0, At = feet, G = 0, F = left(feet) }
	nodes[id(0, 0)] = start
	local queue = { start }
	local casts, finish = 0, nil
	while #queue > 0 do
		local low = 1
		for i = 2, #queue do
			if queue[i].F < queue[low].F then
				low = i
			end
		end
		local node = table.remove(queue, low) :: any
		node.Done = true
		if left(node.At) < GRID * 1.2 or math.max(math.abs(node.X), math.abs(node.Z)) >= WIDE then
			finish = node
			break
		end
		for dx = -1, 1 do
			for dz = -1, 1 do
				if dx == 0 and dz == 0 then
					continue
				end
				local k = id(node.X + dx, node.Z + dz)
				local next = nodes[k]
				if next and next.Done then
					continue
				end
				local at = if next then next.At else spot(node.X + dx, node.Z + dz)
				if open and WorldMap.lakeAt(at.X, at.Z) and not WorldMap.dockAt(at.X, at.Z) then
					continue
				end
				local step = (at - node.At) * flat
				local far, dir = step.Magnitude, step.Unit
				local base = V3(node.At.X, math.max(node.At.Y, if at.Y - node.At.Y < 2 then at.Y else 0), node.At.Z)
				local jump = at.Y - node.At.Y >= 2
				casts += 1
				if casts % 160 == 0 then
					task.wait()
				end
				if free(base, dir, 2.6, far) < far then
					if free(base, dir, HOP + BODY, far) < far then
						continue
					end
					jump = true
				end
				local g = node.G + far + (if jump then 7 else 0)
				if not next or g < next.G then
					local fresh = next or { X = node.X + dx, Z = node.Z + dz, At = at }
					fresh.G, fresh.F, fresh.From, fresh.Jump = g, g + left(at), node, jump
					if not next then
						nodes[k] = fresh
						table.insert(queue, fresh)
					end
				end
			end
		end
	end
	if not finish or finish == start then
		return nil
	end
	local path = {}
	local node = finish
	while node and node ~= start do
		table.insert(path, 1, { Position = node.At, Action = if node.Jump then Enum.PathWaypointAction.Jump else Enum.PathWaypointAction.Walk })
		node = node.From
	end
	return path
end

-- Đang rơi dưới hồ không. Sông chỉ sâu 2-3 stud, lội thẳng qua được nên không tính
function Pilot.wet(root: BasePart): boolean
	local at = root.Position
	return at.Y < WorldMap.WaterLevel + 3.4 and WorldMap.lakeAt(at.X, at.Z)
end

-- Đoạn thẳng từ a tới b có băng qua hồ không (cầu bến thì không tính)
function Pilot.crosses(a: Vector3, b: Vector3): boolean
	local gap = (b - a) * flat
	for i = 1, math.floor(gap.Magnitude / 6) do
		local p = a + gap.Unit * (i * 6)
		if WorldMap.lakeAt(p.X, p.Z) and not WorldMap.dockAt(p.X, p.Z) then
			return true
		end
	end
	return false
end

-- Bờ dễ lên nhất từ chỗ đang bơi, hơi nghiêng về phía goal. skip: bờ vừa thử không được
function Pilot.shore(from: Vector3, goal: Vector3?, skip: { Vector3 }): Vector3?
	local cell = WorldMap.Cell
	local cx, cz = from.X // cell, from.Z // cell
	local best: Vector3?, low = nil, math.huge
	for ring = 1, 14 do
		for ix = cx - ring, cx + ring do
			for iz = cz - ring, cz + ring do
				if math.max(math.abs(ix - cx), math.abs(iz - cz)) ~= ring then
					continue
				end
				local x, z = (ix + 0.5) * cell, (iz + 0.5) * cell
				local rise = WorldMap.land(x, z) - WorldMap.WaterLevel
				if rise < 0 or rise > 8 or WorldMap.waterAt(x, z) then
					continue
				end
				local at = V3(x, WorldMap.land(x, z), z)
				local cost = ((at - from) * flat).Magnitude + math.max(0, rise - 3) * 14
				if goal then
					cost += ((goal - at) * flat).Magnitude * 0.25
				end
				for _, bad in skip do
					if ((bad - at) * flat).Magnitude < cell * 1.5 then
						cost += 400
					end
				end
				if cost < low then
					best, low = at, cost
				end
			end
		end
		if best and ring * cell > low then
			break -- xa hơn nữa không thể rẻ hơn
		end
	end
	return best
end

-- Bật khỏi mặt nước lên bờ: nước không cho nhảy cao nên tự đẩy lên, đủ qua bờ cao 8 stud
function Pilot.leap(humanoid: Humanoid, root: BasePart, to: Vector3)
	local dir = (to - root.Position) * flat
	if dir.Magnitude > 0.1 then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping) -- thôi bơi, nếu không lực nổi hãm mất cú bật
		root.AssemblyLinearVelocity = dir.Unit * 26 + V3(0, 62, 0)
	end
end

return Pilot
