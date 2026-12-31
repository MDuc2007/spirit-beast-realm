-- Checkpoint: tới gần cổng của một đảo thì mở khoá, từ đó dịch chuyển tới đảo ấy được và gục trên đảo ấy thì hồi sinh ở cổng.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local Enemies = require(Shared.Config.Enemies)
local Explore = require(Shared.Config.Explore)
local Net = require(Shared.Net)
local Quests = require(Shared.Config.Quests)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local ProgressService = require(script.Parent.ProgressService)

local CheckpointService = {}

function CheckpointService.unlock(player: Player, id: string)
	local data = DataService.get(player)
	if not data or not Checkpoints.ById[id] or Checkpoints.has(data, id) then
		return
	end
	DataService.set(player, { "Checkpoints", id }, true)
	ProgressService.reward(player, { Gems = Checkpoints.Gems })
	Net.fire(player, "Checkpoint", id, Checkpoints.Gems)
end

-- Vùng người chơi chắc chắn đã đặt chân tới: có địa danh, rương đã mở hoặc nhiệm vụ đã xong ở đó
local function visited(data, zone): boolean
	for _, mark in Explore.ByZone[zone.Id] do
		if data.Discovered[mark.Id] then
			return true
		end
	end
	for i = 1, 4 do -- rương cố định của bản cũ (rương thứ 5 nằm ngoài khơi)
		if data.Chests[zone.Id .. i] then
			return true
		end
	end
	for i = 1, data.Quest.Index - 1 do
		local quest = Quests.Main[i]
		local target = quest and (if quest.Type == "killzone" then quest.Target elseif quest.Type == "kill" then Enemies.ById[quest.Target].Zone else nil)
		if target == zone.Id then
			return true
		end
	end
	return false
end

function CheckpointService.start()
	-- Người chơi từ bản chưa có checkpoint: mở sẵn những đảo họ đã tới. Khoá "hub" đánh dấu là đã xét xong.
	DataService.Loaded:Connect(function(player, data)
		if data.Checkpoints.hub then
			return
		end
		DataService.set(player, { "Checkpoints", "hub" }, true)
		for _, zone in Zones.List do
			if visited(data, zone) then
				DataService.set(player, { "Checkpoints", zone.Id }, true)
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				local _, _, root = CharacterService.parts(player)
				if data and root then
					local p = root.Position
					for _, point in Checkpoints.List do
						if not Checkpoints.has(data, point.Id) and (p.X - point.X) ^ 2 + (p.Z - point.Z) ^ 2 < Checkpoints.Radius ^ 2 and math.abs(p.Y - WorldMap.land(point.X, point.Z)) < 40 then
							CheckpointService.unlock(player, point.Id)
						end
					end
				end
			end
		end
	end)
end

return CheckpointService
