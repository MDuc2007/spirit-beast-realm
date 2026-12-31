-- Gacha anh hùng / trang bị với bảo hiểm mềm (10 lượt) và cứng.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Gacha = require(Shared.Config.Gacha)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local DataService = require(script.Parent.DataService)
local GearService = require(script.Parent.GearService)
local InventoryService = require(script.Parent.InventoryService)
local MarketService = require(script.Parent.MarketService)
local ProgressService = require(script.Parent.ProgressService)

local GachaService = {}
local rng = Random.new()

local function rank(rarity: string): number
	return Rarities[rarity].Rank
end

-- Quay 1 lượt, cập nhật pity (bảng pity được sửa trực tiếp)
function GachaService.roll(banner, pity, random): string
	pity.Soft = (pity.Soft or 0) + 1
	pity.Hard = (pity.Hard or 0) + 1
	local floor = 0
	if pity.Hard >= banner.HardPity.Every then
		floor = rank(banner.HardPity.Rarity)
	elseif pity.Soft >= banner.SoftPity.Every then
		floor = rank(banner.SoftPity.Rarity)
	end
	local total = 0
	for _, entry in banner.Rates do
		if rank(entry[1]) >= floor then
			total += entry[2]
		end
	end
	local value, result = random:NextNumber() * total, nil
	for _, entry in banner.Rates do
		if rank(entry[1]) >= floor then
			result = entry[1]
			value -= entry[2]
			if value <= 0 then
				break
			end
		end
	end
	if rank(result) >= rank(banner.SoftPity.Rarity) then
		pity.Soft = 0
	end
	if rank(result) >= rank(banner.HardPity.Rarity) then
		pity.Hard = 0
	end
	return result
end

local Give = {}

function Give.hero(player: Player, rarity: string, _zone)
	local data = DataService.get(player)
	local pool = Heroes.ByRarity[rarity]
	local id = pool[rng:NextInteger(1, #pool)]
	local stars = data.Heroes[id]
	local result = { Kind = "hero", Id = id, Rarity = rarity, New = stars == nil }
	if stars == nil then
		DataService.set(player, { "Heroes", id }, 0)
	elseif stars < Heroes.MaxStars then
		DataService.set(player, { "Heroes", id }, stars + 1)
		result.Star = stars + 1
	else
		result.Gems = Heroes.DupeGems[rarity]
		DataService.add(player, "Gems", result.Gems)
	end
	if rank(rarity) >= 5 then
		Net.fireAll("Announce", `{player.DisplayName} summoned {Heroes.ById[id].Name} [{Rarities[rarity].Name}]!`, rarity)
	end
	return result
end

function Give.gear(player: Player, rarity: string, zone)
	local gear = GearService.random(zone.Index, rarity)
	GearService.give(player, gear)
	if rank(rarity) >= 5 then
		Net.fireAll("Announce", `{player.DisplayName} forged {F.gearName(gear)} [{Rarities[rarity].Name}]!`, rarity)
	end
	return { Kind = "gear", Set = gear.Set, Slot = gear.Slot, Rarity = rarity }
end

function GachaService.start()
	Net.action("Summon", function(player, bannerId, amount)
		local data = DataService.get(player)
		local banner = (bannerId == "hero" or bannerId == "gear") and Gacha[bannerId]
		if not data or not banner or (amount ~= 1 and amount ~= Gacha.MultiCount) then
			return false
		end
		-- lò rèn nằm ở khu chợ: ra bộ trang bị của đúng vùng đó
		local market = if bannerId == "gear" then MarketService.at(player) else nil
		if bannerId == "gear" then
			if not market then
				return false, "The Divine Forge is at each island's market"
			elseif F.topLevel(data) < market.Zone.Level then
				return false, "Requires Lv." .. market.Zone.Level
			elseif GearService.space(player) < amount then
				return false, "Your gear bag is full"
			end
		end
		if (data.Items[banner.Ticket] or 0) >= amount then
			InventoryService.take(player, banner.Ticket, amount)
		else
			local cost = banner.Cost * amount
			if amount > 1 then
				cost = math.floor(cost * Gacha.MultiDiscount)
			end
			if not DataService.spend(player, "Gems", cost) then
				return false, "Not enough gems"
			end
		end
		local pity = table.clone(data.Pity[bannerId] or {})
		local results = {}
		for _ = 1, amount do
			table.insert(results, Give[bannerId](player, GachaService.roll(banner, pity, rng), if market then market.Zone else nil))
		end
		DataService.set(player, { "Pity", bannerId }, pity)
		DataService.add(player, { "Counters", "Summons" }, amount)
		ProgressService.refresh(player)
		ProgressService.Event:Fire(player, "summon", bannerId, amount)
		-- nhân vật hiếm nhất của lượt này: cột sáng cho mọi người quanh đó cùng thấy
		local best
		for _, result in results do
			if result.Kind == "hero" and Rarities[result.Rarity].Rank >= math.max(5, if best then Rarities[best.Rarity].Rank else 0) then
				best = result
			end
		end
		if best then
			Net.fireAll("Showcase", player, "summon", best.Id)
		end
		return true, results
	end)
end

return GachaService
