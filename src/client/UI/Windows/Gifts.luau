-- Trung tâm quà: quà ngày, quà online, mã quà, bạn bè.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialServiceRoblox = game:GetService("SocialService")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Social = require(Shared.Config.Social)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local player = Players.LocalPlayer
local Window = {}

local function claim(action: string, ...)
	local ok, message = Net.call(action, ...)
	if ok then
		Sound.play("level", 1.2)
	end
	Toast.result(ok, message)
	return ok
end

local function describe(reward, scale: number?): string
	local lines = {}
	if reward.Coins then
		table.insert(lines, "🪙 " .. Format.number(reward.Coins * (scale or 1)))
	end
	if reward.Gems then
		table.insert(lines, "💎 " .. reward.Gems)
	end
	for id, amount in reward.Items or {} do
		table.insert(lines, Items.ById[id].Icon .. " x" .. amount)
	end
	return table.concat(lines, "\n")
end

function Window.start()
	local window = Kit.window({ Name = "Gifts", Title = "Gifts", Icon = "gifts", Color = C.Red, Width = 960, Height = 500, Parent = Manager.Main })
	local content = window.Content
	local tab = "daily"
	local pages = {}
	for _, id in { "daily", "online", "code", "friends" } do
		pages[id] = new("Frame", { Name = id, Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 1, -60), Alpha = 1, Visible = false, Parent = content })
	end
	local Refresh = {}

	-- ===== Quà ngày =====
	do
		local page = pages.daily
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 244), Alpha = 1, Parent = page })
		Kit.list(row, "x", 10, Enum.HorizontalAlignment.Center)
		local button = Kit.button({ Text = "", Color = C.Green, Position = UDim2.new(0.5, -160, 1, -66), Size = UDim2.fromOffset(320, 60), TextSize = 24, Parent = page, Callback = function()
			claim("ClaimDaily")
		end })
		local RARITY = { "Common", "Uncommon", "Uncommon", "Rare", "Rare", "Epic", "Legendary" }
		function Refresh.daily(data)
			local today = os.time() // 86400
			local claimed = data.Daily.Day >= today
			local streak = if claimed or data.Daily.Day == today - 1 then data.Daily.Streak else 0
			if streak >= #Items.Daily and not claimed then
				streak = 0
			end
			Kit.clear(row)
			for i, reward in Items.Daily do
				local card = Kit.card({ Rarity = RARITY[i], Art = if i == 7 then "trophy" else "gifts", Size = UDim2.fromOffset(118, 236), Title = describe(reward, 1 + F.topLevel(data) // 10), Sub = "", TextSize = 16, LayoutOrder = i, Parent = row })
				card.View.Frame.Position, card.View.Frame.Size = UDim2.fromOffset(14, 32), UDim2.new(1, -28, 0, 92)
				card.Mark.Text = if i <= streak then "✅" else ""
				card.Title.Size = UDim2.new(1, -6, 0, 88)
				card.Badge.Text = "Day " .. i
				card.Badge.TextSize = 15
				card.Selected.Visible = not claimed and i == streak + 1
			end
			button.set(if claimed then "Come back tomorrow" else "Claim!", if claimed then C.Gray else C.Green)
		end
	end

	-- ===== Quà online =====
	do
		local page = pages.online
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 210), Alpha = 1, Parent = page })
		Kit.list(row, "x", 12, Enum.HorizontalAlignment.Center)
		local bar = Kit.bar({ Position = UDim2.fromOffset(20, 222), Size = UDim2.new(1, -40, 0, 34), A = C.Cyan, B = C.Green, TextSize = 17, Parent = page })
		local button = Kit.button({ Text = "", Color = C.Green, Position = UDim2.new(0.5, -160, 1, -66), Size = UDim2.fromOffset(320, 60), TextSize = 23, Parent = page, Callback = function()
			claim("ClaimPlaytime")
		end })
		local RARITY = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
		local received = os.clock()
		State.watch({ "Play" }, function()
			received = os.clock()
		end)
		local function bars(data)
			local seconds = data.Play.Seconds + math.min(10, os.clock() - received)
			local goal = Social.Playtime[data.Play.Claimed + 1]
			if not goal then
				bar.set(1, "All claimed. See you tomorrow!")
				button.set("Done", C.Gray)
				return
			end
			local need = goal.Minutes * 60
			bar.set(seconds / need, `{Format.time(math.min(seconds, need))} / {goal.Minutes} min`)
			local ready = data.Play.Seconds >= need
			button.set(if ready then "Claim!" else "In " .. Format.time(math.max(1, need - seconds)), if ready then C.Green else C.Gray)
		end
		function Refresh.online(data)
			Kit.clear(row)
			for i, reward in Social.Playtime do
				local item = reward.Items and next(reward.Items)
				local card = Kit.card({ Rarity = RARITY[i], Art = if item then "item/" .. item else "gem", Size = UDim2.fromOffset(138, 200), Title = describe(reward), Sub = "", TextSize = 16, LayoutOrder = i, Parent = row })
				card.View.Frame.Position, card.View.Frame.Size = UDim2.fromOffset(14, 24), UDim2.new(1, -28, 0, 100)
				card.Mark.Text = if i <= data.Play.Claimed then "✅" else ""
				card.Title.Size = UDim2.new(1, -6, 0, 66)
				card.Badge.Text = reward.Minutes .. " min"
				card.Badge.TextSize = 15
				card.Selected.Visible = i == data.Play.Claimed + 1
			end
			bars(data)
		end
		task.spawn(function()
			while true do
				task.wait(1)
				if window.IsOpen and tab == "online" then
					bars(State.Data)
				end
			end
		end)
	end

	-- ===== Mã quà =====
	do
		local page = pages.code
		local box = Kit.inset({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.fromOffset(620, 230), Parent = page })
		Kit.text({ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 34), Text = "🎟️ Enter a gift code", TextSize = 26, TextColor3 = C.Gold, Parent = box })
		Kit.text({ Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 26), Text = "New codes are posted on the game page with every update", TextSize = 16, TextColor3 = C.Muted, Parent = box })
		local input = new("TextBox", { Position = UDim2.fromOffset(40, 92), Size = UDim2.new(1, -80, 0, 50), Corner = 9, Color = C.Ink, Stroke = { 2, C.Gold, 0.2, Border = true }, TextSize = 24, Text = "", PlaceholderText = "e.g. SPIRIT", ClearTextOnFocus = false, Parent = box })
		Kit.button({ Text = "Redeem", Color = C.Green, Position = UDim2.new(0.5, -110, 0, 160), Size = UDim2.fromOffset(220, 54), TextSize = 23, Parent = box, Callback = function()
			if claim("RedeemCode", input.Text) then
				input.Text = ""
			end
		end })
		function Refresh.code() end
	end

	-- ===== Bạn bè =====
	do
		local page = pages.friends
		local left = Kit.inset({ Size = UDim2.new(0.5, -8, 1, 0), Parent = page })
		Kit.text({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 34), Text = "👥 Play with friends", TextSize = 24, TextColor3 = C.Green, Parent = left })
		local bonus = Kit.text({ Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -32, 0, 60), TextSize = 40, TextColor3 = C.Gold, Parent = left })
		Kit.text({ Position = UDim2.fromOffset(24, 116), Size = UDim2.new(1, -48, 0, 60), Text = `For each Roblox friend in your server: +{Social.FriendBonus * 100}% coins and XP for both of you (up to +{Social.FriendBonusMax * 100}%).`, TextSize = 17, TextWrapped = true, TextColor3 = C.Muted, Parent = left })
		local count = Kit.text({ Position = UDim2.fromOffset(16, 184), Size = UDim2.new(1, -32, 0, 28), TextSize = 19, Parent = left })
		local group = Kit.button({ Text = "Claim group gift", Color = C.Cyan, Position = UDim2.new(0, 24, 1, -72), Size = UDim2.new(1, -48, 0, 54), TextSize = 20, Visible = Social.GroupId ~= 0, Parent = left, Callback = function()
			claim("ClaimGroup")
		end })

		local right = Kit.inset({ Position = UDim2.new(0.5, 8, 0, 0), Size = UDim2.new(0.5, -8, 1, 0), Parent = page })
		Kit.text({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 34), Text = "💌 Invite new friends", TextSize = 24, TextColor3 = C.Pink, Parent = right })
		Kit.text({ Position = UDim2.fromOffset(24, 56), Size = UDim2.new(1, -48, 0, 60), Text = "When a friend joins for the first time through your invite, you both get", TextSize = 17, TextWrapped = true, TextColor3 = C.Muted, Parent = right })
		Kit.text({ Position = UDim2.fromOffset(16, 118), Size = UDim2.new(1, -32, 0, 66), Text = describe(Social.Referral):gsub("\n", "   "), TextSize = 32, TextColor3 = C.Gold, Parent = right })
		local invites = Kit.text({ Position = UDim2.fromOffset(16, 184), Size = UDim2.new(1, -32, 0, 28), TextSize = 19, Parent = right })
		Kit.button({ Text = "Invite friends", Color = C.Pink, Position = UDim2.new(0, 24, 1, -72), Size = UDim2.new(1, -48, 0, 54), TextSize = 23, Parent = right, Callback = function()
			local ok, can = pcall(function()
				return SocialServiceRoblox:CanSendGameInviteAsync(player)
			end)
			if ok and can then
				pcall(function()
					SocialServiceRoblox:PromptGameInvite(player)
				end)
			else
				Toast.show("Invites can't be opened on this device", "error")
			end
		end })
		function Refresh.friends(data)
			local friends = player:GetAttribute("Friends") or 0
			bonus.Text = `+{math.floor(math.min(Social.FriendBonusMax, Social.FriendBonus * friends) * 100 + 0.5)}%`
			count.Text = `Friends playing with you: {friends}`
			invites.Text = `Successful invites: {data.Invites}/{Social.ReferralMax}`
			if data.GroupClaimed then
				group.set("Group gift claimed", C.Gray)
			end
		end
	end

	local function refresh()
		for id, page in pages do
			page.Visible = id == tab
		end
		Refresh[tab](State.Data)
	end
	local tabs = Kit.tabs({
		Items = { { "daily", "Daily", C.Orange, "gifts" }, { "online", "Playtime", C.Green, "afk" }, { "code", "Codes", C.Gold, "lock" }, { "friends", "Friends", C.Pink, "heart" } },
		Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 2), Width = 170, Parent = content,
		Callback = function(id)
			tab = id
			refresh()
		end,
	})
	Manager.register("Gifts", window, function(id)
		tabs.select(id or tab)
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Daily or roots.Invites or roots.GroupClaimed) then
			refresh()
		end
	end)
	local claimed = State.Data.Play.Claimed
	State.watch({ "Play" }, function(data)
		if data.Play.Claimed ~= claimed then
			claimed = data.Play.Claimed
			if window.IsOpen and tab == "online" then
				refresh()
			end
		end
	end)
	player:GetAttributeChangedSignal("Friends"):Connect(function()
		if window.IsOpen and tab == "friends" then
			refresh()
		end
	end)

	-- Người chơi quay lại: tự mở quà ngày (người mới thì để yên cho họ khám phá trước)
	if F.topLevel(State.Data) >= 3 and State.Data.Daily.Day < os.time() // 86400 then
		task.delay(3, function()
			if not Manager.Current then
				Manager.open("Gifts", "daily")
			end
		end)
	end
end

return Window
