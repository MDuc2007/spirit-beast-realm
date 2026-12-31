-- Trứng, mang pet, hợp nhất, kinh nghiệm pet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Game = require(Shared.Config.Game)
local Net = require(Shared.Net)
local Pets = require(Shared.Config.Pets)
local Rarities = require(Shared.Config.Rarities)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local MarketService = require(script.Parent.MarketService)
local ProgressService = require(script.Parent.ProgressService)

local PetService = {}
local rng = Random.new()

local function count(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

function PetService.space(player: Player): number
	local data = DataService.get(player)
	return data.PetStorage - count(data.Pets)
end

function PetService.give(player: Player, id: string, tier: number?): string
	local uid = DataService.uid()
	DataService.set(player, { "Pets", uid }, { Id = id, Tier = tier or 0, Lv = 1, Xp = 0 })
	DataService.set(player, { "PetIndex", id }, true)
	local rarity = Pets.ById[id].Rarity
	if Rarities[rarity].Rank >= 5 then
		Net.fireAll("Announce", `{player.DisplayName} got a {Rarities[rarity].Name} pet: {Pets.ById[id].Name}!`, rarity)
	end
	return uid
end

local function busy(player: Player): boolean
	return DataService.session(player).Trade ~= nil
end

function PetService.addXp(player: Player, amount: number)
	local data = DataService.get(player)
	local leveled = false
	for _, uid in data.Equipped do
		local pet = data.Pets[uid]
		if pet and pet.Lv < Game.PetMaxLevel then
			local rarity = Pets.ById[pet.Id].Rarity
			local xp, lv = pet.Xp + math.floor(amount), pet.Lv
			while lv < Game.PetMaxLevel and xp >= F.petXpForLevel(lv, rarity) do
				xp -= F.petXpForLevel(lv, rarity)
				lv += 1
			end
			if lv > pet.Lv then
				leveled = true
				DataService.set(player, { "Pets", uid, "Lv" }, lv)
			end
			DataService.set(player, { "Pets", uid, "Xp" }, if lv >= Game.PetMaxLevel then 0 else xp)
		end
	end
	if leveled then
		ProgressService.refresh(player)
	end
end

function PetService.start()
	EnemyService.Died:Connect(function(enemy, contributors)
		for _, player in contributors do
			PetService.addXp(player, F.enemyXp(enemy.Def) * 0.4)
		end
	end)

	Net.action("Hatch", function(player, eggId, amount)
		local data = DataService.get(player)
		local egg = type(eggId) == "string" and Pets.EggById[eggId]
		if not data or not egg or (amount ~= 1 and amount ~= 3) then
			return false
		end
		if F.topLevel(data) < egg.Level then
			return false, "Requires Lv." .. egg.Level
		end
		local here, where = MarketService.check(player, egg.Zone)
		if not here then
			return false, where
		end
		if PetService.space(player) < amount then
			return false, "Your pet storage is full"
		end
		local currency = if egg.Gems then "Gems" else "Coins"
		if not DataService.spend(player, currency, (egg.Gems or egg.Cost) * amount) then
			return false, "Not enough " .. currency:lower()
		end
		local chances = F.eggChances(egg, F.luck(data, os.time(), ProgressService.bonuses(player)))
		local results = {}
		for _ = 1, amount do
			local roll, picked = rng:NextNumber() * 100, chances[1].Id
			for _, entry in chances do
				roll -= entry.Chance
				if roll <= 0 then
					picked = entry.Id
					break
				end
			end
			local isNew = not data.PetIndex[picked]
			PetService.give(player, picked)
			table.insert(results, { Kind = "pet", Id = picked, New = isNew, Rarity = Pets.ById[picked].Rarity })
		end
		DataService.add(player, { "Counters", "Hatched" }, amount)
		ProgressService.Event:Fire(player, "hatch", egg.Id, amount)
		return true, results
	end)

	Net.action("EquipPet", function(player, uid)
		local data = DataService.get(player)
		if not data or type(uid) ~= "string" or not data.Pets[uid] then
			return false
		end
		local list = table.clone(data.Equipped)
		local at = table.find(list, uid)
		if at then
			table.remove(list, at)
		elseif busy(player) then
			return false, "You're in a trade"
		elseif #list >= data.PetSlots then
			return false, "All pet slots are full"
		else
			table.insert(list, uid)
		end
		DataService.set(player, "Equipped", list)
		ProgressService.refresh(player)
		return true
	end)

	Net.action("EquipBestPets", function(player)
		local data = DataService.get(player)
		if not data or busy(player) then
			return false, "You're in a trade"
		end
		local all = {}
		for uid, pet in data.Pets do
			table.insert(all, { uid, F.petPower(pet) })
		end
		table.sort(all, function(a, b)
			return a[2] > b[2]
		end)
		local list = {}
		for i = 1, math.min(data.PetSlots, #all) do
			table.insert(list, all[i][1])
		end
		DataService.set(player, "Equipped", list)
		ProgressService.refresh(player)
		return true
	end)

	Net.action("LockPet", function(player, uid)
		local data = DataService.get(player)
		local pet = data and type(uid) == "string" and data.Pets[uid]
		if not pet then
			return false
		end
		DataService.set(player, { "Pets", uid, "Locked" }, not pet.Locked or nil)
		return true
	end)

	Net.action("DeletePets", function(player, uids)
		local data = DataService.get(player)
		if not data or type(uids) ~= "table" or #uids > Game.MaxPetStorage or busy(player) then
			return false, "Can't release pets right now"
		end
		local removed = 0
		for _, uid in uids do
			local pet = type(uid) == "string" and data.Pets[uid]
			if pet and not pet.Locked and not table.find(data.Equipped, uid) then
				DataService.set(player, { "Pets", uid }, nil)
				removed += 1
			end
		end
		return true, "Released " .. removed .. " pet(s)"
	end)

	-- Hợp nhất: 4 pet cùng loại, cùng bậc -> 1 pet bậc cao hơn (giữ cấp cao nhất)
	Net.action("FusePet", function(player, uid)
		local data = DataService.get(player)
		local base = data and type(uid) == "string" and data.Pets[uid]
		if not base then
			return false
		end
		if busy(player) then
			return false, "You're in a trade"
		end
		if base.Tier >= Pets.MaxTier then
			return false, "This pet is already at max tier"
		end
		local same = {}
		for id, pet in data.Pets do
			if id ~= uid and pet.Id == base.Id and pet.Tier == base.Tier and not pet.Locked then
				table.insert(same, id)
			end
		end
		if #same < Game.FuseCount - 1 then
			return false, `You need {Game.FuseCount} identical pets`
		end
		table.sort(same, function(a, b) -- ưu tiên dùng pet không mang, cấp thấp
			local ea, eb = table.find(data.Equipped, a) ~= nil, table.find(data.Equipped, b) ~= nil
			if ea ~= eb then
				return eb
			end
			return data.Pets[a].Lv < data.Pets[b].Lv
		end)
		local level = base.Lv
		local equipped = table.clone(data.Equipped)
		for i = 1, Game.FuseCount - 1 do
			level = math.max(level, data.Pets[same[i]].Lv)
			local at = table.find(equipped, same[i])
			if at then
				table.remove(equipped, at)
				if not table.find(equipped, uid) then
					table.insert(equipped, uid) -- pet mới thế chỗ pet đang mang vừa bị dùng
				end
			end
			DataService.set(player, { "Pets", same[i] }, nil)
		end
		DataService.set(player, "Equipped", equipped)
		DataService.set(player, { "Pets", uid }, { Id = base.Id, Tier = base.Tier + 1, Lv = level, Xp = 0, Locked = base.Locked })
		DataService.add(player, { "Counters", "Fused" }, 1)
		ProgressService.refresh(player)
		ProgressService.Event:Fire(player, "fuse", base.Id, 1)
		return true, { Kind = "pet", Id = base.Id, Tier = base.Tier + 1, Rarity = Pets.ById[base.Id].Rarity }
	end)
end

return PetService
