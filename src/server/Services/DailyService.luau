local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

local DailyService = {}

function DailyService.start()
	Net.action("ClaimDaily", function(player)
		local data = DataService.get(player)
		if not data then
			return false
		end
		local today = os.time() // 86400 -- ngày UTC
		if data.Daily.Day >= today then
			return false, "Already claimed today"
		end
		local streak = if data.Daily.Day == today - 1 then data.Daily.Streak % #Items.Daily + 1 else 1
		local reward = Items.Daily[streak]
		DataService.set(player, "Daily", { Day = today, Streak = streak })
		DataService.add(player, "Coins", reward.Coins * (1 + F.topLevel(data) // 10))
		DataService.add(player, "Gems", reward.Gems)
		for id, amount in reward.Items or {} do
			InventoryService.give(player, id, amount)
		end
		return true, "Claimed the gift for day " .. streak
	end)
end

return DailyService
