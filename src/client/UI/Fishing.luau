--[[
	Câu cá trên màn hình: nút hiện khi đứng sát mép nước (lấy cần ra, rồi ném), và thanh kéo cá khi cá đã cắn.
	Luật một nút: chờ dấu "!", bấm; rồi bấm khi vạch trắng nằm trong vùng xanh. Lúc đó chạm chỗ nào trên màn hình cũng được.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Gather)
local Items = require(Shared.Config.Items)
local Rarities = require(Shared.Config.Rarities)
local Controllers = script.Parent.Parent.Controllers
local Boat = require(Controllers.Boat)
local Effects = require(Controllers.Effects)
local Fishing = require(Controllers.Fishing)
local Sound = require(Controllers.Sound)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)
local Toast = require(script.Parent.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local touch = Manager.Touch
local BLUE = Color3.fromRGB(44, 140, 214)
local LONG = 360 -- bề ngang thanh kéo
local HINT = 5 -- số con đầu tiên còn hiện dòng hướng dẫn
local UI = {}

-- Con cá vừa câu được hiện trên đầu một lúc
local function trophy(info)
	local body = Effects.rootOf(game:GetService("Players").LocalPlayer)
	if not body then
		return
	end
	local item = Items.ById[info.Id]
	local gui = Instance.new("BillboardGui")
	gui.Name = "Catch"
	gui.Size, gui.StudsOffsetWorldSpace, gui.AlwaysOnTop = UDim2.fromOffset(150, 120), Vector3.new(0, 6.5, 0), true
	gui.LightInfluence, gui.Adornee = 0, body
	gui.Parent = body
	local face = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = gui })
	local scale = new("UIScale", { Scale = 0.2, Parent = face })
	Kit.icon({ Id = "item/" .. info.Id, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(84, 84), Parent = face })
	Kit.text({ Position = UDim2.fromOffset(-30, 82), Size = UDim2.new(1, 60, 0, 22), Text = `{info.Size} cm`, TextSize = 19, TextColor3 = Rarities[item.Rarity].Color:Lerp(WHITE, 0.35), Outline = 2.4, Parent = face })
	if info.New or info.Record then
		Kit.text({ Position = UDim2.fromOffset(-30, 102), Size = UDim2.new(1, 60, 0, 18), Text = if info.New then "NEW FISH!" else "NEW RECORD!", TextSize = 15, TextColor3 = C.Gold, Outline = 2.2, Parent = face })
	end
	Kit.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(2.4, gui.Destroy, gui)
end

function UI.start()
	local layer = new("Frame", { Name = "Fishing", Alpha = 1, Parent = Manager.Hud })
	local zoom = Manager.autoScale(layer, 0.5, 1.35, 1.36)
	local function resize()
		layer.Size = UDim2.fromScale(1 / zoom.Scale, 1 / zoom.Scale)
	end
	zoom:GetPropertyChangedSignal("Scale"):Connect(resize)
	resize()

	-- lúc cá cắn và lúc kéo: chạm đâu cũng tính là bấm
	local anywhere = new("TextButton", { Name = "Anywhere", Size = UDim2.fromScale(1, 1), Visible = false, Parent = layer })
	anywhere.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Fishing.press()
		end
	end)
	local button = Kit.button({
		Name = "Fish", Text = "Fish", Pixel = "rod", PixelSize = 36, Left = true, Color = BLUE, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(190, 46), TextSize = 18, Corner = 14, ZIndex = 3, Parent = layer, Callback = Fishing.press,
	})
	button.Root.Visible = false
	Kit.text({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, -1), Size = UDim2.fromOffset(20, 20), Text = "F", TextSize = 14, TextColor3 = C.Gold, ZIndex = 5, Visible = not touch, Parent = button.Face })

	-- thanh kéo
	local panel = Kit.panel({ Name = "Pull", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -10), Size = UDim2.fromOffset(LONG + 40, 84), Visible = false, ZIndex = 4, Parent = button.Root })
	local panelScale = new("UIScale", { Parent = panel })
	local title = Kit.text({ Position = UDim2.fromOffset(20, 7), Size = UDim2.new(1, -110, 0, 22), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local hearts = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 7), Size = UDim2.fromOffset(90, 22), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Parent = panel })
	local track = new("Frame", { Name = "Track", Position = UDim2.fromOffset(20, 36), Size = UDim2.fromOffset(LONG, 30), Corner = 1, Grad = { Color3.fromRGB(24, 62, 112), Color3.fromRGB(16, 38, 78), 90 }, Stroke = { 2.5, C.Ink, 0 }, Parent = panel })
	local green = new("Frame", { Name = "Green", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.3, 1), Corner = 1, Grad = { Color3.fromRGB(146, 250, 128), Color3.fromRGB(46, 196, 92), 90 }, Parent = track })
	new("Frame", { Position = UDim2.new(0, 6, 0.16, 0), Size = UDim2.new(1, -12, 0.22, 0), Color = WHITE, Alpha = 0.55, Corner = 1, Parent = green })
	local needle = new("Frame", { Name = "Needle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(9, 44), Corner = 1, Color = WHITE, Stroke = { 2.5, C.Ink, 0 }, ZIndex = 3, Parent = track })

	local shown = false
	local function refresh()
		local state, stage = Fishing.State, Fishing.Stage
		local on = Fishing.Near or state ~= "idle"
		local boat = Boat.Role ~= nil
		-- đang có nút thuyền thì nằm ngay trên nó
		button.Root.Position = UDim2.new(0.5, if touch then -30 else 0, 1, (if touch then -58 else -140) - (if boat then 54 else 0))
		if on ~= shown then
			shown = on
			button.Root.Visible = on
			if on then
				Kit.bump(button.Scale, 1.2)
			end
		end
		if state == "idle" then
			button.set(if Fishing.Equipped then "Cast" else "Equip rod", if Fishing.Equipped then C.Green else BLUE)
		elseif state == "wait" then
			button.set("Waiting...", C.Gray)
		else
			button.set(if state == "bite" then "PULL!" else "NOW!", if state == "bite" then C.Red else C.Green)
			Kit.bump(button.Scale, 1.25)
		end
		anywhere.Visible = state == "bite" or state == "pull"
		if stage then
			local rarity = Rarities[stage.Rarity]
			title.Text = `{rarity.Name} bite!  {stage.Total - stage.Left + 1}/{stage.Total}`
			title.TextColor3 = rarity.Color:Lerp(WHITE, 0.3)
			hearts.Text = ("❤️"):rep(Config.Fishing.Misses - stage.Misses)
			green.Position, green.Size = UDim2.fromScale(stage.Center, 0.5), UDim2.fromScale(stage.Width, 1)
		end
		if panel.Visible ~= (stage ~= nil) then
			panel.Visible = stage ~= nil
			panelScale.Scale = 0.7
			Kit.tween(panelScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	Fishing.Changed:Connect(refresh)
	Boat.Changed:Connect(refresh)
	Fishing.Pulled:Connect(function(hit: boolean)
		needle.BackgroundColor3 = if hit then Color3.fromRGB(255, 236, 110) else Color3.fromRGB(255, 86, 86)
		task.delay(0.22, function()
			needle.BackgroundColor3 = WHITE
		end)
	end)
	RunService.RenderStepped:Connect(function()
		local stage = Fishing.Stage
		if stage then
			needle.Position = UDim2.fromScale(Config.needle(stage.Stopped or os.clock() - stage.Began, stage.Period), 0.5)
		end
	end)

	local seen, taught = 0, false
	Fishing.Changed:Connect(function()
		if Fishing.State == "wait" and not taught and seen < HINT then
			taught = true
			Toast.show(if touch then "Tap when the bobber goes under, then tap in the green zone" else "Press F when the bobber goes under, then press F in the green zone", "info")
		end
	end)
	Fishing.Result:Connect(function(info)
		if info.State == "caught" then
			seen += 1
			local item = Items.ById[info.Id]
			trophy(info)
			Toast.show(`{item.Icon} {item.Name}  {info.Size} cm{if info.Count > 1 then "  x" .. info.Count .. " Trophy size!" else ""}`, "loot:" .. item.Rarity)
			Sound.play(if Rarities[item.Rarity].Rank >= 4 then "level" else "coin")
		elseif info.State == "escaped" then
			Toast.show("The fish got away", "error")
		elseif info.State == "scared" then
			Toast.show("Too early! The fish got scared", "error")
		else
			Toast.show(info.Text, "error")
		end
	end)
	refresh()
end

return UI
