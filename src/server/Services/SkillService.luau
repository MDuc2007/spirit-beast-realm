-- Nâng cấp chiêu của từng nhân vật. Sức mạnh, giá và mốc nằm ở Config/SkillLevels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local SkillLevels = require(Shared.Config.SkillLevels)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)

local SkillService = {}

function SkillService.start()
	-- heroId: nhân vật đang có (không cần đang dùng), slot: 1-4. Trả về cấp mới
	Net.action("UpgradeSkill", function(player, heroId, slot)
		local data = DataService.get(player)
		if not data or type(heroId) ~= "string" or not Heroes.ById[heroId] or data.Heroes[heroId] == nil then
			return false, "You don't own this hero"
		end
		local skill = if type(slot) == "number" then F.skills(data, heroId)[slot] else nil
		local mine = F.heroLevel(data, heroId)
		if not skill then
			return false, "No such skill"
		elseif mine < skill.Level then
			return false, `{skill.Name} unlocks at Lv.{skill.Level}`
		elseif skill.Lv >= SkillLevels.MaxLevel then
			return false, "Already at max level"
		end
		local need = SkillLevels.need(slot, skill.Lv)
		if mine < need then
			return false, `Reach Lv.{need} to upgrade this skill`
		end
		local coins, stones, cores = SkillLevels.cost(heroId, skill.Lv, F.topLevel(data))
		if (data.Items.stone or 0) < stones then
			return false, "Not enough upgrade stones"
		elseif (data.Items.core or 0) < cores then
			return false, "You need more Boss Cores. Defeat bosses or finish bounties!"
		elseif not DataService.spend(player, "Coins", coins) then
			return false, "Not enough coins"
		end
		InventoryService.take(player, "stone", stones)
		if cores > 0 then
			InventoryService.take(player, "core", cores)
		end
		local level = skill.Lv + 1
		-- thay cả bảng của nhân vật: client chưa có nút này thì bản vá sâu hơn sẽ không ghi được
		local levels = {}
		for i = 1, 4 do
			local lv = if i == slot then level else SkillLevels.level(data, heroId, i)
			if lv > 1 then
				levels[tostring(i)] = lv
			end
		end
		DataService.set(player, { "SkillLv", heroId }, levels)
		if data.Hero == heroId then
			ProgressService.refresh(player)
		end
		if level == SkillLevels.MaxLevel then
			Net.fireAll("Announce", `{player.DisplayName} mastered {skill.Name}!`, Heroes.ById[heroId].Rarity)
		end
		return true, level
	end)
end

return SkillService
