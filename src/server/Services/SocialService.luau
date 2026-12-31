-- Mã quà, quà online, thưởng chơi cùng bạn, mời bạn mới, quà vào nhóm.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Social = require(Shared.Config.Social)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

local SocialService = {}

local function grant(player: Player, reward): string
	local lines = {}
	if reward.Gems then
		DataService.add(player, "Gems", reward.Gems)
		table.insert(lines, `+{reward.Gems} 💎`)
	end
	for id, amount in reward.Items or {} do
		InventoryService.give(player, id, amount)
		table.insert(lines, `+{amount} {Items.ById[id].Icon}`)
	end
	return table.concat(lines, "  ")
end

-- ===== Bạn bè =====
local function updateFriends(player: Player, delta: number)
	local session = DataService.session(player)
	if session then
		session.Friends = math.max(0, (session.Friends or 0) + delta)
		player:SetAttribute("Friends", session.Friends)
	end
end

local function areFriends(a: Player, b: Player): boolean
	local ok, result = pcall(function()
		return a:IsFriendsWithAsync(b.UserId)
	end)
	return ok and result == true
end

local links = {} -- [player] = { [bạn] = true }
local function link(player: Player)
	links[player] = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and links[other] and areFriends(player, other) then
			-- hàm trên có thể mất thời gian: kiểm tra lại cả hai còn ở đây
			if links[player] and links[other] and not links[player][other] then
				links[player][other], links[other][player] = true, true
				updateFriends(player, 1)
				updateFriends(other, 1)
				Net.notify(other, `{player.DisplayName} joined! Friend bonus: +{Social.FriendBonus * 100}% coins & XP`, "success")
			end
		end
	end
end

local function unlink(player: Player)
	for other in links[player] or {} do
		if links[other] then
			links[other][player] = nil
			updateFriends(other, -1)
		end
	end
	links[player] = nil
end

-- ===== Mời bạn mới =====
local function referral(player: Player, data)
	if data.Referred or F.topLevel(data) > 1 then
		return
	end
	local ok, inviterId = pcall(function()
		return (player:GetJoinData() :: any).ReferredByPlayerId
	end)
	if not ok or type(inviterId) ~= "number" or inviterId <= 0 or inviterId == player.UserId then
		return
	end
	DataService.set(player, "Referred", true)
	Net.notify(player, "Invite gift: " .. grant(player, Social.Referral), "success")
	local inviter = Players:GetPlayerByUserId(inviterId)
	local theirs = inviter and DataService.get(inviter)
	if inviter and theirs and theirs.Invites < Social.ReferralMax then
		DataService.add(inviter, "Invites", 1)
		Net.notify(inviter, `{player.DisplayName} accepted your invite! {grant(inviter, Social.Referral)}`, "success")
	end
end

-- ===== Quà online =====
local function today(): number
	return os.time() // 86400
end

local function tickPlaytime(player: Player, data, seconds: number)
	if data.Play.Day ~= today() then
		DataService.set(player, "Play", { Day = today(), Seconds = 0, Claimed = 0 })
	end
	DataService.add(player, { "Play", "Seconds" }, seconds)
end

function SocialService.start()
	DataService.Loaded:Connect(function(player, data)
		tickPlaytime(player, data, 0)
		referral(player, data)
		link(player)
	end)
	DataService.Leaving:Connect(unlink)

	task.spawn(function()
		while true do
			task.wait(10)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data then
					tickPlaytime(player, data, 10)
				end
			end
		end
	end)

	Net.action("RedeemCode", function(player, code)
		local data, session = DataService.get(player), DataService.session(player)
		if not data or type(code) ~= "string" or #code > 40 then
			return false, "Invalid code"
		end
		if os.clock() < (session.CodeAt or 0) then
			return false, "Try again in a moment"
		end
		session.CodeAt = os.clock() + 1
		code = code:gsub("%s", ""):upper()
		local reward = Social.Codes[code]
		if not reward then
			return false, "That code doesn't exist"
		end
		if reward.Expires and os.time() > reward.Expires then
			return false, "That code has expired"
		end
		if data.Codes[code] then
			return false, "You already used this code"
		end
		DataService.set(player, { "Codes", code }, true)
		return true, "Code redeemed! " .. grant(player, reward)
	end)

	-- Nhận lần lượt từng mốc
	Net.action("ClaimPlaytime", function(player)
		local data = DataService.get(player)
		if not data then
			return false
		end
		tickPlaytime(player, data, 0)
		local reward = Social.Playtime[data.Play.Claimed + 1]
		if not reward then
			return false, "All playtime gifts claimed for today"
		end
		if data.Play.Seconds < reward.Minutes * 60 then
			return false, "Not enough playtime yet"
		end
		DataService.add(player, { "Play", "Claimed" }, 1)
		return true, "Playtime gift: " .. grant(player, reward)
	end)

	Net.action("ClaimGroup", function(player)
		local data = DataService.get(player)
		if not data or Social.GroupId == 0 then
			return false
		end
		if data.GroupClaimed then
			return false, "You already claimed the group gift"
		end
		local ok, member = pcall(function()
			return player:IsInGroupAsync(Social.GroupId)
		end)
		if not ok or not member then
			return false, "Join the group, then try again"
		end
		if data.GroupClaimed then -- lệnh kiểm tra nhóm có thể mất thời gian
			return false, "You already claimed the group gift"
		end
		DataService.set(player, "GroupClaimed", true)
		return true, "Thank you! " .. grant(player, Social.GroupReward)
	end)
end

return SocialService
