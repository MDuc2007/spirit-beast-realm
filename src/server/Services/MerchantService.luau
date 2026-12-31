-- Travelling Market: chọn vùng, dựng xe hàng, bán đồ, rồi rời đi. Cấu hình ở Config/Merchant.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Heroes = require(Shared.Config.Heroes)
local Merchant = require(Shared.Config.Merchant)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local World = script.Parent.Parent.World
local Build = require(World.Build)
local Caravan = require(World.Caravan)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)
local WorldService = require(script.Parent.WorldService)

local MerchantService = { NextAt = 0 } -- NextAt: giờ máy chủ của lần ghé kế tiếp
local rng = Random.new()
local visit = 0
local now: any = nil -- lần ghé đang diễn ra
local bought: { [number]: { [string]: number } } = {} -- [UserId] = { ["s" .. ô hàng] = số gói đã mua trong lần ghé này }; khoá chữ để gửi qua mạng không mất ô
local model: Instance? = nil

local function publish()
	ReplicatedStorage:SetAttribute("Merchant", if now then HttpService:JSONEncode(now) else "")
	ReplicatedStorage:SetAttribute("Merchant_X", if now then now.X else nil)
	ReplicatedStorage:SetAttribute("Merchant_Z", if now then now.Z else nil)
	ReplicatedStorage:SetAttribute("Merchant_Until", if now then now.Until else nil)
end

-- Vùng ghé: rút một người chơi rồi rút một vùng người đó vào được, để người mới cũng gặp được thương nhân
local function pickZone(last: string?)
	local players = Players:GetPlayers()
	local data = if #players > 0 then DataService.get(players[rng:NextInteger(1, #players)]) else nil
	local list = {}
	for _, zone in Zones.List do
		if zone.Level <= (if data then data.Level else 1) and (zone.Id ~= last or zone.Index == 1) then
			table.insert(list, zone)
		end
	end
	return list[rng:NextInteger(1, #list)]
end

-- Chỗ đỗ xe: rút nhiều lần, lấy chỗ đầu tiên đủ xa quái và sân trùm để người đang mua không bị đánh; không có thì lấy chỗ xa nhất
local QUIET = 56
-- Nền dưới xe chênh nhau không quá 3 stud
local function level(point: Vector3): boolean
	local low, high = math.huge, -math.huge
	for dx = -10, 10, 5 do
		for dz = -10, 10, 5 do
			local h = WorldMap.land(point.X + dx, point.Z + dz)
			low, high = math.min(low, h), math.max(high, h)
		end
	end
	return high - low <= 3
end
local function quietPoint(zone): Vector3
	local best, far = nil, -math.huge
	for _ = 1, 40 do
		local point, found = WorldService.randomPoint(zone, rng, 6, 0.86, 13)
		if not found or not level(point) then -- giữa vùng, có thể gồ ghề: chỉ dùng khi không còn chỗ nào khác
			best = best or point
			continue
		end
		local near = (Vector2.new(point.X, point.Z) - zone.Arena).Magnitude - 40 -- trùm tầm phát hiện xa hơn quái thường
		for _, enemy in EnemyService.List do
			near = math.min(near, (Vector2.new(point.X, point.Z) - Vector2.new(enemy.Home.X, enemy.Home.Z)).Magnitude)
		end
		if near > far then
			best, far = point, near
		end
		if far >= QUIET then
			break
		end
	end
	return best :: Vector3
end

function MerchantService.arrive(zone)
	MerchantService.leave()
	visit += 1
	table.clear(bought)
	local point = quietPoint(zone)
	-- quay mặt quầy về phía trại, nơi người chơi đi tới
	local at = CFrame.lookAt(point, Vector3.new(zone.Camp.X, point.Y, zone.Camp.Y))
	now = {
		Visit = visit, Zone = zone.Id, X = math.floor(point.X), Z = math.floor(point.Z),
		Until = math.floor(workspace:GetServerTimeNow()) + Merchant.Stay, Goods = Merchant.roll(rng, zone),
	}
	EnemyService.Haven = Vector2.new(now.X, now.Z)
	local folder = Instance.new("Folder")
	folder.Name = "TravellingMarket"
	local keeper = Caravan(folder, at, Merchant.Keeper)
	workspace:SetAttribute("Guide_merchant", keeper.Position)
	Build.prompt(keeper, "Trade", Merchant.Name, function(player)
		Net.fire(player, "OpenWindow", "Merchant")
	end)
	folder.Parent = WorldService.Root
	model = folder
	publish()
end

function MerchantService.leave()
	if model then
		model:Destroy()
		model = nil
	end
	now = nil
	EnemyService.Haven = nil
	publish()
end

function MerchantService.current()
	return now
end

local function close(player: Player): boolean
	local _, _, root = CharacterService.parts(player)
	return root ~= nil and root.Position.Y < 280 and (Vector2.new(root.Position.X, root.Position.Z) - Vector2.new(now.X, now.Z)).Magnitude < Merchant.Reach
end

function MerchantService.start()
	publish()
	-- số gói đã mua trong lần ghé này, theo ô hàng
	Net.action("MerchantStock", function(player)
		return true, bought[player.UserId] or {}
	end)

	Net.action("MerchantBuy", function(player, visitId, slot)
		local data = DataService.get(player)
		if not data then
			return false
		elseif not now or visitId ~= now.Visit then
			return false, "The Travelling Market has left"
		end
		local good = type(slot) == "number" and now.Goods[slot]
		if not good then
			return false
		elseif not close(player) then
			return false, "Get closer to the Travelling Market"
		end
		local mine, key = bought[player.UserId] or {}, "s" .. slot
		if (mine[key] or 0) >= good.Stock then
			return false, "Sold out"
		end
		local def = Merchant.good(good)
		if good.Kind == "weapon" then
			if data.Weapons[good.Id] then
				return false, "You already own this weapon"
			elseif data.Level < def.Level then
				return false, "Requires Lv." .. def.Level
			end
		end
		local currency, cost = Merchant.price(good, F.topLevel(data))
		if not DataService.spend(player, currency, cost) then
			return false, "Not enough " .. currency:lower()
		end
		mine[key] = (mine[key] or 0) + 1
		bought[player.UserId] = mine
		if good.Kind == "weapon" then
			DataService.set(player, { "Weapons", good.Id }, true)
			DataService.set(player, "Weapon", good.Id)
			CharacterService.equipWeapon(player)
			ProgressService.refresh(player)
			ProgressService.Event:Fire(player, "weapon", good.Id, 1)
			return true, "Bought " .. F.weaponName(good.Id, Heroes.ById[data.Hero].Style), mine[key]
		end
		InventoryService.give(player, good.Id, good.Amount)
		return true, `Bought {good.Amount} {def.Name}`, mine[key]
	end)

	task.spawn(function()
		local gap, last = Merchant.First, nil
		while true do
			MerchantService.NextAt = math.floor(workspace:GetServerTimeNow()) + gap
			ReplicatedStorage:SetAttribute("Merchant_Next", MerchantService.NextAt)
			while workspace:GetServerTimeNow() < MerchantService.NextAt or #Players:GetPlayers() == 0 do
				task.wait(1)
			end
			local zone = pickZone(last)
			last = zone.Id
			ReplicatedStorage:SetAttribute("Merchant_Next", nil)
			MerchantService.arrive(zone)
			task.wait(Merchant.Stay)
			MerchantService.leave()
			gap = rng:NextInteger(Merchant.Gap[1], Merchant.Gap[2])
		end
	end)
end

return MerchantService
