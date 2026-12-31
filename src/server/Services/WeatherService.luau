--[[
	Thời tiết riêng của các đảo và trùm đi theo thời tiết (số liệu: Config/Weather).
	- Thời tiết bắt đầu: vài giây sau trùm trồi lên. Hạ xong mà đợt này còn đủ lâu thì trùm hồi thêm một lần, không thì chờ đợt sau.
	- Thời tiết tan: trùm chưa ai đánh thì rút lui; đang bị đánh thì ở lại tới khi gục hoặc người chơi bỏ cuộc.
	- Lịch của một đảo luôn biết trước một đợt, nên lúc nào cũng nói được trùm trở lại vào giờ nào.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local Game = require(Shared.Config.Game)
local Weather = require(Shared.Config.Weather)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local EnemyService = require(script.Parent.EnemyService)

--[[
	Trạng thái một đảo: Zone, Def (trùm), Active, Start (lúc bắt đầu đợt này hoặc đợt đang chờ), End, Next (lúc bắt đầu đợt sau, chỉ có khi Active),
	Boss (con đang có mặt), Return (giờ trùm trở lại khi đang vắng)
]]
local WeatherService = { List = {} :: { [string]: any } }
local rng = Random.new()

local function clock(): number
	return workspace:GetServerTimeNow()
end

local function publish(state)
	ReplicatedStorage:SetAttribute("Weather_" .. state.Zone.Id, if state.Active then state.End else -state.Start)
	ReplicatedStorage:SetAttribute("Boss_" .. state.Def.Id, if state.Boss then 0 else state.Return)
end

-- Khoảng nghỉ ngẫu nhiên, thử nhiều lần rồi lấy lần ít trùng giờ với các đảo kia nhất
local function plan(state): number
	local best, low = 0, math.huge
	for _ = 1, 40 do
		local from = state.End + rng:NextNumber() * (Weather.MaxGap - Weather.MinGap) + Weather.MinGap
		local clash = 0
		for _, other in WeatherService.List do
			if other ~= state then
				for _, start in { other.Start, other.Next } do
					clash += math.max(0, Weather.Duration - math.abs(start - from))
				end
			end
		end
		if clash < low then
			best, low = from, clash
		end
	end
	return best
end

-- Có người vừa đánh trúng trong ít giây qua
local function fought(enemy): boolean
	return enemy.Hp < enemy.MaxHp and enemy.HitAt ~= nil and os.clock() - enemy.HitAt < Weather.Calm
end

local function arrive(state)
	local arena = state.Zone.Arena
	state.Boss = EnemyService.spawn(state.Def, WorldMap.ground(arena.X, arena.Y, 0.6))
	publish(state)
end

local function depart(state)
	local enemy = state.Boss
	state.Boss = nil
	state.Return = state.Start + Weather.Arrive
	EnemyService.depart(enemy)
	publish(state)
end

-- Cho thời tiết của một đảo bắt đầu ngay
function WeatherService.begin(zoneId: string)
	local state = WeatherService.List[zoneId]
	if state.Active then
		return
	end
	state.Active = true
	state.Start = clock()
	state.End = state.Start + Weather.Duration
	state.Next = plan(state)
	state.Return = state.Start + Weather.Arrive
	publish(state)
end

function WeatherService.finish(zoneId: string)
	local state = WeatherService.List[zoneId]
	if not state.Active then
		return
	end
	state.Active = false
	state.Start, state.Next = state.Next, nil
	if not state.Boss then
		state.Return = state.Start + Weather.Arrive
	end
	publish(state)
end

local function step(state)
	local now = clock()
	if not state.Active and now >= state.Start then
		WeatherService.begin(state.Zone.Id)
	elseif state.Active and now >= state.End then
		WeatherService.finish(state.Zone.Id)
	end
	if state.Boss then
		if not state.Active and not fought(state.Boss) then
			depart(state)
		end
	elseif state.Active and now >= state.Return then
		arrive(state)
	end
end

local function died(enemy)
	for _, state in WeatherService.List do
		if state.Boss == enemy then
			local back = clock() + Game.BossRespawn[state.Zone.Id]
			state.Boss = nil
			state.Return = if state.Active and back <= state.End - Weather.Linger then back else (if state.Active then state.Next else state.Start) + Weather.Arrive
			publish(state)
		end
	end
end

function WeatherService.start()
	local now = clock()
	for _, def in Weather.List do
		local list = Enemies.ByZone[def.Zone]
		local start = now + rng:NextNumber() * (def.First[2] - def.First[1]) + def.First[1]
		local state = { Zone = Zones.ById[def.Zone], Def = list[#list], Active = false, Start = start, Return = start + Weather.Arrive }
		WeatherService.List[def.Zone] = state
		publish(state)
	end
	EnemyService.Died:Connect(died)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, state in WeatherService.List do
				step(state)
			end
		end
	end)
end

return WeatherService
