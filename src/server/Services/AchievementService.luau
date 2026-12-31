-- Thành tựu: trao thưởng các bậc đã đạt. Tiến độ tính từ dữ liệu (Config/Achievements) nên client tự biết lúc nào mở khoá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Achievements = require(Shared.Config.Achievements)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

local AchievementService = {}

-- Nhận mọi bậc đang chờ của một thành tựu (hoặc tất cả khi id trống)
function AchievementService.claim(player: Player, id: string?): (number, number, { [string]: number })
	local data = DataService.get(player)
	local tiers, gems, items = 0, 0, {}
	for _, def in Achievements.List do
		if id == nil or def.Id == id then
			local reached, claimed = Achievements.reached(def, data), Achievements.claimed(def, data)
			if reached > claimed then
				for i = claimed + 1, reached do
					local tier = def.Tiers[i]
					tiers += 1
					gems += tier[2]
					for item, amount in tier[3] or {} do
						items[item] = (items[item] or 0) + amount
					end
				end
				DataService.set(player, { "Achievements", def.Id }, reached)
			end
		end
	end
	if tiers > 0 then
		DataService.add(player, "Gems", gems)
		for item, amount in items do
			InventoryService.give(player, item, amount)
		end
	end
	return tiers, gems, items
end

function AchievementService.start()
	Net.action("ClaimAchievement", function(player, id)
		if not DataService.get(player) or id ~= nil and (type(id) ~= "string" or not Achievements.ById[id]) then
			return false
		end
		local tiers, gems, items = AchievementService.claim(player, id)
		if tiers == 0 then
			return false, "Nothing to claim yet"
		end
		return true, { Tiers = tiers, Gems = gems, Items = items }
	end)
end

return AchievementService
