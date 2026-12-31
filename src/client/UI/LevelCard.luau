--[[
	Thẻ lên cấp ở mép trên màn hình: huy hiệu tròn có số cấp lật từ cũ sang mới, tia sáng quay phía sau, dải vàng mở sang hai bên,
	những gì vừa nhận (máu, điểm chỉ số, kim cương), chiêu vừa mở. Mép màn hình loé vàng một nhịp. Lên cấp liên tiếp thì chỉ đổi số trên thẻ đang hiện.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Game = require(Shared.Config.Game)
local Sound = require(script.Parent.Parent.Controllers.Sound)
local State = require(script.Parent.Parent.Controllers.State)
local Burst = require(script.Parent.Burst)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)
local Toast = require(script.Parent.Toast)

local LevelCard = {}
local new, C = Kit.new, Kit.Colors
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)
local Back = Enum.EasingStyle.Back
local WIDE, TALL, MEDAL = 560, 104, 100
local STAY = 2.6
local card: any = nil

-- Viền vàng loé ở mép trên và mép dưới màn hình
local function glint(power: number)
	for _, top in { true, false } do
		local edge = new("Frame", {
			Name = "LevelGlint", AnchorPoint = Vector2.new(0, if top then 0 else 1), Position = UDim2.fromScale(0, if top then 0 else 1), Size = UDim2.fromScale(1, 0.26), Color = rgb(255, 200, 70), Alpha = 1 - power,
			Grad = { WHITE, WHITE, 90, Alpha = if top then { 0, 1 } else { 1, 0 } }, Parent = Manager.Hud,
		})
		Kit.tween(edge, 0.7, { BackgroundTransparency = 1 }, nil, nil, 0.1)
		task.delay(0.9, edge.Destroy, edge)
	end
end

local function build()
	local root = Toast.place("LevelUp", "big", WIDE, TALL)
	local face = new("Frame", { Name = "Body", Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = root })
	-- dải nền mở từ giữa ra
	local band = new("Frame", { Name = "Band", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 60, 0, 72), Corner = 36, Color = C.Ink, Alpha = 0.16, Stroke = { 3, C.Gold, 0 }, ClipsDescendants = true, Parent = face })
	new("Frame", { Size = UDim2.fromScale(1, 1), Corner = 36, Color = rgb(255, 178, 40), Grad = { WHITE, WHITE, 0, Alpha = { 0.25, 1 } }, Parent = band })
	Kit.shine(band)
	local title = Kit.text({ Name = "Title", Display = true, Position = UDim2.fromOffset(MEDAL + 14, 20), Size = UDim2.fromOffset(WIDE - MEDAL - 34, 32), Text = "LEVEL UP!", TextSize = 28, TextColor3 = rgb(255, 226, 96), TextXAlignment = Enum.TextXAlignment.Left, Outline = 3.5, TextTransparency = 1, ZIndex = 3, Parent = face })
	local gains = new("Frame", { Name = "Gains", Position = UDim2.fromOffset(MEDAL + 14, 55), Size = UDim2.fromOffset(WIDE - MEDAL - 34, 26), Alpha = 1, ZIndex = 3, Parent = face })
	Kit.list(gains, "x", 6)
	-- huy hiệu
	local medal = new("Frame", { Name = "Medal", AnchorPoint = CENTER, Position = UDim2.new(0, MEDAL / 2 + 4, 0.5, 0), Size = UDim2.fromOffset(MEDAL, MEDAL), Alpha = 1, ZIndex = 4, Parent = face })
	local pop = new("UIScale", { Scale = 0.1, Parent = medal })
	local rays = new("Frame", { Name = "Rays", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), Alpha = 1, Parent = medal })
	for i = 0, 5 do
		local ray = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(MEDAL + 34, 15), Rotation = i * 30, Color = rgb(255, 222, 110), Parent = rays })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1) }), Parent = ray }) -- sáng ở giữa, tan ở hai đầu
	end
	local function disc(size: number, props)
		props.AnchorPoint, props.Position, props.Size, props.Corner, props.Parent = CENTER, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size, size), 1, medal
		return new("Frame", props)
	end
	disc(86, { Color = C.Ink, ZIndex = 2 })
	disc(80, { Grad = { rgb(255, 238, 140), rgb(238, 134, 24), 90 }, ZIndex = 3 })
	local core = disc(64, { Grad = { rgb(124, 84, 236), rgb(62, 32, 148), 90 }, ClipsDescendants = true, Stroke = { 2, rgb(150, 82, 10), 0.2 }, ZIndex = 4 })
	Kit.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(40, 14), Text = "LV", TextSize = 12, TextColor3 = rgb(255, 226, 120), Outline = 1.5, ZIndex = 6, Parent = core })
	local spin = RunService.RenderStepped:Connect(function(dt)
		rays.Rotation = (rays.Rotation + dt * 40) % 360
	end)
	root.Destroying:Connect(function()
		spin:Disconnect()
	end)
	Kit.tween(band, 0.42, { Size = UDim2.new(1, -10, 0, 72) }, Enum.EasingStyle.Quint, nil, 0.12)
	Kit.tween(title, 0.25, { TextTransparency = 0 }, nil, nil, 0.3)
	Kit.tween(pop, 0.5, { Scale = 1 }, Back)
	return { Root = root, Face = face, Core = core, Gains = gains, Pop = pop, Medal = medal, Number = nil :: any }
end

-- Số cũ trượt lên, số mới bật vào từ dưới
local function flip(level: number)
	local old = card.Number
	if old then
		Kit.tween(old, 0.22, { Position = UDim2.new(0.5, 0, 0.5, -52) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.25, old.Destroy, old)
	end
	local text = tostring(level)
	card.Number = Kit.text({ Name = "Number", Display = true, AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, 56), Size = UDim2.fromOffset(64, 40), Text = text, TextSize = if #text > 2 then 24 else 32, Outline = 3, ZIndex = 5, Parent = card.Core })
	Kit.tween(card.Number, 0.36, { Position = UDim2.new(0.5, 0, 0.5, 6) }, Back, nil, 0.12)
end

local function chips(from: number, level: number)
	local data = State.Data
	local function health(at: number): number
		local copy = table.clone(data)
		copy.Level = at
		return F.maxHealth(copy)
	end
	local gems = 0
	for l = from + 1, level do
		gems += if l % 10 == 0 then Game.GemsPer10Levels else Game.GemsPerLevel
	end
	local list = { { `+{health(level) - health(from)} HP`, rgb(255, 112, 124) }, { `+{(level - from) * Game.PointsPerLevel} points`, rgb(112, 214, 255) }, { `+{gems} 💎`, rgb(196, 150, 255) } }
	for _, skill in F.skills(data) do
		if skill.Level > from and skill.Level <= level then
			table.insert(list, 1, { "New: " .. skill.Name, C.Gold })
			table.remove(list) -- chỗ có hạn: nhường cho chiêu mới
			break
		end
	end
	Kit.clear(card.Gains)
	local room = WIDE - MEDAL - 40
	for i, item in list do
		local wide = #item[1]:gsub("[\128-\255]+", "##") * 8.4 + 18
		room -= math.floor(wide) + 6
		if room < 0 then
			break -- không tràn khỏi dải
		end
		local chip = new("Frame", { Name = "Chip", Size = UDim2.fromOffset(math.floor(wide), 25), LayoutOrder = i, Corner = 9, Color = C.Ink, Alpha = 0.35, Stroke = { 1.5, item[2], 0.2 }, Parent = card.Gains })
		Kit.text({ Size = UDim2.fromScale(1, 1), Text = item[1], TextSize = 15, TextColor3 = item[2]:Lerp(WHITE, 0.4), Outline = 1.6, Parent = chip })
		local scale = new("UIScale", { Scale = 0, Parent = chip })
		Kit.tween(scale, 0.3, { Scale = 1 }, Back, nil, 0.36 + i * 0.09)
	end
end

function LevelCard.show(from: number, level: number)
	local grand = level // 10 > from // 10
	Sound.play("level", if grand then 0.85 else 1)
	glint(if grand then 0.75 else 0.5)
	if card then
		from = card.From
		Kit.bump(card.Pop, 1.3)
	else
		card = build()
		card.From = from
		flip(from)
	end
	local mine = card
	card.Until = os.clock() + STAY + (if grand then 0.8 else 0)
	chips(from, level)
	task.delay(0.3, function()
		if card == mine then
			flip(level)
			Burst.run(Burst.confetti(mine.Root, { C.Gold, rgb(150, 110, 255), WHITE }, if grand then 34 else 18, UDim2.new(0, MEDAL / 2 + 4, 0.5, 0), 0.5))
		end
	end)
	if mine.Waiting then
		return
	end
	mine.Waiting = true
	task.spawn(function()
		while os.clock() < mine.Until do
			task.wait(0.1)
		end
		card = nil
		Toast.slide(mine.Face, false)
		task.wait(0.3)
		mine.Root:Destroy()
	end)
end

return LevelCard
