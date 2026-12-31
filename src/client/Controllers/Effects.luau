-- Hiệu ứng chung: rung và giật camera, số sát thương, đồng vàng, vệt chém từng kiểu đánh, bụi chân, bóng mờ, lên cấp.
-- Mảnh ghép lấy từ Pixels, Shapes, Themes. Hình của từng chiêu nằm ở SkillFx.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Craft = require(Shared.Config.Craft)
local Format = require(Shared.Format)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Look = require(Shared.Look)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Styles = require(Shared.Config.Styles)
local Motion = require(script.Parent.Motion)
local Pixels = require(script.Parent.Pixels)
local Projectiles = require(script.Parent.Projectiles)
local Shapes = require(script.Parent.Shapes)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Telegraphs = require(script.Parent.Telegraphs)
local Themes = require(script.Parent.Themes)

local Effects = {
	Swung = Signal.new(), -- (player, nhịp): ai đó vừa ra đòn
	LeveledUp = Signal.new(), -- (player)
	-- EnemyRenderer gắn vào: đổi mã quái thành vị trí ngực của nó
	Find = nil :: ((number) -> Vector3?)?,
}
local localPlayer = Players.LocalPlayer

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, rad = Color3.fromRGB, math.rad
local rnd, spawn = Pixels.rnd, Pixels.spawn
local WHITE = Color3.new(1, 1, 1)
local TEXT = if Look.Pixel then 1 else 1.7 -- phông thường nhỏ hơn phông pixel ở cùng TextSize

local function tween(object, time: number, props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local t = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
Effects.tween = tween

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
Effects.rootOf = rootOf

local function feetOf(root: BasePart): Vector3
	return root.Position - V(0, 2.9, 0)
end

-- ===== Camera =====
-- Chỉ dời và lăn camera, không đổi hướng nhìn: hướng nhìn được script camera của Roblox đọc lại ở khung sau.
local shake, kick = 0, 0
local function allowed(): boolean
	return not State.Data or State.Data.Settings.Shake
end
function Effects.shake(amount: number)
	if allowed() then
		shake = math.max(shake, amount)
	end
end
-- Cả màn hình chớp đỏ khi mình trúng đòn nặng
local wound: ColorCorrectionEffect?
function Effects.pain()
	local effect = wound
	if not effect then
		effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "PainFlash"
		effect.Parent = Lighting
		wound = effect
	end
	effect.TintColor = if allowed() then rgb(255, 150, 150) else rgb(255, 205, 205)
	TweenService:Create(effect, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { TintColor = WHITE }):Play()
end
-- Giật nhẹ về phía trước khi đòn trúng
function Effects.kick(amount: number)
	if allowed() then
		kick = math.max(kick, amount)
	end
end
-- Đẩy ống kính (âm = áp sát). Combat tự kéo FieldOfView về mức thường
function Effects.push(amount: number)
	if allowed() then
		Workspace.CurrentCamera.FieldOfView += amount
	end
end
RunService:BindToRenderStep("GameShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if shake > 0.01 or kick > 0.01 then
		local camera = Workspace.CurrentCamera
		local s = shake * 0.22
		camera.CFrame *= CF((math.random() - 0.5) * s, (math.random() - 0.5) * s, -kick * 0.5) * A(0, 0, (math.random() - 0.5) * shake * 0.03)
		shake *= math.max(0, 1 - dt * 9)
		kick *= math.max(0, 1 - dt * 14)
	end
end)

-- ===== Số sát thương =====
-- relation: 1 = khắc hệ (to, cam, kèm chữ), -1 = bị kháng (xám, nhỏ)
local weakAt, shown = 0, 0
local function billboard(position: Vector3, text: string, color: Color3, size: number, rise: number, life: number)
	if shown >= 36 then
		return -- đánh diện rộng: quá nhiều số thì bỏ bớt
	end
	shown += 1
	local anchor = Instance.new("Attachment")
	anchor.Name = "Number"
	anchor.Parent = Workspace.Terrain
	anchor.WorldPosition = position
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(340, 60)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	gui.Adornee = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Look.Damage
	label.Text = text
	label.TextColor3 = color
	label.TextSize = math.floor(size * TEXT)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = if size > 20 then 3.5 else 2.5
	stroke.LineJoinMode = if Look.Pixel then Enum.LineJoinMode.Miter else Enum.LineJoinMode.Round
	stroke.Color = rgb(30, 16, 40)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = label
	label.Parent = gui
	gui.Parent = anchor
	tween(scale, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(gui, life, { StudsOffset = V(0, rise, 0) })
	task.delay(life * 0.55, function()
		tween(label, life * 0.4, { TextTransparency = 1 })
		tween(stroke, life * 0.4, { Transparency = 1 })
	end)
	task.delay(life, function()
		shown -= 1
		anchor:Destroy()
	end)
end

function Effects.number(position: Vector3, text: string, color: Color3, big: boolean?, relation: number?)
	if not Pixels.near(position, 170) then
		return
	end
	local at = position + V(rnd(-1.5, 1.5), rnd(1, 2), rnd(-1.5, 1.5))
	local size = if big then 26 else 16
	if relation == 1 then
		size, color = size + 5, if big then rgb(255, 170, 40) else rgb(255, 214, 96)
		local now = os.clock()
		if now - weakAt > 0.7 then
			weakAt = now
			billboard(at + V(0, 2.6, 0), "WEAK SPOT!", rgb(255, 120, 60), 12, 3.5, 0.8)
		end
	elseif relation == -1 then
		size, color = size - 3, rgb(168, 170, 186)
	end
	billboard(at, text, color, size, 4.5, 0.85)
end

-- Dòng chữ trên đầu người chơi. big: tên chiêu cuối, lên cấp; bình thường: tên chiêu, nhỏ và tắt nhanh
function Effects.shout(player: Player, text: string, color: Color3, big: boolean?)
	local root = rootOf(player)
	if root and Pixels.near(root.Position, 170) then
		billboard(root.Position + V(0, if big then 6.5 else 5, 0), text, color:Lerp(WHITE, 0.25), if big then 24 else 11, if big then 3 else 1.8, if big then 1.7 else 0.9)
	end
end

-- ===== Đồng vàng và kim cương bay về người chơi =====
-- pieces: { màu, cỡ, nghiêng } của từng mảnh, theo thứ tự bay về
local function scatter(position: Vector3, pieces: { { any } })
	local ground = Themes.ground(position.X, position.Z, position.Y - 2) + 0.4
	for i, piece in pieces do
		local vel, pos = V(rnd(-11, 11), rnd(18, 28), rnd(-11, 11)), position
		local color, tilt = piece[1], piece[3]
		local phase, wait = rnd(0, 6), 0.55 + i * 0.03
		spawn({
			Pos = position, Life = 3, Size = piece[2], Shape = piece[4], Colors = { color }, Hold = 1,
			Fn = function(p, _, dt)
				local root = rootOf(localPlayer)
				if p.T < wait or not root then
					vel -= V(0, 70 * dt, 0)
					pos += vel * dt
					if pos.Y < ground then
						pos = V(pos.X, ground, pos.Z)
						vel = V(vel.X * 0.5, math.abs(vel.Y) * 0.45, vel.Z * 0.5)
					end
				else
					pos = pos:Lerp(root.Position, math.min(1, dt * (6 + (p.T - wait) * 26)))
					if (pos - root.Position).Magnitude < 2.2 then
						p.Life = 0 -- nhặt được: kết thúc sớm
						Sound.play("coin")
						spawn({ Pos = pos, Size = 0.8, Life = 0.16, Color = color })
					end
				end
				-- bản pixel: xoay từng nấc 45 độ
				local spin = (p.T * 9 + phase) * 1.3
				local turn = (if Look.Pixel then math.floor(spin) else spin) * math.pi / 4
				return CF(pos) * A(0, turn, tilt)
			end,
		})
	end
end
local COIN, SHARD, LUMP = if Look.Pixel then V(0.95, 0.95, 0.25) else V(0.22, 1.05, 1.05), -- bản thường là đĩa tròn
	 V(0.75, 0.75, 0.75), V(1.15, 0.95, 1.05)
local function treasure(position: Vector3, coins: number, gems: number)
	local pieces = {}
	for _ = 1, math.clamp(math.floor(3 + math.log10(coins + 1) * 1.6), 3, 10) do
		table.insert(pieces, { rgb(255, 208, 60), COIN, 0, if Look.Pixel then nil else "Cylinder" })
	end
	for _ = 1, math.min(gems, 4) do
		table.insert(pieces, { rgb(110, 230, 255), SHARD, 0.6 })
	end
	scatter(position, pieces)
end
-- Quặng và đá quý rơi từ quái: cục đá màu của vùng bay về người chơi, tên và số lượng nổi lên
local function ores(position: Vector3, zoneId: string, ore: number, gem: number)
	local pieces = {}
	for i, entry in { { Craft.ore(zoneId), ore, LUMP }, { Craft.gem(zoneId), gem, SHARD } } do
		local item, count = Items.ById[entry[1]], entry[2]
		for _ = 1, math.min(count, 5) do
			table.insert(pieces, { item.Color, entry[3], if i == 1 then 0.3 else 0.8 })
		end
		if count > 0 then
			task.delay(0.35, Effects.number, position + V(0, 3 + i * 1.4, 0), `+{count} {item.Name}`, item.Color:Lerp(WHITE, 0.3))
		end
	end
	scatter(position, pieces)
end

-- ===== Mảnh dùng lại nhiều nơi =====
-- Tia lửa khi trúng đòn. small: chỉ vài mảnh văng (đánh trúng quá nhiều quái cùng lúc)
function Effects.hit(position: Vector3, color: Color3, big: boolean?, dir: Vector3?, small: boolean?)
	if not Pixels.near(position, 170) then
		return
	elseif small then
		Pixels.burst(position, color, 3, { Speed = 20, Dir = dir, Life = 0.36, Size = 0.5, Up = 0.4 })
		return
	end
	local h, sat, v = color:ToHSV()
	local t = { Light = color:Lerp(WHITE, 0.65), Color = color, Deep = Color3.fromHSV(h, math.min(1, sat * 1.4 + 0.1), v * 0.45), Ink = rgb(24, 12, 34) }
	Shapes.flare(t, position, if big then 6 else 3.6, { Life = if big then 0.2 else 0.15, Turn = rnd(0, 1.5) })
	Shapes.puffs(t, position, if big then 2.8 else 1.6, if big then 4 else 2, { Life = 0.3 })
	Shapes.sparks(t, position, if big then 6 else 3, { Speed = if big then 38 else 26, Dir = dir, Life = 0.34, Size = if big then 0.9 else 0.65 })
end

-- Bụi khối dưới chân: nhảy, đáp đất, lướt
function Effects.dust(position: Vector3, power: number, color: Color3?)
	Pixels.ring(position + V(0, 0.3, 0), 2 + power * 3.2, color or rgb(226, 232, 244), { Count = 6 + power * 5, Size = V(0.9, 0.9, 0.9) * (0.7 + power * 0.4), Life = 0.32, Lift = 0.5, From = 0.35 })
end

-- Đám mây khối dưới chân khi nhảy đôi
function Effects.puff(position: Vector3)
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		local dir = V(math.cos(a), 0, math.sin(a))
		spawn({
			Pos = position + dir * 0.8, Vel = dir * rnd(7, 11) + V(0, rnd(-4, 0), 0), Drag = 3, Size = rnd(0.9, 1.6), Life = rnd(0.35, 0.5), Colors = { WHITE, rgb(214, 238, 255) }, Hold = 0.35,
		})
	end
end

-- Bóng mờ: chụp các bộ phận chính thành khối một màu
local LIMBS = { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
function Effects.ghost(character: Model, color: Color3, life: number?, offset: CFrame?, full: boolean?)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not Pixels.near(root.Position, 170) then
		return
	end
	local pivot = root.CFrame
	for i, name in LIMBS do
		local part = character:FindFirstChild(name) :: BasePart?
		if part and (full or i % 2 == 0 or i < 4) then
			local cf = if offset then offset * (pivot:Inverse() * part.CFrame) else part.CFrame
			spawn({ CF = cf, Size = part.Size * 1.02, Life = life or 0.3, Alpha = 0.18, Colors = { color:Lerp(WHITE, 0.4), color }, Hold = 0.75, End = 0.6, Fade = true })
		end
	end
end

-- Một mô hình vỡ thành khối đúng màu của nó
function Effects.shatter(model: Model, center: Vector3, count: number, power: number, floor: number?)
	if not Pixels.near(center, 200) then
		return
	end
	local parts = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 0.9 then
			table.insert(parts, part)
		end
	end
	local n = math.min(#parts, Pixels.amount(count))
	local stride = #parts / math.max(1, n)
	for i = 1, n do
		local part = parts[math.clamp(math.floor((i - rnd(0, 1)) * stride) + 1, 1, #parts)] :: BasePart
		local out = part.Position - center
		out = if out.Magnitude > 0.1 then out.Unit else V(0, 1, 0)
		local side = math.clamp((part.Size.X * part.Size.Y * part.Size.Z) ^ (1 / 3), 0.5, 0.9 + power * 0.5)
		spawn({
			CF = part.CFrame, Vel = (out + V(rnd(-0.4, 0.4), rnd(0.5, 1.3), rnd(-0.4, 0.4))) * 15 * power, Gravity = 60, Drag = 0.4, Floor = floor, Bounce = 0.4,
			Spin = V(rnd(-7, 7), rnd(-7, 7), 0), Size = side, Life = rnd(0.6, 1.1), Colors = { WHITE, part.Color, part.Color:Lerp(rgb(26, 16, 44), 0.35) }, Hold = 0.6, Matte = part.Material ~= Enum.Material.Neon,
		})
	end
end

-- Giữ lại cho nơi khác gọi: vòng sóng khối trên mặt đất
function Effects.ring(position: Vector3, radius: number, color: Color3, time: number)
	Pixels.ring(position + V(0, 0.4, 0), radius, color, { Life = time, Size = V(1.8, 1.6, 0.9) })
	Pixels.ring(position + V(0, 0.2, 0), radius * 0.72, WHITE, { Life = time * 0.7, Size = V(1.1, 0.5, 0.5), Offset = 0.5, Flat = true })
end

-- ===== Vệt chém =====
--[[
	Cung lưỡi liềm: base nhìn về -Z, quét từ góc From tới To (độ, dương = bên trái).
	Mỗi đoạn hiện lần lượt theo Sweep giây; bề ngang to ở giữa, nhọn dần về hai đầu.
]]
local function arc(base: CFrame, o)
	local n = Pixels.amount(o.Count or 10)
	local from, to = rad(o.From), rad(o.To)
	local r = o.Radius
	local length = math.abs(to - from) * (r + o.Width * 0.4) / n * 1.14
	for i = 1, n do
		local t = (i - 0.5) / n
		local a = from + (to - from) * t
		local width = o.Width * math.max(0.12, math.sin(math.pi * (0.04 + t * 0.92))) ^ 0.8
		-- mép ngoài giữ nguyên bán kính, chỉ mép trong hẹp lại
		local z = -r - (o.Width - width) * 0.5
		spawn({
			CF = base * A(0, a, 0) * CF(0, 0, z), To = base * A(0, a, 0) * CF(0, 0, z - (o.Push or 1.2)), Size = V(length, o.Thick or 0.6, width),
			Life = (o.Life or 0.2) * 1.45, Delay = (o.Delay or 0) + (o.Sweep or 0.07) * t, Colors = o.Colors, Alpha = o.Alpha, Hold = 0.5, End = 0.12,
		})
	end
end
Effects.arc = arc

-- Vệt chém mềm nhiều lớp (xem Shapes.stroke): đuôi mảnh, đầu dày, lưỡi trắng
local function slash(base: CFrame, theme, o)
	Shapes.stroke(theme, {
		CF = base, Radius = o.Radius, From = o.From, To = o.To, Width = o.Width * 1.25, Life = (o.Life or 0.2) * 1.4, Sweep = o.Sweep or 0.07, Delay = o.Delay, Lite = o.Lite, Sparks = o.Sparks or 3,
	})
end
Effects.slash = slash

-- Vệt đâm thẳng: lưỡi giáo ánh sáng phóng ra, vòng khí bung ở đầu mũi
local function thrust(base: CFrame, theme, length: number, width: number, delay: number?)
	local from = base * CF(0, 0, -length * 0.4)
	Shapes.group(theme, Shapes.lens(0.09), { CF = from, To = base * CF(0, 0, -length * 0.62), Scale = length * 0.98, Life = 0.3, Delay = delay, Grow = 0.2, Hold = 0.4 })
	Shapes.ray(theme, base.Position, (base * CF(0, 0, -length)).Position, { Width = width * 0.8, Life = 0.3, Delay = delay, Extend = 0.05, Lite = true })
	Shapes.loop(theme, { CF = base * CF(0, 0, -length * 0.7) * A(math.pi / 2, 0, 0), Radius = width * 1.4, From = 0.2, Width = 0.4, Life = 0.28, Delay = (delay or 0) + 0.04, Core = true, Lite = true })
	Shapes.flare(theme, (base * CF(0, 0, -length)).Position, width * 1.9, { Delay = (delay or 0) + 0.06, Life = 0.18 })
end

local Swings = {}
-- base = thân người nhìn thẳng, feet = điểm dưới chân, last = nhịp cuối
function Swings.sword(base, theme, step, feet)
	if step == 3 then
		slash(base * A(0, 0, rad(84)), theme, { Radius = 8, From = -110, To = 72, Width = 3, Count = 14, Life = 0.26, Sweep = 0.09 })
		Themes.motes(theme, feet + base.LookVector * 7, 3, 6, { Delay = 0.1 })
		Shapes.shock(theme, feet + base.LookVector * 7, 8, feet.Y, { Life = 0.4, Delay = 0.1, Count = 12, Height = 1.8 })
	else
		local s = if step == 1 then 1 else -1
		slash(base * A(0, 0, rad(24 * s)), theme, { Radius = 7, From = -90 * s, To = 90 * s, Width = 2, Count = 11 })
	end
end
function Swings.samurai(base, theme, step, feet)
	if step == 4 then
		-- lướt chém: một đường dài xuyên qua, gió cuốn hai bên
		slash(base * A(0, 0, rad(-6)), theme, { Radius = 9.5, From = 100, To = -110, Width = 2, Count = 15, Life = 0.28, Sweep = 0.07 })
		for i = -1, 1 do
			spawn({ CF = base * CF(i * 1.4, i * 0.5, 3), To = base * CF(i * 1.4, i * 0.5, -9), Size = V(0.3, 0.3, 10), Life = 0.24, Colors = { WHITE, theme.Color }, Hold = 0.5 })
		end
		Themes.motes(theme, feet, 4, 8)
	else
		local tilt, from, to = -8, 104, -104 -- rút kiếm từ hông trái
		if step == 2 then
			tilt, from, to = 16, -98, 98
		elseif step == 3 then
			tilt, from, to = 70, 80, -96
		end
		slash(base * A(0, 0, rad(tilt)), theme, { Radius = 8, From = from, To = to, Width = 1.3, Count = 13, Life = 0.2, Sweep = 0.05 })
	end
end
function Swings.dual(base, theme, step, feet)
	if step == 5 then
		for s = -1, 1, 2 do
			slash(base * A(0, 0, rad(46 * s)), theme, { Radius = 6.8, From = -84 * s, To = 84 * s, Width = 2.1, Count = 10, Life = 0.24, Sweep = 0.06 })
		end
		Themes.motes(theme, feet + base.LookVector * 5, 2.5, 7, { Delay = 0.08 })
	else
		local s = if step % 2 == 1 then 1 else -1
		local tilt = if step < 3 then 30 * s else -38 * s
		slash(base * A(0, 0, rad(tilt)), theme, { Radius = 5.8, From = -74 * s, To = 78 * s, Width = 1.5, Count = 8, Life = 0.15, Sweep = 0.04 })
	end
end
function Swings.brawler(base, theme, step, feet)
	if step == 3 then
		slash(base * CF(0, -0.6, 0), theme, { Radius = 8, From = -180, To = 180, Width = 2.4, Count = 18, Life = 0.28, Sweep = 0.26, Thick = 0.4 })
		task.delay(0.42, function()
			Shapes.scorch(theme, feet, 6, 0.7, feet.Y)
			Shapes.shock(theme, feet, 13, feet.Y, { Life = 0.5, Height = 2.8 })
			Themes.spikes(theme, feet, 7, 7, 3.6, 0.04, feet.Y)
			Pixels.burst(feet, theme.Color, 6, { Colors = theme.Colors, Speed = 22, Up = 1.2, Floor = feet.Y })
		end)
	elseif step == 1 then
		slash(base * A(0, 0, rad(78)), theme, { Radius = 7.4, From = -120, To = 74, Width = 2.6, Count = 12, Life = 0.26, Sweep = 0.12, Delay = 0.12, Thick = 0.5 })
		Pixels.burst(feet + base.LookVector * 7, theme.Color, 6, { Colors = theme.Colors, Speed = 16, Up = 1.4, Floor = feet.Y, Delay = 0.22 })
	else
		slash(base * A(0, 0, rad(-10)), theme, { Radius = 7.6, From = 120, To = -140, Width = 2.5, Count = 14, Life = 0.26, Sweep = 0.12, Delay = 0.1, Thick = 0.5 })
	end
end
function Swings.lancer(base, theme, step, feet)
	thrust(base * CF(if step == 1 then 0.5 elseif step == 2 then -0.4 else 0, 0.3, 0), theme, if step == 3 then 24 else 18, if step == 3 then 2.6 else 1.5, 0.06)
	if step == 3 then
		thrust(base * CF(0, 0.3, 0) * A(0, 0, 1.57), theme, 20, 2.2, 0.1)
		Themes.motes(theme, feet + base.LookVector * 12, 4, 7, { Delay = 0.1 })
	end
end
function Swings.dancer(base, theme, step, feet)
	local s = if step % 2 == 1 then -1 else 1
	local turns = if step == 4 then 2 else 1
	for i = 1, turns do
		slash(base * CF(0, (i - 1) * 1.6 - 0.2, 0) * A(rad(rnd(-10, 10)), 0, rad(12 * s)), theme, {
			Radius = if step == 4 then 6 + i * 1.6 else 6, From = -20, To = -20 + 350 * s, Width = 1.4, Count = 16, Life = 0.24, Sweep = 0.2, Delay = (i - 1) * 0.14, Push = 0.8,
		})
	end
	Themes.motes(theme, feet + V(0, 1, 0), 5, if step == 4 then 12 else 5, { Over = 0.2 })
end
function Swings.reaper(base, theme, step, feet)
	if step == 3 then
		slash(base * A(0, 0, rad(62)), theme, { Radius = 9, From = -130, To = 86, Width = 3, Count = 16, Life = 0.32, Sweep = 0.12, Delay = 0.1, Thick = 0.35 })
		for i = 1, 4 do
			local at = feet + base.LookVector * (3 + i * 2.6)
			Themes.spike(theme, V(at.X, Themes.ground(at.X, at.Z, feet.Y), at.Z), 3.4 + i * 0.6, 0.2 + i * 0.04)
		end
	else
		local s = if step == 1 then 1 else -1
		slash(base * CF(0, -1, 0) * A(0, 0, rad(7 * s)), theme, { Radius = 9.4, From = -122 * s, To = 122 * s, Width = 2.1, Count = 16, Life = 0.27, Sweep = 0.1, Delay = 0.06, Thick = 0.3 })
	end
	Pixels.gather(base.Position, 6, theme.Color, 4, 0.3, { Colors = theme.Colors })
end
function Swings.caster(base, theme, step)
	-- vòng phép trước lòng bàn tay
	local at = base * CF(if step == 1 then 0.6 elseif step == 2 then -0.6 else 0, 0.4, -3)
	Shapes.group(theme, Shapes.mark(theme.Element), { CF = at * A(math.pi / 2, 0, 0), Scale = if step == 3 then 2.8 else 1.7, Life = 0.34, Grow = 0.3, Hold = 0.6, Spin = V(0, 8, 0), Flash = true })
end
function Swings.archer(base, theme, step)
	-- dây cung bật: tia loé và vòng khí trước mũi tên, nhịp cuối thêm hai vạch gió
	local last = step == 4
	local at = base * CF(0.8, 0.6, -3.2)
	Shapes.flare(theme, at.Position, if last then 3.6 else 2.2, { Life = 0.16 })
	Shapes.loop(theme, { CF = at * CF(0, 0, -1) * A(math.pi / 2, 0, 0), Radius = if last then 2.8 else 1.6, From = 0.2, Width = 0.35, Life = 0.26, Core = true, Lite = true })
	if last then
		for s = -1, 1, 2 do
			Shapes.group(theme, Shapes.lens(0.11), { CF = at * CF(s * 0.9, 0, 0), To = at * CF(s * 1.6, 0, -9), Scale = 8, Life = 0.28, Grow = 0.2, Hold = 0.5 })
		end
	end
end
function Swings.commander(base, theme, step)
	Shapes.group(theme, Shapes.mark(theme.Element), { CF = base * CF(0, 0.6, -2.6) * A(math.pi / 2, 0, 0), Scale = if step == 3 then 2.6 else 1.5, Life = 0.32, Grow = 0.3, Hold = 0.6, Spin = V(0, 7, 0), Flash = true })
end

-- Màu đòn của một người chơi theo nhân vật đang dùng
local themes = {}
function Effects.themeOf(player: Player)
	local hero = Heroes.ById[player:GetAttribute("Hero") or "novice"] or Heroes.ById.novice
	if not themes[hero.Id] then
		themes[hero.Id] = Themes.of(hero.Element, if hero.Element == "Neutral" then rgb(150, 220, 255) else hero.Ult.Color)
	end
	return themes[hero.Id], hero
end

-- Chỗ ba thanh kiếm lơ lửng của Chỉ huy (xem HeroModels), tính từ thân người
local PERCH = { V(-2.4, 1.6, 1.8), V(0, 2.6, 1.8), V(2.4, 1.6, 1.8) }

-- Vị trí ngắm của một mục tiêu: số = mã quái, Player = người chơi
function Effects.place(target: any): Vector3?
	if type(target) == "number" then
		return if Effects.Find then Effects.Find(target) else nil
	elseif typeof(target) == "Instance" and target:IsA("Player") then
		local root = rootOf(target)
		return root and root.Position
	end
	return nil
end

-- Đạn của Pháp sư và Chỉ huy. targets = danh sách mã; rỗng thì bay thẳng
function Effects.shoot(player: Player, step: number, styleId: string, targets)
	local root = rootOf(player)
	if not root or not Pixels.near(root.Position) then
		return
	end
	local style, theme = Styles.ById[styleId], Effects.themeOf(player)
	local last = step == #style.Combo
	local swords, bow = styleId == "commander", styleId == "archer"
	local ahead = root.Position + root.CFrame.LookVector * style.Range * 0.8
	for i = 1, style.Shots do
		local target = targets and targets[i]
		local from = if swords then (root.CFrame * CF(PERCH[(i - 1) % 3 + 1])).Position else (Motion.hand(player, step == 2 and not bow) or root.Position)
		Projectiles.launch(from, function()
			if target then
				return Effects.place(target)
			end
			return ahead
		end, {
			Shape = if swords then "sword" elseif bow then "arrow" else "orb", Theme = theme, Speed = 120, Scale = (if last then 1.7 else 1.25) * (if swords then 0.85 elseif bow then 1.05 else 0.95),
			Curve = if bow then V(0, 1.2, 0) elseif swords then root.CFrame.RightVector * (i - 2) * 6 + V(0, 3, 0) else root.CFrame.RightVector * (if step == 1 then 4 elseif step == 2 then -4 else 0) + V(0, 2, 0),
			Land = function(position)
				if style.Splash > 0 then
					Themes.blast(theme, position, if last then 5 else 3.2, { Small = true, Count = 4, Motes = 4, Clean = true })
				else
					Effects.hit(position, theme.Color, last)
				end
			end,
		})
	end
	if swords then
		Motion.swords(player, 0.34)
	end
end

-- ===== Ra đòn =====
local fallback: any = nil -- animation chém mặc định của Roblox cho nhân vật R6
local function classic(humanoid: Humanoid, last: boolean)
	if not fallback or fallback.Humanoid ~= humanoid then
		fallback = { Humanoid = humanoid }
		local animator = humanoid:FindFirstChildOfClass("Animator")
		for i, id in { "rbxassetid://129967390", "rbxassetid://129967478" } do
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			local ok, track = pcall(function()
				return (animator :: any):LoadAnimation(animation)
			end)
			if ok then
				track.Priority = Enum.AnimationPriority.Action2
				fallback[i] = track
			end
		end
	end
	local track = fallback[if last then 2 else 1]
	if track then
		track:Play(0.05, 1, 1.6)
	end
end

-- interval: giây giữa hai nhịp (chỉ biết với người chơi trên máy này)
function Effects.swing(player: Player, step: number, styleId: string?, interval: number?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = rootOf(player)
	if not character or not humanoid or not root then
		return
	end
	local theme, hero = Effects.themeOf(player)
	local style = Styles.ById[styleId or hero.Style] or Styles.ById.sword
	step = math.clamp(step, 1, #style.Combo)
	local last = step == #style.Combo
	Effects.Swung:Fire(player, step)
	local tool = character:FindFirstChildOfClass("Tool")
	if not Motion.play(player, style.Id .. step, interval and math.min(interval * 1.05, 0.9) or nil) and player == localPlayer then
		classic(humanoid, last)
	end
	if player == localPlayer then
		Sound.play("swing", (if style.Id == "brawler" or style.Id == "reaper" then 0.72 elseif style.Id == "dual" or style.Id == "dancer" then 1.25 else 0.95) + step * 0.08)
	end
	if not Pixels.near(root.Position, 170) then
		return
	end
	local handle = tool and tool:FindFirstChild("Handle")
	local trail = handle and handle:FindFirstChild("Slash") :: Trail?
	if trail and style.Id ~= "archer" then
		trail.Enabled = true
		task.delay(0.3, function()
			trail.Enabled = false
		end)
	end
	local look = root.CFrame.LookVector
	local flat = V(look.X, 0, look.Z)
	local base = CFrame.lookAt(root.Position, root.Position + (if flat.Magnitude > 0.05 then flat else V(0, 0, -1)))
	Swings[style.Id](base, theme, step, feetOf(root))
end

-- ===== Cảnh báo đòn hình tròn: đĩa đỏ, phần sáng lan ra đầy đúng lúc đòn nổ =====
local HOT = rgb(255, 74, 52)
-- listed: chiêu trùm vùng, BossFx đã vẽ
function Effects.telegraph(position: Vector3, radius: number, delayTime: number, color: Color3, listed: boolean?)
	if listed then
		return
	end
	Telegraphs.draw({ Kind = "circle", Pos = position, Radius = radius, At = delayTime }, color)
	task.delay(delayTime, function()
		local at = position + V(0, 0.6, 0)
		local theme = { Light = color:Lerp(WHITE, 0.6), Color = color, Deep = HOT, Ink = HOT }
		Shapes.blaze(theme, at, radius, position.Y, { Life = 0.36, Lift = 1.1 })
		Shapes.loop(theme, { CF = CF(at + V(0, 0.8, 0)), Radius = radius, From = 0.3, Width = math.clamp(radius * 0.14, 0.8, 2.6), Life = 0.45, Core = true })
		for i = 1, Pixels.amount(12) do
			local a = i / 12 * math.pi * 2
			spawn({ Shape = "Ball", Pos = at, Vel = V(math.cos(a) * radius * 1.5, rnd(16, 34), math.sin(a) * radius * 1.5), Gravity = 70, Floor = position.Y + 0.4, Size = rnd(0.8, 1.7), Life = rnd(0.6, 0.9), Colors = { theme.Light, color, HOT } })
		end
		Pixels.flash(at + V(0, 3, 0), color, radius * 2, 5)
		local root = rootOf(localPlayer)
		if root and (root.Position - position).Magnitude < 90 then
			Effects.shake(3)
			Sound.play("boom", 0.8)
		end
	end)
end

-- Cảnh lên cấp; hình nằm ở Controllers/LevelFx
function Effects.levelUp(_player: Player, _level: number?) end

-- Lướt: bụi, vệt tốc độ và bóng mờ nối đuôi
function Effects.rush(player: Player, dir: Vector3, time: number, color: Color3?)
	local character, root = player.Character, rootOf(player)
	if not character or not root or not Pixels.near(root.Position, 170) then
		return
	end
	local tone = color or Effects.themeOf(player).Color
	Effects.dust(feetOf(root), 0.8)
	for i = 0, 3 do
		task.delay(i * time / 3.5, function()
			if root.Parent then
				Effects.ghost(character, tone, 0.34)
			end
		end)
	end
	for _ = 1, Pixels.amount(5) do
		local at = root.Position + V(rnd(-1.6, 1.6), rnd(-2, 2), rnd(-1.6, 1.6))
		spawn({ CF = CFrame.lookAt(at, at + dir), To = CFrame.lookAt(at + dir * 14, at + dir * 15), Size = V(0.26, 0.26, rnd(5, 9)), Life = time * 1.5, Colors = { WHITE, tone }, Hold = 0.4, Delay = rnd(0, time * 0.5) })
	end
end

-- ===== Dính hiệu ứng hệ (quái và người chơi) =====
local afflicted = {} -- [đích] = { [loại] = { Stop } }
local function clearStatus(target: any, kind: string)
	local mine = afflicted[target]
	local old = mine and mine[kind]
	if old then
		mine[kind] = nil
		for _, p in old.Items do
			p.Life = 0
		end
		if old.Emitter then
			old.Emitter.Stop()
		end
		if next(mine) == nil then
			afflicted[target] = nil
		end
	end
end

--[[
	where() -> tâm thân (nil khi đích đã mất). size = bán kính thân, height = chiều cao tính từ tâm lên đỉnh đầu.
]]
function Effects.status(target: any, kind: string, duration: number, where: () -> Vector3?, size: number, height: number)
	clearStatus(target, kind)
	local center = where()
	if not center or not Pixels.near(center, 170) then
		return
	end
	local items, emitter = {}, nil
	local function keep(o)
		o.Life, o.Hold = duration, 0.9
		local p = spawn(o)
		if p then
			table.insert(items, p)
		end
	end
	if kind == "burn" then
		local fire = Themes.of("Fire")
		emitter = Pixels.emitter(9, function()
			local at = where()
			if at then
				Themes.motes(fire, at - V(0, height * 0.5, 0), size, 1)
			end
		end, duration)
	elseif kind == "slow" then
		local ice = Themes.of("Ice")
		for i = 0, 4 do
			local a, s = i / 5 * math.pi * 2, size * rnd(0.55, 0.85)
			keep({
				Pos = center, Size = V(s, s * rnd(0.9, 1.6), s), Colors = { WHITE, ice.Color }, Alpha = 0.25, Grow = 0.06,
				Fn = function()
					local at = where()
					return if at then CF(at + V(math.cos(a) * size * 0.9, -height * 0.75, math.sin(a) * size * 0.9)) * A(0.2, a, 0.25) else nil
				end,
			})
		end
		emitter = Pixels.emitter(5, function()
			local at = where()
			if at then
				Themes.motes(ice, at, size, 1)
			end
		end, duration)
	elseif kind == "stun" then
		for i = 0, 2 do
			for j = 0, 1 do
				keep({
					Pos = center, Size = if j == 0 then V(1.1, 0.4, 0.4) else V(0.4, 1.1, 0.4), Colors = { rgb(255, 236, 110) },
					Fn = function(p)
						local at = where()
						local a = p.T * 6 + i * 2.09
						return if at then CF(at + V(math.cos(a) * size * 0.9, height + 0.8, math.sin(a) * size * 0.9)) * A(0, 0, math.floor(p.T * 8) * 0.78) else nil
					end,
				})
			end
		end
	elseif kind == "mark" then
		local dark = Themes.of("Dark")
		for i = 0, 4 do
			local turn = A(0, 0, i * math.pi / 2)
			keep({
				Pos = center, Size = if i == 4 then V(0.6, 0.6, 0.6) else V(2, 0.32, 0.32), Colors = { if i == 4 then WHITE else dark.Color },
				Fn = function(p)
					local at = where()
					if not at then
						return nil
					end
					local cf = CF(at + V(0, height + 2.2 + math.sin(p.T * 4) * 0.25, 0)) * A(0, p.T * 2, 0) * A(0, 0, 0.785)
					return if i == 4 then cf else cf * turn * CF(0, 1, 0)
				end,
			})
		end
	elseif kind == "push" then
		local wind = Themes.of("Wind")
		Effects.dust(center - V(0, height * 0.8, 0), 0.8, wind.Color)
		Themes.motes(wind, center - V(0, height * 0.6, 0), size + 1.5, 6)
		return
	end
	afflicted[target] = afflicted[target] or {}
	afflicted[target][kind] = { Items = items, Emitter = emitter }
	task.delay(duration + 0.1, function()
		local mine = afflicted[target]
		if mine and mine[kind] and mine[kind].Items == items then
			clearStatus(target, kind)
		end
	end)
end

function Effects.clearStatus(target: any)
	for kind in table.clone(afflicted[target] or {}) do
		clearStatus(target, kind)
	end
end

-- Nghe một sự kiện mạng có thể chưa được server đăng ký: không có thì bỏ qua, không báo lỗi
function Effects.listen(name: string, handler)
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
		if remotes and remotes:WaitForChild(name, 20) then
			Net.on(name, handler)
		end
	end)
end

function Effects.start()
	Motion.start()
	Net.on("Loot", function(position: Vector3, coins: number, xp: number, gems: number)
		treasure(position, coins, gems)
		if xp > 0 then
			Effects.number(position + V(0, 3, 0), "+" .. Format.number(xp) .. " XP", rgb(130, 210, 255))
		end
	end)
	Net.on("OreDrop", ores)
	Net.on("Swing", function(player: Player, step: number, styleId: string?, targets)
		if player ~= localPlayer then
			if not State.Data.Settings.OtherFx then
				return
			end
			Pixels.light(Effects.swing, player, step, styleId)
		end
		if styleId and targets and Styles.ById[styleId] and Styles.ById[styleId].Kind == "shot" then
			Effects.shoot(player, step, styleId, targets)
		end
	end)
	Net.on("Telegraph", Effects.telegraph)
	-- Mình trúng đòn của quái: số máu mất màu đỏ trên người. heavy = trúng trong vòng đỏ: thêm chớp đỏ, rung, giật người
	Effects.listen("Hurt", function(amount: number, heavy: boolean)
		local root = rootOf(localPlayer)
		if not root then
			return
		end
		Effects.number(root.Position + V(0, 2.4, 0), "-" .. Format.number(amount), rgb(255, 74, 74), heavy)
		if heavy then
			Effects.hit(root.Position, rgb(255, 84, 84), true)
			Effects.pain()
			Effects.shake(1.4)
			Motion.play(localPlayer, "hurt")
			Sound.play("hit", 0.7)
		end
	end)
	Net.on("LevelUp", function(player: Player, level: number)
		Effects.levelUp(player, level)
	end)

	-- Đấu người với người
	Effects.listen("PvpHit", function(target: Player, amount: number, crit: boolean, relation: number?)
		local root = rootOf(target)
		if not root then
			return
		end
		local mine = target == localPlayer
		Effects.number(root.Position + V(0, 2, 0), Format.number(amount) .. (if crit then "!" else ""), if mine then rgb(255, 84, 84) elseif crit then rgb(255, 190, 50) else WHITE, crit, if mine then nil else relation)
		Effects.hit(root.Position, if mine then rgb(255, 84, 84) else WHITE, crit)
		Motion.play(target, "hurt")
		Sound.play("hit", if mine then 0.8 else 1)
		if mine then
			Effects.shake(if crit then 1.6 else 0.9)
		else
			Motion.hold(localPlayer, if crit then 0.09 else 0.05)
			Effects.kick(if crit then 1.2 else 0.6)
		end
	end)
	Effects.listen("Status", function(target: any, kind: string, duration: number)
		if typeof(target) == "Instance" and target:IsA("Player") then
			Effects.status(target, kind, duration, function()
				local root = rootOf(target)
				return root and root.Position
			end, 1.6, 2.6)
		end
	end)

	Motion.Landed:Connect(function(player, speed)
		local root = rootOf(player)
		if root and State.Data and (player == localPlayer or State.Data.Settings.OtherFx) then
			Effects.dust(feetOf(root), math.clamp((speed - 30) / 70, 0.3, 1.4))
		end
	end)
	Motion.Rushed:Connect(function(player, dir)
		if State.Data and State.Data.Settings.OtherFx then
			Effects.rush(player, dir, 0.2)
		end
	end)
	Motion.Flipped:Connect(function(player)
		local root = rootOf(player)
		if root and State.Data and State.Data.Settings.OtherFx then
			Effects.dust(feetOf(root), 0.5)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		Effects.clearStatus(player)
	end)
end

return Effects
