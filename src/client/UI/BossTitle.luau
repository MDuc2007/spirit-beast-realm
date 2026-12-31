--[[
	Lớp phủ của màn trùm ra mắt: hai dải đen trên dưới, tên trùm chữ lớn ở phần ba dưới, chạm hoặc bấm phím bất kỳ để bỏ qua.
	Ẩn thanh giao diện trong lúc diễn. Dùng trong Controllers/BossScene.
]]
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local BossTitle = {}
local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left = Enum.TextXAlignment.Left
local BAR = 0.105 -- phần chiều cao màn hình của mỗi dải đen
local KEYS = { [Enum.UserInputType.Keyboard] = true, [Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.Touch] = true }

local open: any = nil

-- Trả về bảng có Name() (hiện tên) và Close(). onSkip gọi nhiều nhất một lần
function BossTitle.show(name: string, sub: string, color: Color3, onSkip: () -> ())
	if open then
		open.Close(true)
	end
	Manager.close(true)
	Manager.Hud.Enabled = false
	local root = new("TextButton", { Name = "BossTitle", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Active = true, Parent = Manager.Scene })
	local bars = {}
	for i = 0, 1 do
		bars[i + 1] = new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0), Color = Color3.fromRGB(8, 6, 16), Parent = root })
		Kit.tween(bars[i + 1], 0.35, { Size = UDim2.fromScale(1, BAR) })
	end
	local plate = new("Frame", { Name = "Plate", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 64, 1 - BAR, -26), Size = UDim2.fromOffset(820, 124), Alpha = 1, Visible = false, Parent = root })
	Manager.autoScale(plate, 0.5, 1.6, 1.25)
	local line = new("Frame", { Name = "Line", Position = UDim2.fromOffset(0, 80), Size = UDim2.fromOffset(0, 5), Color = color, Corner = 3, Parent = plate })
	local title = Kit.text({ Name = "Boss", Display = true, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 76), Text = name, TextSize = 58, TextColor3 = color:Lerp(WHITE, 0.62), TextXAlignment = Left, Parent = plate })
	local under = Kit.text({ Name = "Sub", Position = UDim2.fromOffset(2, 90), Size = UDim2.new(1, 0, 0, 30), Text = sub, TextSize = 22, TextXAlignment = Left, Parent = plate })
	local hint = Kit.text({ Name = "Hint", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -28, 1 - BAR / 2, 0), Size = UDim2.fromOffset(260, 24), Text = if Manager.Touch then "Tap to skip" else "Click to skip", TextSize = 16, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = root })
	hint.TextTransparency = 0.15

	local handle, skipped, closed = {}, false, false
	local shownAt = os.clock()
	local link = UserInputService.InputBegan:Connect(function(input)
		-- bỏ qua phím, cú bấm đánh dở tay lúc vừa bước vào sân
		if KEYS[input.UserInputType] and not skipped and os.clock() - shownAt > 0.8 then
			if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Space and input.KeyCode ~= Enum.KeyCode.Return and input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.E then
				return
			end
			skipped = true
			onSkip()
		end
	end)
	function handle.Name()
		plate.Visible = true
		title.Position, under.Position = UDim2.fromOffset(-900, 0), UDim2.fromOffset(-900, 90)
		Kit.tween(title, 0.45, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
		Kit.tween(line, 0.5, { Size = UDim2.fromOffset(460, 5) }, nil, nil, 0.12)
		Kit.tween(under, 0.4, { Position = UDim2.fromOffset(2, 90) }, nil, nil, 0.14)
	end
	function handle.Close(now: boolean?)
		if closed then
			return
		end
		closed = true
		link:Disconnect()
		if open == handle then
			open = nil
			Manager.Hud.Enabled = true
		end
		if now then
			root:Destroy()
			return
		end
		plate.Visible, hint.Visible, root.Active = false, false, false
		for _, bar in bars do
			Kit.tween(bar, 0.25, { Size = UDim2.fromScale(1, 0) })
		end
		task.delay(0.3, function()
			root:Destroy()
		end)
	end
	open = handle
	return handle
end

return BossTitle
