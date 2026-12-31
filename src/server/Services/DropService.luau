--[[
	Đồ rơi từ trùm. Máy chủ quay và trao đồ ngay khi trùm chết; client chỉ diễn cảnh vật phẩm văng ra rồi bay về người chơi.
	Gửi "BossLoot"(vị trí, id trùm, danh sách món). Món: { Kind = weapon | gear | pet | item, Rarity, ... }
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Craft = require(Shared.Config.Craft)
local Drops = require(Shared.Config.Drops)
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Gear = require(Shared.Config.Gear)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local Pets = require(Shared.Config.Pets)
local Rarities = require(Shared.Config.Rarities)
local Weapons = require(Shared.Config.Weapons)
local Wilds = require(Shared.Config.Wilds)
local Zones = require(Shared.Config.Zones)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local GearService = require(script.Parent.GearService)
local InventoryService = require(script.Parent.InventoryService)
local PetService = require(script.Parent.PetService)
local ProgressService = require(script.Parent.ProgressService)

local DropService = {}
local rng = Random.new()

-- ===== Trao từng loại, ghi vào danh sách out để client diễn =====
function DropService.item(player: Player, out, id: string, amount: number)
	InventoryService.give(player, id, amount)
	for _, entry in out do
		if entry.Kind == "item" and entry.Id == id then
			entry.Amount += amount
			return
		end
	end
	table.insert(out, { Kind = "item", Id = id, Amount = amount, Rarity = Items.ById[id].Rarity })
end

-- Đã có vũ khí thì đổi thành vé
function DropService.weapon(player: Player, out, id: string, from: string)
	local data, weapon = DataService.get(player), Weapons.ById[id]
	if data.Weapons[id] then
		DropService.item(player, out, Drops.DupeWeapon.Id, Drops.DupeWeapon.Amount)
		return
	end
	DataService.set(player, { "Weapons", id }, true)
	ProgressService.Event:Fire(player, "weapon", id, 1)
	table.insert(out, { Kind = "weapon", Id = id, Rarity = weapon.Rarity })
	Net.fireAll("Announce", `{player.DisplayName} got {F.weaponName(id, Heroes.ById[data.Hero].Style)} from {from}!`, weapon.Rarity)
end

function DropService.gear(player: Player, out, gear)
	if GearService.give(player, gear) then
		table.insert(out, { Kind = "gear", Set = gear.Set, Slot = gear.Slot, Name = F.gearName(gear), Rarity = gear.Rarity })
	end
end

function DropService.pet(player: Player, out, id: string)
	if PetService.space(player) > 0 then
		PetService.give(player, id)
		table.insert(out, { Kind = "pet", Id = id, Name = Pets.ById[id].Name, Rarity = Pets.ById[id].Rarity })
	end
end

-- Món hiếm nhất đứng đầu
function DropService.sort(out)
	table.sort(out, function(a, b)
		return Rarities[a.Rarity].Rank > Rarities[b.Rarity].Rank
	end)
end

-- Quặng của vùng rơi từ một con quái: số viên quặng, số viên đá quý
function DropService.ore(zoneId: string, kind: string, loot: number): (number, number)
	local rate = Craft.Drop[kind]
	local ore = if rng:NextNumber() < rate.Chance then rng:NextInteger(rate.Min, rate.Max) else 0
	local gem = if rng:NextNumber() < rate.Gem * loot then rng:NextInteger(1, rate.GemMax or 1) else 0
	return math.floor(ore * loot), gem
end

-- Quay và trao đồ cho một người. room = trùm trong phòng riêng, loot = hệ số sự kiện
function DropService.roll(player: Player, def, room: boolean, loot: number)
	local data = DataService.get(player)
	if not data then
		return {}
	end
	local out = {}
	local zone = Zones.ById[def.Zone].Index
	local scale = (if room then Drops.Room else 1) * loot

	local function item(id: string, amount: number)
		DropService.item(player, out, id, amount)
	end

	-- vũ khí riêng của trùm
	local weapon = Weapons.ByBoss[def.Id]
	if weapon then
		local streak = (data.BossLuck[def.Id] or 0) + 1
		local owned = data.Weapons[weapon.Id] == true
		-- phòng riêng không tính vào số lần chắc chắn rơi
		if rng:NextNumber() < Drops.Weapon * scale or not room and not owned and streak >= Drops.Pity then
			streak = 0
			DropService.weapon(player, out, weapon.Id, def.Name)
		elseif room then
			streak -= 1
		end
		DataService.set(player, { "BossLuck", def.Id }, streak)
	end

	-- trang bị theo vùng: trùm ngoài thế giới luôn rơi
	if rng:NextNumber() < Gear.DropChance.Boss * scale then
		DropService.gear(player, out, GearService.random(zone, GearService.rollRarity(Gear.Drop.Boss)))
	end

	-- pet trùm
	if def.Pet and rng:NextNumber() < Drops.Pet * scale * math.min(2.5, F.luck(data, os.time())) then
		DropService.pet(player, out, def.Pet)
	end

	if not room then
		item("core", math.max(1, math.floor(Drops.Core * loot)))
	elseif rng:NextNumber() < Drops.Core * Drops.Room then
		item("core", 1)
	end
	local ore, gem = DropService.ore(def.Zone, if room then "Room" else "Boss", loot)
	if ore > 0 then
		item(Craft.ore(def.Zone), ore)
	end
	if gem > 0 then
		item(Craft.gem(def.Zone), gem)
	end
	item("stone", math.max(1, math.floor((4 + zone) * (if room then 0.5 else 1) * loot)))
	for _, drop in Drops.Items do
		if rng:NextNumber() < (drop.Chance + (drop.Zone or 0) * (zone - 1)) * scale then
			item(drop.Id, rng:NextInteger(drop.Min, drop.Max))
		end
	end
	DropService.sort(out)
	return out
end

-- Tiểu trùm ngoài đất hoang (Config/Wilds): quặng, đá quý, Boss Core, đá nâng cấp, vé, trang bị; vùng cao thì nhiều hơn
function DropService.mini(player: Player, def, loot: number)
	local out = {}
	if not DataService.get(player) then
		return out
	end
	local rules, index = Wilds.Loot, Zones.ById[def.Zone].Index
	local function some(rule): number
		return math.max(1, math.floor((rng:NextInteger(rule[1], rule[2]) + rule.Step * (index - 1)) * loot))
	end
	-- phần nguyên của tỉ lệ là số chắc chắn được, phần lẻ thì quay
	local function chance(rule): number
		local p = (rule.Chance + rule.Step * (index - 1)) * loot
		return math.floor(p) + (if rng:NextNumber() < p % 1 then 1 else 0)
	end
	DropService.item(player, out, Craft.ore(def.Zone), some(rules.Ore))
	DropService.item(player, out, "stone", some(rules.Stone))
	for _, pair in { { Craft.gem(def.Zone), rules.Gem }, { "core", rules.Core } } :: { any } do
		local n = chance(pair[2])
		if n > 0 then
			DropService.item(player, out, pair[1], n)
		end
	end
	for _, ticket in rules.Tickets do
		local n = chance(ticket)
		if n > 0 then
			DropService.item(player, out, ticket.Id, n)
		end
	end
	if rng:NextNumber() < rules.Gear * loot then
		DropService.gear(player, out, GearService.random(index, GearService.rollRarity(Gear.Drop.Elite)))
	end
	DropService.sort(out)
	return out
end

function DropService.start()
	-- Quái thường ngoài thế giới rơi quặng của vùng nó sống
	EnemyService.Died:Connect(function(enemy, contributors)
		if enemy.Def.Mini then
			for _, player in contributors do
				local list = DropService.mini(player, enemy.Def, Events.mult("loot"))
				if #list > 0 then
					Net.fire(player, "BossLoot", enemy.Pos, enemy.Def.Id, list)
				end
			end
			return
		elseif enemy.Def.Boss or enemy.Group then
			return
		end
		local zoneId, loot = enemy.Def.Zone, Events.mult("loot")
		for _, player in contributors do
			local ore, gem = DropService.ore(zoneId, if enemy.Elite then "Elite" else "Normal", loot)
			if ore > 0 or gem > 0 then
				InventoryService.give(player, Craft.ore(zoneId), ore)
				InventoryService.give(player, Craft.gem(zoneId), gem)
				Net.fire(player, "OreDrop", enemy.Pos, zoneId, ore, gem)
			end
		end
	end)
	EnemyService.Died:Connect(function(enemy, contributors)
		-- Dungeon, Raid, Tower có bảng đồ rơi riêng (Config/Spoils), không quay thêm ở đây
		if not enemy.Def.Boss or enemy.Group and Modes[enemy.Group.Mode].OwnLoot then
			return
		end
		local room = enemy.Group ~= nil
		local loot = if room then 1 else Events.mult("loot")
		for _, player in contributors do
			local list = DropService.roll(player, enemy.Def, room, loot)
			if #list > 0 then
				Net.fire(player, "BossLoot", enemy.Pos, enemy.Def.Id, list)
			end
		end
	end)
end

return DropService
