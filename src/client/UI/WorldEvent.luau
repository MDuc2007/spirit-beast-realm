-- Sự kiện ngẫu nhiên của server cho giao diện: sự kiện hiện tại, đếm ngược, biểu tượng pixel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Events = require(Shared.Config.Events)
local Signal = require(Shared.Signal)

local WorldEvent = {
	Current = nil :: any, -- xem Events.luau
	Changed = Signal.new(), -- (sự kiện hiện tại, có phải vừa bắt đầu)
}

local rgb = Color3.fromRGB
-- [Id] = { biểu tượng, màu phủ? }
local ICON: { [string]: any } = {
	invasion = { "modes" }, meteor = { "Fire" }, bloodmoon = { "Dark", rgb(236, 52, 72) }, goldenhour = { "coin" }, wisdom = { "Wind", rgb(110, 190, 255) },
	luckystars = { "gacha", rgb(110, 236, 140) }, rampage = { "pvp" }, goldrush = { "bag", rgb(255, 206, 70) }, market = { "shop" }, frenzy = { "bounty", rgb(190, 84, 255) },
}

function WorldEvent.icon(id: string): (string, Color3?)
	local entry = ICON[id] or { "events" }
	return entry[1], entry[2]
end

-- Giây còn lại của sự kiện đang diễn ra
function WorldEvent.left(): number
	return if WorldEvent.Current then math.max(0, WorldEvent.Current.EndsAt - Workspace:GetServerTimeNow()) else 0
end

-- Giây tới sự kiện kế tiếp, nil = chưa biết
function WorldEvent.untilNext(): number?
	local at = ReplicatedStorage:GetAttribute("NextEventAt")
	return if type(at) == "number" then math.max(0, at - Workspace:GetServerTimeNow()) else nil
end

local function read()
	local before = WorldEvent.Current
	local event = Events.current()
	WorldEvent.Current = event
	WorldEvent.Changed:Fire(event, event ~= nil and (before == nil or before.StartedAt ~= event.StartedAt))
end
ReplicatedStorage:GetAttributeChangedSignal("WorldEvent"):Connect(read)
read()

return WorldEvent
