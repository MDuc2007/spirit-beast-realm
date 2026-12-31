--[[
	Sự kiện ngẫu nhiên của thế giới (danh sách và số liệu: Config/Events).
	Mỗi lúc chỉ có một sự kiện. Setup chọn địa điểm, Run chạy tới khi xong và trả về câu thông báo kết thúc.
	Sự kiện không có Run chỉ cần hệ số Mult và tự hết giờ.
]]
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local World = script.Parent.Parent.World
local Build = require(World.Build)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local ExploreService = require(script.Parent.ExploreService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)
local WorldService = require(script.Parent.WorldService)

local EventService = { Last = nil :: string? }
local rng = Random.new()
local current: any = nil

-- Trạng thái đặt trên attribute để cả người vào sau cũng thấy
local function publish()
	local value = nil
	if current then
		local def, at = current.Def, current.Position
		value = HttpService:JSONEncode({
			Id = def.Id, Name = def.Name, Icon = def.Icon, Color = def.Color:ToHex(), Desc = def.Desc,
			StartedAt = current.StartedAt, EndsAt = current.EndsAt,
			Zone = current.Zone and current.Zone.Id, X = at and at.X, Z = at and at.Z,
			Killed = current.Goal and current.Killed, Goal = current.Goal,
		})
	end
	ReplicatedStorage:SetAttribute("WorldEvent", value)
end

local function levels(): { number }
	local out = {}
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		if data then
			table.insert(out, data.Level)
		end
	end
	return out
end

-- Vùng cao nhất của một người chơi ngẫu nhiên đang online
local function someZone()
	local list = levels()
	return F.topZone(if #list > 0 then list[rng:NextInteger(1, #list)] else 1)
end

-- Cột sáng gồm nhiều khối nên phải gom vào một Model để xoá trọn vẹn
local function beacon(position: Vector3, color: Color3): Model
	local model = Build.model(WorldService.Root, "EventBeacon")
	Build.pillar(model, 4, 240, CFrame.new(position + Vector3.new(0, 120, 0)), color, {
		Material = Enum.Material.Neon, Transparency = 0.6, Collide = false, Shadow = false,
	})
	return model
end

local function spawnFor(event, def, position: Vector3, opts)
	opts.Event = event
	local enemy = EnemyService.spawn(def, position, opts)
	event.Enemies[enemy] = true
	event.Alive += 1
	return enemy
end

local function running(event): boolean
	return os.clock() < event.Deadline
end

-- Thưởng cho người góp sức, xếp theo số quái hạ được
local function payout(event, minScore: number, label: string): string
	local best, bestScore = nil, 0
	for player, score in event.Scores do
		if player.Parent == Players and score > bestScore then
			best, bestScore = player, score
		end
	end
	local def = event.Def
	for player, score in event.Scores do
		local data = if player.Parent == Players then DataService.get(player) else nil
		if data and score >= minScore then
			local fake = { Level = math.min(data.Level, event.Zone.MaxLevel) }
			ProgressService.reward(player, { Coins = F.enemyCoins(fake) * 30, Xp = F.enemyXp(fake) * 20, Gems = def.Gems })
			InventoryService.give(player, "stone", def.Stones)
			InventoryService.give(player, "gearticket", 1)
			DataService.add(player, { "Counters", "Events" }, 1)
			if player == best then
				InventoryService.give(player, "heroticket", 1)
			end
			Net.notify(player, `{label} +{def.Gems} 💎  +{def.Stones} 💠  +1 🎫{if player == best then "  +1 🎟️ (MVP)" else ""}`, "success")
		end
	end
	return if best then best.DisplayName else "?"
end

local Setup, Run = {}, {}

-- ===== Xâm lăng =====
function Setup.invasion(event)
	event.Zone = someZone()
	event.Position = WorldService.randomPoint(event.Zone, rng, 14, 0.7)
	event.Goal = event.Def.Goal
end

function Run.invasion(event): (string, string)
	local def, zone = event.Def, event.Zone
	local pillar = beacon(event.Position, def.Color)
	event.Cleanup = function()
		pillar:Destroy()
	end
	local list = Enemies.ByZone[zone.Id]
	while event.Killed < def.Goal and running(event) do
		if event.Alive < def.Alive and event.Killed + event.Alive < def.Goal then
			local a, r = rng:NextNumber() * math.pi * 2, 10 + rng:NextNumber() * 22
			local x, z = event.Position.X + math.cos(a) * r, event.Position.Z + math.sin(a) * r
			spawnFor(event, list[rng:NextInteger(1, #list - 1)], WorldMap.ground(x, z), { Elite = rng:NextNumber() < 0.12 })
		end
		task.wait(0.4)
	end
	if event.Killed < def.Goal then
		return "The invaders have retreated... Bring more friends next time!", "Common"
	end
	return `Invasion repelled in {zone.Name}! MVP: {payout(event, def.MinKills, "Invasion repelled!")}`, "Legendary"
end

-- ===== Mưa sao băng =====
function Run.meteor(event): (string, string)
	local def = event.Def
	for i = 1, def.Count do
		if not running(event) then
			break
		end
		local top = someZone()
		event.Zone = Zones.List[rng:NextInteger(1, top.Index)]
		event.Position = ExploreService.meteor(event.Zone, math.min(def.Lifetime, event.Deadline - os.clock()), def.Loot)
		publish()
		Net.fireAll("Announce", `☄️ A treasure meteor landed in {event.Zone.Icon} {event.Zone.Name}! ({i}/{def.Count})`, "Epic")
		task.wait(def.Every)
	end
	while running(event) do
		task.wait(1)
	end
	return "The meteor shower is over.", "Common"
end

-- ===== Trăng máu =====
function Setup.bloodmoon(event)
	event.Promote = 0.18
end

-- ===== Trùm nổi loạn =====
function Setup.rampage(event)
	event.Zone = Zones.List[rng:NextInteger(1, someZone().Index)]
	event.Position = WorldService.randomPoint(event.Zone, rng, 24, 0.6)
	event.Goal = 1
end

function Run.rampage(event): (string, string)
	local def, list = event.Def, Enemies.ByZone[event.Zone.Id]
	local boss = list[#list]
	local pillar = beacon(event.Position, def.Color)
	event.Cleanup = function()
		pillar:Destroy()
	end
	Net.fireAll("Announce", `👹 {boss.Name} is rampaging across {event.Zone.Icon} {event.Zone.Name}!`, "Mythic")
	spawnFor(event, boss, event.Position, { Hp = def.Hp, Loot = def.Loot })
	while event.Killed < 1 and running(event) do
		task.wait(0.4)
	end
	if event.Killed < 1 then
		return `{boss.Name} got away...`, "Common"
	end
	payout(event, 1, boss.Name .. " defeated!")
	return `{boss.Name} has been stopped!`, "Legendary"
end

-- ===== Săn slime vàng =====
function Setup.goldrush(event)
	event.Goal = 0
end

function Run.goldrush(event): (string, string)
	local def = event.Def
	local list = levels()
	table.sort(list)
	-- luôn có vùng của người chơi ngẫu nhiên, thêm vài vùng thấp hơn đã mở
	local picked = { someZone() }
	local pool = {}
	for i = 1, F.topZone(list[#list] or 1).Index do
		if Zones.List[i] ~= picked[1] then
			table.insert(pool, Zones.List[i])
		end
	end
	while #picked < def.Zones and #pool > 0 do
		table.insert(picked, table.remove(pool, rng:NextInteger(1, #pool)))
	end
	for _, zone in picked do
		for _ = 1, def.PerZone do
			local slime = table.clone(Enemies.Golden)
			slime.Zone = zone.Id
			slime.Level = math.floor((zone.Level + zone.MaxLevel) / 2)
			spawnFor(event, slime, WorldService.randomPoint(zone, rng, 8, 0.9), { Hp = def.Hp, Loot = def.Loot, Gems = def.Gems })
			event.Goal += 1
		end
	end
	-- chỉ đường tới một con còn sống
	while event.Killed < event.Goal and running(event) do
		local enemy = next(event.Enemies)
		if enemy and enemy ~= event.Shown then
			event.Shown = enemy
			event.Zone, event.Position = Zones.ById[enemy.Def.Zone], enemy.Pos
			publish()
		end
		task.wait(0.5)
	end
	for player in event.Scores do
		if player.Parent == Players then
			DataService.add(player, { "Counters", "Events" }, 1)
		end
	end
	return if event.Killed >= event.Goal then "Every golden slime has been caught!" else `The golden slimes slipped away. Caught: {event.Killed}/{event.Goal}`, "Rare"
end

-- ===== Vòng đời =====
-- Chọn theo trọng số, khác sự kiện vừa rồi
function EventService.pick(last: string?): string
	local total = 0
	for _, def in Events.List do
		if def.Id ~= last then
			total += def.Weight
		end
	end
	local roll = rng:NextNumber() * total
	local chosen = last
	for _, def in Events.List do
		if def.Id ~= last then
			chosen = def.Id
			roll -= def.Weight
			if roll <= 0 then
				break
			end
		end
	end
	return chosen :: string
end

function EventService.current()
	return current
end

-- Chạy trọn một sự kiện (chờ tới khi kết thúc). id trống = ngẫu nhiên. Trả về false nếu không chạy được.
function EventService.run(id: string?): boolean
	if current or #levels() == 0 then
		return false
	end
	local def = Events.ById[id or EventService.pick(EventService.Last)]
	local startedAt = math.floor(workspace:GetServerTimeNow())
	local event: any = {
		Def = def, StartedAt = startedAt, EndsAt = startedAt + def.Duration, Deadline = os.clock() + def.Duration,
		Killed = 0, Alive = 0, Enemies = {}, Scores = {},
	}
	EventService.Last = def.Id
	local text, rarity = `{def.Icon} {def.Name} has ended.`, "Common"
	local ok, err = pcall(function()
		if Setup[def.Id] then
			Setup[def.Id](event)
		end
		current = event
		ReplicatedStorage:SetAttribute("NextEventAt", nil)
		publish()
		EnemyService.refreshMood()
		if event.Promote then
			EnemyService.promote(event.Promote)
		end
		if Run[def.Id] then
			text, rarity = Run[def.Id](event)
		else
			while running(event) do
				task.wait(0.5)
			end
		end
	end)
	current = nil
	publish()
	EnemyService.refreshMood()
	for enemy in event.Enemies do
		EnemyService.remove(enemy)
	end
	if event.Cleanup then
		event.Cleanup()
	end
	if not ok then
		warn("[Event]", def.Id, err)
	end
	Net.fireAll("Announce", text, rarity)
	return ok
end

function EventService.start()
	publish()
	EnemyService.Died:Connect(function(enemy, contributors)
		local event = enemy.Event
		if not event or event ~= current then
			return
		end
		event.Enemies[enemy] = nil
		event.Alive -= 1
		event.Killed += 1
		for _, player in contributors do
			event.Scores[player] = (event.Scores[player] or 0) + 1
		end
		publish()
	end)
	task.spawn(function()
		local gap = Events.First
		while true do
			ReplicatedStorage:SetAttribute("NextEventAt", math.floor(workspace:GetServerTimeNow()) + gap)
			task.wait(gap)
			while current or not EventService.run() do
				task.wait(5) -- chưa có ai trong server hoặc có sự kiện khác đang chạy
			end
			gap = rng:NextInteger(Events.MinGap, Events.MaxGap)
		end
	end)
end

return EventService
