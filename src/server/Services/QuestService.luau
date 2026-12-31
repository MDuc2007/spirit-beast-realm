-- Cốt truyện chính (xong là tự nhận thưởng) và nhiệm vụ săn lặp lại; cả hai nhận từ NPC ở trại của từng vùng.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local Net = require(Shared.Net)
local Heroes = require(Shared.Config.Heroes)
local Quests = require(Shared.Config.Quests)
local Zones = require(Shared.Config.Zones)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)

local QuestService = {}
local complete: (Player) -> ()

local function progressFor(quest, data, kind: string, target: string?, amount: number): number?
	if quest.Type == "kill" and kind == "kill" and quest.Target == target then
		return data.Quest.Progress + amount
	elseif quest.Type == "killzone" and kind == "kill" and Enemies.ById[target].Zone == quest.Target then
		return data.Quest.Progress + amount
	elseif (quest.Type == "fuse" and kind == "fuse") or (quest.Type == "talk" and kind == "accept" and quest.Target == target) then
		return data.Quest.Progress + amount
	elseif quest.Type == "level" and kind == "level" then
		return F.topLevel(data)
	end
	return nil
end

-- Nhiệm vụ dạng "tổng tích luỹ" đọc trực tiếp từ dữ liệu
local function absolute(quest, data): number?
	if quest.Type == "hatch" then
		return data.Counters.Hatched
	elseif quest.Type == "craft" then
		return data.Counters.Crafted
	elseif quest.Type == "weapon" then
		local n = 0
		for _ in data.Weapons do
			n += 1
		end
		return n
	elseif quest.Type == "level" then
		return F.topLevel(data)
	end
	return nil
end

local function setProgress(player: Player, quest, value: number)
	local data = DataService.get(player)
	value = math.min(value, quest.Count)
	if value ~= data.Quest.Progress then
		DataService.set(player, { "Quest", "Progress" }, value)
		if value >= quest.Count then
			complete(player)
		end
	end
end

function QuestService.sync(player: Player)
	local data = DataService.get(player)
	local quest = data and Quests.active(data)
	if quest then
		if data.Quest.Progress >= quest.Count then
			complete(player) -- dữ liệu từ bản cũ: đã xong mà chưa bấm nhận
			return
		end
		local value = absolute(quest, data)
		if value then
			setProgress(player, quest, value)
		end
	end
end

local function grantWeapon(player: Player, id: string): boolean
	local data = DataService.get(player)
	if data.Weapons[id] then
		return false
	end
	DataService.set(player, { "Weapons", id }, true)
	ProgressService.Event:Fire(player, "weapon", id, 1)
	return true
end

-- Trao thưởng ngay khi xong, rồi sang nhiệm vụ kế tiếp
function complete(player: Player)
	local data = DataService.get(player)
	local index = data.Quest.Index
	local quest = Quests.Main[index]
	DataService.set(player, "Quest", { Index = index + 1, Progress = 0 })
	ProgressService.reward(player, quest.Reward)
	for id, amount in quest.Reward.Items or {} do
		InventoryService.give(player, id, amount)
	end
	if quest.Reward.Weapon and not grantWeapon(player, quest.Reward.Weapon) then
		InventoryService.give(player, "core", 3) -- đã có vũ khí này từ trước
	end
	Net.fire(player, "QuestDone", index)
	QuestService.sync(player)
end

-- Người đã qua nhiệm vụ từ trước khi có thưởng vũ khí: trao bù một lần
local function catchUp(player: Player, data)
	local names = {}
	for id, index in Quests.ByWeapon do
		if index < data.Quest.Index and grantWeapon(player, id) then
			table.insert(names, F.weaponName(id, Heroes.ById[data.Hero].Style))
		end
	end
	if #names > 0 then
		task.delay(6, Net.notify, player, "Story rewards received: " .. table.concat(names, ", "), "success")
	end
end

local function onEvent(player: Player, kind: string, target: string?, amount: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	local quest = Quests.active(data)
	if quest then
		local value = progressFor(quest, data, kind, target, amount)
		if value then
			setProgress(player, quest, value)
		else
			QuestService.sync(player)
		end
	end

	local bounty = data.Bounty
	if kind == "kill" and bounty.Target == target then
		local progress = bounty.Progress + amount
		if progress >= bounty.Count then
			local def = Enemies.ById[bounty.Target]
			local reward = F.bountyReward(def, bounty.Count)
			DataService.set(player, "Bounty", {})
			local coins, xp = ProgressService.reward(player, reward)
			for id, count in reward.Items do
				InventoryService.give(player, id, count)
			end
			DataService.add(player, { "Counters", "Bounties" }, 1)
			Net.notify(player, `{if def.Boss then "Boss quest" else "Hunt"} complete! +{coins} 🪙  +{xp} XP  +{reward.Gems} 💎  +{reward.Items.stone} 💠  +{reward.Items.core} 🔮`, "success")
		else
			DataService.set(player, { "Bounty", "Progress" }, progress)
		end
	end
end

-- Đang đứng cạnh NPC của vùng không
local function beside(player: Player, zoneId): (any, string?)
	local zone = type(zoneId) == "string" and Zones.ById[zoneId]
	local _, _, root = CharacterService.parts(player)
	if not zone or not root then
		return nil, nil
	end
	local p = root.Position
	if p.Y > 280 or (Vector2.new(p.X, p.Z) - zone.Camp).Magnitude > Quests.TalkRange then
		return nil, `Talk to {Quests.Givers[zoneId].Name} in {zone.Name}`
	end
	return zone, nil
end

function QuestService.start()
	ProgressService.Event:Connect(onEvent)
	DataService.Loaded:Connect(function(player, data)
		catchUp(player, data)
		QuestService.sync(player)
	end)

	Net.action("TakeQuest", function(player, zoneId)
		local data = DataService.get(player)
		local quest = data and Quests.Main[data.Quest.Index]
		if quest and quest.Type == "talk" and quest.Target == zoneId then
			local zone, why = beside(player, zoneId)
			if zone then
				ProgressService.Event:Fire(player, "accept", zoneId, 1)
			end
			return zone ~= nil, why or "That's how you take a quest!"
		elseif not quest or Quests.taken(data) then
			return false, "You already have this quest"
		elseif quest.By ~= zoneId then
			return false, `{Quests.Givers[quest.By].Name} has your next quest`
		end
		local zone, why = beside(player, zoneId)
		if not zone then
			return false, why
		end
		DataService.set(player, "Quest", { Index = data.Quest.Index, Progress = 0, Taken = true })
		QuestService.sync(player)
		return true, `Quest accepted: {quest.Name}`
	end)

	-- Nhận săn một loại quái hoặc boss của vùng; nhận loại khác thì bỏ loại đang săn
	Net.action("TakeHunt", function(player, zoneId, enemyId)
		local data = DataService.get(player)
		local def = type(enemyId) == "string" and Enemies.ById[enemyId]
		if not data or not def or def.Zone ~= zoneId then
			return false
		elseif data.Level < Zones.ById[zoneId].Level then
			return false, "Requires Lv." .. Zones.ById[zoneId].Level
		elseif def.Boss and data.Level < def.Level then
			return false, "Requires Lv." .. def.Level
		elseif data.Bounty.Target == enemyId then
			return false, "You are already hunting these"
		end
		local zone, why = beside(player, zoneId)
		if not zone then
			return false, why
		end
		DataService.set(player, "Bounty", { Target = enemyId, Count = Quests.huntCount(def), Progress = 0 })
		ProgressService.Event:Fire(player, "accept", zoneId, 1)
		return true, if def.Boss then `Boss quest accepted: defeat {def.Name}` else `Hunt accepted: defeat {Quests.HuntCount} {def.Name}`
	end)

	-- Huỷ: mất tiến độ, nhận lại lúc nào cũng được. Dropped / Skip: nút AUTO không tự nhận lại thứ vừa huỷ
	Net.action("DropBounty", function(player)
		local target = DataService.get(player).Bounty.Target
		if not target then
			return false, "You have no hunt"
		end
		DataService.set(player, "Bounty", { Skip = target })
		return true, "Hunt abandoned"
	end)
	Net.action("DropQuest", function(player)
		local data = DataService.get(player)
		if Quests.guiding(data) then -- bỏ phần hướng dẫn: sang thẳng các nhiệm vụ của NPC, không có thưởng
			DataService.set(player, "Quest", { Index = Quests.Starters + 1, Progress = 0 })
			return true, "Guide skipped"
		elseif not Quests.canDrop(data) then
			return false, "You can't abandon this quest"
		end
		DataService.set(player, "Quest", { Index = data.Quest.Index, Progress = 0, Taken = false, Dropped = true })
		return true, `Quest abandoned: {Quests.Main[data.Quest.Index].Name}`
	end)
end

return QuestService
