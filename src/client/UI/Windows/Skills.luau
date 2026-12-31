-- Nâng cấp chiêu: chọn nhân vật ở bên trái, bốn thẻ chiêu bên phải với chỉ số trước và sau khi nâng.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Aim = require(Shared.Aim)
local Elements = require(Shared.Config.Elements)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local HeroModels = require(Shared.Models.HeroModels)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local SkillLevels = require(Shared.Config.SkillLevels)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Burst = require(UI.Burst)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)
local Left, Right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local BETTER = Color3.fromRGB(130, 255, 140)
local MAX, RANKS = SkillLevels.MaxLevel, SkillLevels.Ranks
local Window = {}

local function percent(value: number): string
	return `{math.floor(value * 100 + 0.5)}%`
end
local function seconds(value: number): string
	return `{math.floor(value * 10 + 0.5) / 10}s`
end

-- Các dòng chỉ số của một chiêu: { chữ, trước, sau }. next = nil khi đã tối đa. Nhiều nhất 4 dòng.
local function stats(now, next): { { any } }
	local rows = {}
	local function add(text: string, key: string, show: (number) -> string)
		if now[key] and now[key] > 0 and #rows < 3 then
			table.insert(rows, { text, show(now[key]), next and show(next[key]) })
		end
	end
	add("🛡️ Blocks", "Reduce", percent)
	add("⬆ Power", "Bonus", percent)
	add(if (now.Hits or 1) > 1 then `⚔️ Damage x{now.Hits}` else "⚔️ Damage", "Mult", percent)
	add("💢 Final blast", "Burst", percent)
	add("❤️ Heal", "Heal", percent)
	if now.Reduce or now.Bonus then
		add("⏳ Lasts", "Duration", seconds)
	end
	table.insert(rows, { "⏱ Cooldown", seconds(now.Cooldown), next and seconds(next.Cooldown) })
	if #rows < 4 then
		local reach, more = Aim.of(now), next and Aim.of(next)
		if reach.Reach > 0 then
			table.insert(rows, { if reach.Kind == "self" then "🎯 Area" else "🎯 Range", `{math.floor(reach.Reach)}m`, more and `{math.floor(more.Reach)}m` })
		end
	end
	return rows
end

function Window.start()
	local window = Kit.window({ Name = "Skills", Title = "Skills", Icon = "nova", Color = C.Purple, Width = 1000, Height = 562, Parent = Manager.Main })
	local content = window.Content
	local hero = State.Data.Hero
	local busy = false
	local refresh

	-- ===== Bên trái: nhân vật và túi nguyên liệu =====
	local side = Kit.inset({ Size = UDim2.new(0, 232, 1, 0), Parent = content })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(150, 190), Corner = 1, Color = C.Purple, Alpha = 0.7, Parent = side })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(180, 244), Angle = 0.3, Sway = 0.6, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(6, 246), Size = UDim2.new(1, -12, 0, 28), TextSize = 22, Parent = side })
	local rarity = Kit.text({ Position = UDim2.fromOffset(6, 273), Size = UDim2.new(1, -12, 0, 20), TextSize = 14, Parent = side })
	local total = Kit.bar({ Position = UDim2.fromOffset(16, 300), Size = UDim2.new(1, -32, 0, 24), A = C.Purple, B = C.Pink, TextSize = 14, Parent = side })
	local element = Kit.element({ Id = "Neutral", Pixels = 38, Position = UDim2.fromOffset(12, 12), Parent = side })
	local function owned(): { string }
		local list = {}
		for _, def in Heroes.List do
			if State.Data.Heroes[def.Id] ~= nil then
				table.insert(list, def.Id)
			end
		end
		return list
	end
	local arrows = {}
	for i, step in { -1, 1 } do
		arrows[i] = Kit.button({ Name = if step < 0 then "Prev" else "Next", Text = if step < 0 then "<" else ">", Color = C.Base, AnchorPoint = Vector2.new(if step < 0 then 0 else 1, 0.5), Position = UDim2.new(if step < 0 then 0 else 1, -step * 8, 0, 140), Size = UDim2.fromOffset(38, 50), TextSize = 26, Parent = side, Callback = function()
			local list = owned()
			hero = list[((table.find(list, hero) or 1) - 1 + step) % #list + 1]
			refresh(true)
		end })
	end
	local wallet = {}
	for i, item in { { "Coins", "coin", "Coins" }, { "stone", "item/stone", "Upgrade Stones" }, { "core", "item/core", "Boss Cores" } } do
		local row = new("Frame", { Position = UDim2.fromOffset(12, 336 + (i - 1) * 48), Size = UDim2.new(1, -24, 0, 43), Color = C.Raised, Alpha = 0.55, Corner = 8, Parent = side })
		Kit.icon({ Id = item[2], Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(35, 35), Parent = row })
		Kit.text({ Position = UDim2.fromOffset(50, 3), Size = UDim2.new(1, -56, 0, 17), Text = item[3], TextSize = 12, TextColor3 = C.Muted, TextXAlignment = Left, Parent = row })
		wallet[item[1]] = Kit.text({ Position = UDim2.fromOffset(50, 19), Size = UDim2.new(1, -56, 0, 21), TextSize = 17, TextXAlignment = Left, Parent = row })
	end

	-- ===== Bên phải: bốn thẻ chiêu =====
	local cards = {}
	local WIDE, HIGH, ICON = 354, 238, 78
	local SPOT = UDim2.fromOffset(12 + ICON / 2, 12 + ICON / 2)

	-- Lên cấp: chớp cả thẻ, số cấp bật lên từ biểu tượng, vạch cấp mới nảy ra. Lên bậc thì rung chuông, tới MAX thì tung giấy khắp bảng.
	local function celebrate(card, color: Color3, level: number)
		local rank = SkillLevels.rank(level)
		local grand = RANKS[rank].From == level
		Sound.play(if grand then "level" else "reveal", 1 + level * 0.03)
		Burst.upgrade(card.Root, if grand then RANKS[rank].Color else color, if level >= MAX then "MAX!" elseif grand then RANKS[rank].Name .. "!" else "Lv." .. level, if grand then UDim2.new(0.5, 0, 0, 92) else SPOT, grand)
		Kit.bump(card.IconScale, 1.5)
		Kit.bump(card.Pips[level].Scale, 2.4)
		if grand then
			Kit.bump(card.Scale, 1.07)
			Kit.bump(card.ChipScale, 1.8)
			for i = 1, level do
				task.delay(i * 0.03, Kit.bump, card.Pips[i].Scale, 1.9)
			end
		end
		if level >= MAX then
			Burst.run(Burst.confetti(content, { color, C.Gold, WHITE, C.Pink }, 60, UDim2.new(0, card.X + WIDE / 2, 0, card.Y + 90), 1))
		end
	end

	local function upgrade(slot: number)
		if busy then
			return
		end
		local card, id = cards[slot], hero
		local skill = F.skills(State.Data, id)[slot]
		busy = true
		local ok, result = Net.call("UpgradeSkill", id, slot)
		busy = false
		if not ok then
			Toast.result(ok, result)
			Kit.tween(card.Root, 0.05, { Position = UDim2.fromOffset(card.X + 6, card.Y) })
			Kit.tween(card.Root, 0.3, { Position = UDim2.fromOffset(card.X, card.Y) }, Enum.EasingStyle.Elastic, nil, 0.05)
		elseif window.IsOpen and id == hero then
			celebrate(card, card.Tint, tonumber(result) or skill.Lv + 1)
		end
	end

	for slot = 1, 4 do
		local x, y = 242 + ((slot - 1) % 2) * (WIDE + 10), ((slot - 1) // 2) * (HIGH + 10)
		local root = new("Frame", { Name = "Skill" .. slot, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(WIDE, HIGH), Alpha = 1, LayoutOrder = slot, Parent = content })
		local body = new("Frame", { Name = "Body", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Color = C.Raised, Alpha = 0.35, Corner = 11, Stroke = { 3, C.Line, 0.1 }, Parent = root })
		local scale = new("UIScale", { Parent = body })
		-- vệt màu của chiêu loang xuống từ góc trên
		local wash = new("Frame", { Name = "Wash", Size = UDim2.new(1, 0, 0, 116), Corner = 11, Color = C.Purple, Grad = { WHITE, WHITE, 90, Alpha = { 0.45, 1 } }, Parent = body })
		local tile = new("Frame", { Name = "Tile", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(ICON, ICON), Corner = 12, Color = C.Ink, Alpha = 0.25, Stroke = { 2.5, C.Ink, 0.1 }, Parent = body })
		local spot = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = tile })
		local iconScale = new("UIScale", { Parent = spot })
		local icon = Kit.icon({ AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(66, 66), Parent = spot })
		local key = new("Frame", { Name = "Key", AnchorPoint = CENTER, Position = UDim2.new(0, 6, 1, -6), Size = UDim2.fromOffset(28, 28), Corner = 7, Color = C.Gold, Stroke = { 2, C.Ink, 0 }, ZIndex = 3, Parent = tile })
		local keyText = Kit.text({ Size = UDim2.fromScale(1, 1), TextSize = 17, ZIndex = 4, Parent = key })
		local title = Kit.text({ Position = UDim2.fromOffset(104, 11), Size = UDim2.new(1, -116, 0, 24), TextSize = 19, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = body })
		local chip = new("Frame", { Name = "Chip", AnchorPoint = CENTER, Position = UDim2.fromOffset(137, 82), Size = UDim2.fromOffset(66, 21), Corner = 1, Color = C.Gray, Stroke = { 2, C.Ink, 0.1 }, Parent = body })
		local chipScale = new("UIScale", { Parent = chip })
		local chipText = Kit.text({ Size = UDim2.fromScale(1, 1), TextSize = 14, Parent = chip })
		local desc = Kit.text({ Position = UDim2.fromOffset(104, 36), Size = UDim2.new(1, -116, 0, 34), TextSize = 13, TextColor3 = C.Muted, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = body })
		-- vạch cấp: mốc lên bậc cao hơn các vạch thường
		local pips = {}
		local level = Kit.text({ Position = UDim2.fromOffset(177, 73), Size = UDim2.fromOffset(70, 18), TextSize = 14, TextXAlignment = Left, Parent = body })
		local hint = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 73), Size = UDim2.fromOffset(112, 18), TextSize = 13, TextXAlignment = Right, Parent = body })
		for i = 1, MAX do
			local mark = RANKS[SkillLevels.rank(i)].From == i and i > 1
			local pip = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromOffset(12 + (i - 0.5) * 32.6, 105), Size = UDim2.fromOffset(28, if mark then 15 else 9), Corner = 3, Color = C.Ink, Stroke = { 1.5, C.Ink, 0.2 }, Parent = body })
			pips[i] = { Frame = pip, Scale = new("UIScale", { Parent = pip }), Color = RANKS[SkillLevels.rank(i)].Color }
		end
		local lines = {}
		for i = 1, 4 do
			local line = new("Frame", { Size = UDim2.new(1, -28, 0, 18), Alpha = 1, Parent = body })
			lines[i] = {
				Root = line,
				Text = Kit.text({ Size = UDim2.fromOffset(160, 18), TextSize = 14, TextColor3 = C.Muted, TextXAlignment = Left, Parent = line }),
				Now = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -92, 0, 0), Size = UDim2.fromOffset(70, 18), TextSize = 15, TextXAlignment = Right, Parent = line }),
				Arrow = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 0), Size = UDim2.fromOffset(20, 18), Text = "→", TextSize = 14, TextColor3 = C.Muted, Parent = line }),
				Next = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(62, 18), TextSize = 15, TextXAlignment = Right, Parent = line }),
			}
		end
		-- giá và nút nâng
		local costs = {}
		for i, item in { { "coin", 12, 62 }, { "item/stone", 104, 26 }, { "item/core", 160, 20 } } do
			local box = new("Frame", { Position = UDim2.fromOffset(item[2] :: number, 199), Size = UDim2.fromOffset(30 + (item[3] :: number), 26), Alpha = 1, Parent = body })
			Kit.icon({ Id = item[1], Size = UDim2.fromOffset(26, 26), Parent = box })
			costs[i] = { Root = box, Text = Kit.text({ Position = UDim2.fromOffset(29, 0), Size = UDim2.new(1, -27, 1, 0), TextSize = 16, TextXAlignment = Left, Parent = box }) }
		end
		local state = Kit.text({ Position = UDim2.fromOffset(14, 199), Size = UDim2.fromOffset(186, 26), TextSize = 15, TextXAlignment = Left, Parent = body })
		local button = Kit.button({ Name = "Upgrade", Text = "Upgrade", Color = C.Green, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.fromOffset(132, 42), TextSize = 18, Parent = body, Callback = function()
			upgrade(slot)
		end })
		cards[slot] = {
			Root = root, Scale = scale, X = x, Y = y, Tint = C.Purple, Stroke = body:FindFirstChildOfClass("UIStroke"), Wash = wash, Tile = tile, Icon = icon, IconScale = iconScale, Key = keyText, Title = title, Chip = chip, ChipScale = chipScale, ChipText = chipText,
			Desc = desc, Level = level, Hint = hint, Pips = pips, Lines = lines, Costs = costs, State = state, Button = button,
		}
	end

	local shown
	function refresh(slide: boolean?)
		local data = State.Data
		if data.Heroes[hero] == nil then
			hero = data.Hero
		end
		local def = Heroes.ById[hero]
		local e, r = Elements.ById[def.Element], Rarities[def.Rarity]
		if shown ~= hero then
			shown = hero
			view.show(HeroModels.rig(hero, data.Weapon), 1.12)
		end
		glow.BackgroundColor3 = e.Color
		element.set(e.Id)
		name.Text = def.Name
		rarity.Text, rarity.TextColor3 = `{r.Name}  •  Lv.{F.heroLevel(data, hero)}{if data.Hero == hero then "  •  In use" else ""}`, r.Color
		local extra = SkillLevels.extra(data, hero)
		total.set(extra / (4 * (MAX - 1)), `Mastery {extra}/{4 * (MAX - 1)}`)
		local level = F.heroLevel(data, hero) -- cấp riêng của nhân vật đang xem
		local many = #owned() > 1
		arrows[1].Root.Visible, arrows[2].Root.Visible = many, many
		local stones, cores = data.Items.stone or 0, data.Items.core or 0
		wallet.Coins.Text, wallet.stone.Text, wallet.core.Text = Format.number(data.Coins), Format.number(stones), Format.number(cores)

		for slot, skill in F.skills(data, hero) do
			local card = cards[slot]
			local rank, tint = RANKS[skill.Rank], (skill.Color or e.Color) :: Color3
			local full, open = skill.Lv >= MAX, level >= skill.Level
			local next = if full then nil else SkillLevels.of(hero, slot, skill.Lv + 1)
			card.Tint = tint
			card.Icon.set(skill.Pattern, tint:Lerp(WHITE, 0.1))
			card.Wash.BackgroundColor3, card.Tile.BackgroundColor3 = tint, tint:Lerp(C.Ink, 0.62)
			card.Stroke.Color = if skill.Rank > 1 then rank.Color else C.Line
			card.Key.Text, card.Title.Text, card.Desc.Text = skill.Key, skill.Name, skill.Desc
			card.Chip.BackgroundColor3, card.ChipText.Text = rank.Color:Lerp(C.Ink, 0.12), rank.Name
			card.Level.Text = `Lv.{skill.Lv}/{MAX}`
			local goal = RANKS[skill.Rank + 1]
			card.Hint.Text = if goal then `{goal.Name} at Lv.{goal.From}` else "Mastered"
			card.Hint.TextColor3 = if goal then goal.Color:Lerp(WHITE, 0.25) else C.Gold
			for i, pip in card.Pips do
				pip.Frame.BackgroundColor3 = if i <= skill.Lv then pip.Color else C.Ink
				pip.Frame.BackgroundTransparency = if i <= skill.Lv then 0 else 0.35
			end
			local rows = stats(skill, next)
			local gap = if #rows > 3 then 17.5 else 23
			for i, line in card.Lines do
				local row = rows[i]
				line.Root.Visible = row ~= nil
				if row then
					local better = row[3] ~= nil and row[3] ~= row[2]
					line.Root.Position = UDim2.fromOffset(14, 117 + (i - 1) * gap)
					line.Text.Text, line.Now.Text, line.Next.Text = row[1], row[2], if better then row[3] else ""
					line.Arrow.Visible = better
					line.Next.TextColor3 = BETTER
					line.Now.Position = UDim2.new(1, if better then -92 else 0, 0, 0)
				end
			end
			local need = SkillLevels.need(slot, skill.Lv)
			local ready = not full and open and level >= need
			card.State.Visible = not ready
			for _, cost in card.Costs do
				cost.Root.Visible = ready
			end
			if full then
				card.State.Text, card.State.TextColor3 = "⭐ Fully upgraded", C.Gold
				card.Button.set("MAX", C.Gray, false)
			elseif not ready then
				card.State.Text = if open then `Reach Lv.{need} to upgrade` else `Unlocks at Lv.{skill.Level}`
				card.State.TextColor3 = C.Red:Lerp(WHITE, 0.25)
				card.Button.set("🔒 Lv." .. (if open then need else skill.Level), C.Gray, false)
			else
				local coins, stone, core = SkillLevels.cost(hero, skill.Lv, F.topLevel(data))
				local have = { data.Coins >= coins, stones >= stone, cores >= core }
				for i, amount in { coins, stone, core } do
					card.Costs[i].Text.Text = Format.number(amount)
					card.Costs[i].Text.TextColor3 = if have[i] then WHITE else C.Red
				end
				card.Costs[3].Root.Visible = core > 0
				card.Button.set("Upgrade", if have[1] and have[2] and have[3] then C.Green else C.Gray, true)
			end
			if slide then
				card.Scale.Scale = 0.86
				Kit.tween(card.Scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back, nil, slot * 0.03)
			end
		end
	end

	Manager.links(window, "Skills", { { "Heroes", "Heroes", "heroes", C.Orange }, { "Skills", "Skills", "nova", C.Purple }, { "Gear", "Gear", "gear", C.Cyan }, { "Stats", "Stats", "stats", Color3.fromRGB(240, 100, 200) } })
	-- arg: nhân vật muốn xem, không có thì nhân vật đang dùng
	Manager.register("Skills", window, function(arg)
		hero = if type(arg) == "string" and State.Data.Heroes[arg] ~= nil then arg else State.Data.Hero
		refresh(true)
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.SkillLv or roots.Coins or roots.Items or roots.Level or roots.HeroLv or roots.Hero or roots.Heroes) then
			refresh()
		end
	end)
end

return Window
