--[[
	Chấm đỏ theo dấu mục tiêu: nằm ngay trên đầu NPC, quái, trùm, cổng, khu chợ... và nhìn xuyên được mọi vật che.
	Mục tiêu ngoài màn hình (hoặc nằm dưới một nút của HUD) thì chấm bám ở mép, mũi nhọn nhỏ quanh chấm chỉ về phía đó.
	Xa: chấm kèm quãng đường. Dưới NAMED: thêm tên. Dưới NEAR: chấm thu nhỏ, dưới chân mục tiêu có vòng đỏ nhạt.
	NPC đang chờ giao nhiệm vụ cốt truyện có dấu riêng: chấm vàng chữ "!", luôn hiện kể cả khi tắt Guide hoặc đang theo dấu thứ khác.
	Mục tiêu do Guide.Mark, Guide.Call (dò mỗi 0,4 giây) hoặc phòng kế tiếp trong phụ bản (Rooms.point) quyết định; ở đây chỉ vẽ theo từng khung hình.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Controllers = script.Parent.Parent.Controllers
local Effects = require(Controllers.Effects)
local Guide = require(Controllers.Guide)
local Rooms = require(Controllers.Rooms)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local Tracker = {}
local new = Kit.new
local rgb = Color3.fromRGB
local V2, V3 = Vector2.new, Vector3.new
local WHITE = Color3.new(1, 1, 1)
local CENTER = V2(0.5, 0.5)
local RED, GOLD = rgb(255, 48, 62), rgb(255, 188, 32)
local INK = rgb(40, 8, 24)
local NEAR, NAMED = 12, 45 -- stud
local touch = Manager.Touch
local player = Players.LocalPlayer

-- ===== Chỗ các nút và thông báo đang chiếm =====
local taken: { { number } } = {} -- { trái, trên, phải, dưới } theo toạ độ của khung `sheet`
local function collect(node: Instance, origin: Vector2, screen: Vector2, depth: number)
	for _, item in node:GetChildren() do
		if not item:IsA("GuiObject") or not item.Visible then
			continue
		end
		local size = item.AbsoluteSize
		local solid = size.X > 3 and size.Y > 3 and (item:IsA("GuiButton") or item.BackgroundTransparency < 0.95 or item:IsA("TextLabel") and item.Text ~= "")
		if solid and size.X * size.Y < screen.X * screen.Y * 0.35 then
			local at = item.AbsolutePosition - origin
			table.insert(taken, { at.X, at.Y, at.X + size.X, at.Y + size.Y })
		elseif depth < 4 then
			collect(item, origin, screen, depth + 1)
		end
	end
end

-- Đẩy điểm p ra khỏi các ô đang bị chiếm, theo hướng về giữa màn hình
local function clear(p: Vector2, middle: Vector2, unit: number): Vector2
	local side, over, under = 24 * unit, 20 * unit, 36 * unit -- nửa bề ngang của chấm, phần trên, phần dưới (có dòng chữ)
	for _ = 1, 5 do
		local moved = false
		for _, box in taken do
			local l, t, r, b = box[1] - side, box[2] - under, box[3] + side, box[4] + over
			if p.X > l and p.X < r and p.Y > t and p.Y < b then
				local d = middle - p
				if d.Magnitude < 1 or middle.X > l and middle.X < r and middle.Y > t and middle.Y < b then
					continue
				end
				local kx = if d.X > 0 then (r - p.X) / d.X elseif d.X < 0 then (l - p.X) / d.X else math.huge
				local ky = if d.Y > 0 then (b - p.Y) / d.Y elseif d.Y < 0 then (t - p.Y) / d.Y else math.huge
				p += d * math.min(1, math.min(kx, ky) + 0.002)
				moved = true
			end
		end
		if not moved then
			break
		end
	end
	return p
end

-- ===== Hình =====
local function layer(): Frame
	local gui = new("ScreenGui", { Name = "Tracker", DisplayOrder = 0, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })
	local sheet = new("Frame", { Name = "Sheet", Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = gui })
	return sheet
end
local function build(sheet: Frame, quest: boolean)
	local tint = if quest then GOLD else RED
	local hub = new("Frame", { Name = if quest then "Quest" else "Dot", ZIndex = if quest then 1 else 2, AnchorPoint = CENTER, Size = UDim2.fromOffset(10, 10), Alpha = 1, Visible = false, Parent = sheet })
	local size = new("UIScale", { Parent = hub })
	local function disc(name: string, px: number, color: Color3, alpha: number, z: number)
		return new("Frame", { Name = name, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px, px), Color = color, Alpha = alpha, Corner = 1, ZIndex = z, Parent = hub })
	end
	local wave = disc("Pulse", 24, tint, 0.5, 1)
	-- mũi nhọn: một góc vuông bo nhẹ thò ra khỏi vành trắng, quay quanh chấm
	local turn = new("Frame", { Name = "Chevron", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(62, 62), Alpha = 1, ZIndex = 2, Parent = hub })
	new("Frame", { Name = "Rim", AnchorPoint = CENTER, Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(20, 20), Rotation = 45, Color = WHITE, Corner = 3, Parent = turn })
	new("Frame", { Name = "Tip", AnchorPoint = CENTER, Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(13, 13), Rotation = 45, Color = tint, Corner = 2, ZIndex = 2, Parent = turn })
	disc("Shade", 30, INK, 0.62, 3)
	disc("Rim", 27, WHITE, 0, 4)
	local core = disc("Core", 20, WHITE, 0, 5)
	new("UIGradient", { Color = if quest then ColorSequence.new(rgb(255, 222, 84), rgb(255, 156, 16)) else ColorSequence.new(rgb(255, 92, 92), rgb(226, 20, 44)), Rotation = 90, Parent = core })
	if quest then
		Kit.text({ Name = "Bang", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 24), Text = "!", TextSize = 22, Outline = 2, ZIndex = 6, Parent = hub })
	end
	local label = Kit.text({ Name = "Label", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 17), Size = UDim2.fromOffset(300, 20), TextSize = 16, Outline = 1.8, ZIndex = 6, Parent = hub })
	return { Tint = tint, Quest = quest, Hub = hub, Scale = size, Pulse = wave, Chevron = turn, Label = label }
end

-- Vòng đỏ nhạt dưới chân mục tiêu
local function foot(tint: Color3)
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = "TrackRing", true, false, false, false, false
	part.Transparency, part.Size = 1, V3(8, 0.05, 8)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.AlwaysOnTop, gui.LightInfluence, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Top, true, 0, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24
	gui.MaxDistance = 120
	gui.Parent = part
	local outer = new("Frame", { Name = "Soft", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -24, 1, -24), Color = tint, Alpha = 0.9, Corner = 1, Stroke = { 10, tint, 0.72 }, Parent = gui })
	local inner = new("Frame", { Name = "Line", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -28, 1, -28), Alpha = 1, Corner = 1, Stroke = { 4, tint:Lerp(WHITE, 0.35), 0.2 }, ZIndex = 2, Parent = gui })
	local strokes = { outer:FindFirstChildOfClass("UIStroke") :: UIStroke, inner:FindFirstChildOfClass("UIStroke") :: UIStroke }
	return function(at: Vector3?, radius: number, power: number)
		part.Parent = if at and power > 0.02 then Workspace else nil
		if at then
			part.Size = V3(radius * 2, 0.05, radius * 2)
			part.CFrame = CFrame.new(at + V3(0, 0.25, 0))
			outer.BackgroundTransparency = 1 - 0.1 * power
			strokes[1].Transparency, strokes[2].Transparency = 1 - 0.28 * power, 1 - 0.8 * power
		end
	end
end

-- Đang theo dấu gì: hai dấu { Point, Lift, Radius, Name, View?, Boat? } hoặc nil, dấu đỏ rồi tới dấu "!" vàng
local function aim(root: BasePart?): (any, any)
	if not root or not Manager.Hud.Enabled or player:GetAttribute("Afk") then
		return nil, nil
	end
	local room, lift = Rooms.point(root)
	if room then
		return { Key = "room", Point = room, Lift = lift, Radius = 5, Name = "Next room" }, nil
	elseif Rooms.Inside then
		return nil, nil
	end
	local mark = if Guide.Enabled then Guide.Mark else nil
	if mark and mark.Quest then
		return nil, mark
	end
	-- phải đi thuyền tới NPC thì chấm đỏ đã dẫn ra bến cảng
	return mark, if mark and mark.Boat and not Guide.Track then nil else Guide.Call
end

-- Một dấu bám theo mục tiêu; trả về hàm vẽ mỗi khung hình
local function follower(sheet: Frame, quest: boolean)
	local ui, ring = build(sheet, quest), foot(if quest then GOLD else RED)
	local close = false
	local shown, slip = V2(0, 0), V2(0, 0) -- chỗ đang vẽ, độ lệch còn phải trượt nốt
	local lastWant: Vector2? = nil
	local power, grow, lit = 0, 1, 0
	local text = ""
	return ui.Hub, function(dt: number, mark: any, root: BasePart?, screen: Vector2, unit: number)
		local camera = Workspace.CurrentCamera
		local show = mark ~= nil and Manager.Current == nil
		power = math.clamp(power + (if show then dt else -dt) * 6, 0, 1)
		if not mark or not root or power <= 0 then
			ui.Hub.Visible = false
			ring(nil, 0, 0)
			lit, lastWant = 0, nil
			if not mark then
				power = 0
			end
			return
		end
		local now = os.clock()

		-- mục tiêu trong thế giới
		local feet = if mark.View then mark.View.CFrame.Position else mark.Point
		local away = ((feet - root.Position) * V3(1, 0, 1)).Magnitude
		local near = away < (if close then NEAR + 3 else NEAR) and math.abs(feet.Y - root.Position.Y) < 30
		close = near
		local point = feet + V3(0, mark.Lift, 0)

		-- chiếu lên màn hình; ở sau lưng thì lật lại cho đúng phía
		local seen = camera:WorldToViewportPoint(point)
		local middle = screen / 2
		-- nhấc chấm lên để dòng quãng đường nằm trên bảng tên của quái và NPC chứ không đè lên
		local real = V2(seen.X, seen.Y - (10 + 26 * math.clamp(grow * 2 - 1, 0, 1)) * unit)
		if seen.Z <= 0 then
			local d = middle - real
			d = if d.Magnitude < 1 then V2(0, 1) else d
			real = middle + V2(d.X, math.max(math.abs(d.Y), math.abs(d.X) * 0.35)).Unit * (screen.X + screen.Y)
		end
		local pad = V2(38, 34) * unit
		local low, high = V2(pad.X, pad.Y + 12 * unit), screen - V2(pad.X, pad.Y + 20 * unit)
		local want = real
		if real.X < low.X or real.X > high.X or real.Y < low.Y or real.Y > high.Y then
			-- cắt tia từ giữa màn hình tới mục tiêu với khung an toàn
			local d = real - middle
			local k = math.min(
				if d.X > 0 then (high.X - middle.X) / d.X elseif d.X < 0 then (low.X - middle.X) / d.X else math.huge,
				if d.Y > 0 then (high.Y - middle.Y) / d.Y elseif d.Y < 0 then (low.Y - middle.Y) / d.Y else math.huge
			)
			want = middle + d * math.min(1, k)
		end
		want = clear(want, middle, unit)

		-- nhảy chỗ (đổi mục tiêu, rời mép, né nút) thì trượt tới; còn lại bám sát từng khung hình
		if not lastWant then
			slip = V2(0, 0)
		elseif (want - lastWant).Magnitude > 46 * unit then
			slip = shown - want
		end
		lastWant = want
		slip *= math.exp(-dt * 11)
		shown = want + slip
		ui.Hub.Position = UDim2.fromScale(shown.X / screen.X, shown.Y / screen.Y)

		-- mũi nhọn chỉ hiện khi chấm không nằm đúng chỗ mục tiêu
		local gap = real - shown
		local off = gap.Magnitude > 26 * unit
		ui.Chevron.Visible = off
		if off then
			ui.Chevron.Rotation = math.deg(math.atan2(gap.Y, gap.X))
		end
		local small = near and not off
		grow += ((if small then 0.5 else 1) - grow) * math.min(1, dt * 9)
		ui.Scale.Scale = unit * grow * (0.5 + 0.5 * power)
		local beat = now * 0.9 % 1
		ui.Pulse.Size = UDim2.fromOffset(24 + 34 * beat, 24 + 34 * beat)
		ui.Pulse.BackgroundTransparency = 0.45 + 0.55 * beat
		local line = if small then "" else (if mark.Boat then "⛵ " else "") .. (if mark.Name and (away < NAMED or mark.Named) then mark.Name .. "  " elseif quest then "New quest  " else "") .. math.floor(away) .. "m"
		if line ~= text then
			text = line
			ui.Label.Text = line
		end
		-- sát mép trái, phải thì chữ lùi vào trong cho khỏi bị cắt
		local half = utf8.len(line) :: number * 4.4 * unit
		ui.Label.Position = UDim2.new(0.5, math.floor((math.max(0, half + 6 - shown.X) - math.max(0, shown.X + half + 6 - screen.X)) / unit), 0.5, 17)
		ui.Hub.Visible = true

		lit += ((if near then 1 else 0) - lit) * math.min(1, dt * 6)
		ring(feet, mark.Radius, lit * (0.8 + 0.2 * math.sin(now * 4)))
		-- dấu vẽ sau tự tránh dấu này
		table.insert(taken, { shown.X - 20 * unit, shown.Y - 20 * unit, shown.X + 20 * unit, shown.Y + 30 * unit, Mark = true } :: any)
	end
end

function Tracker.start()
	local sheet = layer()
	local dot, drawDot = follower(sheet, false)
	local bang, drawBang = follower(sheet, true)
	Tracker.Dot, Tracker.Quest = dot, bang
	local scanned = 0
	RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.1)
		local root = Effects.rootOf(player)
		local mark, call = aim(root)
		local screen = Workspace.CurrentCamera.ViewportSize
		local unit = math.clamp(Manager.Scale * (if touch then 1.5 else 1), 0.7, 1.3)
		for i = #taken, 1, -1 do -- chỗ của hai dấu ở khung hình trước
			if (taken[i] :: any).Mark then
				table.remove(taken, i)
			end
		end
		local now = os.clock()
		if (mark or call) and now - scanned > 0.35 then
			scanned = now
			table.clear(taken)
			local origin = sheet.AbsolutePosition
			collect(Manager.Hud, origin, screen, 0)
			local lane = Manager.Top:FindFirstChild("Lane")
			if lane then
				collect(lane, origin, screen, 0)
			end
		end
		drawDot(dt, mark, root, screen, unit)
		drawBang(dt, call, root, screen, unit)
	end)
end

return Tracker
