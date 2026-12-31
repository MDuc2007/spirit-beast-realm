-- Trang bị & phụ kiện: rơi đồ, mặc, cường hoá, phân giải.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Gear = require(Shared.Config.Gear)
local Net = require(Shared.Net)
local Upgrade = require(Shared.Config.Upgrade)
local Rarities = require(Shared.Config.Rarities)
local Zones = require(Shared.Config.Zones)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)

local GearService = {}
local rng = Random.new()

function GearService.space(player: Player): number
	local n = 0
	for _ in DataService.get(player).Gear do
		n += 1
	end
	return Gear.MaxStorage - n
end

-- Chọn theo trọng số { [độ hiếm] = trọng số }
function GearService.rollRarity(weights): string
	local total = 0
	for _, w in weights do
		total += w
	end
	local roll = rng:NextNumber() * total
	for _, rarity in Rarities.Order do
		local w = weights[rarity]
		if w then
			roll -= w
			if roll <= 0 then
				return rarity
			end
		end
	end
	return "Common"
end

function GearService.give(player: Player, gear): string?
	if GearService.space(player) <= 0 then
		InventoryService.give(player, "stone", Gear.Salvage[gear.Rarity])
		Net.notify(player, "Gear bag full: new gear is salvaged into stones", "error")
		return nil
	end
	local uid = DataService.uid()
	DataService.set(player, { "Gear", uid }, gear)
	return uid
end

function GearService.random(zoneIndex: number, rarity: string)
	local set = Gear.Sets[zoneIndex]
	local slot = Gear.Slots[rng:NextInteger(1, #Gear.Slots)]
	return F.rollGear(rng, set.Id, slot.Id, rarity)
end

-- Món thuộc bộ riêng của một chế độ (Gear.ModeSets)
function GearService.special(setId: string, tier: number, rarity: string)
	return F.rollGear(rng, setId, Gear.Slots[rng:NextInteger(1, #Gear.Slots)].Id, rarity, tier)
end

function GearService.drop(player: Player, zoneIndex: number, source: string)
	local gear = GearService.random(zoneIndex, GearService.rollRarity(Gear.Drop[source]))
	if GearService.give(player, gear) then
		Net.notify(player, `Got {F.gearName(gear)} [{Rarities[gear.Rarity].Name}]`, "loot:" .. gear.Rarity)
	end
	return gear
end

function GearService.start()
	EnemyService.Died:Connect(function(enemy, contributors)
		if enemy.Def.Boss then
			return -- trùm: DropService lo
		end
		local source = if enemy.Elite then "Elite" else "Normal"
		local zoneIndex = Zones.ById[enemy.Def.Zone].Index
		local loot = if enemy.Group then 1 else Events.mult("loot")
		for _, player in contributors do
			if not enemy.Group and rng:NextNumber() < Gear.DropChance[source] * loot then
				GearService.drop(player, zoneIndex, source)
			end
			local stones = if enemy.Elite then 2 elseif rng:NextNumber() < 0.12 then 1 else 0
			InventoryService.give(player, "stone", stones * loot)
		end
	end)

	Net.action("WearGear", function(player, uid)
		local data = DataService.get(player)
		local gear = data and type(uid) == "string" and data.Gear[uid]
		if not gear then
			return false
		end
		if DataService.session(player).Trade then
			return false, "You're in a trade"
		end
		local wearing = data.Worn[gear.Slot] == uid
		DataService.set(player, { "Worn", gear.Slot }, if wearing then nil else uid)
		ProgressService.refresh(player)
		if gear.Slot == "Back" or gear.Slot == "Head" then
			CharacterService.dress(player)
		end
		return true
	end)

	Net.action("WearBest", function(player)
		local data = DataService.get(player)
		if not data or DataService.session(player).Trade then
			return false, "You're in a trade"
		end
		local best = {}
		for uid, gear in data.Gear do
			local score = F.gearScore(gear)
			if not best[gear.Slot] or score > best[gear.Slot][2] then
				best[gear.Slot] = { uid, score }
			end
		end
		for slot, entry in best do
			DataService.set(player, { "Worn", slot }, entry[1])
		end
		ProgressService.refresh(player)
		CharacterService.dress(player)
		return true
	end)

	-- Giá ở Config/Upgrade
	Net.action("EnhanceGear", function(player, uid)
		local data = DataService.get(player)
		local gear = data and type(uid) == "string" and data.Gear[uid]
		if not gear then
			return false
		end
		if gear.Lv >= Gear.MaxLevel then
			return false, "Already at max level"
		end
		if DataService.session(player).Trade then
			return false, "You're in a trade"
		end
		local problem = InventoryService.pay(player, Upgrade.gear(gear))
		if problem then
			return false, problem
		end
		DataService.set(player, { "Gear", uid, "Lv" }, gear.Lv + 1)
		DataService.add(player, { "Counters", "Enhanced" }, 1)
		ProgressService.refresh(player)
		return true
	end)

	Net.action("LockGear", function(player, uid)
		local data = DataService.get(player)
		local gear = data and type(uid) == "string" and data.Gear[uid]
		if not gear then
			return false
		end
		DataService.set(player, { "Gear", uid, "Locked" }, not gear.Locked or nil)
		return true
	end)

	-- Phân giải theo danh sách, bỏ qua đồ đang mặc / đã khoá
	Net.action("SalvageGear", function(player, uids)
		local data = DataService.get(player)
		if not data or type(uids) ~= "table" or #uids > Gear.MaxStorage or DataService.session(player).Trade then
			return false, "Can't salvage right now"
		end
		local stones, n = 0, 0
		for _, uid in uids do
			local gear = type(uid) == "string" and data.Gear[uid]
			if gear and not gear.Locked and data.Worn[gear.Slot] ~= uid then
				stones += Gear.Salvage[gear.Rarity] + math.floor(gear.Lv * 1.5)
				n += 1
				DataService.set(player, { "Gear", uid }, nil)
			end
		end
		InventoryService.give(player, "stone", stones)
		return true, `Salvaged {n} item(s) for {stones} stones`
	end)
end

return GearService
