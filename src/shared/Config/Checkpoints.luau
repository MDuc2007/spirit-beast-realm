--[[
	Checkpoint: mỗi đảo có một cổng dịch chuyển. Tới gần cổng một lần là mở khoá, sau đó đi từ cổng này sang cổng khác được.
	  data.Checkpoints[Id] = true. Id là khoá trong dữ liệu người chơi, không đổi tên. Thị trấn luôn mở.
	X, Z: chỗ đặt cổng. Dir: hướng mặt trước. Land: chỗ đứng khi vừa bước ra khỏi cổng.
]]
local WorldMap = require(script.Parent.Parent.WorldMap)
local Zones = require(script.Parent.Zones)

local rgb = Color3.fromRGB
local STEP = 12 -- đứng cách mặt cổng khi tới nơi

local Checkpoints = {
	List = {} :: { any },
	ById = {} :: { [string]: any },
	Radius = 24, -- tới gần chừng này stud thì mở khoá
	Gems = 10, -- thưởng lần đầu mở khoá
	Total = 0, -- không tính thị trấn
}

local function add(id: string, name: string, icon: string, color: Color3, at: Vector2, dir: Vector2, zone, isle)
	local land = at + dir * STEP
	local point = { Id = id, Name = name, Icon = icon, Color = color, X = at.X, Z = at.Y, Dir = dir, Land = land, Zone = zone, Isle = isle }
	table.insert(Checkpoints.List, point)
	Checkpoints.ById[id] = point
	Checkpoints.Total += if id == "hub" then 0 else 1
end

-- thị trấn: bãi cỏ phía bắc quảng trường
add("hub", "Origin Town", "🏰", rgb(255, 206, 84), Vector2.new(0, -80), Vector2.new(0, 1), nil, nil)
-- các vùng: trong trại, lệch khỏi đường mòn, quay mặt về đống lửa
for _, zone in Zones.List do
	local side = Vector2.new(-zone.Dir.Y, zone.Dir.X)
	local at = zone.Camp + zone.Dir * 21 + side * 14
	if not WorldMap.offRoad(zone, at.X, at.Y, 14) then
		at = zone.Camp + zone.Dir * 24 + side * 20 -- đường nối vùng chạy qua chỗ trên: đứng lùi ra, vẫn tránh lều
	end
	add(zone.Id, zone.Name, zone.Icon, zone.Color, at, (zone.Camp - at).Unit, zone, nil)
end
-- đảo nhỏ: giữa đảo, quay mặt ra bến
local LOOK = { cove = { "🎣", rgb(66, 214, 190) }, frost = { "🧊", rgb(150, 226, 255) } }
for _, isle in WorldMap.Isles do
	local dir = WorldMap.DockOf[isle.Id].Dir
	add(isle.Id, isle.Name, LOOK[isle.Id][1], LOOK[isle.Id][2], Vector2.new(isle.X, isle.Z) - dir * 6, dir, nil, isle)
end

function Checkpoints.has(data, id: string): boolean
	return id == "hub" or data.Checkpoints[id] == true
end

-- Cổng để quay về khi đang ở (x, z): cổng của đảo đang đứng nếu đã mở, không thì cổng đã mở gần nhất
function Checkpoints.nearest(data, x: number, z: number): any
	local here = WorldMap.landAt(x, z)
	if here and Checkpoints.has(data, here) then
		return Checkpoints.ById[here]
	end
	local best, bestDist = Checkpoints.ById.hub, math.huge
	for _, point in Checkpoints.List do
		local d = (point.X - x) ^ 2 + (point.Z - z) ^ 2
		if d < bestDist and Checkpoints.has(data, point.Id) then
			best, bestDist = point, d
		end
	end
	return best
end

-- Số cổng đã mở, không tính thị trấn
function Checkpoints.count(data): number
	local n = 0
	for _, point in Checkpoints.List do
		n += if point.Id ~= "hub" and data.Checkpoints[point.Id] then 1 else 0
	end
	return n
end

-- Vị trí đứng khi tới nơi và khung toạ độ của cổng (mặt trước là -Z)
function Checkpoints.arrival(point): Vector3
	return WorldMap.ground(point.Land.X, point.Land.Y, 2)
end
function Checkpoints.frame(point): CFrame
	local y = WorldMap.land(point.X, point.Z)
	return CFrame.lookAt(Vector3.new(point.X, y, point.Z), Vector3.new(point.X + point.Dir.X, y, point.Z + point.Dir.Y))
end

return Checkpoints
