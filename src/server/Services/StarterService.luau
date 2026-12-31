-- Nhân vật khởi đầu: người mới chọn kiếm, cung hoặc phép. Chỉ chọn được một lần, hai nhân vật còn lại không mở được nữa.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)

local StarterService = {}

function StarterService.start()
	Net.action("ChooseStarter", function(player, id)
		local data = DataService.get(player)
		local hero = type(id) == "string" and Heroes.ById[id]
		if not data or not hero or not hero.Path then
			return false
		end
		if data.Starter ~= "" then
			return false, "You already chose your path"
		end
		DataService.set(player, "Starter", id)
		if F.topLevel(data) == 1 and data.Counters.Kills == 0 then
			-- người chơi mới tinh: chỉ có lối đánh vừa chọn
			DataService.set(player, "Heroes", { [id] = 0 })
		elseif data.Heroes[id] == nil then
			DataService.set(player, { "Heroes", id }, 0)
		end
		-- người chơi cũ: đang dùng nhân vật khởi đầu thì cấp hiện có theo sang lối đánh vừa chọn, đang dùng nhân vật từ gacha thì giữ nguyên
		if Heroes.ById[data.Hero].Path and data.Hero ~= id then
			CharacterService.setHero(player, id)
		end
		return true, `{hero.Name} joins you!`
	end)
end

return StarterService
