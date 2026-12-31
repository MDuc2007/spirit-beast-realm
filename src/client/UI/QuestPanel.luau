--[[
	Bảng QUEST và BOUNTY bên phải màn hình: cần làm gì (đã xong / tổng), ở đâu, còn bao xa, và từng phần thưởng một dòng.
	Chưa nhận nhiệm vụ kế tiếp thì bảng chỉ tới NPC đang giữ nó. Xong nhiệm vụ là máy chủ tự trao thưởng, không có nút nhận.
	Bấm vào đầu bảng để thu gọn còn một dòng. Nội dung lấy từ QuestPanel.quest / QuestPanel.bounty; cửa sổ Journal dùng chung.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Markets = require(Shared.Config.Markets)
local Quests = require(Shared.Config.Quests)
local Rarities = require(Shared.Config.Rarities)
local Weapons = require(Shared.Config.Weapons)
local Weather = require(Shared.Config.Weather)
local Zones = require(Shared.Config.Zones)
local Sound = require(script.Parent.Parent.Controllers.Sound)
local Kit = require(script.Parent.Kit)
local Net = require(Shared.Net)
local Toast = require(script.Parent.Toast)

local QuestPanel = {}
local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left, Right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local XP = Color3.fromRGB(110, 200, 255)

export type Reward = { Icon: string?, Text: string, Color: Color3, Brief: string?, Short: string?, Per: number } -- Icon nil = huy hiệu XP. Khi chật: xếp Per món một hàng và viết gọn theo Brief. Short: chỉ số lượng, cho thẻ săn
export type Info = { Key: string, Name: string, Goal: string, Where: string, Hint: string, Progress: number, Count: number, Rewards: { Reward }, Talk: boolean?, Drop: boolean?, Title: string? } -- Drop: huỷ được. Talk: phải tới gặp NPC để nhận, chưa có tiến độ

-- ===== Nội dung =====
local function sorted(items): { any }
	local list = {}
	for id, amount in items or {} do
		table.insert(list, { Def = Items.ById[id], Amount = amount })
	end
	table.sort(list, function(a, b)
		return a.Def.Id < b.Def.Id
	end)
	return list
end

-- Danh sách phần thưởng: tiền, kinh nghiệm, đá quý, rồi vũ khí và vật phẩm ghi rõ tên
function QuestPanel.rewards(reward, hero: string?): { Reward }
	local list: { Reward } = {
		{ Icon = "coin", Text = `{Format.number(reward.Coins)} Coins`, Brief = Format.number(reward.Coins), Color = C.Gold, Per = 3 },
		{ Text = `{Format.number(reward.Xp)} EXP`, Brief = Format.number(reward.Xp), Color = XP, Per = 3 },
		{ Icon = "gem", Text = `{reward.Gems} Gems`, Brief = tostring(reward.Gems), Color = Color3.fromRGB(140, 235, 255), Per = 3 },
	}
	if reward.Weapon then
		local style = hero and Heroes.ById[hero] and Heroes.ById[hero].Style
		table.insert(list, { Icon = "attack", Text = F.weaponName(reward.Weapon, style) .. " (weapon)", Color = Rarities[Weapons.ById[reward.Weapon].Rarity].Color:Lerp(WHITE, 0.35), Per = 1 })
	end
	for _, item in sorted(reward.Items) do
		table.insert(list, { Icon = "item/" .. item.Def.Id, Text = `{item.Def.Name} x{item.Amount}`, Short = "x" .. item.Amount, Color = Rarities[item.Def.Rarity].Color:Lerp(WHITE, 0.35), Per = 1 })
	end
	return list
end

-- Ở đâu, làm thế nào
local function place(quest, level: number): (string, string)
	if quest.Type == "kill" then
		local def = Enemies.ById[quest.Target]
		local zone = Zones.ById[def.Zone]
		return if def.Boss then zone.Name .. " boss" else zone.Name, if def.Boss then `Boss, Lv.{def.Level}. {if Weather.ByZone[def.Zone] then `Only appears during a {Weather.ByZone[def.Zone].Name}.` else "Bring friends or level up first."}` else `Lv.{def.Level} monsters. Only {def.Name} count.`
	elseif quest.Type == "killzone" then
		local zone = Zones.ById[quest.Target]
		return zone.Name, `Any monster in this zone counts. Unlocks at Lv.{zone.Level}.`
	elseif quest.Type == "hatch" then
		return Markets.ById[F.topZone(level).Id].Name, "Walk up to an egg stand in the market and hatch an egg."
	elseif quest.Type == "fuse" then
		return "Pets window", `Open Pets, pick a pet you own {Game.FuseCount} of, then tap Fuse.`
	elseif quest.Type == "weapon" then
		return Markets.ById[F.topZone(level).Id].Name, "Buy a weapon from the smith in the market, or get one from a boss."
	elseif quest.Type == "craft" then
		return Markets.ById[F.topZone(level).Id].Name, "Open the Crafting Table in the market. You already have the ore, wood and stone for one Standard item."
	elseif quest.Type == "talk" then
		return Zones.ById[quest.Target].Name, `Walk up to {Quests.Givers[quest.Target].Name}, press Talk, then Accept. Quests from people like this are how you level up fast.`
	elseif quest.Type == "level" then
		return "Anywhere", "Defeat monsters and finish hunts to earn EXP."
	end
	return "Origin Town", ""
end

function QuestPanel.of(index: number, progress: number, hero: string?, level: number?): Info?
	local quest = Quests.Main[index]
	if not quest then
		return nil
	end
	local where, hint = place(quest, level or 1)
	return { Key = `q{index}/{hero}/{where}`, Name = quest.Name, Goal = quest.Desc, Where = where, Hint = hint, Progress = math.min(progress, quest.Count), Count = quest.Count, Rewards = QuestPanel.rewards(quest.Reward, hero) }
end

function QuestPanel.quest(data): Info?
	local info = QuestPanel.of(data.Quest.Index, data.Quest.Progress, data.Hero, data.Level)
	if info and not Quests.taken(data) then
		local by = Quests.Main[data.Quest.Index].By
		info.Key = "talk/" .. info.Key
		info.Goal, info.Where, info.Hint = `Talk to {Quests.Givers[by].Name}`, Zones.ById[by].Name, `Next quest: {info.Name}`
		info.Talk = true
	end
	if info and Quests.canDrop(data) then
		info.Key ..= "/drop"
		info.Drop = true
	elseif info and Quests.guiding(data) then
		info.Drop, info.Title = true, "GUIDE"
	end
	return info
end

function QuestPanel.bounty(data): Info?
	local target = data.Bounty.Target
	if not target then
		return nil
	end
	local def, count = Enemies.ById[target], data.Bounty.Count
	return {
		Key = `b{target}/{count}`, Name = "", Title = if def.Boss then "BOSS QUEST" else nil, Goal = `Defeat {def.Name}`, Where = Zones.ById[def.Zone].Name .. (if def.Boss then " boss" else ""), Hint = "", Progress = data.Bounty.Progress, Count = count,
		Rewards = QuestPanel.rewards(F.bountyReward(def, count)),
	}
end

-- Một dòng thưởng: biểu tượng và chữ
function QuestPanel.row(parent: Instance, at: UDim2, width: UDim, size: number)
	local root = new("Frame", { Name = "Reward", Position = at, Size = UDim2.new(width, UDim.new(0, size)), Alpha = 1, Visible = false, Parent = parent })
	local icon: any = nil
	local badge = new("Frame", { Name = "Xp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(size * 0.5, size * 0.5), Size = UDim2.fromOffset(size * 0.92, size * 0.72), Corner = 5, Color = XP:Lerp(C.Ink, 0.25), Visible = false, Parent = root })
	Kit.text({ Size = UDim2.fromScale(1, 1), Text = "XP", TextSize = math.floor(size * 0.5), Parent = badge })
	local text = Kit.text({ Name = "Text", Position = UDim2.fromOffset(size + 6, 0), Size = UDim2.new(1, -size - 6, 1, 0), TextSize = math.floor(size * 0.66), TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = root })
	return { Root = root, set = function(reward: Reward?, brief: boolean?)
		root.Visible = reward ~= nil
		if not reward then
			return
		end
		badge.Visible = reward.Icon == nil
		if reward.Icon then
			icon = icon or Kit.icon({ Size = UDim2.fromOffset(size, size), Parent = root })
			icon.set(reward.Icon)
		end
		if icon then
			icon.Frame.Visible = reward.Icon ~= nil
		end
		text.Text, text.TextColor3 = if brief and reward.Brief then reward.Brief else reward.Text, reward.Color
	end }
end

-- Nút huỷ nhiệm vụ cốt truyện đang làm: bấm một lần thì hỏi lại, bấm lần nữa trong 3 giây mới huỷ
function QuestPanel.abandon(props)
	local armed = 0
	local text = props.Text or "Abandon"
	local button
	local all = table.clone(props)
	all.Name, all.Text, all.Color = "Abandon", text, C.Red
	all.Callback = function()
		if os.clock() < armed then
			armed = 0
			button.set(text, C.Red)
			Toast.result(Net.call("DropQuest"))
			return
		end
		armed = os.clock() + 3
		button.set("Sure?", C.Orange)
		task.delay(3, function()
			if armed > 0 and os.clock() >= armed and button.Root.Parent then
				armed = 0
				button.set(text, C.Red)
			end
		end)
	end
	button = Kit.button(all)
	-- đổi chữ: phần hướng dẫn thì là "Skip"
	function button.word(now: string)
		if text ~= now then
			text, armed = now, 0
			button.set(text, C.Red)
		end
	end
	return button
end

-- ===== Bảng trên HUD =====
-- props: Name, Title, Icon, Color, Width, Order, Parent, Tight (điện thoại: xếp nhiều phần thưởng một hàng), Action = { Text, Color, Callback } nút nhỏ cạnh dòng "ở đâu", Opened = hàm gọi khi mở ra
function QuestPanel.new(props)
	local width, color = props.Width, props.Color
	local tight = props.Tight
	local root = new("Frame", { Name = props.Name, Size = UDim2.fromOffset(width, 36), Alpha = 1, LayoutOrder = props.Order, ClipsDescendants = true, Visible = false, Parent = props.Parent })
	local face = Kit.panel({ Name = "Face", Size = UDim2.fromScale(1, 1), Parent = root })
	local edge = new("Frame", { Name = "Edge", Size = UDim2.new(1, 0, 0, 34), Corner = 9, Color = color, Grad = { WHITE, WHITE, 0, Alpha = { 0.45, 1 } }, Parent = face })
	Kit.icon({ Id = props.Icon, Position = UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(28, 28), Parent = face })
	local title = Kit.text({ Name = "Title", Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -78, 0, 34), TextSize = 17, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
	local fold = Kit.text({ Name = "Fold", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(24, 34), TextSize = 24, Parent = face })
	local value = Kit.text({ Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 0), Size = UDim2.fromOffset(60, 34), TextSize = 14, TextColor3 = color:Lerp(WHITE, 0.35), TextXAlignment = Right, Visible = false, Parent = face })
	local head = new("TextButton", { Name = "Head", Size = UDim2.new(1, 0, 0, 36), ZIndex = 6, Parent = face })

	local body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(12, 38), Size = UDim2.new(1, -24, 1, -38), Alpha = 1, Parent = face })
	local goal = Kit.text({ Name = "Goal", Size = UDim2.new(1, 0, 0, 22), TextSize = 16, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = body })
	local bar = Kit.bar({ Size = UDim2.new(1, 0, 0, 12), A = color, B = color:Lerp(WHITE, 0.4), TextSize = 10, Parent = body })
	local where = Kit.text({ Name = "Where", Size = UDim2.new(1, -56, 0, 22), TextSize = if tight then 12 else 13, TextColor3 = C.Cyan:Lerp(WHITE, 0.4), TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = body })
	local action = Kit.button({ Name = "Way", Text = props.Action.Text, Color = props.Action.Color, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(52, 22), TextSize = 12, Depth = 2, Corner = 7, Parent = body, Callback = props.Action.Callback })
	local drop = if props.Drop then QuestPanel.abandon({ AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(66, 22), TextSize = 12, Depth = 2, Corner = 7, Visible = false, Parent = body }) else nil
	local label = Kit.text({ Size = UDim2.new(1, 0, 0, 18), Text = "Reward:", TextSize = 14, TextColor3 = C.Muted, TextXAlignment = Left, Parent = body })
	local rows = {}
	local panel: any = { Root = root, Face = face, Action = action, Open = true, Compact = false }
	local info: Info?, drawn, tall, away = nil, "", 0, ""

	local function height(): number
		return if panel.Open then tall else 36
	end
	local function layout()
		local now = info :: Info
		local y = 0
		local text = if now.Talk then now.Goal else `{now.Goal} ({Format.number(now.Progress)}/{Format.number(now.Count)})`
		goal.Text = text
		local lines = if #text * 8.6 > width - 24 then 2 else 1
		goal.Size = UDim2.new(1, 0, 0, lines * 20)
		y += lines * 20 + 3
		-- bản gọn bỏ vạch tiến độ và chữ "Reward:" cho đỡ cao
		bar.Root.Position, bar.Root.Visible = UDim2.fromOffset(0, y), not now.Talk and not panel.Compact
		if bar.Root.Visible then
			y += 15
		end
		where.Position = UDim2.fromOffset(0, y)
		action.Root.Position = UDim2.new(1, 0, 0, y)
		if drop then
			drop.word(if now.Title == "GUIDE" then "Skip" else "Abandon")
			drop.Root.Position, drop.Root.Visible = UDim2.new(1, -56, 0, y), now.Drop == true
			where.Size = UDim2.new(1, if now.Drop then -126 else -56, 0, 22)
		end
		y += 25
		label.Position, label.Visible = UDim2.fromOffset(0, y), not panel.Compact
		if label.Visible then
			y += 19
		end
		local size, column, per = 22, 0, 1
		for i, reward in now.Rewards do
			local each = if tight then reward.Per else 1
			if column > 0 and (each ~= per or column >= per) then
				column = 0
				y += size
			end
			per = each
			local key = i .. "/" .. per
			if not rows[key] then
				rows[key] = QuestPanel.row(body, UDim2.new(), UDim.new(1 / per, if per == 1 then 0 else -3), size)
			end
			rows[key].Root.Position = UDim2.new(column / per, 0, 0, y)
			rows[key].set(reward, tight)
			rows[key].Used = true
			column += 1
		end
		y += size
		for _, row in rows do
			if not row.Used then
				row.set(nil)
			end
			row.Used = false
		end
		tall = 38 + y + 8
	end
	local function headline()
		local now = info
		if now then
			title.Text = if not panel.Open then now.Goal elseif now.Talk then "NEW QUEST" else now.Title or props.Title
			title.TextSize = if panel.Open then 17 else 14
			title.TextColor3 = if panel.Open then color:Lerp(WHITE, 0.25) else WHITE
			title.Size = UDim2.new(1, if panel.Open or now.Talk then -78 else -134, 0, 34)
			value.Text, value.Visible = `{Format.number(now.Progress)}/{Format.number(now.Count)}`, not panel.Open and not now.Talk
			fold.Text = if panel.Open then "-" else "+"
			edge.Visible = panel.Open
		end
	end
	-- Mở hoặc thu gọn bảng
	function panel.open(on: boolean)
		if panel.Open == on then
			return
		end
		panel.Open = on
		body.Visible = on
		headline()
		Kit.tween(root, 0.22, { Size = UDim2.fromOffset(width, height()) }, Enum.EasingStyle.Quad)
		if on and props.Opened then
			props.Opened()
		end
	end
	-- Đổ nội dung; nil = ẩn bảng
	function panel.fill(now: Info?)
		info = now
		if not now then
			root.Visible = false
			return
		end
		local key = `{now.Key}/{now.Progress}`
		if key ~= drawn then
			drawn = key
			layout()
			bar.set(now.Progress / now.Count)
			headline()
			root.Size = UDim2.fromOffset(width, height())
		end
		where.Text = `📍 {away}{now.Where}`
		if not root.Visible then
			root.Visible = true
			face.Position = UDim2.fromScale(1.1, 0)
			Kit.tween(face, 0.35, { Position = UDim2.new() }, Enum.EasingStyle.Back)
		end
	end
	-- Khoảng cách tới nơi cần đến: "120m  "
	function panel.distance(text: string)
		away = text
		if info then
			where.Text = `📍 {away}{info.Where}`
		end
	end
	-- Bản gọn: dùng trên điện thoại khi bên phải còn dòng sự kiện hoặc dòng theo dấu
	function panel.compact(on: boolean)
		if panel.Compact ~= on then
			panel.Compact = on
			drawn = ""
			panel.fill(info)
		end
	end
	head.Activated:Connect(function()
		Sound.play("click")
		panel.open(not panel.Open)
	end)
	return panel
end

return QuestPanel
