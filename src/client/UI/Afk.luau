-- Màn hình chế độ AFK: ẩn HUD thường, camera lượn quanh nhân vật đang thiền, đếm thưởng từng phút, nút Menu và nút thoát.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Controllers = script.Parent.Parent.Controllers
local Ambience = require(Controllers.Ambience)
local Sound = require(Controllers.Sound)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)
local Toast = require(script.Parent.Toast)

local new, C = Kit.new, Kit.Colors
local player = Players.LocalPlayer
local V, CF = Vector3.new, CFrame.new
local TINT = Color3.fromRGB(150, 130, 255)

local Afk = { Active = false }

-- ===== Màn che lúc dịch chuyển =====
local veil = new("Frame", { Name = "Veil", Size = UDim2.fromScale(1, 1), Color = Color3.fromRGB(20, 14, 48), Alpha = 1, Active = true, Visible = false, ZIndex = 40, Parent = Manager.Top })
local veilIcon = Kit.icon({ Id = "afk", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(110, 110), ZIndex = 41, Parent = veil })
local veilText = Kit.text({ Display = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(600, 30), TextSize = 16, ZIndex = 41, Parent = veil })
local veilId = 0
local function cover(text: string)
	veilId += 1
	local id = veilId
	veilText.Text = text
	veil.Visible, veilText.Visible, veilIcon.Frame.Visible = true, true, true
	Kit.tween(veil, 0.25, { BackgroundTransparency = 0 })
	-- phòng khi máy chủ không trả lời
	task.delay(12, function()
		if veilId == id then
			Afk.uncover()
		end
	end)
end
function Afk.uncover()
	veilId += 1
	local id = veilId
	veilText.Visible, veilIcon.Frame.Visible = false, false
	Kit.tween(veil, 0.6, { BackgroundTransparency = 1 })
	task.delay(0.6, function()
		if veilId == id then
			veil.Visible = false
		end
	end)
end

local waiting = false
-- Vào hoặc ra khu AFK. Gọi từ Menu, bảng chế độ chơi và nút thoát
function Afk.toggle()
	if waiting then
		return
	end
	waiting = true
	Manager.close()
	cover(if Afk.Active then "Waking up..." else "Drifting to the AFK Realm...")
	Sound.play("open", 0.7)
	local ok, message = Net.call("AfkToggle")
	waiting = false
	if not ok then
		Afk.uncover()
		Toast.result(ok, message)
	end
end

function Afk.start()
	-- nền chuyển màu trên và dưới, chừa giữa cho cảnh 3D
	local shade = new("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), Alpha = 1, Visible = false, Parent = Manager.Scene })
	for i = 0, 1 do
		new("Frame", {
			AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, if i == 0 then 0.24 else 0.42), Color = Color3.fromRGB(18, 10, 48),
			Grad = { Color3.new(1, 1, 1), Color3.new(1, 1, 1), 90, Alpha = if i == 0 then { 0.2, 1 } else { 1, 0.12 } }, Parent = shade,
		})
	end
	local layer = new("Frame", { Name = "Layer", Alpha = 1, Parent = shade })
	local scale = Manager.autoScale(layer, 0.5, 1.35, 1.36)
	local function resize()
		layer.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	end
	scale:GetPropertyChangedSignal("Scale"):Connect(resize)
	resize()

	local function center(props)
		props.AnchorPoint = Vector2.new(0.5, 0)
		props.Parent = layer
		return Kit.text(props)
	end
	center({ Display = true, Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(500, 28), Text = "AFK REALM", TextSize = 24, TextColor3 = Color3.fromRGB(222, 212, 255) })
	local clock = center({ Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(500, 26), TextSize = 19, TextColor3 = C.Muted })

	local box = Kit.panel({ Name = "Afk", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if Manager.Touch then -14 else -26), Size = UDim2.fromOffset(560, 164), Alpha = 0.2, Corner = 14, Stroke = { 2.5, TINT, 0.3 }, Parent = layer })
	local chips = {}
	for i, item in { { "Coins", "coin", Color3.fromRGB(255, 228, 140) }, { "Xp", "stats", Color3.fromRGB(240, 180, 255) }, { "Gems", "gem", Color3.fromRGB(170, 232, 255) }, { "Stones", "gear", Color3.fromRGB(160, 240, 230) } } do
		local chip = Kit.inset({ Position = UDim2.fromOffset(14 + (i - 1) * 134, 12), Size = UDim2.fromOffset(130, 42), Corner = 9, Parent = box })
		Kit.icon({ Id = item[2], Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(36, 36), Parent = chip })
		local label = Kit.text({ Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0), Text = "+0", TextSize = 18, TextColor3 = item[3], Parent = chip })
		chips[item[1]] = { Label = label, Scale = new("UIScale", { Parent = label }) }
	end
	local bar = Kit.bar({ Position = UDim2.fromOffset(14, 64), Size = UDim2.new(1, -28, 0, 26), A = TINT, B = C.Cyan, TextSize = 15, Parent = box })
	Kit.button({ Text = "Menu", Pixel = "menu", Color = C.Purple, Position = UDim2.fromOffset(14, 102), Size = UDim2.fromOffset(200, 50), TextSize = 19, Parent = box, Callback = function()
		Manager.toggle("Menu")
	end })
	Kit.button({ Name = "Leave", Text = "Leave AFK", Color = C.Red, Position = UDim2.fromOffset(226, 102), Size = UDim2.new(1, -240, 0, 50), TextSize = 19, Parent = box, Callback = function()
		task.spawn(Afk.toggle)
	end })

	local last: any, nextAt, began = nil, 0, 0
	local function pop(text: string)
		local label = Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(540, 34), Text = text, TextSize = 25, TextColor3 = C.Gold, Parent = box })
		Kit.bump(new("UIScale", { Parent = label }), 0.4)
		Kit.tween(label, 1.6, { Position = UDim2.new(0.5, 0, 0, -66) })
		Kit.tween(label, 0.5, { TextTransparency = 1 }, nil, nil, 1.3)
		task.delay(2, label.Destroy, label)
	end
	local function show(state)
		for key, chip in chips do
			chip.Label.Text = "+" .. Format.number(state[key] or 0)
			if last and (state[key] or 0) > (last[key] or 0) then
				Kit.bump(chip.Scale, 1.3)
			end
		end
		if last and state.Minutes > last.Minutes then
			Sound.play("coin", 0.9)
			local text = `+{Format.number(state.Coins - last.Coins)} 🪙   +{Format.number(state.Xp - last.Xp)} XP`
			pop(if state.Gems > last.Gems then text .. `   +{state.Gems - last.Gems} 💎` else text)
		end
		last = table.clone(state)
	end

	local function begin()
		Afk.Active = true
		began = os.clock()
		Manager.Hud.Enabled = false
		shade.Visible = true
		Ambience.scene("dream")
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		box.Position = UDim2.new(0.5, 0, 1, 200)
		Kit.tween(box, 0.6, { Position = UDim2.new(0.5, 0, 1, if Manager.Touch then -14 else -26) }, Enum.EasingStyle.Back, nil, 0.5)
		Afk.uncover()
	end
	local function finish()
		Afk.Active = false
		last = nil
		cover("Waking up...")
		-- máy chủ gỡ thuộc tính Afk khi đã đưa nhân vật về chỗ cũ
		local limit = os.clock() + 8
		while player:GetAttribute("Afk") and os.clock() < limit do
			task.wait(0.1)
		end
		if Afk.Active then
			return -- vừa vào lại
		end
		shade.Visible = false
		Manager.Hud.Enabled = true
		Ambience.scene(nil)
		local camera = Workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
		Afk.uncover()
	end
	Net.on("Afk", function(state)
		if state then
			nextAt = os.clock() + 60
			show(state)
			if not Afk.Active then
				begin()
			end
		elseif Afk.Active then
			task.spawn(finish)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not Afk.Active then
			return
		end
		local now = os.clock()
		local left = math.max(0, nextAt - now)
		bar.set(1 - left / 60, `Next reward in {math.ceil(left)}s`)
		clock.Text = "Resting for " .. Format.time(now - began)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			-- lắc qua lại trước mặt nhân vật, có cây mơ làm nền
			local t = now - began
			local angle, far = math.sin(t * 0.09) * 0.9, 14 + math.sin(t * 0.13) * 2.5
			local eye = root.CFrame * CF(math.sin(angle) * far, 1.6 + math.sin(t * 0.17) * 1.4, -math.cos(angle) * far)
			Workspace.CurrentCamera.CFrame = CFrame.lookAt(eye.Position, root.Position - V(0, 1.3, 0))
		end
	end)

	-- báo server cho vào lại trước khi Roblox ngắt kết nối vì không thao tác
	player.Idled:Connect(function(time)
		if Afk.Active and time > 1080 then
			Net.call("AfkRejoin")
		end
	end)
end

return Afk
