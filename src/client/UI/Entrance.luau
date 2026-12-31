--[[
	Màn ra mắt toàn màn hình khi quay trúng nhân vật, pet hoặc trang bị hiếm:
	dải màu chéo quét vào -> bóng đen hiện dần, hạt theo hệ nguyên tố bay lên -> chớp sáng, lộ mặt, rung hình ->
	tên rơi từng chữ, sao hiếm nảy ra, hệ và danh hiệu trượt vào. Chạm để qua nhanh.
	Tướng Legendary, Mythic có phim riêng ở UI/Legends, không dùng màn chung này.
]]
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Controllers = script.Parent.Parent.Controllers
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Themes = require(Controllers.Themes)
local Burst = require(script.Parent.Burst)
local Cinema = require(script.Parent.Cinema)
local Kit = require(script.Parent.Kit)
local Legends = require(script.Parent.Legends)
local Manager = require(script.Parent.Manager)

local Entrance = {}
local new, C = Kit.new, Kit.Colors
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local CENTER = Vector2.new(0.5, 0.5)
local Back, Quart = Enum.EasingStyle.Back, Enum.EasingStyle.Quart
local Left = Enum.TextXAlignment.Left

local function rnd(a: number, b: number): number
	return a + math.random() * (b - a)
end

-- Hạt nền của từng hệ, tính theo tỉ lệ màn hình mỗi giây. X, Y = chỗ sinh; VX, VY = vận tốc; W, H = kích thước pixel
local MOTES: { [string]: () -> any } = {
	Fire = function()
		local s = rnd(8, 20)
		return { X = rnd(0, 1), Y = 1.05, VX = rnd(-0.05, 0.05), VY = rnd(-0.9, -0.4), W = s, H = s }
	end,
	Ice = function()
		local s = rnd(7, 16)
		return { X = rnd(0, 1), Y = -0.05, VX = rnd(-0.12, 0.02), VY = rnd(0.25, 0.6), W = s, H = s, Spin = 90 }
	end,
	Nature = function()
		return { X = rnd(-0.1, 1), Y = -0.05, VX = rnd(0.05, 0.25), VY = rnd(0.2, 0.5), W = rnd(12, 22), H = rnd(7, 11), Spin = rnd(-220, 220) }
	end,
	Earth = function()
		local s = rnd(12, 30)
		return { X = rnd(0, 1), Y = 1.05, VX = 0, VY = rnd(-0.5, -0.25), W = s, H = s, Spin = rnd(-60, 60) }
	end,
	Wind = function()
		return { X = -0.1, Y = rnd(0, 1), VX = rnd(1.2, 2.2), VY = rnd(-0.06, 0.06), W = rnd(50, 150), H = rnd(4, 8) }
	end,
	Light = function()
		return { X = rnd(0, 1), Y = 1.05, VX = 0, VY = rnd(-0.8, -0.4), W = rnd(4, 7), H = rnd(30, 90) }
	end,
	Dark = function()
		-- hút từ rìa vào giữa
		local a, s = rnd(0, math.pi * 2), rnd(8, 20)
		local x, y = 0.5 + math.cos(a) * 0.75, 0.46 + math.sin(a) * 0.75
		return { X = x, Y = y, VX = (0.5 - x) * 0.8, VY = (0.46 - y) * 0.8, W = s, H = s, Life = 1.15 }
	end,
	Neutral = function()
		local s = rnd(6, 14)
		return { X = rnd(0, 1), Y = 1.05, VX = 0, VY = rnd(-0.5, -0.2), W = s, H = s }
	end,
}

--[[
	info: { Id?, Name, Title (dòng phụ), Rank, Color (màu độ hiếm), Rarity (chữ), Element?, Rig (hàm dựng mô hình), Note?,
	  Short? (quay nhiều lượt: phim riêng rút gọn), Stopped? (hàm: bên ngoài muốn dừng ngay) }
	Chạy xong mới trả về. Trả về true nếu người chơi bấm SKIP để bỏ hết các màn sau.
]]
function Entrance.play(parent: GuiObject, info): boolean
	local act = if info.Id then Legends[info.Id] else nil
	if act then
		return Cinema.play(parent, info, act, info.Short, info.Stopped)
	end
	local grand = info.Rank >= 5
	local theme = Themes.of(info.Element or "Neutral", if info.Element then nil else info.Color)
	local colors, main = theme.Colors, theme.Color
	local skip, skipAll = false, false

	local root = new("Frame", { Name = "Entrance", Size = UDim2.fromScale(1, 1), Color = Color3.fromRGB(8, 5, 24), Alpha = 1, ClipsDescendants = true, Active = true, ZIndex = 30, Parent = parent })
	Kit.tween(root, 0.18, { BackgroundTransparency = 0 })
	local shaker = new("Frame", { Name = "Shaker", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = root })

	-- dải màu chéo
	local bands = {}
	local count = if grand then 7 else 5
	for i = 1, count do
		local y = (i - 0.5) / count
		local side = if i % 2 == 0 then 1 else -1
		local color = main:Lerp(if i % 2 == 0 then info.Color else Color3.fromRGB(14, 8, 40), if i % 2 == 0 then 0.5 else 0.62)
		local band = new("Frame", { Name = "Band", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 + side * 2, y), Size = UDim2.fromScale(1.7, 1.35 / count), Rotation = -14, Color = color, Parent = shaker })
		new("UIGradient", { Color = ColorSequence.new(WHITE, Color3.fromRGB(120, 110, 150)), Parent = band })
		Kit.tween(band, 0.42, { Position = UDim2.fromScale(0.5, y) }, Quart, nil, i * 0.035)
		bands[i] = { Frame = band, Side = side, Y = y }
	end
	Sound.play("open", 0.6)

	-- khung thiết kế 1280x720 ở giữa
	local stage = new("Frame", { Name = "Stage", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1280, 720), Alpha = 1, Parent = shaker })
	Manager.autoScale(stage, 0.4, 1.6)
	local halo = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(120, 120), Corner = 1, Color = main:Lerp(WHITE, 0.3), Alpha = 0.7, Parent = stage })
	-- tia sáng xoay sau lưng, bật lên khi lộ mặt
	local rays = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(10, 10), Alpha = 1, Visible = false, Parent = stage })
	local rayScale = new("UIScale", { Scale = 0.2, Parent = rays })
	for i = 0, 7 do
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(if i % 2 == 0 then 70 else 28, 1700), Rotation = i * 22.5, Color = if i % 2 == 0 then info.Color else WHITE, Alpha = if i % 2 == 0 then 0.72 else 0.84, Parent = rays })
	end
	local view = Kit.viewport({ AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(600, 600), Sway = 0.22, ZIndex = 4, Parent = stage })
	view.show(info.Rig(), 1.08)
	-- dấu của hệ hiện mờ sau lưng tướng Epic, lớn dần khi lộ mặt
	local crestScale: UIScale? = nil
	if info.Element then
		local crest = new("CanvasGroup", { Name = "Crest", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.43), Size = UDim2.fromOffset(560, 560), Alpha = 1, GroupTransparency = 0.62, ZIndex = 2, Parent = stage })
		crestScale = new("UIScale", { Scale = 0, Parent = crest })
		Kit.element({ Id = info.Element, Pixels = 500, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Parent = crest })
	end
	view.Frame.ImageColor3 = BLACK
	view.Frame.ImageTransparency = 1
	local zoom = new("UIScale", { Scale = 1.5, Parent = view.Frame })
	Kit.tween(view.Frame, 0.3, { ImageTransparency = 0 }, nil, nil, 0.25)
	Kit.tween(zoom, if grand then 1.3 else 0.75, { Scale = 0.94 }, Quart, nil, 0.2)
	Kit.tween(halo, if grand then 1.3 else 0.75, { Size = UDim2.fromOffset(520, 520), BackgroundTransparency = 0.45 }, nil, nil, 0.2)

	-- hạt nền + rung hình
	local motes, acc, shake = {}, 0, 0
	local make = MOTES[theme.Element] or MOTES.Neutral
	local loop = RunService.RenderStepped:Connect(function(dt)
		rays.Rotation += dt * 22
		acc += dt * (if grand then 46 else 26)
		while acc >= 1 do
			acc -= 1
			if #motes < 90 then
				local p = make()
				p.Life = p.Life or 2.6
				p.Frame = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(p.X, p.Y), Size = UDim2.fromOffset(p.W, p.H), Color = colors[math.random(#colors)], Alpha = 0.15, Corner = if Cinema.Smooth then 1 else nil, ZIndex = 3, Parent = root })
				table.insert(motes, p)
			end
		end
		for i = #motes, 1, -1 do
			local p = motes[i]
			p.Life -= dt
			if p.Life <= 0 or p.Y < -0.2 or p.Y > 1.2 or p.X > 1.3 then
				p.Frame:Destroy()
				table.remove(motes, i)
			else
				p.X += p.VX * dt
				p.Y += p.VY * dt
				p.Frame.Position = UDim2.fromScale(p.X, p.Y)
				if p.Spin then
					p.Frame.Rotation += p.Spin * dt
				end
			end
		end
		shake *= math.max(0, 1 - dt * 6)
		shaker.Position = UDim2.new(0.5, rnd(-1, 1) * shake, 0.5, rnd(-1, 1) * shake)
	end)
	local input = UserInputService.InputBegan:Connect(function(object)
		if object.UserInputType == Enum.UserInputType.MouseButton1 or object.UserInputType == Enum.UserInputType.Touch or object.KeyCode == Enum.KeyCode.ButtonA then
			skip = true
		end
	end)
	Kit.button({ Name = "Skip", Text = "SKIP »", Color = C.Base, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 46), Size = UDim2.fromOffset(120, 40), TextSize = 16, ZIndex = 12, Parent = root, Callback = function()
		skip, skipAll = true, true
	end })
	local function hold(seconds: number)
		local limit = os.clock() + seconds
		while os.clock() < limit and not skip and not (info.Stopped and info.Stopped()) do
			task.wait()
		end
	end

	-- nhịp tim: vòng sáng dồn dập trong lúc còn là bóng đen
	for i = 1, if grand then 3 else 1 do
		hold(0.38)
		if not skip then
			Burst.ring(stage, UDim2.fromScale(0.5, 0.45), 380 + i * 120, main:Lerp(WHITE, 0.4), 0.5, 7)
			Sound.play("pop", 0.55 + i * 0.12)
		end
	end
	hold(0.22)

	-- LỘ MẶT
	skip = false
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), Color = info.Color:Lerp(WHITE, 0.6), Alpha = 0.3, ZIndex = 20, Parent = root })
	Kit.tween(flash, 0.55, { BackgroundTransparency = 1 })
	view.Frame.ImageColor3, view.Frame.ImageTransparency = WHITE, 0
	zoom.Scale = 1.22
	Kit.tween(zoom, 0.5, { Scale = 1 }, Back)
	rays.Visible = true
	if crestScale then
		Kit.tween(crestScale, 0.6, { Scale = 1 }, Back)
	end
	Kit.tween(rayScale, 0.5, { Scale = 1 }, Back)
	if State.Data == nil or State.Data.Settings.Shake then
		shake = if grand then 26 else 12
	end
	Sound.play("boom", if grand then 0.9 else 1.2)
	Sound.play("reveal", if grand then 0.85 else 1)
	local at = UDim2.fromScale(0.5, 0.45)
	Burst.ring(stage, at, 900, WHITE, 0.6, 16)
	Burst.ring(stage, at, 700, info.Color, 0.6, 12, 0.08)
	Burst.run(Burst.confetti(stage, { info.Color, colors[1], colors[#colors // 2 + 1], WHITE }, if grand then 80 else 36, at, 1.2))

	-- tên rơi từng chữ
	local name = string.upper(info.Name)
	local plate = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.new(1.6, 0, 0, 0), Color = Color3.fromRGB(10, 6, 28), Alpha = 0.18, ZIndex = 6, Parent = stage })
	Kit.tween(plate, 0.25, { Size = UDim2.new(1.6, 0, 0, 132) }, Back)
	for i = 0, 1 do
		new("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.new(1, 0, 0, 5), Color = info.Color, ZIndex = 7, Parent = plate })
	end
	for i, letter in Kit.spell(name, 54, 1040) do
		local label = Kit.text({
			Display = true, AnchorPoint = CENTER, Position = UDim2.new(0.5, letter.X, 0.835, -120), Size = UDim2.fromOffset(letter.Wide, letter.Size), Text = letter.Char, TextSize = letter.Size, TextTransparency = 1, TextColor3 = info.Color:Lerp(WHITE, if i % 2 == 0 then 0.35 else 0.55), ZIndex = 9, Parent = stage,
		})
		Kit.tween(label, 0.28, { Position = UDim2.new(0.5, letter.X, 0.835, 0), TextTransparency = 0 }, Back, nil, 0.1 + i * 0.028)
	end
	-- sao theo độ hiếm
	for i = 1, info.Rank do
		local star = Kit.icon({ Id = "gacha", Tint = info.Color, AnchorPoint = CENTER, Position = UDim2.new(0.5, (i - (info.Rank + 1) / 2) * 46, 0.755, 0), Size = UDim2.fromOffset(46, 46), ZIndex = 9, Parent = stage })
		local pop = new("UIScale", { Scale = 0, Parent = star.Frame })
		Kit.tween(pop, 0.3, { Scale = 1 }, Back, nil, 0.3 + i * 0.07)
	end
	-- độ hiếm, danh hiệu, hệ
	local line = new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(1.3, 0, 0.912, 0), Size = UDim2.fromOffset(900, 34), Alpha = 1, ZIndex = 9, Parent = stage })
	Kit.list(line, "x", 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	if info.Element then
		Kit.element({ Id = info.Element, Pixels = 32, LayoutOrder = 1, ZIndex = 9, Parent = line })
	end
	for i, text in { string.upper(info.Rarity), info.Title } do
		new("UITextSizeConstraint", { MaxTextSize = 22, Parent = Kit.text({
			Size = UDim2.fromOffset((utf8.len(text) or 8) * (if i == 1 then 13 else 11) + 14, 32), Text = text, TextSize = 21, TextColor3 = if i == 1 then info.Color:Lerp(WHITE, 0.25) else WHITE, TextXAlignment = Left, LayoutOrder = i + 1, ZIndex = 9, Parent = line,
		}) })
	end
	Kit.tween(line, 0.4, { Position = UDim2.fromScale(0.5, 0.912) }, Quart, nil, 0.4)
	if info.Note and info.Note ~= "" then
		local note = Kit.text({ AnchorPoint = CENTER, Position = UDim2.new(0.5, 330, 0.22, 0), Size = UDim2.fromOffset(260, 50), Text = info.Note, TextSize = 34, TextColor3 = C.Gold, Rotation = 10, ZIndex = 10, Parent = stage })
		local pop = new("UIScale", { Scale = 0, Parent = note })
		Kit.tween(pop, 0.35, { Scale = 1 }, Back, nil, 0.65)
	end
	if grand then
		task.delay(0.55, Sound.play, "level", 0.9)
	end
	hold(if grand then 3 else 1.7)

	-- dải màu quét ra
	input:Disconnect()
	for i, band in bands do
		Kit.tween(band.Frame, 0.26, { Position = UDim2.fromScale(0.5 - band.Side * 2, band.Y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, i * 0.015)
	end
	Kit.tween(root, 0.3, { BackgroundTransparency = 1 })
	Kit.tween(zoom, 0.24, { Scale = 0 }, Back, Enum.EasingDirection.In)
	task.wait(0.28)
	loop:Disconnect()
	root:Destroy()
	return skipAll
end

return Entrance
