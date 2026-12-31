-- Chế độ AFK: đưa người chơi sang cõi AFK riêng, ngồi thiền trên một bệ, mỗi phút nhận thưởng. Thoát thì về đúng chỗ cũ.
-- Không có thưởng khi đã thoát game.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Gather = require(Shared.Config.Gather)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)
local WorldService = require(script.Parent.WorldService)

local AfkService = {}
local Afk = Modes.Afk
local seats: { [number]: Player } = {} -- [số bệ] = người đang ngồi
local TOWN = Vector3.new(0, WorldMap.Base + 2, 34)

local function perMinute(data)
	local fake = { Level = data.Level }
	return { Coins = F.enemyCoins(fake) * Afk.CoinKills, Xp = F.enemyXp(fake) * Afk.XpKills }
end

function AfkService.inRealm(root: BasePart): boolean
	local spot = WorldService.Points.afk
	return (root.Position - spot.Position).Magnitude < spot.Radius + 20
end

local function seatFor(player: Player): number
	local pads = WorldService.Points.afk.Pads
	for i = 1, #pads do
		if not seats[i] or seats[i].Parent ~= Players then
			seats[i] = player
			return i
		end
	end
	return math.random(#pads) -- hết bệ trống thì ngồi chung
end

local function standUp(player: Player)
	for i, owner in seats do
		if owner == player then
			seats[i] = nil
		end
	end
end

-- Chỗ cũ còn đứng được (hầm mỏ, đất liền, bến cảng, cầu) thì về đó, đang ở giữa biển thì về thị trấn
local function home(from: Vector3?): Vector3
	if from and (Gather.caveAt(from) ~= nil or WorldMap.inland(from.X, from.Z) > 0 or WorldMap.onDock(from.X, from.Z) or WorldMap.bridgeAt(from.X, from.Z)) then
		return from
	end
	return TOWN
end

local function enter(player: Player)
	local character, humanoid, root = CharacterService.parts(player)
	local session = DataService.session(player)
	if not character or not humanoid or not root or not session or session.Afk or session.AfkBusy then
		return
	end
	session.AfkBusy = true
	local from = if AfkService.inRealm(root) then nil else root.Position
	local pad = WorldService.Points.afk.Pads[seatFor(player)]
	-- dịch chuyển phải chờ tải khu vực: tới nơi rồi mới tính là AFK
	CharacterService.teleport(player, pad.Position)
	session.AfkBusy = nil
	if player.Parent ~= Players or player.Character ~= character or not root.Parent or humanoid.Health <= 0 then
		standUp(player)
		return
	end
	root.Anchored = true
	character:PivotTo(pad * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
	session.AfkFrom = from
	session.Afk = { Minutes = 0, Coins = 0, Xp = 0, Gems = 0, Stones = 0, NextAt = os.clock() + 60 }
	player:SetAttribute("Afk", true)
	CharacterService.equipWeapon(player)
	CharacterService.refreshStats(player)
	Net.fire(player, "Afk", session.Afk)
end

-- gone: nhân vật đã rời khu AFK bằng cách khác (hồi sinh), không cần đưa về
local function leave(player: Player, gone: boolean?)
	local session = DataService.session(player)
	if not session or not session.Afk or session.AfkBusy then
		return
	end
	session.AfkBusy = true
	local from = session.AfkFrom
	session.Afk, session.AfkFrom = nil, nil
	standUp(player)
	Net.fire(player, "Afk", nil)
	if not gone then
		CharacterService.teleport(player, home(from))
	end
	local _, _, root = CharacterService.parts(player)
	if root then
		root.Anchored = false
	end
	player:SetAttribute("Afk", nil)
	session.AfkBusy = nil
	CharacterService.equipWeapon(player)
	CharacterService.refreshStats(player)
end

function AfkService.start()
	DataService.Loaded:Connect(function(player)
		local ok, joinData = pcall(function()
			return player:GetJoinData().TeleportData
		end)
		if ok and type(joinData) == "table" and joinData.Afk then
			task.delay(3, function()
				if DataService.session(player) then
					enter(player)
				end
			end)
		end
	end)
	Players.PlayerRemoving:Connect(standUp)

	Net.action("AfkToggle", function(player)
		local session = DataService.session(player)
		if not session or session.AfkBusy then
			return false
		elseif session.Afk then
			leave(player)
			return true
		elseif session.Room or session.Trade then
			return false, "Leave your room or trade first"
		elseif CharacterService.inPvp(player) then
			return false, "You can't go AFK during a PvP fight"
		elseif not CharacterService.parts(player) or session.RespawnAt or session.Arriving == player.Character then
			return false, "Wait until you respawn, then try again"
		end
		enter(player)
		return session.Afk ~= nil
	end)

	-- Roblox ngắt kết nối sau ~20 phút không thao tác: client báo trước để vào lại đúng khu AFK.
	Net.action("AfkRejoin", function(player)
		local session = DataService.session(player)
		if not session or not session.Afk or game.PlaceId == 0 then
			return false
		end
		local options = Instance.new("TeleportOptions")
		options:SetTeleportData({ Afk = true })
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, { player }, options)
		end)
		if not ok then
			warn("[Afk]", err)
		end
		return ok
	end)

	task.spawn(function()
		while true do
			task.wait(2)
			for _, player in Players:GetPlayers() do
				local data, session = DataService.get(player), DataService.session(player)
				local afk = session and session.Afk
				if data and afk and not session.AfkBusy then
					local _, _, root = CharacterService.parts(player)
					if root and not AfkService.inRealm(root) then
						leave(player, true)
					elseif os.clock() >= afk.NextAt then
						afk.NextAt = os.clock() + 60
						afk.Minutes += 1
						local reward = perMinute(data)
						reward.Gems = if afk.Minutes % Afk.MinutesPerGem == 0 then 1 else 0
						local coins, xp, gems = ProgressService.reward(player, reward)
						afk.Coins += coins
						afk.Xp += xp
						afk.Gems += gems
						if afk.Minutes % Afk.MinutesPerStone == 0 then
							InventoryService.give(player, "stone", 1)
							afk.Stones += 1
						end
						Net.fire(player, "Afk", afk)
					end
				end
			end
		end
	end)
end

return AfkService
