local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local Game = require(Shared.Config.Game)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Markets = require(Shared.Config.Markets)
local Net = require(Shared.Net)
local Quests = require(Shared.Config.Quests)
local Raids = require(Shared.Config.Raids)
local Upgrade = require(Shared.Config.Upgrade)
local Weapons = require(Shared.Config.Weapons)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local MarketService = require(script.Parent.MarketService)
local ProgressService = require(script.Parent.ProgressService)

local ShopService = {}

function ShopService.start()
	Net.action("BuyWeapon", function(player, id)
		local data = DataService.get(player)
		local weapon = type(id) == "string" and Weapons.ById[id]
		if not data or not weapon then
			return false
		end
		local name = F.weaponName(id, Heroes.ById[data.Hero].Style)
		if data.Weapons[id] then
			if data.Level < weapon.Level then
				return false, "Requires Lv." .. weapon.Level
			end
			DataService.set(player, "Weapon", id)
			CharacterService.equipWeapon(player)
			ProgressService.refresh(player)
			return true, "Equipped " .. name
		end
		if weapon.Craft then
			return false, `Craft it at the {Markets.ById[weapon.Craft].Name}`
		elseif weapon.Boss then
			return false, "Dropped by " .. Enemies.ById[weapon.Boss].Name
		elseif weapon.Raid then
			return false, `Dropped in the {Raids.ById[weapon.Raid].Name} raid`
		elseif weapon.Floor then
			return false, `Clear floor {weapon.Floor} of the Endless Tower`
		elseif weapon.Quest then
			return false, "Reward for the quest: " .. Quests.Main[Quests.ByWeapon[id]].Name
		elseif not weapon.Zone then
			return false, "Sold by the Travelling Market"
		end
		local here, where = MarketService.check(player, weapon.Zone)
		if not here then
			return false, where
		end
		if data.Level < weapon.Level then
			return false, "Requires Lv." .. weapon.Level
		end
		if not DataService.spend(player, "Coins", weapon.Cost) then
			return false, "Not enough coins"
		end
		DataService.set(player, { "Weapons", id }, true)
		DataService.set(player, "Weapon", id)
		CharacterService.equipWeapon(player)
		ProgressService.refresh(player)
		ProgressService.Event:Fire(player, "weapon", id, 1)
		return true, "Bought " .. name
	end)

	-- Giá ở Config/Upgrade: vàng, quặng, gỗ, đá quý...
	Net.action("UpgradeWeapon", function(player, id)
		local data = DataService.get(player)
		if not data or type(id) ~= "string" or not Weapons.ById[id] or not data.Weapons[id] then
			return false, "You don't own this weapon"
		end
		local level = F.weaponLevel(data, id)
		if level >= Weapons.MaxLevel then
			return false, "Already at max level"
		end
		local problem = InventoryService.pay(player, Upgrade.weapon(id, level))
		if problem then
			return false, problem
		end
		level += 1
		DataService.set(player, { "WeaponLv", id }, level)
		if data.Weapon == id then
			ProgressService.refresh(player)
			if F.weaponGlow(level) ~= F.weaponGlow(level - 1) then
				CharacterService.equipWeapon(player) -- đổi hào quang trên vũ khí đang cầm
			end
		end
		if level == Weapons.MaxLevel then
			Net.fireAll("Announce", `{player.DisplayName} forged {F.weaponName(id, Heroes.ById[data.Hero].Style)} +{level}!`, Weapons.ById[id].Rarity)
		end
		return true, level
	end)

	Net.action("BuyItem", function(player, id, amount)
		local data = DataService.get(player)
		local item = type(id) == "string" and Items.ById[id]
		if not data or not item or (amount ~= 1 and amount ~= 5) then
			return false
		end
		local currency, cost = F.itemCost(item, F.topLevel(data), amount)
		if not currency then
			return false, "This item isn't for sale"
		end
		local here, where = MarketService.sells(player, id)
		if not here then
			return false, where
		elseif not DataService.spend(player, currency, cost) then
			return false, "Not enough " .. currency:lower()
		end
		InventoryService.give(player, id, amount)
		return true, `Bought {amount} {item.Name}`
	end)

	Net.action("BuyUpgrade", function(player, kind)
		local data = DataService.get(player)
		if not data then
			return false
		end
		if kind == "slot" then
			local cost = Items.SlotCosts[data.PetSlots - Game.BasePetSlots + 1]
			if not cost or data.PetSlots >= Game.MaxPetSlots then
				return false, "Already maxed"
			end
			if not DataService.spend(player, "Gems", cost) then
				return false, "Not enough gems"
			end
			DataService.add(player, "PetSlots", 1)
			return true, "Unlocked 1 more pet slot"
		elseif kind == "storage" then
			local cost = Items.StorageCosts[(data.PetStorage - Game.BasePetStorage) // Items.StorageStep + 1]
			if not cost or data.PetStorage >= Game.MaxPetStorage then
				return false, "Already maxed"
			end
			if not DataService.spend(player, "Gems", cost) then
				return false, "Not enough gems"
			end
			DataService.add(player, "PetStorage", Items.StorageStep)
			return true, `Pet storage +{Items.StorageStep}`
		end
		return false
	end)
end

return ShopService
