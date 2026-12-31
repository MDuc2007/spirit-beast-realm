--[[
	Trao đổi pet, trang bị, phụ kiện và kim cương. Toàn bộ trạng thái nằm trên server.
	Quy trình: đề nghị -> mở phòng -> cả hai Sẵn sàng -> khoá 3 giây -> cả hai Xác nhận -> hoán đổi.
	Bất kỳ thay đổi nào cũng huỷ trạng thái sẵn sàng của CẢ HAI bên (chống tráo đồ phút chót).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Game = require(Shared.Config.Game)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)
local GearService = require(script.Parent.GearService)
local PetService = require(script.Parent.PetService)
local ProgressService = require(script.Parent.ProgressService)

local TradeService = {}
local requests = {} -- [người nhận] = { [người gửi] = hết hạn }

local BAGS = { Pets = true, Gear = true }

local function push(trade)
	for _, player in trade.Players do
		local other = if trade.Players[1] == player then trade.Players[2] else trade.Players[1]
		local mine, theirs = trade.Offers[player], trade.Offers[other]
		Net.fire(player, "TradeState", {
			Partner = other.DisplayName, PartnerId = other.UserId, Phase = trade.Phase,
			UnlockIn = if trade.UnlockAt then math.max(0, trade.UnlockAt - os.clock()) else nil,
			Mine = { Items = mine.Items, Gems = mine.Gems, Ready = mine.Ready, Confirmed = mine.Confirmed },
			Theirs = { Items = theirs.Items, Gems = theirs.Gems, Ready = theirs.Ready, Confirmed = theirs.Confirmed },
		})
	end
end

local function close(trade, reason: string?, success: boolean?)
	if trade.Closed then
		return
	end
	trade.Closed = true
	for _, player in trade.Players do
		local session = DataService.session(player)
		if session then
			session.Trade = nil
		end
		if player.Parent == Players then
			Net.fire(player, "TradeState", nil)
			if reason then
				Net.notify(player, reason, if success then "success" else "error")
			end
		end
	end
end

local function reset(trade)
	trade.Phase = "offer"
	trade.UnlockAt = nil
	for _, offer in trade.Offers do
		offer.Ready = false
		offer.Confirmed = false
	end
end

local function current(player: Player)
	local session = DataService.session(player)
	return session and session.Trade
end

-- Kiểm tra lại toàn bộ ngay trước khi hoán đổi
local function validate(trade): string?
	for i, player in trade.Players do
		local data = DataService.get(player)
		local offer = trade.Offers[player]
		local other = trade.Offers[trade.Players[3 - i]]
		if player.Parent ~= Players or not data then
			return "That player has left"
		end
		if data.Gems < offer.Gems then
			return player.DisplayName .. " doesn't have enough gems"
		end
		local petsOut, petsIn, gearOut, gearIn = 0, 0, 0, 0
		for _, item in offer.Items do
			local owned = data[item.Bag][item.Uid]
			if not owned or owned.Locked then
				return "An item is no longer valid"
			end
			if item.Bag == "Pets" then
				petsOut += 1
			else
				gearOut += 1
			end
		end
		for _, item in other.Items do
			if item.Bag == "Pets" then
				petsIn += 1
			else
				gearIn += 1
			end
		end
		if petsIn - petsOut > PetService.space(player) or gearIn - gearOut > GearService.space(player) then
			return "No room in the bag of " .. player.DisplayName
		end
	end
	return nil
end

local function execute(trade)
	local problem = validate(trade)
	if problem then
		close(trade, "Trade failed: " .. problem)
		return
	end
	-- Không có lệnh nào yield trong khối này: hoặc đổi hết, hoặc không đổi gì.
	local moved = {}
	for i, player in trade.Players do
		local data, receiver = DataService.get(player), trade.Players[3 - i]
		local offer = trade.Offers[player]
		for _, item in offer.Items do
			table.insert(moved, { receiver, item.Bag, item.Uid, data[item.Bag][item.Uid] })
			DataService.set(player, { item.Bag, item.Uid }, nil)
		end
		if offer.Gems > 0 then
			DataService.add(player, "Gems", -offer.Gems)
			table.insert(moved, { receiver, "Gems", offer.Gems })
		end
	end
	for _, m in moved do
		if m[2] == "Gems" then
			DataService.add(m[1], "Gems", m[3])
		else
			DataService.set(m[1], { m[2], m[3] }, m[4])
			if m[2] == "Pets" then
				DataService.set(m[1], { "PetIndex", m[4].Id }, true)
			end
		end
	end
	for _, player in trade.Players do
		DataService.add(player, { "Counters", "Trades" }, 1)
		ProgressService.refresh(player)
	end
	close(trade, "Trade complete!", true)
	for _, player in trade.Players do
		task.spawn(DataService.save, player)
	end
end

function TradeService.open(a: Player, b: Player)
	local function offer()
		return { Items = {}, Gems = 0, Ready = false, Confirmed = false }
	end
	local trade = { Players = { a, b }, Offers = { [a] = offer(), [b] = offer() }, Phase = "offer" }
	DataService.session(a).Trade = trade
	DataService.session(b).Trade = trade
	push(trade)
	return trade
end

function TradeService.start()
	Net.action("TradeRequest", function(player, targetId)
		local target = type(targetId) == "number" and Players:GetPlayerByUserId(targetId)
		local data, theirs = DataService.get(player), target and DataService.get(target)
		if not data or not theirs or target == player then
			return false, "Player not found"
		end
		if F.topLevel(data) < Game.TradeMinLevel or F.topLevel(theirs) < Game.TradeMinLevel then
			return false, "Both players must be level " .. Game.TradeMinLevel
		end
		if current(player) or current(target) then
			return false, "One of you is already in a trade"
		end
		requests[target] = requests[target] or {}
		local pending = requests[target][player]
		if pending and pending > os.clock() then
			return false, "Request sent, waiting for a reply"
		end
		requests[target][player] = os.clock() + Game.TradeRequestTimeout
		Net.fire(target, "TradeRequest", player.UserId, player.DisplayName, data.Level)
		return true, "Trade request sent to " .. target.DisplayName
	end)

	Net.action("TradeRespond", function(player, fromId, accept)
		local from = type(fromId) == "number" and Players:GetPlayerByUserId(fromId)
		local expires = from and requests[player] and requests[player][from]
		if not expires then
			return false
		end
		requests[player][from] = nil
		if accept ~= true then
			Net.notify(from, player.DisplayName .. " declined the trade", "error")
			return true
		end
		if expires < os.clock() then
			return false, "That request has expired"
		end
		if current(player) or current(from) or not DataService.get(player) or not DataService.get(from) then
			return false, "Couldn't open the trade"
		end
		TradeService.open(from, player)
		return true
	end)

	Net.action("TradeToggle", function(player, bag, uid)
		local trade, data = current(player), DataService.get(player)
		if not trade or trade.Closed or not BAGS[bag] or type(uid) ~= "string" then
			return false
		end
		local owned = data[bag][uid]
		if not owned then
			return false
		end
		local items = trade.Offers[player].Items
		for i, item in items do
			if item.Uid == uid then
				table.remove(items, i)
				reset(trade)
				push(trade)
				return true
			end
		end
		if owned.Locked then
			return false, "That item is locked"
		end
		if bag == "Pets" and table.find(data.Equipped, uid) or bag == "Gear" and data.Worn[owned.Slot] == uid then
			return false, "Unequip it before trading"
		end
		if #items >= Game.TradeMaxPets then
			return false, "Up to " .. Game.TradeMaxPets .. " items"
		end
		table.insert(items, { Bag = bag, Uid = uid, Data = table.clone(owned) })
		reset(trade)
		push(trade)
		return true
	end)

	Net.action("TradeGems", function(player, amount)
		local trade, data = current(player), DataService.get(player)
		if not trade or trade.Closed or type(amount) ~= "number" or amount ~= amount then
			return false
		end
		trade.Offers[player].Gems = math.clamp(math.floor(amount), 0, data.Gems)
		reset(trade)
		push(trade)
		return true
	end)

	Net.action("TradeReady", function(player)
		local trade = current(player)
		if not trade or trade.Closed or trade.Phase ~= "offer" then
			return false
		end
		local offer = trade.Offers[player]
		offer.Ready = not offer.Ready
		if trade.Offers[trade.Players[1]].Ready and trade.Offers[trade.Players[2]].Ready then
			trade.Phase = "confirm"
			trade.UnlockAt = os.clock() + Game.TradeConfirmDelay
		end
		push(trade)
		return true
	end)

	Net.action("TradeConfirm", function(player)
		local trade = current(player)
		if not trade or trade.Closed or trade.Phase ~= "confirm" then
			return false
		end
		if os.clock() < trade.UnlockAt then
			return false, "Check everything carefully before confirming"
		end
		trade.Offers[player].Confirmed = true
		if trade.Offers[trade.Players[1]].Confirmed and trade.Offers[trade.Players[2]].Confirmed then
			execute(trade)
		else
			push(trade)
		end
		return true
	end)

	Net.action("TradeCancel", function(player)
		local trade = current(player)
		if trade then
			close(trade, player.DisplayName .. " canceled the trade")
		end
		return true
	end)

	DataService.Leaving:Connect(function(player)
		local trade = current(player)
		if trade then
			close(trade, player.DisplayName .. " left the game. Trade canceled")
		end
		requests[player] = nil
		for _, from in requests do
			from[player] = nil
		end
	end)
end

return TradeService
