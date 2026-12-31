-- Bảng cổng dịch chuyển: mở khi bước vào một cổng (hoặc bấm Travel). Bên trái là mọi nơi có cổng, bên phải là nơi đang chọn.
-- Đảo đã có checkpoint thì tới ngay, chưa có thì chỉ đường tới cổng của nó.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local Enemies = require(Shared.Config.Enemies)
local Items = require(Shared.Config.Items)
local GateModels = require(Shared.Models.GateModels)
local WorldMap = require(Shared.WorldMap)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Travel = require(UI.Travel)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left, Right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local PURPLE, SKY = Color3.fromRGB(150, 104, 255), Color3.fromRGB(110, 220, 255)
local PANE = 344 -- bề rộng khung bên phải
local ROWS = 7
local Window = {}

-- Đảo người chơi đang đứng
local function here(): string?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root and root.Position.Y < 280 then WorldMap.landAt(root.Position.X, root.Position.Z) else nil
end

-- Những gì có ở một nơi: { biểu tượng, tên mục, chữ }
local function facts(point): { { string } }
	if point.Isle then
		return { { "item/fish_carp", "Fishing", "Good fishing here" }, { "trade", "Angler", "Sells rods, buys fish" } }
	elseif not point.Zone then
		return { { "shop", "Shops", "Items, forge and gacha" }, { "modes", "Modes", "Tower, Boss Rush, Arena" } }
	end
	local names, boss = {}, nil
	for _, def in Enemies.ByZone[point.Zone.Id] do
		if def.Boss then
			boss = def.Name
		else
			table.insert(names, def.Name)
		end
	end
	local ore
	for _, item in Items.List do
		if item.Zone == point.Zone.Id then
			ore = ore or item
		end
	end
	local list = { { "attack", "Monsters", table.concat(names, ", ") } }
	if boss then
		table.insert(list, { "demon", "Boss", boss })
	end
	if ore then
		table.insert(list, { "item/" .. ore.Id, "Ore", ore.Name })
	end
	return list
end

function Window.start()
	local window = Kit.window({ Name = "Portal", Title = "Portals", Icon = "portal", Color = PURPLE, Width = 940, Height = 606, Parent = Manager.Main })
	local content = window.Content
	local selected: any = nil
	local draw: () -> ()

	-- bên trái: mọi nơi, hai cột
	local grid = new("Frame", { Name = "Places", Size = UDim2.new(1, -PANE - 14, 1, 0), Alpha = 1, Parent = content })
	new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 1 / ROWS, -8), CellPadding = UDim2.fromOffset(10, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	local tiles = {}
	for i, point in Checkpoints.List do
		local color = point.Color
		local cell = new("TextButton", { Name = "Place", LayoutOrder = i, Parent = grid })
		cell:SetAttribute("Place", point.Id)
		local face = new("Frame", { Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Color = WHITE, Corner = 14, Stroke = { 2.5, C.Ink, 0 }, ClipsDescendants = true, Parent = cell })
		local tone = new("UIGradient", { Rotation = 0, Parent = face })
		local disc = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(44, 44), Corner = 1, Color = C.Ink, Alpha = 0.55, Parent = face })
		local icon = Kit.text({ Size = UDim2.fromScale(1, 1), Text = point.Icon, TextSize = 25, Outline = false, Parent = disc })
		local name = Kit.text({ Position = UDim2.new(0, 62, 0.5, -21), Size = UDim2.new(1, -94, 0, 22), Text = point.Name, TextSize = 16, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		local info = Kit.text({ Position = UDim2.new(0, 62, 0.5, 1), Size = UDim2.new(1, -96, 0, 18), TextSize = 13, TextXAlignment = Left, Parent = face })
		local mark = Kit.icon({ Id = "lock", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(24, 24), Parent = face })
		tiles[i] = { Point = point, Tone = tone, Icon = icon, Name = name, Info = info, Mark = mark, Stroke = face:FindFirstChildOfClass("UIStroke"), Color = color }
		cell.Activated:Connect(function()
			Sound.play("click")
			selected = point
			draw()
		end)
	end

	-- bên phải: nơi đang chọn
	local pane = Kit.inset({ Name = "Pane", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, PANE, 1, 0), Corner = 16, Stroke = { 3, PURPLE, 0 }, ClipsDescendants = true, Parent = content })
	local edge = pane:FindFirstChildOfClass("UIStroke") :: UIStroke
	local wash = new("Frame", { Size = UDim2.new(1, 0, 0, 236), Corner = 16, Grad = { WHITE, WHITE, 90, Alpha = { 0.1, 1 } }, Parent = pane })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(PANE // 2, 122), Size = UDim2.fromOffset(190, 190), Corner = 1, Color = WHITE, Alpha = 0.78, Parent = pane })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(240, 184), Angle = 0.35, Tilt = 0.12, Sway = 0.28, Parent = pane })
	local bar = Kit.bar({ Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 22), A = PURPLE, B = SKY, TextSize = 14, Parent = pane })
	local title = Kit.text({ Display = true, Position = UDim2.fromOffset(16, 226), Size = UDim2.new(1, -32, 0, 32), TextSize = 22, Parent = pane })
	local level = Kit.text({ Position = UDim2.fromOffset(16, 259), Size = UDim2.new(1, -32, 0, 22), TextSize = 16, Parent = pane })
	local status = Kit.text({ Position = UDim2.fromOffset(16, 281), Size = UDim2.new(1, -32, 0, 20), TextSize = 14, TextColor3 = C.Muted, Parent = pane })
	local rows = {}
	for i = 1, 3 do
		local row = Kit.inset({ Position = UDim2.fromOffset(14, 308 + (i - 1) * 49), Size = UDim2.new(1, -28, 0, 43), Corner = 11, Parent = pane })
		local icon = Kit.icon({ Id = "attack", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(31, 31), Parent = row })
		local head = Kit.text({ Position = UDim2.fromOffset(47, 0), Size = UDim2.new(0, 76, 1, 0), TextSize = 14, TextColor3 = C.Muted, TextXAlignment = Left, Parent = row })
		local text = Kit.text({ Position = UDim2.fromOffset(122, 2), Size = UDim2.new(1, -132, 1, -4), TextSize = 13, TextWrapped = true, TextXAlignment = Right, Parent = row })
		rows[i] = { Root = row, Icon = icon, Head = head, Text = text }
	end
	local go = Kit.button({ Name = "Go", Text = "Teleport", Color = C.Green, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -28, 0, 54), TextSize = 22, Corner = 13, Parent = pane, Callback = function()
		if selected.Id == here() and Checkpoints.has(State.Data, selected.Id) then
			Manager.close()
		else
			Travel.go(selected.Id)
		end
	end })

	local shown, lit
	function draw()
		local data, at = State.Data, here()
		local count = Checkpoints.count(data)
		bar.set(count / Checkpoints.Total, `Checkpoints {count}/{Checkpoints.Total}`)
		for _, tile in tiles do
			local point = tile.Point
			local zone = point.Zone
			local on, mine, pick = Checkpoints.has(data, point.Id), at == point.Id, selected == point
			local a = if on then tile.Color:Lerp(C.Ink, 0.12) else tile.Color:Lerp(C.Deep, 0.72)
			tile.Tone.Color = ColorSequence.new(a, if on then tile.Color:Lerp(C.Deep, 0.62) else C.Deep)
			tile.Stroke.Color = if pick then WHITE elseif on then tile.Color:Lerp(C.Ink, 0.3) else C.Line
			tile.Stroke.Thickness = if pick then 4 else 2.5
			tile.Icon.TextTransparency = if on then 0 else 0.35
			tile.Name.TextColor3 = if on then WHITE else C.Muted
			tile.Info.Text = if mine then "You are here" elseif zone then `Lv.{zone.Level} - {zone.MaxLevel}` elseif point.Isle then "Hidden cove" else "Safe zone"
			tile.Info.TextColor3 = if mine then C.Gold elseif zone and data.Level < zone.Level then C.Red:Lerp(WHITE, 0.4) else WHITE:Lerp(C.Muted, 0.4)
			local mark = if mine then "pin" elseif on then "check" else "lock"
			if tile.Shown ~= mark then
				tile.Shown = mark
				tile.Mark.set(mark)
			end
		end

		local point = selected
		local zone, color = point.Zone, point.Color
		local on, mine = Checkpoints.has(data, point.Id), at == point.Id
		if shown ~= point or lit ~= on then
			shown, lit = point, on
			view.show(GateModels.rig(color, on), 1.04)
			local list = facts(point)
			for i, row in rows do
				local fact = list[i]
				row.Root.Visible = fact ~= nil
				if fact then
					row.Icon.set(fact[1])
					row.Head.Text, row.Text.Text = fact[2], fact[3]
				end
			end
		end
		edge.Color, wash.BackgroundColor3, glow.BackgroundColor3 = color, color, color:Lerp(WHITE, 0.5)
		glow.BackgroundTransparency = if on then 0.72 else 0.93
		title.Text, title.TextColor3 = point.Name, color:Lerp(WHITE, 0.6)
		local risky = zone ~= nil and data.Level < zone.Level
		level.Text = if zone then `Level {zone.Level} - {zone.MaxLevel}` elseif point.Isle then "Hidden cove" else "Safe zone"
		level.TextColor3 = if risky then C.Red:Lerp(WHITE, 0.3) else C.Gold
		status.Text = if mine and on then "You are standing here" elseif not on then "🔒 Walk to its portal once to unlock it" elseif risky then "Dangerous for your level!" elseif point.Id == "hub" then "Always open" else "Checkpoint unlocked"
		go.set(if mine and on then "Here" elseif on then "Teleport" else "Show the way", if mine and on then C.Gray elseif on then C.Green else C.Orange)
	end

	Manager.register("Portal", window, function()
		-- mở ra là chọn sẵn nơi hợp cấp nhất đã mở mà mình không đang đứng ở đó
		local at = here()
		selected = Checkpoints.ById.hub
		for _, point in Checkpoints.List do
			if point.Id ~= at and Checkpoints.has(State.Data, point.Id) and (selected.Id == at or point.Zone and point.Zone.Level <= State.Data.Level) then
				selected = point
			end
		end
		draw()
		if Kit.Fresh then
			Kit.stagger(grid)
		end
	end)
	State.watch({ "Checkpoints", "Level" }, function()
		if window.IsOpen then
			draw()
		end
	end)
end

return Window
