-- Bảng cổng dịch chuyển: mở khi bước vào một cổng (hoặc bấm Travel). Đảo đã có checkpoint thì tới ngay, chưa có thì chỉ đường tới cổng của nó.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local GateModels = require(Shared.Models.GateModels)
local WorldMap = require(Shared.WorldMap)
local UI = script.Parent.Parent
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Travel = require(UI.Travel)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left = Enum.TextXAlignment.Left
local Window = {}

-- Đảo người chơi đang đứng
local function here(): string?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root and root.Position.Y < 280 then WorldMap.landAt(root.Position.X, root.Position.Z) else nil
end

function Window.start()
	local window = Kit.window({ Name = "Portal", Title = "Portals", Icon = "portal", Color = Color3.fromRGB(150, 104, 255), Width = 940, Height = 606, Parent = Manager.Main })
	local content = window.Content
	Kit.text({ Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -330, 0, 28), Text = "Reach a portal once to unlock it, then travel there anytime.", TextSize = 15, TextColor3 = C.Muted, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = content })
	local bar = Kit.bar({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(300, 24), A = Color3.fromRGB(150, 104, 255), B = Color3.fromRGB(110, 220, 255), TextSize = 14, Parent = content })
	local grid = new("Frame", { Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -38), Alpha = 1, Parent = content })
	new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 1 / 3, -8), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })

	local cards = {}
	for i, point in Checkpoints.List do
		local color = point.Color
		local cell = new("Frame", { Alpha = 1, LayoutOrder = i, Parent = grid })
		local card = Kit.inset({ Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Stroke = { 2.5, color, 0 }, ClipsDescendants = true, Parent = cell })
		local wash = new("Frame", { Size = UDim2.new(0, 130, 1, 0), Color = color, Corner = 12, Grad = { WHITE, WHITE, 90, Alpha = { 0.35, 0.88 } }, Parent = card })
		local view = Kit.viewport({ Position = UDim2.fromOffset(4, 6), Size = UDim2.new(0, 122, 1, -12), Angle = 0.35, Tilt = 0.12, Parent = card })
		Kit.text({ Position = UDim2.fromOffset(138, 10), Size = UDim2.new(1, -146, 0, 22), Text = point.Name, TextSize = 17, TextColor3 = color:Lerp(WHITE, 0.5), TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		local info = Kit.text({ Position = UDim2.fromOffset(138, 33), Size = UDim2.new(1, -146, 0, 18), TextSize = 13, TextXAlignment = Left, Parent = card })
		local status = Kit.text({ Position = UDim2.fromOffset(138, 54), Size = UDim2.new(1, -146, 0, 34), TextSize = 13, TextWrapped = true, TextColor3 = C.Muted, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
		local item: any = { Point = point, View = view, Info = info, Status = status, Wash = wash, Stroke = card:FindFirstChildOfClass("UIStroke") }
		item.Go = Kit.button({ Name = "Go", Text = "Teleport", Color = C.Green, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.new(1, -148, 0, 40), TextSize = 16, Parent = card, Callback = function()
			if item.Here then
				Manager.close()
			else
				Travel.go(point.Id)
			end
		end })
		cards[i] = item
	end

	local function refresh()
		local data, at = State.Data, here()
		local count = Checkpoints.count(data)
		bar.set(count / Checkpoints.Total, `Checkpoints {count}/{Checkpoints.Total}`)
		for _, item in cards do
			local point = item.Point
			local on = Checkpoints.has(data, point.Id)
			item.Here = on and at == point.Id
			if item.On ~= on then
				item.On = on
				item.View.show(GateModels.rig(point.Color, on), 1.04)
				item.Wash.BackgroundTransparency = if on then 0 else 0.6
				item.Stroke.Transparency = if on then 0.1 else 0.75
			end
			local zone = point.Zone
			local risky = zone ~= nil and data.Level < zone.Level
			item.Info.Text = if zone then `{point.Icon} Lv.{zone.Level} - {zone.MaxLevel}` elseif point.Isle then `{point.Icon} Hidden island` else `{point.Icon} Safe zone`
			item.Info.TextColor3 = if risky then C.Red:Lerp(WHITE, 0.3) else C.Gold
			local sail = WorldMap.needBoat(at or "hub", point.Id)
			item.Status.Text = if item.Here then "You are here" elseif point.Id == "hub" then "Always open" elseif on then (if risky then "Dangerous for your level!" else "Checkpoint unlocked") elseif sail then "🔒 Not found yet. Sail there by boat." else "🔒 Not found yet. Reach it on foot."
			item.Go.set(if item.Here then "Here" elseif on then "Teleport" else "Show the way", if item.Here then C.Gray elseif on then C.Green else C.Orange)
		end
	end
	Manager.register("Portal", window, function()
		refresh()
		if Kit.Fresh then
			Kit.stagger(grid)
		end
	end)
	State.watch({ "Checkpoints", "Level" }, function()
		if window.IsOpen then
			refresh()
		end
	end)
end

return Window
