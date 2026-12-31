-- Thẻ báo "vừa đủ cấp sang đảo mới" ở mép trên màn hình: tên đảo, khoảng cấp và nút đi tới đó (đã có checkpoint thì dịch chuyển, chưa có thì bật chấm đỏ tới NPC của đảo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Combat = require(script.Parent.Parent.Controllers.Combat)
local Guide = require(script.Parent.Parent.Controllers.Guide)
local Sound = require(script.Parent.Parent.Controllers.Sound)
local State = require(script.Parent.Parent.Controllers.State)
local Effects = require(script.Parent.Parent.Controllers.Effects)
local Players = game:GetService("Players")
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Travel = require(script.Parent.Travel)

local IslandCard = { Shown = nil :: string? }
local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local LEFT = Enum.TextXAlignment.Left
local WIDE, TALL, STAY = 520, 92, 16
local card: any = nil

local function close()
	local old = card
	if old then
		card, IslandCard.Shown = nil, nil
		Kit.tween(old.Scale, 0.2, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.22, old.Root.Destroy, old.Root)
	end
end

function IslandCard.show(zone)
	close()
	Sound.play("reveal", 1.1)
	local color = zone.Color:Lerp(WHITE, 0.4)
	local root = Toast.place("NewIsland", "big", WIDE, TALL)
	local face = Kit.panel({ Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = root })
	new("UIStroke", { Thickness = 3, Color = zone.Color, Parent = face })
	new("Frame", { Size = UDim2.fromScale(1, 1), Corner = 12, Color = zone.Color, Grad = { WHITE, WHITE, 0, Alpha = { 0.45, 1 } }, Parent = face })
	local scale = new("UIScale", { Scale = 0.2, Parent = face })
	Kit.icon({ Id = "portal", Position = UDim2.fromOffset(12, 14), Size = UDim2.fromOffset(64, 64), Parent = face })
	Kit.text({ Position = UDim2.fromOffset(88, 8), Size = UDim2.new(1, -250, 0, 20), Text = "NEW ISLAND UNLOCKED!", TextSize = 15, TextColor3 = C.Gold, TextXAlignment = LEFT, Parent = face })
	Kit.text({ Name = "Island", Position = UDim2.fromOffset(88, 28), Size = UDim2.new(1, -250, 0, 32), Text = zone.Name, TextSize = 25, TextColor3 = color, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
	local at = Effects.rootOf(Players.LocalPlayer)
	local sail = at and WorldMap.needBoat(WorldMap.landAt(at.Position.X, at.Position.Z), zone.Id)
	local open = Travel.unlocked(zone.Id)
	Kit.text({ Position = UDim2.fromOffset(88, 62), Size = UDim2.new(1, -250, 0, 20), Text = `Lv.{zone.Level} - {zone.MaxLevel}  •  {if open then "Portal is open" elseif sail then "Take a boat" else "You can walk there"}`, TextSize = 14, TextXAlignment = LEFT, Parent = face })
	local mine: any = { Root = root, Scale = scale }
	Kit.button({ Name = "GoIsland", Text = if open then "Teleport" else "Show the way", Color = C.Green, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(136, 40), TextSize = 16, Parent = face, Callback = function()
		close()
		if Travel.unlocked(zone.Id) then
			Travel.go(zone.Id)
		else
			local name = Guide.person(zone.Id, "npc")
			if name then
				Toast.show(`Follow the red dot to {name} in {zone.Name}`, "info")
			end
		end
	end })
	Kit.button({ Name = "LaterIsland", Text = "Later", Color = C.Gray, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 55), Size = UDim2.fromOffset(136, 28), TextSize = 13, Depth = 3, Parent = face, Callback = close })
	Kit.tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.shine(face)
	card, IslandCard.Shown = mine, zone.Id
	task.delay(if Combat.Auto then 6 else STAY, function()
		if card == mine then
			close()
		end
	end)
end

-- Đổi sang nhân vật cấp thấp hơn thì thẻ cũ không còn đúng
State.watch({ "Hero" }, function()
	close()
end)

return IslandCard
