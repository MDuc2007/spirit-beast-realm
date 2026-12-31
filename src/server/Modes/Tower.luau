-- Endless Tower: mỗi tầng một đợt quái, cứ 5 tầng một trùm. Đồ rơi được trao ngay từng tầng nên dừng lúc nào cũng giữ được.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local Items = require(Shared.Config.Items)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local Spoils = require(Shared.Config.Spoils)
local Weapons = require(Shared.Config.Weapons)
local Zones = require(Shared.Config.Zones)
local Server = script.Parent.Parent
local CharacterService = require(Server.Services.CharacterService)
local DataService = require(Server.Services.DataService)
local DropService = require(Server.Services.DropService)
local Rooms = require(Server.World.Rooms)
local Rewards = require(script.Parent.Rewards)

local Tower = {}
local rng = Random.new()
local cfg = Modes.tower

local function zoneOf(floor: number)
	return Zones.List[(floor - 1) // 5 % #Zones.List + 1]
end

function Tower.build(room)
	room.Zone = zoneOf(room.Floor)
	Rooms.arena(room, rng)
	room.Entry = room.Origin + Vector3.new(0, 0, -room.Radius + 14)
end

-- Kỷ lục mới và vũ khí ở các tầng mốc. Ai vào chung phòng ở tầng cao, hoặc đã qua mốc từ trước, vẫn nhận đủ
local function record(player: Player, floor: number, loot)
	local data = DataService.get(player)
	if floor > data.BestFloor then
		DataService.set(player, "BestFloor", floor)
		DataService.add(player, "Gems", 5)
		if floor % 10 == 0 then
			DropService.item(player, loot, "heroticket", 1)
		end
	end
	for at, weapon in Weapons.ByFloor do
		if at <= data.BestFloor and not data.Weapons[weapon.Id] then
			DropService.weapon(player, loot, weapon.Id, "floor " .. at)
		end
	end
	DropService.sort(loot)
end

function Tower.run(room, api): boolean
	local first = room.Floor
	local floor = first
	while true do
		local level, zone = Spoils.floorLevel(floor), zoneOf(floor)
		local list = Enemies.ByZone[zone.Id]
		if zone ~= room.Zone then
			room.Zone = zone
			Rooms.repaint(room, zone, rng)
		end
		room.Stage = "Floor " .. floor
		local top = floor % 5 == 0
		if top then
			api.spawn(room, api.scaled(list[#list], level), 0.35)
		else
			for i = 1, cfg.Count + math.min(6, floor // 6) do
				api.spawn(room, api.scaled(list[(i + floor) % (#list - 1) + 1], level), 1, { Elite = i == 1 and floor % 3 == 0 })
			end
		end
		api.push(room, if top or floor == first then { Banner = { "Floor " .. floor, if top then "Boss floor" else zone.Name, zone.Color } } else nil)
		if not api.clear(room) then
			return floor > first
		end
		for player in table.clone(room.Players) do
			local loot = Rewards.roll(player, Spoils.floor(floor), level, "the Endless Tower")
			record(player, floor, loot)
			local big = top
			for _, item in loot do
				big = big or item.Kind ~= "item"
			end
			if big then
				Net.fire(player, "BossLoot", room.Origin + Vector3.new(0, 2, 0), `FLOOR {floor}`, loot)
			else
				for _, item in loot do
					Net.notify(player, `+{item.Amount} {Items.ById[item.Id].Icon} {Items.ById[item.Id].Name}`, "loot:" .. item.Rarity)
				end
			end
			local _, humanoid = CharacterService.parts(player)
			if humanoid and humanoid.Health > 0 then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.25)
			end
		end
		floor += 1
		task.wait(1.5)
	end
end

return Tower
