-- Nhiệm vụ cốt truyện, nhật ký khám phá, thành tựu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Achievements = require(Shared.Config.Achievements)
local Explore = require(Shared.Config.Explore)
local Format = require(Shared.Format)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Quests = require(Shared.Config.Quests)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Alerts = require(UI.Alerts)
local Burst = require(UI.Burst)
local Dots = require(UI.Dots)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local QuestPanel = require(UI.QuestPanel)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left = Enum.TextXAlignment.Left
local Window = {}

-- ===== Thành tựu: lưới hai cột, dựng một lần rồi chỉ cập nhật =====
local function trophyPage(parent)
	local page = new("Frame", { Size = UDim2.fromScale(1, 1), Alpha = 1, Visible = false, Parent = parent })
	local total = Kit.text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.fromOffset(300, 36), TextSize = 19, TextColor3 = C.Gold, TextXAlignment = Left, Parent = page })
	local function claim(id: string?, card)
		local ok, result = Net.call("ClaimAchievement", id)
		if not ok then
			Toast.show(result or "Nothing to claim yet", "error")
			return
		end
		Sound.play("level", 1.2)
		local text = `+{result.Gems} 💎`
		for item, amount in result.Items do
			text ..= `   +{amount} {Items.ById[item].Icon}`
		end
		Toast.show(text, "success")
		if card then
			Burst.run(Burst.confetti(card.Face, { C.Gold, card.Def.Color, WHITE }, 24, UDim2.fromScale(0.5, 0.5), 0.45))
		end
	end
	local all = Kit.button({ Text = "Claim all", Color = C.Green, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 7), Size = UDim2.fromOffset(170, 40), TextSize = 17, Parent = page, Callback = function()
		claim(nil)
	end })
	local scroll = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -58), Alpha = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = C.Line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Pad = { 4, 18, 12, 14 }, Parent = page })
	new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 104), CellPadding = UDim2.fromOffset(10, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	local cards = {}
	local function build()
		for i, def in Achievements.List do
			local cell = new("Frame", { Alpha = 1, LayoutOrder = i, Parent = scroll })
			local face = new("Frame", { Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Corner = 10, Color = C.Raised, Alpha = 0.3, Stroke = { 2.5, C.Gold, 1 }, ClipsDescendants = true, Parent = cell })
			new("Frame", { Size = UDim2.new(0, 72, 1, 0), Color = def.Color, Corner = 10, Grad = { WHITE, WHITE, 0, Alpha = { 0.4, 1 } }, Parent = face })
			Kit.icon({ Id = def.Icon, Position = UDim2.fromOffset(6, 14), Size = UDim2.fromOffset(60, 60), Parent = face })
			local pips = {}
			for t = 1, #def.Tiers do
				pips[t] = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8 - (#def.Tiers - t) * 18, 0, 5), Size = UDim2.fromOffset(18, 20), Text = "★", TextSize = 17, Parent = face })
			end
			Kit.text({ Position = UDim2.fromOffset(74, 6), Size = UDim2.new(1, -160, 0, 20), Text = def.Name, TextSize = 16, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
			local desc = Kit.text({ Position = UDim2.fromOffset(74, 26), Size = UDim2.new(1, -82, 0, 18), TextSize = 13, TextColor3 = C.Muted, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
			local bar = Kit.bar({ Position = UDim2.fromOffset(74, 48), Size = UDim2.new(1, -86, 0, 18), A = def.Color, B = def.Color:Lerp(WHITE, 0.4), TextSize = 12, Parent = face })
			local reward = Kit.text({ Position = UDim2.fromOffset(74, 71), Size = UDim2.new(1, -82, 0, 24), TextSize = 14, TextXAlignment = Left, Parent = face })
			local card: any = { Face = face, Def = def, Pips = pips, Desc = desc, Bar = bar, Reward = reward, Stroke = face:FindFirstChildOfClass("UIStroke") }
			card.Claim = Kit.button({ Text = "Claim", Color = C.Green, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -6), Size = UDim2.fromOffset(104, 32), TextSize = 15, Depth = 3, Visible = false, Parent = face, Callback = function()
				claim(def.Id, card)
			end })
			cards[i] = card
		end
	end
	local function refresh()
		if #cards == 0 then
			build()
		end
		local data = State.Data
		local waiting, done = Achievements.summary(data)
		total.Text = `🏆 {done} / {Achievements.Total} unlocked`
		all.Root.Visible = waiting > 1
		for _, card in cards do
			local def = card.Def
			local reached, value = Achievements.reached(def, data)
			local claimed = Achievements.claimed(def, data)
			local ready = reached > claimed
			-- đang chờ nhận thì hiện bậc sắp nhận, không thì hiện bậc kế tiếp
			local at = math.min(claimed + 1, #def.Tiers)
			local tier = def.Tiers[at]
			card.Desc.Text = if tier[1] == 1 and def.One then def.One else string.format(def.Desc, Format.number(tier[1]))
			card.Bar.set(value / tier[1], if claimed >= #def.Tiers then "Complete" else `{Format.number(math.min(value, tier[1]))} / {Format.number(tier[1])}`)
			card.Reward.Text = if claimed >= #def.Tiers then "✅ All rewards claimed" else Alerts.reward(tier)
			card.Claim.Root.Visible = ready
			card.Stroke.Transparency = if ready then 0 else 1
			for t, pip in card.Pips do
				pip.TextColor3 = if t <= claimed then C.Gold elseif t <= reached then C.Green else C.Gray
			end
		end
	end
	return page, refresh, scroll
end

function Window.start()
	local window = Kit.window({ Name = "Quests", Title = "Journal", Icon = "quests", Color = C.Gold, Width = 860, Height = 580, Parent = Manager.Main })
	local content = window.Content
	local tab = "quest"
	local area = Kit.inset({ Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 1, -58), Parent = content })
	local scroll = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), Alpha = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = C.Line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Pad = { 12, 18, 12, 14 }, Parent = area })
	Kit.list(scroll, "y", 9)
	local trophies, showTrophies, trophyScroll = trophyPage(area)

	local function row(order: number, color: Color3, height: number, dim: boolean?)
		local frame = new("Frame", { Size = UDim2.new(1, 0, 0, height), Alpha = 1, LayoutOrder = order, Parent = scroll })
		local face = new("Frame", { Size = UDim2.fromScale(1, 1), Corner = 10, Color = if dim then C.Base else C.Raised:Lerp(color, 0.1), Alpha = if dim then 0.45 else 0.1, ClipsDescendants = true, Parent = frame })
		new("Frame", { Size = UDim2.new(0, 5, 1, 0), Color = color, Alpha = if dim then 0.6 else 0, Parent = face })
		return face
	end

	-- Nhiệm vụ đang làm: bên trái là việc cần làm, bên phải là từng phần thưởng
	local function current(i: number, info)
		local count = #info.Rewards
		local talk = info.Talk == true -- chưa nhận: phải tới gặp NPC
		local goal = if talk then info.Goal else `{info.Goal} ({Format.number(info.Progress)}/{Format.number(info.Count)})`
		local face = row(i, C.Gold, math.max(176, 52 + count * 30))
		Kit.icon({ Id = "quests", Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(44, 44), Parent = face })
		Kit.text({ Position = UDim2.fromOffset(68, 8), Size = UDim2.new(0.6, -78, 0, 20), Text = `{if talk then "NEXT QUEST" else "CURRENT QUEST"}  •  {i}. {info.Name}`, TextSize = 14, TextColor3 = C.Gold, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		Kit.text({ Name = "Goal", Position = UDim2.fromOffset(68, 29), Size = UDim2.new(0.6, -78, 0, 28), Text = goal, TextSize = if #goal > 32 then 18 else 21, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		Kit.bar({ Position = UDim2.fromOffset(16, 64), Size = UDim2.new(0.6, -28, 0, 22), A = C.Orange, B = C.Gold, TextSize = 14, Parent = face }).set(info.Progress / info.Count, if talk then "Not accepted yet" else `{Format.number(info.Progress)} / {Format.number(info.Count)}`)
		Kit.text({ Position = UDim2.fromOffset(16, 94), Size = UDim2.new(0.6, -28, 0, 24), Text = "📍 " .. info.Where, TextSize = 16, TextColor3 = C.Cyan:Lerp(WHITE, 0.4), TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(16, 119), Size = UDim2.new(0.6, if info.Drop then -140 else -28, 0, 42), Text = info.Hint, TextSize = 14, TextColor3 = C.Muted, TextWrapped = true, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = face })
		if info.Drop then
			QuestPanel.abandon({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.6, -12, 1, -12), Size = UDim2.fromOffset(104, 34), TextSize = 15, Depth = 3, Parent = face })
		end
		local box = new("Frame", { Name = "Rewards", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.new(0.4, -10, 1, -20), Corner = 9, Color = C.Ink, Alpha = 0.55, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 24), Text = "Reward:", TextSize = 16, TextColor3 = C.Muted, TextXAlignment = Left, Parent = box })
		for r, reward in info.Rewards do
			QuestPanel.row(box, UDim2.fromOffset(12, 2 + r * 28), UDim.new(1, -20), 26).set(reward)
		end
	end

	local function quests()
		local data = State.Data
		for i = math.max(1, data.Quest.Index - 1), math.min(#Quests.Main, data.Quest.Index + 5) do
			local quest = Quests.Main[i]
			local active, done = i == data.Quest.Index, i < data.Quest.Index
			if active then
				current(i, QuestPanel.quest(data) :: QuestPanel.Info)
				continue
			end
			local info = QuestPanel.of(i, if done then quest.Count else 0, data.Hero, data.Level) :: QuestPanel.Info
			local face = row(i, if done then C.Green else C.Line, 88, true)
			Kit.text({ Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(46, 70), Text = if done then "✅" else "🔒", TextSize = 28, Outline = false, Parent = face })
			Kit.text({ Position = UDim2.fromOffset(64, 8), Size = UDim2.new(0.52, -72, 0, 24), Text = `{i}. {quest.Name}`, TextSize = 18, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
			Kit.text({ Position = UDim2.fromOffset(64, 33), Size = UDim2.new(0.52, -72, 0, 20), Text = `{info.Goal} ({if done then Format.number(quest.Count) else 0}/{Format.number(quest.Count)})`, TextSize = 15, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
			Kit.text({ Position = UDim2.fromOffset(64, 56), Size = UDim2.new(0.52, -72, 0, 20), Text = if quest.By and not done then `📍 From {Quests.Givers[quest.By].Name}, {Zones.ById[quest.By].Name}` else "📍 " .. info.Where, TextSize = 13, TextColor3 = C.Muted, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
			-- phần thưởng: hai cột, tối đa ba hàng
			for r, reward in info.Rewards do
				local half = (r - 1) % 2
				local line = math.floor((r - 1) / 2)
				QuestPanel.row(face, UDim2.new(0.52 + half * 0.2, 0, 0, 5 + line * 26), UDim.new(if half == 0 then 0.2 else 0.28, -8), 24).set(reward)
			end
		end
		if data.Quest.Index > #Quests.Main then
			local face = row(999, C.Gold, 80)
			Kit.text({ Size = UDim2.fromScale(1, 1), Text = "🏆 You have finished the whole story!", TextSize = 22, Parent = face })
		end
	end

	local function journal()
		local data = State.Data
		for z, zone in Zones.List do
			local list = Explore.ByZone[zone.Id]
			local found = 0
			for _, mark in list do
				found += if data.Discovered[mark.Id] then 1 else 0
			end
			local face = row(z * 10, zone.Color, 50)
			Kit.text({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -200, 1, 0), Text = zone.Icon .. " " .. zone.Name, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
			Kit.text({ Position = UDim2.new(1, -196, 0, 0), Size = UDim2.new(0, 180, 1, 0), Text = `Discovered {found}/{#list}`, TextSize = 17, TextColor3 = if found == #list then C.Green else C.Text, TextXAlignment = Enum.TextXAlignment.Right, Parent = face })
			for i, mark in list do
				local known = data.Discovered[mark.Id]
				local item = row(z * 10 + i, if known then zone.Color else C.Line, 74, not known)
				Kit.text({ Position = UDim2.fromOffset(12, 0), Size = UDim2.fromOffset(50, 68), Text = if known then mark.Icon else "❔", TextSize = 32, Outline = false, Parent = item })
				Kit.text({ Position = UDim2.fromOffset(70, 8), Size = UDim2.new(1, -84, 0, 24), Text = if known then mark.Name else "Undiscovered landmark", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = item })
				Kit.text({ Position = UDim2.fromOffset(70, 33), Size = UDim2.new(1, -84, 0, 32), Text = if known then "“" .. mark.Lore .. "”" else `Somewhere in {zone.Name}... reward: {Explore.GemsPerLandmark} 💎`, TextSize = 14, TextWrapped = true, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = item })
			end
		end
	end

	local function refresh()
		scroll.Visible, trophies.Visible = tab ~= "trophy", tab == "trophy"
		if tab == "trophy" then
			showTrophies()
			return
		end
		Kit.clear(scroll)
		if tab == "quest" then
			quests()
		else
			journal()
		end
	end
	local tabs = Kit.tabs({
		Items = { { "quest", "Story", C.Orange, "quests" }, { "trophy", "Achievements", C.Purple, "trophy" }, { "explore", "Discovery", C.Cyan, "map" } }, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 2), Width = 190, Parent = content,
		Callback = function(id)
			tab = id
			scroll.CanvasPosition = Vector2.zero
			trophyScroll.CanvasPosition = Vector2.zero
			refresh()
		end,
	})
	-- chấm đỏ trên thẻ có thứ để nhận
	local marks = {}
	for id, entry in tabs.Buttons do
		marks[id] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 5), Size = UDim2.fromOffset(15, 15), Color = C.Red, Corner = 4, Stroke = { 2, WHITE, 0 }, ZIndex = 4, Visible = false, Parent = entry.Button.Body })
	end
	Dots.watch(function()
		marks.trophy.Visible = Achievements.summary(State.Data) > 0
	end)
	Manager.register("Quests", window, function(id)
		tabs.select(id or tab)
	end)
	State.Changed:Connect(function(roots)
		if not window.IsOpen then
			return
		end
		if tab == "trophy" then
			for _, key in Dots.AchievementKeys do
				if roots[key] then
					showTrophies()
					return
				end
			end
		elseif roots.Quest or roots.Discovered then
			refresh()
		end
	end)
end

return Window
