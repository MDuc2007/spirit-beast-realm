-- Tấm phủ chuyển cảnh: bản thường là các vòng tròn đậm dần loang từ giữa ra, bản pixel là các ô vuông lớn dần, che kín màn hình rồi thu lại. Dùng khi dịch chuyển và khi đổi nhân vật.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Look = require(ReplicatedStorage.Shared.Look)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local new = Kit.new
local Wipe = {}
local COLS, ROWS = 12, 7
local WHITE = Color3.new(1, 1, 1)

-- note: dòng nhỏ dưới tên. Trả về hàm mở màn hình ra lại.
function Wipe.cover(name: string, color: Color3, note: string?): () -> ()
	local root = new("Frame", { Name = "Travel", Size = UDim2.fromScale(1, 1), Alpha = 1, Active = true, ZIndex = 40, Parent = Manager.Top })
	local cells = {}
	local discs = {}
	if not Look.Pixel then
		for i, tone in { 0.1, 0.35, 0.62 } do
			local disc = new("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(), Corner = 1, Color = color:Lerp(Kit.Colors.Ink, tone), ZIndex = i, Parent = root })
			new("UIAspectRatioConstraint", { AspectRatio = 1, AspectType = Enum.AspectType.ScaleWithParentSize, DominantAxis = Enum.DominantAxis.Width, Parent = disc })
			discs[i] = disc
			Kit.tween(disc, 0.3, { Size = UDim2.fromScale(1.7, 1.7) }, Enum.EasingStyle.Quad, nil, (i - 1) * 0.05)
		end
	end
	for row = 0, if Look.Pixel then ROWS - 1 else -1 do
		for col = 0, COLS - 1 do
			local d = math.max(math.abs(col - (COLS - 1) / 2) / COLS, math.abs(row - (ROWS - 1) / 2) / ROWS) * 2
			local tone = if (row + col) % 2 == 0 then 0.55 else 0.68
			local cell = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale((col + 0.5) / COLS, (row + 0.5) / ROWS), Size = UDim2.new(), Color = color:Lerp(Kit.Colors.Ink, tone), Parent = root,
			})
			table.insert(cells, { cell, d })
			Kit.tween(cell, 0.22, { Size = UDim2.new(1 / COLS, 2, 1 / ROWS, 2) }, Enum.EasingStyle.Quad, nil, d * 0.16)
		end
	end
	local texts = { Kit.text({ Display = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if note then 0.46 else 0.5), Size = UDim2.fromScale(0.9, 0.1), Text = name:upper(), TextSize = if Manager.Touch then 20 else 32, TextColor3 = color:Lerp(WHITE, 0.5), TextTransparency = 1, ZIndex = 41, Parent = root }) }
	if note then
		table.insert(texts, Kit.text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.9, 0.08), Text = note, TextSize = if Manager.Touch then 16 else 22, TextTransparency = 1, ZIndex = 41, Parent = root }))
	end
	for _, text in texts do
		Kit.tween(text, 0.2, { TextTransparency = 0 }, nil, nil, 0.2)
	end
	return function()
		for _, text in texts do
			Kit.tween(text, 0.15, { TextTransparency = 1 })
		end
		for _, item in cells do
			Kit.tween(item[1], 0.24, { Size = UDim2.new() }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, item[2] * 0.18)
		end
		for i, disc in discs do
			Kit.tween(disc, 0.3, { Size = UDim2.new() }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (3 - i) * 0.05)
		end
		task.delay(0.5, root.Destroy, root)
	end
end

return Wipe
