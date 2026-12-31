-- Túi vật phẩm: dùng bình máu, thuốc tăng cường, thức ăn pet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local ProgressService = require(script.Parent.ProgressService)

local InventoryService = {}

function InventoryService.give(player: Player, id: string, amount: number)
	if amount > 0 then
		DataService.add(player, { "Items", id }, amount)
	end
end

function InventoryService.take(player: Player, id: string, amount: number): boolean
	local data = DataService.get(player)
	if not data or (data.Items[id] or 0) < amount then
		return false
	end
	DataService.add(player, { "Items", id }, -amount)
	return true
end

-- Trả giá nâng cấp (Config/Upgrade): { Coins, Items = { { mã, số lượng } } }. Thiếu món nào thì không trừ gì và trả về câu báo
function InventoryService.pay(player: Player, cost): string?
	local items = DataService.get(player).Items
	for _, entry in cost.Items do
		local have = items[entry[1]] or 0
		if have < entry[2] then
			return `You need {entry[2] - have} more {Items.ById[entry[1]].Name}`
		end
	end
	if not DataService.spend(player, "Coins", cost.Coins) then
		return "Not enough coins"
	end
	for _, entry in cost.Items do
		InventoryService.take(player, entry[1], entry[2])
	end
	return nil
end

function InventoryService.start()
	Net.action("UseItem", function(player, id)
		local data, session = DataService.get(player), DataService.session(player)
		local item = type(id) == "string" and Items.ById[id]
		if not data or not item or not item.Use then
			return false, "This item can't be used"
		end
		if (data.Items[id] or 0) <= 0 then
			return false, "You're out of " .. item.Name
		end
		if item.Use == "heal" then
			local _, humanoid = CharacterService.parts(player)
			if not humanoid or humanoid.Health >= humanoid.MaxHealth then
				return false, "HP is already full"
			end
			if os.clock() < (session.PotionAt or 0) then
				return false, "Potion is on cooldown"
			end
			session.PotionAt = os.clock() + item.Cooldown
			InventoryService.take(player, id, 1)
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * item.Heal)
		elseif item.Use == "boost" then
			InventoryService.take(player, id, 1)
			local now = os.time()
			DataService.set(player, { "Boosts", id }, math.max(now, data.Boosts[id] or 0) + item.Duration)
			ProgressService.refresh(player)
		elseif item.Use == "meal" then -- cá ăn được: cộng thêm vài phút cho hiệu ứng của thuốc cùng loại
			InventoryService.take(player, id, 1)
			DataService.set(player, { "Boosts", item.Boost }, math.max(os.time(), data.Boosts[item.Boost] or 0) + item.Duration)
			ProgressService.refresh(player)
			return true, `Ate {item.Name}: {Items.ById[item.Boost].Name} effect +{item.Duration // 60} min`
		elseif item.Use == "petfood" then
			if #data.Equipped == 0 then
				return false, "Equip at least 1 pet"
			end
			InventoryService.take(player, id, 1)
			require(script.Parent.PetService).addXp(player, item.Amount)
		elseif item.Use == "smelt" then
			InventoryService.take(player, id, 1)
			local amount = math.random(item.Give[2], item.Give[3])
			InventoryService.give(player, item.Give[1], amount)
			return true, `Smelted into {amount} {Items.ById[item.Give[1]].Name}s`
		end
		return true, "Used " .. item.Name
	end)
end

return InventoryService
