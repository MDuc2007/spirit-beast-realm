-- Bàn chế đồ ở khu chợ: đổi quặng, đá quý và vàng lấy vũ khí riêng hoặc món trang bị chọn sẵn của vùng. Công thức ở Config/Craft.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Craft = require(Shared.Config.Craft)
local F = require(Shared.Formulas)
local Gather = require(Shared.Config.Gather)
local Gear = require(Shared.Config.Gear)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Markets = require(Shared.Config.Markets)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local Weapons = require(Shared.Config.Weapons)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local GearService = require(script.Parent.GearService)
local InventoryService = require(script.Parent.InventoryService)
local MarketService = require(script.Parent.MarketService)
local ProgressService = require(script.Parent.ProgressService)

local CraftService = {}
local rng = Random.new()

-- Trả đủ nguyên liệu thì trừ hết một lượt; thiếu món nào thì không trừ gì và trả về câu báo
function CraftService.pay(player: Player, zoneId: string, cost): string?
	local items = DataService.get(player).Items
	-- Wood, Stone: chỉ có ở công thức chế đồ
	local need = { { Craft.ore(zoneId), cost.Ore }, { Craft.gem(zoneId), cost.Gem }, { "core", cost.Core }, { Gather.WoodOf[zoneId], cost.Wood or 0 }, { Gather.StoneOf[zoneId], cost.Stone or 0 } }
	for _, entry in need do
		if (items[entry[1]] or 0) < entry[2] then
			return `Not enough {Items.ById[entry[1]].Name}`
		end
	end
	if not DataService.spend(player, "Coins", cost.Coins) then
		return "Not enough coins"
	end
	for _, entry in need do
		if entry[2] > 0 then
			InventoryService.take(player, entry[1], entry[2])
		end
	end
	return nil
end

local function weapon(player: Player, data, id)
	local def = type(id) == "string" and Weapons.ById[id]
	if not def or not def.Craft then
		return false
	elseif data.Weapons[id] then
		return false, "You already own this weapon"
	end
	local market = MarketService.at(player)
	if not market or market.Id ~= def.Craft then
		return false, `Craft this at the {Markets.ById[def.Craft].Name}`
	end
	local problem = CraftService.pay(player, def.Craft, Craft.weaponCost(def))
	if problem then
		return false, problem
	end
	DataService.set(player, { "Weapons", id }, true)
	if data.Level >= def.Level then
		DataService.set(player, "Weapon", id)
		CharacterService.equipWeapon(player)
		ProgressService.refresh(player)
	end
	ProgressService.Event:Fire(player, "weapon", id, 1)
	return true, { Kind = "weapon", Id = id, Rarity = def.Rarity }, F.weaponName(id, Heroes.ById[data.Hero].Style)
end

local function gear(player: Player, _, slotId, gradeId)
	local slot = type(slotId) == "string" and Gear.SlotById[slotId]
	local grade
	for _, entry in Craft.Gear do
		if entry.Id == gradeId then
			grade = entry
		end
	end
	if not slot or not grade then
		return false
	end
	local market = MarketService.at(player)
	if not market then
		return false, "Craft gear at an island's market"
	elseif DataService.session(player).Trade then
		return false, "You're in a trade"
	elseif GearService.space(player) <= 0 then
		return false, "Your gear bag is full"
	end
	local problem = CraftService.pay(player, market.Id, Craft.gearCost(market.Id, grade))
	if problem then
		return false, problem
	end
	local made = F.rollGear(rng, market.Set, slot.Id, GearService.rollRarity(grade.Odds))
	GearService.give(player, made)
	return true, { Kind = "gear", Set = made.Set, Slot = made.Slot, Rarity = made.Rarity }, F.gearName(made)
end

function CraftService.start()
	-- kind: "weapon" (id vũ khí) hoặc "gear" (id ô trang bị, id bậc trong Craft.Gear; vùng = khu chợ đang đứng). Trả về món vừa chế
	Net.action("Craft", function(player, kind, id, gradeId)
		local data = DataService.get(player)
		local make = if kind == "weapon" then weapon elseif kind == "gear" then gear else nil
		if not data or not make then
			return false
		end
		local ok, result, name = make(player, data, id, gradeId)
		if ok then
			DataService.add(player, { "Counters", "Crafted" }, 1)
			ProgressService.Event:Fire(player, "craft", kind, 1)
			if Rarities[result.Rarity].Rank >= 5 then
				Net.fireAll("Announce", `{player.DisplayName} crafted {name} [{Rarities[result.Rarity].Name}]!`, result.Rarity)
			end
		end
		return ok, result
	end)
end

return CraftService
