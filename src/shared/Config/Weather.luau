--[[
	Thời tiết riêng của từng đảo. Trùm của các đảo dưới đây chỉ ra khi có thời tiết của đảo mình; trùm các đảo khác hồi theo giờ (BossRespawn trong Game).
	Trạng thái nằm trên attribute của ReplicatedStorage, WeatherService ghi:
	  Weather_<đảo> = giờ server lúc tan nếu đang có, hoặc số âm -(giờ server lúc bắt đầu đợt kế tiếp)
	  Boss_<trùm>   = 0 nếu trùm đang có mặt, không thì giờ server nó trở lại (đã tính cả chờ thời tiết)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local rgb = Color3.fromRGB

-- First: giây từ lúc server mở tới đợt đầu, các đảo lệch nhau. Icon: mã hình trong UI/Icons
local List: { any } = {
	{ Id = "sandstorm", Zone = "desert", Name = "Sandstorm", Verb = "covers", Icon = "sandstorm", Color = rgb(255, 184, 72), First = { 120, 150 } },
	{ Id = "blizzard", Zone = "snow", Name = "Blizzard", Verb = "sweeps", Icon = "blizzard", Color = rgb(132, 212, 255), First = { 165, 195 } },
	{ Id = "voidstorm", Zone = "crystal", Name = "Void Storm", Verb = "engulfs", Icon = "voidstorm", Color = rgb(196, 112, 255), First = { 210, 240 } },
	{ Id = "thunderstorm", Zone = "thunder", Name = "Thunderstorm", Verb = "rolls over", Icon = "thunderstorm", Color = rgb(255, 226, 96), First = { 255, 285 } },
}

local Weather = {
	List = List,
	ById = {} :: { [string]: any },
	ByZone = {} :: { [string]: any },
	Duration = 280, -- giây mỗi đợt
	MinGap = 300, -- khoảng nghỉ giữa hai đợt của cùng một đảo
	MaxGap = 480,
	Arrive = 4, -- trùm ra sau khi thời tiết bắt đầu chừng này giây
	Linger = 20, -- trùm chỉ hồi lại trong cùng đợt nếu đợt đó còn ít nhất chừng này giây
	Calm = 25, -- không ai đánh trúng trùm trong chừng này giây thì coi như bỏ cuộc
	Warn = 60, -- báo trước cho người đang ở trên đảo
	-- tên thời tiết thường ngày của từng đảo (trường Weather trong Zones), ghi ở biển tên đảo
	Mild = { Pollen = "Gentle breeze", Leaves = "Falling leaves", Dust = "Dry wind", Snow = "Light snow", Embers = "Ember rain", Stars = "Starlight", Miasma = "Drifting mist", Petals = "Falling petals", Sparks = "Static air", Feathers = "Drifting feathers" },
}
for _, def in List do
	Weather.ById[def.Id] = def
	Weather.ByZone[def.Zone] = def
end

local function read(zoneId: string): number?
	local value = ReplicatedStorage:GetAttribute("Weather_" .. zoneId)
	return if type(value) == "number" then value else nil
end

-- Đảo đang có thời tiết của nó không
function Weather.active(zoneId: string): boolean
	local value = read(zoneId)
	return value ~= nil and value > 0
end

-- Giây còn lại của đợt đang có, 0 = đang không có
function Weather.left(zoneId: string): number
	local value = read(zoneId)
	return if value and value > 0 then math.max(0, value - Workspace:GetServerTimeNow()) else 0
end

-- Giây tới đợt kế tiếp, 0 = đang có, nil = đảo này không có thời tiết riêng
function Weather.wait(zoneId: string): number?
	local value = read(zoneId)
	return if not value then nil elseif value > 0 then 0 else math.max(0, -value - Workspace:GetServerTimeNow())
end

return Weather
