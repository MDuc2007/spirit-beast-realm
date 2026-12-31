-- Người chơi đang đứng ở khu chợ nào: cửa hàng, trứng và lò rèn đều hỏi chỗ này trước khi bán.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Markets = require(ReplicatedStorage.Shared.Config.Markets)
local CharacterService = require(script.Parent.CharacterService)

local MarketService = {}

local function where(player: Player): Vector3?
	local _, _, root = CharacterService.parts(player)
	return if root then root.Position else nil
end

function MarketService.at(player: Player)
	return Markets.near(where(player))
end

-- Đang ở chợ zoneId không; sai thì kèm câu báo
function MarketService.check(player: Player, zoneId: string): (boolean, string?)
	local market = MarketService.at(player)
	if market and market.Id == zoneId then
		return true, nil
	end
	return false, `Sold at the {Markets.ById[zoneId].Name}`
end

function MarketService.sells(player: Player, itemId: string): (boolean, string?)
	local at = where(player)
	local market = Markets.near(at)
	if market and table.find(market.Items, itemId) or Markets.inTown(at) and table.find(Markets.Town, itemId) then
		return true, nil
	end
	local first = Markets.selling(itemId)[1]
	return false, if first then `Sold at the {first.Name}` else "This item isn't for sale"
end

return MarketService
