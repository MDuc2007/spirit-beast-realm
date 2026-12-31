--[[
	Đồ rơi của Dungeon, Raid và Endless Tower. Máy chủ quay theo đúng bảng này (server/Modes/Rewards),
	cửa sổ Game Modes cũng đọc bảng này để ghi tỉ lệ, nên hai bên luôn khớp nhau.

	Kế hoạch rơi đồ:
	  Gems, Coins (số lần vàng của một con quái cùng cấp)
	  Gear   = { Count, Zone, Tier, Set, SetChance, Weights }: mỗi món có SetChance là đồ của bộ riêng, còn lại là đồ của vùng
	  Items  = { { Id, Chance, Min, Max } }
	  Weapon = { Id, Chance, Pity, Key }: có Pity thì chắc chắn rơi ở lần thứ Pity nếu trước đó chưa rơi (đếm trong data.BossLuck[Key])
	  Pet    = { Id, Chance }
]]
local Craft = require(script.Parent.Craft)
local Enemies = require(script.Parent.Enemies)
local Gear = require(script.Parent.Gear)
local Modes = require(script.Parent.Modes)
local Raids = require(script.Parent.Raids)
local Weapons = require(script.Parent.Weapons)
local Zones = require(script.Parent.Zones)

local Spoils = {}

-- Trọng số độ hiếm theo độ khó
local DUNGEON = {
	{ Uncommon = 20, Rare = 52, Epic = 24, Legendary = 3.7, Mythic = 0.3 },
	{ Rare = 50, Epic = 38, Legendary = 11, Mythic = 1 },
	{ Rare = 20, Epic = 52, Legendary = 24, Mythic = 4 },
}
local RAID = { Rare = 22, Epic = 50, Legendary = 24, Mythic = 4 }
local CHEST = { Uncommon = 45, Rare = 42, Epic = 12, Legendary = 1 }

-- Hạng của lượt dungeon: nhanh và không ai gục thì cao hơn
function Spoils.rank(seconds: number, deaths: number, difficulty: number): string
	local time = Modes.dungeon.RankTime
	return if seconds <= time.S[difficulty] and deaths == 0 then "S" elseif seconds <= time.A[difficulty] then "A" else "B"
end

function Spoils.dungeon(zoneIndex: number, difficulty: number, rank: string?)
	local bonus = if rank == "S" then 1.5 elseif rank == "A" then 1.25 else 1
	local mult = ({ 1, 1.6, 2.6 })[difficulty]
	local list = Enemies.ByZone[Zones.List[zoneIndex].Id]
	local boss = list[#list]
	return {
		Weapon = { Id = Weapons.ByBoss[boss.Id].Id, Chance = ({ 0.035, 0.06, 0.12 })[difficulty], Key = boss.Id },
		Pet = { Id = boss.Pet, Chance = ({ 0.015, 0.025, 0.05 })[difficulty] },
		Gems = math.floor((20 + zoneIndex * 8) * mult * bonus), Coins = math.floor(30 * mult),
		Gear = { Count = 1 + difficulty + (if rank == "S" then 1 else 0), Zone = zoneIndex, Tier = zoneIndex + (if difficulty == 3 then 1 else 0), Set = "delver", SetChance = 0.4, Weights = DUNGEON[difficulty] },
		Items = {
			{ Id = Craft.ore(Zones.List[zoneIndex].Id), Chance = 1, Min = math.floor(8 * mult), Max = math.floor(12 * mult) },
			{ Id = Craft.gem(Zones.List[zoneIndex].Id), Chance = ({ 0.5, 0.8, 1 })[difficulty], Min = 1, Max = difficulty },
			{ Id = "stone", Chance = 1, Min = math.floor((4 + zoneIndex * 3) * mult), Max = math.floor((6 + zoneIndex * 3) * mult) },
			{ Id = "core", Chance = ({ 0.2, 0.5, 1 })[difficulty], Min = 1, Max = 1 },
			{ Id = "gearticket", Chance = ({ 0.35, 0.5, 0.75 })[difficulty], Min = 1, Max = 1 },
			{ Id = "heroticket", Chance = 0.1 + zoneIndex * 0.02 + difficulty * 0.03, Min = 1, Max = 1 },
			{ Id = "luck", Chance = 0.08 * difficulty, Min = 1, Max = 1 },
		},
	}
end

-- Rương giữa đường trong dungeon
function Spoils.chest(zoneIndex: number, difficulty: number)
	return {
		Gems = 4 + zoneIndex * 2, Coins = 12,
		Gear = { Count = 1, Zone = zoneIndex, Tier = zoneIndex, Set = "delver", SetChance = 0.25, Weights = CHEST },
		Items = {
			{ Id = "hppotion", Chance = 1, Min = 1, Max = 3 },
			{ Id = "stone", Chance = 0.8, Min = 1 + difficulty, Max = 3 + difficulty * 2 },
			{ Id = "petfood", Chance = 0.4, Min = 1, Max = 2 },
			{ Id = "coin", Chance = 0.12, Min = 1, Max = 1 },
			{ Id = "xp", Chance = 0.12, Min = 1, Max = 1 },
		},
	}
end

function Spoils.raid(raidId: string)
	local raid = Raids.ById[raidId]
	return {
		Gems = 40 + raid.Index * 25, Coins = 60,
		Weapon = { Id = raid.Weapon, Chance = 0.12, Pity = 8, Key = raid.Boss.Id },
		Gear = { Count = 2, Zone = Zones.ById[raid.Zone].Index, Tier = raid.Tier, Set = "titan", SetChance = 0.75, Weights = RAID },
		Items = {
			{ Id = Craft.ore(raid.Zone), Chance = 1, Min = 15, Max = 25 },
			{ Id = Craft.gem(raid.Zone), Chance = 1, Min = 2, Max = 4 },
			{ Id = "core", Chance = 1, Min = 1 + raid.Index, Max = 2 + raid.Index },
			{ Id = "stone", Chance = 1, Min = 8 + raid.Index * 6, Max = 14 + raid.Index * 8 },
			{ Id = "gearticket", Chance = 0.7, Min = 1, Max = 2 },
			{ Id = "heroticket", Chance = 0.3, Min = 1, Max = 1 },
			{ Id = "luck", Chance = 0.25, Min = 1, Max = 1 },
		},
	}
end

-- ===== Tháp =====
function Spoils.floorLevel(floor: number): number
	return 1 + (floor - 1) * Modes.tower.LevelPerFloor
end

local function floorZone(floor: number): number
	local index, level = 1, Spoils.floorLevel(floor)
	for i, zone in Zones.List do
		if level >= zone.Level then
			index = i
		end
	end
	return index
end

-- Tầng thường rơi ít, cứ 5 tầng có tầng trùm rơi chắc chắn một món trang bị
function Spoils.floor(floor: number)
	local zone = floorZone(floor)
	if floor % 5 == 0 then
		return {
			Gems = 6 + zone * 3, Coins = 14,
			Gear = { Count = 1, Zone = zone, Tier = zone + (if floor >= 55 then 1 else 0), Set = "skybound", SetChance = 0.5, Weights = Gear.Drop.Boss },
			Items = {
				{ Id = Craft.ore(Zones.List[zone].Id), Chance = 1, Min = 3, Max = 6 },
				{ Id = "stone", Chance = 1, Min = 3 + zone, Max = 5 + zone * 2 },
				{ Id = "core", Chance = math.min(1, 0.25 + floor * 0.01), Min = 1, Max = 1 },
				{ Id = "gearticket", Chance = 0.2, Min = 1, Max = 1 },
				{ Id = "heroticket", Chance = 0.08, Min = 1, Max = 1 },
			},
		}
	end
	return {
		Gems = 1, Coins = 4,
		Gear = { Count = if floor % 5 == 3 then 1 else 0, Zone = zone, Tier = zone, Set = "skybound", SetChance = 0.25, Weights = Gear.Drop.Elite },
		Items = { { Id = "stone", Chance = 0.6, Min = 1, Max = 1 + zone }, { Id = "hppotion", Chance = 0.25, Min = 1, Max = 1 } },
	}
end

-- Vũ khí thưởng một lần khi lần đầu qua tầng mốc: mốc gần nhất chưa qua
function Spoils.nextMilestone(best: number)
	for _, def in Weapons.List do
		if def.Floor and def.Floor > best then
			return def
		end
	end
	return nil
end

-- Các tầng được bắt đầu: 1, 11, 21... tới mốc cao nhất đã qua
function Spoils.startFloor(best: number, wanted: any): number
	local step = Modes.tower.Step
	local top = best // step * step + 1
	if type(wanted) ~= "number" or wanted ~= wanted then
		return top
	end
	return math.clamp(math.floor((math.clamp(wanted, 1, top) - 1) / step) * step + 1, 1, top)
end

-- Tỉ lệ có ít nhất một món của bộ riêng trong một lượt
function Spoils.setChance(gear): number
	return 1 - (1 - gear.SetChance) ^ gear.Count
end

return Spoils
