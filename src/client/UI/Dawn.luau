--[[
	Màn hình tải của bản thường: trời nắng sáng, tia nắng, vầng sáng lớn, đảo bay trôi chậm, biển mây, ba nhân vật khởi đầu đứng trên bệ có vòng phép xoay.
	Logo ở trên, thanh tải mảnh có phần trăm, dòng đang làm gì và mẹo chơi ở dưới. Đóng lại bằng một vầng sáng nở ra.
	Nhân vật dựng sau khung hình đầu để màn hình hiện ngay.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local new = Kit.new
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)
local INK = rgb(38, 18, 78)
local Dawn = {}

local STEPS = { "Waking the spirits", "Raising the islands", "Feeding the pets", "Sharpening the blades", "Opening the gates" }
local TIPS = {
	"Look for the golden  !  to find new quests.",
	"Fishermen on every pier sell rods and buy your catch.",
	"Each island drops its own ore. Use it to craft weapons and armor.",
	"Turn on AUTO to hunt and pick up quests while you relax.",
	"Dash away when a red circle appears under you!",
	"Every hero has its own level and four unique skills.",
	"Some bosses only appear when a storm hits their island.",
	"Unlock an island's gate once, then travel there any time.",
	"Pets boost your damage. Hatch eggs at every island market.",
}
local HEROES = { { "archer", -1 }, { "novice", 0 }, { "wizard", 1 } }

local function dot(parent, x: number, y: number, size: number, color: Color3, alpha: number, z: number?)
	return new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(size, size), Corner = 1, Color = color, Alpha = alpha, ZIndex = z, Parent = parent })
end

-- Đảo bay: mặt cỏ, thân đá thu nhỏ dần, cây tròn hoặc tháp
local function island(parent, wide: number, tint: Color3, far: number, kind: string)
	local function shade(color: Color3): Color3
		return color:Lerp(tint, far)
	end
	local holder = new("Frame", { AnchorPoint = CENTER, Size = UDim2.fromOffset(wide, wide), Alpha = 1, Parent = parent })
	for i, w in { 0.82, 0.6, 0.36, 0.16 } do
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.42 + (i - 1) * 0.105), Size = UDim2.fromScale(w, 0.17), Corner = 0.4, Grad = { shade(rgb(142, 98, 150)):Lerp(shade(rgb(84, 54, 128)), i / 5), shade(rgb(84, 54, 128)), 90 }, Parent = holder })
	end
	if kind == "tower" then
		new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.56, 0.38), Size = UDim2.fromScale(0.15, 0.34), Grad = { shade(rgb(255, 226, 196)), shade(rgb(178, 124, 176)), 0 }, Parent = holder })
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.56, 0.06), Size = UDim2.fromScale(0.16, 0.16), Rotation = 45, Color = shade(rgb(240, 92, 128)), Parent = holder })
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.56, 0.18), Size = UDim2.fromScale(0.05, 0.07), Corner = 1, Color = rgb(255, 236, 140), Parent = holder })
	end
	for _, tree in { { 0.28, 0.24, 0.2 }, { 0.4, 0.28, 0.15 }, { 0.76, 0.27, 0.17 } } do
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(tree[1], tree[2]), Size = UDim2.fromScale(0.03, 0.16), Color = shade(rgb(112, 66, 84)), Parent = holder })
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(tree[1], tree[2]), Size = UDim2.fromScale(tree[3], tree[3]), Corner = 1, Grad = { shade(rgb(255, 190, 210)), shade(rgb(226, 96, 158)), 90 }, Parent = holder })
	end
	new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.96, 0.12), Corner = 1, Grad = { shade(rgb(176, 240, 150)), shade(rgb(66, 176, 122)), 90 }, Parent = holder })
	return holder
end

local function letters(parent, text: string, size: number, y: number, color: Color3, low: Color3, out, back: boolean?)
	for _, letter in Kit.spell(text, size, 1100) do
		local label = Kit.text({
			Display = true, AnchorPoint = CENTER, Position = UDim2.new(0.5, letter.X, 0, y - 40), Size = UDim2.fromOffset(letter.Wide, letter.Size * 1.2), Text = letter.Char, TextSize = letter.Size,
			TextColor3 = color, TextTransparency = 1, Outline = if back then 14 else 7, ZIndex = if back then 8 else 9, Parent = parent,
		})
		if back then
			local stroke = label:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = WHITE
			end
		end
		new("UIGradient", { Color = ColorSequence.new(WHITE, low), Rotation = 90, Parent = label })
		table.insert(out, { Frame = label, X = letter.X, Y = y, Beat = #text * 10 + letter.X / 90 })
	end
end

function Dawn.show(): () -> ()
	local touch = Manager.Touch
	-- Frame thường chứ không dùng CanvasGroup: chữ và nhân vật vẽ thẳng lên màn hình, không qua ảnh trung gian
	local root = new("Frame", { Name = "Loading", Size = UDim2.fromScale(1, 1), Color = WHITE, ZIndex = 50, Active = true, ClipsDescendants = true, Parent = Manager.Top })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(38, 112, 236)), ColorSequenceKeypoint.new(0.4, rgb(84, 186, 255)), ColorSequenceKeypoint.new(0.7, rgb(176, 232, 255)), ColorSequenceKeypoint.new(1, rgb(255, 246, 214)),
	}), Parent = root })

	-- mọi hình nền đặt theo tâm, cùng một tỉ lệ
	local sky = new("Frame", { Name = "Sky", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1280, 720), Alpha = 1, Parent = root })
	Manager.autoScale(sky, 0.4, 2)
	local rng = Random.new(11)
	local stars = {}
	for i = 1, 40 do
		local s = rng:NextInteger(2, 5)
		stars[i] = { dot(sky, rng:NextInteger(-900, 900), rng:NextInteger(-380, -40), s, WHITE, 0.4), rng:NextNumber(0, 6) }
	end
	-- vầng sáng
	local rays = new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, 20), Size = UDim2.fromOffset(10, 10), Alpha = 1, Parent = sky }) -- tia nắng quay chậm sau lưng nhân vật
	for i = 0, 7 do
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1900, if i % 2 == 0 then 74 else 40), Rotation = i * 22.5, Color = rgb(255, 250, 214), Alpha = 0, Grad = { WHITE, WHITE, 0, Alpha = { 0.7, 0.7 } }, Parent = rays })
	end
	for _, ring in { { 660, 0.8 }, { 540, 0.7 }, { 430, 0.5 } } do
		dot(sky, 0, 20, ring[1], rgb(255, 244, 196), ring[2])
	end
	new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, 20), Size = UDim2.fromOffset(340, 340), Corner = 1, Grad = { rgb(255, 255, 240), rgb(255, 226, 130), 90 }, Parent = sky })
	-- đảo bay
	local isles = {}
	for i, info in { { -440, -60, 210, 0.3, "tower" }, { 450, -96, 170, 0.42, "tree" }, { -250, -170, 90, 0.62, "tree" }, { 270, -184, 76, 0.66, "tower" }, { 610, 70, 230, 0.16, "tower" }, { -640, 90, 200, 0.2, "tree" } } do
		isles[i] = { island(sky, info[3], rgb(120, 190, 250), info[4], info[5]), info[1], info[2] }
	end
	-- biển mây: hai lớp trôi ngược chiều
	local clouds = {}
	for layer, info in { { 226, rgb(206, 236, 255), 0.1 }, { 292, WHITE, 0 } } do
		local bank = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, info[1]), Size = UDim2.fromOffset(2600, 600), Alpha = 1, ZIndex = 1 + layer, Parent = sky })
		for x = -7, 7 do
			local s = rng:NextInteger(170, 270)
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, x * 178 + rng:NextInteger(-30, 30), 0, rng:NextInteger(-46, 16)), Size = UDim2.fromOffset(s, s), Corner = 1, Color = info[2], Alpha = info[3], Parent = bank })
		end
		new("Frame", { Position = UDim2.fromOffset(0, 90), Size = UDim2.new(1, 0, 1, 0), Color = info[2], Alpha = info[3], Parent = bank })
		clouds[layer] = bank
	end

	local stage = new("Frame", { Name = "Stage", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1100, 660), Alpha = 1, ZIndex = 5, Parent = root })
	Manager.autoScale(stage, 0.4, 1.6, if touch then 1.06 else nil)
	-- vòng phép xoay sau lưng nhân vật
	local rings = {}
	for i, info in { { 372, 4, 0.25, 12 }, { 300, 2, 0.35, 8 } } do
		local ring = new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, 356), Size = UDim2.fromOffset(info[1], info[1]), Corner = 1, Alpha = 1, Stroke = { info[2], rgb(255, 246, 214), info[3] }, ZIndex = 2, Parent = stage })
		for n = 0, info[4] - 1 do
			local a = n / info[4] * math.pi * 2
			new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 + math.cos(a) * 0.5, 0.5 + math.sin(a) * 0.5), Size = UDim2.fromOffset(if n % 3 == 0 then 17 else 9, if n % 3 == 0 then 17 else 9), Rotation = 45 + math.deg(a), Color = rgb(255, 246, 214), Alpha = 0.1, Parent = ring })
		end
		rings[i] = ring
	end
	-- nhân vật
	local views = {}
	for i, info in HEROES do
		local side = info[2]
		local wide = if side == 0 then 330 else 270
		local z = if side == 0 then 5 else 4
		views[i] = {
			View = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, side * 190, 0, if side == 0 then 540 else 524), Size = UDim2.fromOffset(wide, wide * 1.12), Angle = side * -0.42, ZIndex = z, Parent = stage }),
			Id = info[1], Rim = {} :: { any },
		}
	end
	for i, view in views do -- viền đậm quanh người: bốn bản tối màu đặt lệch ra sau
		view.View.Frame.Ambient, view.View.Frame.LightColor = rgb(214, 212, 226), WHITE
		local place = view.View.Frame.Position
		for n, off in { { -4, 0 }, { 4, 0 }, { 0, -4 }, { 0, 4 } } do
			local rim = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 1), Position = place + UDim2.fromOffset(off[1], off[2]), Size = view.View.Frame.Size, Angle = HEROES[i][2] * -0.42, ZIndex = view.View.Frame.ZIndex, Parent = stage })
			rim.Frame.ImageColor3 = Color3.new(INK.R * 0.6, INK.G * 0.6, INK.B * 0.6)
			rim.Frame.Ambient, rim.Frame.LightColor = WHITE, WHITE
			view.Rim[n] = rim
		end
		view.View.Frame.ZIndex += 2
	end
	task.defer(function() -- dựng nhân vật ở nhịp sau, mỗi nhịp một người
		local ok, Models = pcall(require, ReplicatedStorage.Shared.Models.HeroModels)
		for _, view in views do
			if not ok or not root.Parent then
				return
			end
			pcall(function()
				view.View.show(Models.rig(view.Id))
				for _, rim in view.Rim do
					rim.show(Models.rig(view.Id))
				end
			end)
			task.wait()
		end
	end)

	local logo = {}
	-- lượt đầu: viền trắng to phía sau, lượt sau: mặt chữ
	for pass = 1, 2 do
		letters(stage, "SPIRIT BEAST", 92, 70, rgb(255, 226, 66), rgb(255, 176, 90), logo, pass == 1)
		letters(stage, "REALM", 74, 158, rgb(255, 255, 255), rgb(120, 214, 255), logo, pass == 1)
	end
	for i, item in logo do
		Kit.tween(item.Frame, 0.5, { Position = UDim2.new(0.5, item.X, 0, item.Y), TextTransparency = 0 }, Enum.EasingStyle.Back, nil, 0.05 + (i - 1) % 16 * 0.035)
	end

	-- thanh tải
	local base = new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if touch then -20 else -34), Size = UDim2.fromOffset(660, 88), Alpha = 1, ZIndex = 6, Parent = root })
	Manager.autoScale(base, 0.5, 1.5, if touch then 1.2 else nil)
	new("Frame", { Name = "Plate", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, 52, 1, 24), Corner = 20, Color = rgb(30, 22, 74), Alpha = 0, Stroke = { 4, rgb(255, 214, 84), 0 }, ZIndex = 0, Parent = base })
	local step = Kit.text({ Name = "Step", Size = UDim2.new(1, -80, 0, 24), Text = STEPS[1] .. "...", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = base })
	local percent = Kit.text({ Name = "Percent", Position = UDim2.new(1, -80, 0, 0), Size = UDim2.fromOffset(80, 24), Text = "0%", TextSize = 20, TextColor3 = rgb(255, 226, 110), TextXAlignment = Enum.TextXAlignment.Right, Parent = base })
	local bar = new("Frame", { Position = UDim2.fromOffset(0, 29), Size = UDim2.new(1, 0, 0, 20), Corner = 1, Color = rgb(12, 8, 36), Alpha = 0, Stroke = { 2, WHITE, 0.1 }, Parent = base })
	local fill = new("Frame", { Name = "Fill", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(0, 10, 1, -4), Corner = 1, Grad = { rgb(255, 146, 72), rgb(255, 236, 120), 0 }, Parent = bar })
	new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(20, 20), Corner = 1, Color = rgb(255, 244, 190), Alpha = 0.35, Parent = fill })
	local tip = Kit.text({ Name = "Tip", Position = UDim2.fromOffset(-20, 60), Size = UDim2.new(1, 40, 0, 26), TextSize = 17, TextColor3 = WHITE, Parent = base })

	-- đốm sáng bay lên
	local motes = {}
	for i = 1, 22 do
		motes[i] = { dot(sky, 0, 0, rng:NextInteger(4, 9), if i % 3 == 0 then rgb(170, 236, 255) else rgb(255, 242, 190), 0.2, 4), rng:NextInteger(-560, 560), rng:NextNumber(0, 1), rng:NextNumber(0.1, 0.22) }
	end

	local clock, value, target, shownTip = 0, 0, 0, -1
	local first = rng:NextInteger(1, 100) + math.floor(os.clock() * 7)
	local beat = RunService.RenderStepped:Connect(function(dt)
		clock += dt
		target = math.max(target, 0.94 * (1 - math.exp(-clock * 0.42)))
		value += (target - value) * math.min(1, dt * (if target >= 1 then 14 else 5))
		fill.Size = UDim2.new(value, math.floor(10 * (1 - value)) - 4 * math.floor(value + 0.5), 1, -4)
		percent.Text = `{math.floor(value * 100 + 0.5)}%`
		step.Text = (if target >= 1 then "Ready" else STEPS[math.clamp(1 + math.floor(value * #STEPS), 1, #STEPS)]) .. (if target >= 1 then "!" else string.rep(".", 1 + math.floor(clock * 2.5) % 3))
		local at = math.floor(clock / 4)
		if at ~= shownTip then
			shownTip = at
			tip.Text = "TIP:  " .. TIPS[(first + at) % #TIPS + 1]
			tip.TextTransparency = 1
			Kit.tween(tip, 0.4, { TextTransparency = 0 })
		end
		if clock > 1.4 then
			for i, item in logo do
				item.Frame.Position = UDim2.new(0.5, item.X, 0, item.Y + math.floor(math.sin(clock * 2.2 - item.Beat) * 4 * math.min(1, clock - 1.4) + 0.5))
			end
		end
		for i, isle in isles do
			isle[1].Position = UDim2.new(0.5, isle[2] + math.sin(clock * 0.22 + i) * 14, 0.5, isle[3] + math.sin(clock * 0.8 + i * 1.7) * 7)
		end
		clouds[1].Position = UDim2.new(0.5, math.sin(clock * 0.1) * 90, 0.5, 226)
		clouds[2].Position = UDim2.new(0.5, -math.sin(clock * 0.13) * 110, 0.5, 292)
		rays.Rotation = clock * 5 % 360
		rings[1].Rotation, rings[2].Rotation = clock * 14 % 360, -clock * 22 % 360
		for _, star in stars do
			star[1].BackgroundTransparency = 0.45 + 0.4 * math.sin(clock * 2 + star[2])
		end
		for _, mote in motes do
			local k = (mote[3] + clock * mote[4]) % 1
			mote[1].Position = UDim2.new(0.5, mote[2] + math.sin(clock + mote[3] * 9) * 18, 0.5, 330 - k * 520)
			mote[1].BackgroundTransparency = 1 - math.sin(k * math.pi) * 0.85
		end
	end)

	return function()
		target = 1
		task.delay(0.3, function()
			-- vầng sáng nở ra rồi cả màn tan đi
			local bloom = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), Corner = 1, Color = rgb(255, 250, 226), Alpha = 0.3, ZIndex = 20, Parent = root })
			new("UIAspectRatioConstraint", { Parent = bloom })
			Kit.tween(bloom, 0.45, { Size = UDim2.fromScale(2.6, 2.6), BackgroundTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local cover = new("Frame", { Name = "Cover", Size = UDim2.fromScale(1, 1), Color = rgb(255, 250, 226), Alpha = 1, ZIndex = 21, Parent = root })
			Kit.tween(cover, 0.3, { BackgroundTransparency = 0 }, nil, nil, 0.15)
			task.wait(0.46)
			-- màn sáng đã che kín: dọn cảnh phía sau rồi mới cho màn sáng tan
			beat:Disconnect()
			for _, child in root:GetChildren() do
				if child ~= cover then
					child:Destroy()
				end
			end
			root.BackgroundTransparency = 1
			Kit.tween(cover, 0.5, { BackgroundTransparency = 1 })
			task.wait(0.55)
			root:Destroy()
		end)
	end
end

return Dawn
