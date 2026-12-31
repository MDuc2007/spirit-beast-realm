--[[
	Hình ảnh của từng chiêu (xem Config/Skills). Mỗi chiêu ba nhịp: nạp lực -> bùng nổ -> dư âm (khói tan, vết đất nguội dần).
	Chiêu phép có ấn riêng của hệ dưới chân; chiêu kiếm, tay chân thì là bụi và vệt gió.
	Dạng chiêu (Pattern) có cách vẽ chung theo hệ; chiêu có tên trong SIGN thì vẽ riêng.
	Mảnh ghép lấy từ Shapes (hình khối, dải sáng) và Themes (hệ nguyên tố). Nhịp thời gian khớp với CombatService ở server.
]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local SkillLevels = require(Shared.Config.SkillLevels)
local Signal = require(Shared.Signal)
local Effects = require(script.Parent.Effects)
local Motion = require(script.Parent.Motion)
local Pixels = require(script.Parent.Pixels)
local Projectiles = require(script.Parent.Projectiles)
local Shapes = require(script.Parent.Shapes)
local SkillRank = require(script.Parent.SkillRank)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Themes = require(script.Parent.Themes)

local SkillFx = {
	LeapTime = 0.55, -- bằng LEAP_TIME của server
	Ultimate = Signal.new(), -- (player, tên chiêu, màu): vừa tung chiêu cuối
}
local localPlayer = Players.LocalPlayer
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, rad = Color3.fromRGB, math.rad
local rnd, spawn, amount = Pixels.rnd, Pixels.spawn, Pixels.amount
local WHITE = Color3.new(1, 1, 1)
local PI, PI2 = math.pi, math.pi * 2
local WAVE_SPEED, SHOT_SPEED = 100, 120

local ULTS = {}
for _, hero in Heroes.List do
	ULTS[hero.Ult.Name] = hero
end

-- ===== Dùng chung =====
local function mine(ctx): boolean
	return ctx.Player == localPlayer
end

local function boom(ctx, position: Vector3, power: number)
	local root = Effects.rootOf(localPlayer)
	if root and (root.Position - position).Magnitude < 80 then
		Effects.shake(power * ctx.Big * (if mine(ctx) then 1.15 else 0.6))
		if mine(ctx) and power >= 1 then
			Effects.push(math.min(9, power * 3)) -- ống kính giật ra rồi Combat tự kéo về
		end
	end
	Sound.play("boom", 1.5 - power * 0.2)
end

local FIRE = Themes.of("Fire")
local function groundAt(ctx, position: Vector3): Vector3
	return V(position.X, Themes.ground(position.X, position.Z, ctx.Feet), position.Z)
end
-- điểm trên đất: cách người tung chiêu along stud về trước, side stud sang phải
local function spot(ctx, along: number, side: number?): Vector3
	return groundAt(ctx, ctx.Origin + ctx.Look * along + ctx.CF.RightVector * (side or 0))
end

-- Loé màu cả màn hình, chỉ cho người tung chiêu
local grade: ColorCorrectionEffect?
local function screenFlash(color: Color3, power: number)
	if State.Data and not State.Data.Settings.Shake then
		return
	end
	local effect = grade
	if not effect then
		effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "SkillFlash"
		effect.Parent = Lighting
		grade = effect
	end
	effect.Enabled = true
	effect.Brightness, effect.Contrast, effect.Saturation, effect.TintColor = 0.16 * power, 0.22 * power, 0.3 * power, WHITE:Lerp(color, 0.35 * power)
	local done = TweenService:Create(effect, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE })
	done:Play()
	task.delay(0.55, function()
		if done.PlaybackState == Enum.PlaybackState.Completed then
			effect.Enabled = false
		end
	end)
end

-- Kiểu đánh dùng phép: có ấn dưới chân lúc tung chiêu
local CASTER = { caster = true, commander = true, reaper = true }

-- Ấn của hệ trên mặt đất. o: Delay, Turn, Lift, Glow (nền mờ)
local function mark(ctx, at: Vector3, radius: number, life: number, o)
	o = o or {}
	local t = o.Theme or ctx.Theme
	local plane = Shapes.plane(at, radius, ctx.Feet, o.Lift or 0.4, ctx.Look)
	Shapes.group(t, Shapes.mark(t.Element, radius > 7), { CF = plane, Scale = radius, Life = life, Delay = o.Delay, Grow = math.min(0.4, 0.12 / life), Hold = 0.82, Spin = V(0, o.Turn or 2, 0), Flash = 0.08 / life })
	if o.Glow ~= false then
		Shapes.blaze(t, at, radius * 0.92, ctx.Feet, { Life = math.min(life, 0.4), Delay = o.Delay, Lift = 0.3, Soft = true })
	end
end

--[[
	Cú nện mặt đất: đất loé trắng, sóng lan, khói lửa khối, tia lửa, vết trên đất.
	o: Height, Puffs, Double (thêm vòng trong), Light (sóng một lớp), Power, Cracks (số khe nứt), Rocks (số mảnh đá), Clean (bỏ vết), Flare (cỡ tia loé), Size (nhân cỡ khói)
]]
local HARD = { Fire = 5, Earth = 5, Neutral = 6, Dark = 5 }
local function impact(ctx, feet: Vector3, range: number, o)
	o = o or {}
	local t = o.Theme or ctx.Theme
	local r = math.min(range * 0.42, 8) * (if ctx.Ult then 1.15 else 1)
	if not o.Clean then
		Shapes.scorch(t, feet, r * 1.1, 1.3, ctx.Feet, { Color = if HARD[t.Element] then nil else t.Deep, Spikes = 6 })
	end
	Shapes.blaze(t, feet, range * 0.5, ctx.Feet, { Soft = o.Soft })
	Shapes.flare(t, feet + V(0, r * 0.3, 0), (o.Flare or r * 1.15), { Life = 0.2, Turn = rnd(-0.3, 0.3) })
	Shapes.puffs(t, feet + V(0, 1, 0), r * 0.72 * (o.Size or 1), o.Puffs or 8)
	Shapes.shock(t, feet, range, ctx.Feet, { Height = o.Height or 3.4, Life = 0.55, Light = o.Light })
	if o.Double then
		Shapes.loop(t, { CF = Shapes.plane(feet, range * 0.7, ctx.Feet, 0.9), Radius = range * 0.78, From = 0.1, Width = 0.8, Life = 0.6, Delay = 0.1, Core = true })
	end
	local cracks = o.Cracks or HARD[t.Element]
	if cracks and cracks > 0 then
		Shapes.cracks(t, feet, range * 0.72, ctx.Feet, { Count = cracks, Width = 0.6 + range * 0.02 })
	end
	if o.Rocks then
		Shapes.debris(t, feet, o.Rocks)
	end
	Shapes.sparks(t, feet + V(0, 1, 0), 7, { Speed = 20 + range * 1.1, Life = 0.5, Up = 0.5 })
	Pixels.flash(feet + V(0, 5, 0), t.Color, range * 2.6, 9, 0.5)
	Pixels.sparkle(feet + V(0, 3, 0), t.Color, 16, range * 1.6)
	boom(ctx, feet, o.Power or 1.9)
end

--[[
	Lưỡi liềm bay tới. Mặt liềm ngả về sau nên nhìn từ sau lưng vẫn thấy trọn.
	o: Width (bề ngang), Roll (độ), Pitch, Delay, Range, Time, Rise, W (độ dày so với bán kính), Lite, Theme, Span
]]
local function moon(ctx, o)
	local span = o.Span or 1.25
	local radius = o.Width * 0.5 / math.sin(math.min(span, PI / 2))
	local start = ctx.CF * CF(0, o.Rise or 2.4, -3) * A(0, 0, rad(o.Roll or 0)) * A(rad(o.Pitch or 64), 0, 0)
	Shapes.moon(o.Theme or ctx.Theme, {
		Frame = function(T)
			return start + ctx.Look * o.Range * math.min(1, T / o.Time)
		end, Life = o.Time * 1.06, Delay = o.Delay, Radius = radius, Span = span, Width = radius * (o.W or 0.5), Lite = o.Lite, Hold = 0.86, Fade = 0.84,
	})
end

-- Vệt sáng thẳng đọng lại suốt đường bay
local function streak(ctx, range: number, delay: number, width: number?, o)
	o = o or {}
	local a = ctx.CF * CF(o.Side or 0, o.Rise or 0.7, -2)
	Shapes.ray(ctx.Theme, a.Position, (a * CF(0, 0, -range)).Position, { Width = width or 1, Life = o.Life or 0.55, Delay = delay, Extend = o.Extend or 0.02, Lite = o.Lite, Tone = o.Tone })
end

-- Vòng khí bung ra vuông góc với đường bay
local function rings(ctx, range: number, radius: number, count: number, delay: number, time: number, from: CFrame?)
	for j = 1, count do
		local f = (j - 0.4) / count
		Shapes.loop(ctx.Theme, { CF = (from or ctx.CF * CF(0, 0.6, 0)) * CF(0, 0, -range * f) * A(PI / 2, 0, 0), Radius = radius * (1.15 - f * 0.35), From = 0.25, Width = 0.5, Life = 0.4, Delay = delay + time * f, Core = true, Lite = j > 1 })
	end
end

-- Bụi và mảnh hắt lên hai bên đường đi của đòn
local function furrow(ctx, range: number, width: number, delay: number, time: number, count: number, o)
	o = o or {}
	local t = ctx.Theme
	for i = 1, count do
		local side = if i % 2 == 0 then 1 else -1
		local f = (i - 0.5) / count
		local at = spot(ctx, range * f, side * width * 0.36)
		Shapes.dust(at + V(0, 0.4, 0), 2.6, 3, { Dir = ctx.CF.RightVector * side * 0.6 + V(0, 0.4, 0), Delay = delay + time * f, Size = 0.85, Color = o.Color or t.Smoke[1], Life = 0.45 })
	end
end

local Skill, SIGN = {}, {}

-- ===== Luồng thẳng =====
-- Mũi giáo năng lượng: hình nhọn lao đi, đuôi sao chổi và dải xoắn theo sau
local function lance(ctx, pieces, delay: number, size: number, o)
	o = o or {}
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	local time = range / 150
	local start = ctx.CF * CF(0, 0.7, -3)
	local turn = o.Turn or CF()
	Shapes.group(t, pieces, { Frame = function(_, T)
		return start * CF(0, 0, -(range - size * 0.7) * math.min(1, T / time)) * A(0, 0, T * (o.Spin or 8)) * turn
	end, Life = time * 1.1, Delay = delay, Scale = size, Grow = 0.12, Hold = 0.92, End = 0.5 })
	Shapes.comet(t, function(T)
		return (start * CF(0, 0, -(range - size * 0.4) * math.min(1, T / time))).Position
	end, { Width = o.Width or size * 0.34, Lag = 0.2, Life = time + 0.25, Delay = delay })
	return time
end

function Skill.beam(ctx)
	local info, t = ctx.Info, ctx.Theme
	local width, range = info.Width or 8, info.Range
	local time = range / 150
	for i = 1, info.Hits do
		local delay = (i - 1) * 0.16
		Shapes.tube(t, ctx.CF * CF(0, 0.8, -3), range, width * 0.16, { Life = 0.4, Delay = delay, Extend = if i == 1 then 0.12 else 0.01, Pulse = true, Hold = 0.6, Twist = if i == 1 then 2 else nil })
		task.delay(delay, boom, ctx, ctx.Origin, if i == 1 then 1.2 else 0.7)
	end
	Shapes.lane(t, spot(ctx, 2), ctx.Look, range, width, ctx.Feet, { Time = time, Life = 0.9 })
	Pixels.flash(ctx.Origin + ctx.Look * 6, t.Color, 50, 9, 0.5)
	task.delay(time, function()
		Themes.blast(t, ctx.Origin + ctx.Look * range, width * 0.6, { Motes = 6 })
	end)
end

-- ===== Cung =====
-- Cánh cung ánh sáng nằm nghiêng trước mặt; dây cung căng rồi bật
local function bow(ctx, size: number, life: number, o)
	o = o or {}
	local t = ctx.Theme
	local pull = o.Pull or 0.05 -- giây dây còn căng
	local frame = ctx.CF * CF(0, o.Rise or 1.1, -2.6) * A(o.Pitch or 0.5, 0, o.Roll or 0.12)
	Shapes.group(t, Shapes.Bow, { CF = frame, To = frame * CF(0, 0, 0.5), Scale = size, Life = life, Delay = o.Delay, Grow = 0.1, Hold = 0.6, Flash = true })
	for s = -1, 1, 2 do
		Pixels.beam({
			Life = life * 0.85, Delay = o.Delay, Color = { WHITE, t.Light }, Emission = 0.9, Fade = 0.6, Segments = 2, Z = 0.3,
			Fn = function(_, T)
				local back = if T < pull then 0.75 else 0.42 + math.sin((T - pull) * 90) * 0.2 * math.max(0, 1 - (T - pull) * 6)
				return CF((frame * CF(s * size * 0.98, 0, size * 0.28)).Position), CF((frame * CF(0, 0, size * back)).Position), 0, 0, 0.12, 0.16
			end,
		})
	end
end

-- Một mũi tên lớn xé gió. o: Delay, Size, Turns, Radius (bán kính dải xoắn), Strands
local function arrowShot(ctx, o)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	local time = range / 150
	local size, delay = o.Size, o.Delay or 0
	lance(ctx, Shapes.Arrow, delay, size, { Width = size * 0.17, Spin = 9 })
	Shapes.helix(t, ctx.CF * CF(0, 0.7, -3), { Length = range - 4, Radius = o.Radius, Radius2 = o.Radius * 1.25, Turns = o.Turns, Count = o.Strands or 1, Width = o.Radius * 0.32, Life = time + 0.36, Delay = delay, Extend = time, Speed = 7 })
	streak(ctx, range, delay + time * 0.7, size * 0.1, { Life = 0.45, Lite = true })
	return time
end

SIGN["Piercing Arrow"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	bow(ctx, 4.6 * ctx.Big, 0.42)
	Shapes.loop(t, { CF = ctx.CF * CF(0, 1, -4) * A(PI / 2, 0, 0), Radius = 4.4, From = 0.2, Width = 0.6, Life = 0.34, Core = true })
	Shapes.flare(t, (ctx.CF * CF(0, 0.9, -4)).Position, 4.4, { Life = 0.18 })
	local time = arrowShot(ctx, { Size = 14 * ctx.Big, Radius = width * 0.42, Turns = 3 })
	rings(ctx, range, width * 0.62, 3, 0.02, time)
	Shapes.wake(t, ctx.CF * CF(0, 0.6, -4), { Range = range, Wide = width, High = 2.4, Count = 14, Time = time, Long = 7 })
	furrow(ctx, range, width, 0, time, 8)
	boom(ctx, ctx.Origin, 1.2)
	Pixels.flash(ctx.Origin + ctx.Look * 6, t.Color, 46, 8, 0.4)
	task.delay(time * 0.95, function()
		Themes.blast(t, ctx.Origin + ctx.Look * range, width * 0.7, { Small = true, Motes = 6 })
	end)
end

-- Tên bão: cung khổng lồ, mũi tên kéo theo ba dải lốc nằm ngang, đất bị cày hai bên
SIGN["Storm Arrow"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	bow(ctx, 8.6, 0.62, { Rise = 2.4, Pitch = 0.62, Roll = 0 })
	Shapes.gust(t, ctx.At, 5, { Life = 0.6, High = 5, Count = 5 })
	local time = range / 150
	for i = 1, info.Hits do
		local delay = (i - 1) * 0.16
		if i == 1 then
			arrowShot(ctx, { Size = 21, Radius = width * 0.36, Turns = 3, Strands = 2 })
			rings(ctx, range, width * 0.66, 4, 0, time)
		else
			lance(ctx, Shapes.Arrow, delay, 14, { Width = 2 })
		end
		Shapes.flare(t, (ctx.CF * CF(0, 1.6, -5)).Position, 8, { Life = 0.2, Delay = delay, Turn = i * 0.5 })
		Shapes.loop(t, { CF = ctx.CF * CF(0, 1.4, -5) * A(PI / 2, 0, 0), Radius = 8, From = 0.15, Width = 1, Life = 0.42, Delay = delay, Core = true })
		task.delay(delay, boom, ctx, ctx.Origin, 1.4)
	end
	Shapes.lane(t, spot(ctx, 3), ctx.Look, range, width * 0.9, ctx.Feet, { Time = time, Life = 0.8, Step = 9 })
	Shapes.wake(t, ctx.CF * CF(0, 1, -4), { Range = range, Wide = width, High = 5, Count = 20, Time = time, Long = 9 })
	furrow(ctx, range, width * 1.2, 0, time, 10)
	-- lưỡi gió dựng dọc hai bên đường
	for i = 1, 8 do
		local side = if i % 2 == 0 then 1 else -1
		Themes.spike(t, spot(ctx, range * i / 8.5, side * width * 0.5), 6, i / 8.5 * time)
	end
	Pixels.flash(ctx.Origin + ctx.Look * 8, t.Color, 60, 10, 0.6)
	task.delay(time, function()
		local tail = ctx.Origin + ctx.Look * range
		Themes.blast(t, tail, width * 0.7, { Motes = 12 })
		Shapes.shock(t, groundAt(ctx, tail), width, ctx.Feet, { Height = 3 })
	end)
end

-- Phong trảm: hai lưỡi liềm khổng lồ bắt chéo chữ X, mỗi nhịp một cặp
SIGN["Wind Slash"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	local time = range / 150
	for i = 1, info.Hits do
		local delay = (i - 1) * 0.16
		for s = -1, 1, 2 do
			local late = delay + (s + 1) * 0.025
			Shapes.stroke(t, { CF = ctx.CF * CF(0, 1, 1) * A(0, 0, rad(48 * s)), Radius = 7.5, From = 105 * s, To = -105 * s, Width = 2.6, Life = 0.32, Sweep = 0.07, Delay = late, Lite = i > 1 })
			moon(ctx, { Width = width * 1.7, Roll = s * 48, Pitch = 72, W = 0.36, Delay = late, Range = range, Time = time * (1.1 + i * 0.1), Rise = 4, Lite = i > 1 })
		end
		task.delay(delay, boom, ctx, ctx.Origin, 1.4)
	end
	Shapes.gust(t, ctx.At, 5, { Life = 0.5, High = 4, Count = 4 })
	Shapes.wake(t, ctx.CF * CF(0, 1.5, -4), { Range = range, Wide = width * 1.1, High = 8, Count = 22, Time = time, Long = 9 })
	Shapes.lane(t, spot(ctx, 3), ctx.Look, range, width * 0.55, ctx.Feet, { Time = time, Life = 1, Step = 7 })
	furrow(ctx, range, width * 1.2, 0, time, 12)
	Themes.motes(t, spot(ctx, range * 0.5), range * 0.4, 14, { Delay = 0.15, Over = 0.4 })
	Pixels.flash(ctx.Origin + ctx.Look * 8, t.Color, 60, 10, 0.6)
	task.delay(time * 1.1, function()
		local tail = ctx.Origin + ctx.Look * range
		-- chữ X khắc lại ở cuối đường
		for s = -1, 1, 2 do
			Shapes.group(t, Shapes.lens(0.1), { CF = Shapes.facing(tail + V(0, 3.5, 0)) * A(s * 0.8, 0, 0) * A(PI / 2, 0, 0), Scale = 19, Life = 0.4, Grow = 0.18, Hold = 0.4 })
		end
		Themes.blast(t, tail, width * 0.6, { Motes = 10 })
	end)
end

-- Thương băng: tinh thể nhọn lao đi, sau lưng đóng thành hai hàng băng nhọn
SIGN["Ice Lance"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	Shapes.loop(t, { CF = ctx.CF * CF(0, 1, -3.4) * A(PI / 2, 0, 0), Radius = 4, From = 0.2, Width = 0.6, Life = 0.4, Core = true })
	Shapes.group(t, Shapes.mark("Ice"), { CF = ctx.CF * CF(0, 1.4, -3) * A(PI / 2, 0, 0), Scale = 3.4 * ctx.Big, Life = 0.45, Grow = 0.16, Hold = 0.6, Spin = V(0, 4, 0), Flash = true })
	local time = lance(ctx, Shapes.Crystal, 0, 15 * ctx.Big, { Width = 2.4, Spin = 6, Turn = A(-PI / 2, 0, 0) })
	Shapes.lane(t, spot(ctx, 3), ctx.Look, range, width * 0.9, ctx.Feet, { Time = time, Life = 1.1 })
	for i = 1, math.floor(range / 7) do
		local side = if i % 2 == 0 then 1 else -1
		Themes.spike(t, spot(ctx, i * 7, side * width * 0.42), rnd(4, 6.4) * ctx.Big, i * 7 / range * time + 0.03)
	end
	Shapes.wake(t, ctx.CF * CF(0, 0.6, -4), { Range = range, Wide = width * 0.8, High = 2.4, Count = 10, Time = time, Long = 6 })
	Themes.motes(t, spot(ctx, range * 0.5), range * 0.42, 12, { Delay = 0.1, Over = 0.4 })
	boom(ctx, ctx.Origin, 1.2)
	Pixels.flash(ctx.Origin + ctx.Look * 6, t.Color, 46, 8, 0.4)
	task.delay(time * 0.95, function()
		Themes.blast(t, ctx.Origin + ctx.Look * range, width * 0.8, { Small = true, Motes = 6 })
	end)
end

-- Long thương: mũi giáo lửa đâm hai nhịp, vảy lửa dựng hai bên
SIGN["Dragon Thrust"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	for i = 1, info.Hits do
		local delay = (i - 1) * 0.16
		local side = if i % 2 == 1 then -0.5 else 0.5
		local base = ctx.CF * CF(side, 0.8, 0)
		-- lưỡi giáo ánh sáng: thoi dài đâm tới rồi rút sắc
		local from = base * CF(0, 0, -range * 0.32) * A(0, 0, if i % 2 == 1 then 0.5 else -0.7)
		Shapes.group(t, Shapes.lens(0.13), { CF = from, To = from * CF(0, 0, -range * 0.2), Scale = range * 0.96, Life = 0.32, Delay = delay, Grow = 0.2, Hold = 0.4 })
		Shapes.ray(t, (base * CF(0, 0, -2)).Position, (base * CF(0, 0, -range)).Position, { Width = 3, Life = 0.4, Delay = delay, Extend = 0.06 })
		Shapes.helix(t, base * CF(0, 0, -3), { Length = range - 4, Radius = 1.6, Radius2 = 3.4, Turns = 1.3, Count = 2, Width = 1.4, Life = 0.4, Delay = delay, Extend = 0.08, Speed = 12, Tone = 1.4 })
		Shapes.loop(t, { CF = base * CF(0, 0, -range * 0.55) * A(PI / 2, 0, 0), Radius = width * 0.6, From = 0.2, Width = 0.8, Life = 0.36, Delay = delay + 0.05, Core = true })
		Shapes.flare(t, (base * CF(0, 0, -range)).Position, 7, { Delay = delay + 0.06, Life = 0.2, Turn = i })
		task.delay(delay, boom, ctx, ctx.Origin, 1.2)
	end
	Shapes.lane(t, spot(ctx, 3), ctx.Look, range, width * 0.7, ctx.Feet, { Time = 0.08, Life = 1, Step = 5 })
	for i = 1, 8 do
		local side = if i % 2 == 0 then 1 else -1
		Shapes.flame(t, spot(ctx, 4 + range * i / 9, side * width * 0.4), 4 + i * 0.35, 0.05 + i * 0.02, 0.6)
	end
	Shapes.sparks(t, ctx.Origin + ctx.Look * range * 0.6, 10, { Dir = ctx.Look, Speed = 34, Delay = 0.08 })
	Pixels.flash(ctx.Origin + ctx.Look * 8, t.Color, 48, 9, 0.5)
	task.delay(0.24, function()
		Themes.blast(t, ctx.Origin + ctx.Look * range, width * 0.62, { Small = true, Motes = 7 })
	end)
end

-- Pháo lửa rồng: đầu rồng nhô lên sau lưng, há miệng phun luồng lửa dày
SIGN["Dragon Flame Cannon"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, last = info.Range, (info.Hits - 1) * 0.16
	local life = last + 0.5
	-- đầu rồng ở bên phải (luồng lửa vẫn nằm trong bề ngang đòn đánh), cao hơn đầu người để không che nhân vật, luồng lửa chúc xuống cuối tầm đánh
	local high = ctx.Origin + V(0, 8.6, 0) + ctx.Look * 9 + ctx.CF.RightVector * 4.8
	local mouth = CFrame.lookAt(high, ctx.Origin + ctx.Look * range - V(0, 1, 0))
	-- cổ rồng: các đốt vảy xoay lệch, có vây lửa trên lưng
	for i = 0, 5 do
		local f = i / 5
		local at = ctx.CF * CF(7.6 + math.sin(f * 4.5) * 1.6 - f * 2.4, -2.4 + f * 8.8, -2 - f * 5.4 + math.sin(f * PI) * 2.4)
		local wide = 3 - f * 0.6
		spawn({ CF = at * CF(0, -5, 0), To = at * A(-0.4 + f * 0.7, f * 1.2, 0.3), Size = V(wide, 2.6, wide), Life = life + 0.25, Delay = i * 0.02, Colors = { Shapes.tone(t, 2.6 + (i % 2) * 0.5) }, Matte = true, Grow = 0.08, Hold = 0.86 })
		spawn({ Shape = "Wedge", CF = at * CF(0, -5, 0), To = at * A(-0.4 + f * 0.7, 0, 0.3) * CF(0, 0.6, wide * 0.6), Size = V(0.5, 2, 2), Life = life + 0.25, Delay = i * 0.02, Colors = { t.Light, t.Color }, Grow = 0.08, Hold = 0.86 })
	end
	Shapes.lane(t, spot(ctx, 8), ctx.Look, range - 6, info.Width * 0.9, ctx.Feet, { Time = 0.16, Life = life + 0.5, Step = 8 })
	Shapes.group(t, Shapes.Dragon, {
		Frame = function(_, T)
			return mouth * CF(math.sin(T * 60) * 0.12, math.cos(T * 47) * 0.12, math.max(0, 0.5 - T * 2) + math.sin(T * 30) * 0.2)
		end, Scale = 6.4, Life = life + 0.25, Grow = 0.08, Hold = 0.88, Flash = true,
	})
	Shapes.tube(t, mouth * CF(0, -0.6, -4), range - 6, 2.5, { Life = life, Extend = 0.12, Pulse = true, Hold = 0.8, Twist = 2, Spin = 14 })
	Shapes.flare(t, (mouth * CF(0, -0.6, -8)).Position, 9, { Life = 0.24 })
	for i = 1, info.Hits do
		local delay = (i - 1) * 0.16
		local muzzle = mouth * CF(0, -0.6, 0)
		Shapes.loop(t, { Frame = function(T)
			return muzzle * CF(0, 0, -8 - (range - 16) * math.min(1, T / 0.4)) * A(PI / 2, 0, 0)
		end, Radius = 5.4, From = 0.5, Width = 1, Life = 0.42, Delay = delay, Core = true, Even = true, Lite = i % 2 == 0 })
		task.delay(delay + 0.12, function()
			Shapes.puffs(t, ctx.Origin + ctx.Look * (range - 2), 6.5, 6, { Life = 0.55 })
			boom(ctx, ctx.Origin, 1.1)
		end)
	end
	Pixels.emitter(12, function()
		Shapes.flame(t, spot(ctx, rnd(12, range), rnd(-1, 1) * info.Width * 0.42), rnd(3, 5.4))
	end, life - 0.15)
	Pixels.flash(mouth.Position, t.Color, 60, 10, life)
end

-- Phán quyết: đôi cánh sau lưng, luồng sáng và các cột sáng giáng dọc đường
SIGN["Heaven's Judgement"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	Shapes.group(t, Shapes.Wings, {
		Frame = function(_, T)
			local c = ctx.At()
			return CFrame.lookAt(c, c + ctx.Look) * CF(0, 1.4, 1.2) * A(math.sin(T * 6) * 0.05, 0, 0)
		end, Scale = 6.4, Life = 1.3, Grow = 0.16, Hold = 0.85, Flash = true,
	})
	Shapes.tube(t, ctx.CF * CF(0, 0.8, -4), range, info.Width * 0.1, { Life = info.Hits * 0.16 + 0.35, Extend = 0.12, Pulse = true, Hold = 0.75, Twist = 2 })
	Shapes.lane(t, spot(ctx, 3), ctx.Look, range, info.Width * 0.8, ctx.Feet, { Time = 0.4, Life = 1, Step = 9 })
	for i = 1, info.Hits do
		local delay = (i - 1) * 0.16
		local along = range * (i - 0.5) / info.Hits
		local at = spot(ctx, along)
		Shapes.pillar(t, at, 46, 2.2, { Life = 0.6, Delay = delay, Extend = 0.06 })
		Shapes.loop(t, { CF = Shapes.plane(at, info.Width * 0.5, ctx.Feet, 0.7), Radius = info.Width * 0.62, From = 0.1, Width = 0.8, Life = 0.5, Delay = delay + 0.05, Core = true })
		Shapes.puffs(t, at + V(0, 1, 0), 4, 3, { Delay = delay + 0.05 })
		for side = -1, 1, 2 do
			local beside = spot(ctx, along + 4, side * info.Width * 0.36)
			Shapes.group(t, Shapes.SwordLite, { CF = CF(beside + V(0, 24, 0)) * A(0, side, 0) * A(-PI / 2, 0, 0), To = CF(beside + V(0, 3, 0)) * A(0, side, 0) * A(-PI / 2, 0, 0), Ease = "In", Scale = 8, Life = 0.2, Delay = delay, Grow = 0, Hold = 1 })
			Shapes.group(t, Shapes.SwordLite, { CF = CF(beside + V(0, 3, 0)) * A(0, side, 0) * A(-PI / 2, 0, 0), Scale = 8, Life = 0.5, Delay = delay + 0.2, Grow = 0, Hold = 0.6 })
		end
		task.delay(delay, boom, ctx, ctx.Origin, 1.1)
	end
	Pixels.flash(ctx.Origin + ctx.Look * 14, t.Color, 60, 10, 1)
end

-- ===== Sóng bay =====
function Skill.wave(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	local wind = t.Element == "Wind"
	local time = range / WAVE_SPEED
	for i = 1, info.Hits do
		local delay = (i - 1) * 0.3
		local s = if i % 2 == 0 then -1 else 1
		local roll = if wind then 28 * s else 0
		-- nhát vung mở đầu, rồi lưỡi liềm rời kiếm bay đi
		Shapes.stroke(t, { CF = ctx.CF * CF(0, 0.6, 1) * A(0, 0, rad(roll + 8 * s)), Radius = 6.6, From = 110 * s, To = -110 * s, Width = 2.6, Life = 0.32, Sweep = 0.08, Delay = delay, Sparks = 6 })
		moon(ctx, { Width = width * 2.1 * ctx.Big, Rise = 4, Roll = roll, Delay = delay + 0.02, Range = range, Time = time, W = 0.62 })
		if wind then
			moon(ctx, { Width = width * 1.35, Roll = -34 * s, Delay = delay + 0.07, Range = range * 0.95, Time = time, W = 0.36, Rise = 2.6, Lite = true })
		else
			moon(ctx, { Width = width * 1.15, Delay = delay + 0.06, Range = range * 0.95, Time = time, W = 0.4, Rise = 1.6, Lite = true })
		end
		Shapes.lane(t, spot(ctx, 2), ctx.Look, range, width * 0.7, ctx.Feet, { Delay = delay, Time = time, Life = 0.7, Step = 6 })
		Shapes.wake(t, ctx.CF * CF(0, 1, -4), { Range = range, Wide = width * 1.1, High = 6, Count = 16, Time = time, Delay = delay, Long = 6 })
		furrow(ctx, range, width, delay, time, 10)
		if wind then
			for k = 1, 5 do
				Themes.spike(t, spot(ctx, range * k / 5.5, (k % 2 * 2 - 1) * width * 0.45), 5, delay + k / 5.5 * time)
			end
		else
			Shapes.cracks(t, spot(ctx, 3), range * 0.8, ctx.Feet, { Count = 2, Dir = ctx.Look, Spread = 0.16, Steps = 6, Delay = delay + 0.05, Width = 0.7, Life = 1.1 })
		end
		task.delay(delay, boom, ctx, ctx.Origin, 1)
		task.delay(delay + time * 0.95, Themes.blast, t, ctx.Origin + ctx.Look * range, width * 0.55, { Small = true, Motes = 5 })
	end
	Pixels.flash(ctx.Origin + ctx.Look * 6, t.Color, 46, 8, 0.45)
end

-- Hươu linh thú: thân trong mờ phát sáng, bờm và gạc rực; mảnh = { vị trí, cỡ, tone, xoay, nhịp chân, độ trong, phụ }
local BEAST = {
	{ V(0, 2.1, 0.1), V(1.15, 1.25, 2.9), 2, CF(), 0, 0.15 }, { V(0, 2.35, -1.05), V(1.25, 1.5, 1.1), 1.5, A(0.2, 0, 0), 0, 0.1 }, { V(0, 3.2, -1.85), V(0.62, 1.8, 0.7), 1.6, A(-0.6, 0, 0), 0, 0.1 },
	{ V(0, 4.05, -2.55), V(0.62, 0.62, 1.05), 1, A(-0.25, 0, 0), 0, 0 }, { V(0, 3.85, -3.15), V(0.4, 0.4, 0.6), 0, A(-0.25, 0, 0), 0, 0 },
	{ V(-0.4, 1, -1.05), V(0.32, 2, 0.36), 2.3, CF(), 1, 0.1 }, { V(0.4, 1, -0.85), V(0.32, 2, 0.36), 2.3, CF(), 0.7, 0.1 }, { V(-0.4, 1, 1.15), V(0.36, 2, 0.4), 2.5, CF(), -1, 0.1 }, { V(0.4, 1, 1.35), V(0.36, 2, 0.4), 2.5, CF(), -0.7, 0.1 },
	{ V(-0.55, 5, -2.2), V(0.18, 1.7, 0.18), 0, A(0.3, 0, 0.5), 0, 0 }, { V(0.55, 5, -2.2), V(0.18, 1.7, 0.18), 0, A(0.3, 0, -0.5), 0, 0 }, { V(-1.05, 5.8, -2.3), V(0.15, 1.2, 0.15), 0.5, A(-0.6, 0, 0.1), 0, 0 }, { V(1.05, 5.8, -2.3), V(0.15, 1.2, 0.15), 0.5, A(-0.6, 0, -0.1), 0, 0 },
	{ V(-1.15, 5.1, -2.4), V(0.14, 0.9, 0.14), 0.5, A(-0.5, 0, 1.1), 0, 0, true }, { V(1.15, 5.1, -2.4), V(0.14, 0.9, 0.14), 0.5, A(-0.5, 0, -1.1), 0, 0, true },
	{ V(0, 3.5, -1.25), V(0.22, 1.9, 0.9), 0.8, A(-0.7, 0, 0), 0, 0.1, true }, { V(0, 2.9, 1.7), V(0.4, 0.8, 0.5), 0.4, A(0.6, 0, 0), 0, 0 }, { V(0, 2.3, 0), V(2.2, 2.2, 4.4), 2, CF(), 0, 0.82, true },
}
local function stampede(ctx, delay: number, lane: number, scale: number, lite: boolean)
	local info, t = ctx.Info, ctx.Theme
	local time = info.Range / WAVE_SPEED
	local start = ctx.Origin + ctx.CF.RightVector * lane
	local function body(T: number, k: number): CFrame
		local at = start + ctx.Look * info.Range * k
		local y = Themes.ground(at.X, at.Z, ctx.Feet) + 0.2
		local beat = T * 20 + lane
		return CFrame.lookAt(V(at.X, y, at.Z), V(at.X, y, at.Z) + ctx.Look) * CF(0, math.abs(math.sin(beat)) * 1.1 * scale, 0) * A(math.sin(beat) * 0.14, 0, 0)
	end
	for _, piece in BEAST do
		if lite and piece[7] then
			continue
		end
		spawn({
			Pos = start, Life = time * 1.08, Delay = delay, Size = piece[2] * scale, Colors = { Shapes.tone(t, piece[3]) }, Alpha = piece[6], Grow = 0.12, Hold = 0.85,
			Fn = function(p, k)
				local cf = body(p.T, k) * CF(piece[1] * scale) * piece[4]
				return if piece[5] ~= 0 then cf * CF(0, scale, 0) * A(math.sin(p.T * 20 + lane) * 0.9 * piece[5], 0, 0) * CF(0, -scale, 0) else cf
			end,
		})
	end
	Shapes.comet(t, function(T)
		return (body(T, math.min(1, T / time)) * CF(0, 2.6 * scale, 1.4 * scale)).Position
	end, { Width = 1.7 * scale, Lag = 0.16, Life = time * 1.08, Delay = delay, Lite = lite })
end
SIGN["Spirit Stampede"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local time = info.Range / WAVE_SPEED
	for i = 1, info.Hits do
		local delay = (i - 1) * 0.3
		for lane = -1, 1 do
			stampede(ctx, delay + math.abs(lane) * 0.07, lane * info.Width * 0.34, if lane == 0 then 2 else 1.5, lane ~= 0)
		end
		furrow(ctx, info.Range, info.Width, delay, time, 8, { Color = t.Smoke[2] })
		for k = 1, 5 do
			local side = (k % 2 * 2 - 1) * info.Width * 0.3
			Themes.motes(t, spot(ctx, info.Range * k / 5, side) + V(0, 1, 0), info.Width * 0.35, 2, { Delay = delay + k / 5 * time })
			if k % 2 == 1 then
				Themes.spike(t, spot(ctx, info.Range * k / 5.5, -side), 3.8, delay + k / 5.5 * time)
			end
		end
		task.delay(delay, boom, ctx, ctx.Origin, 1)
	end
	Pixels.flash(ctx.Origin + ctx.Look * 8, t.Color, 50, 8, 0.9)
end

-- Vết rách không gian: lưỡi liềm tím bay qua, sau lưng khe đen viền sáng há ra dọc đường
SIGN["Void Rift"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	local time = range / WAVE_SPEED
	Shapes.stroke(t, { CF = ctx.CF * CF(0, 1, 1) * A(0, 0, rad(-14)), Radius = 8.4, From = -120, To = 120, Width = 3, Life = 0.34, Sweep = 0.09 })
	moon(ctx, { Width = width * 1.3, Range = range, Time = time, Pitch = 66, Rise = 4, W = 0.5 })
	Shapes.wake(t, ctx.CF * CF(0, 1.5, -4), { Range = range, Wide = width, High = 6, Count = 14, Time = time, Long = 6 })
	local n = math.floor(range / 10)
	for k = 1, n do
		local delay = k * 10 / WAVE_SPEED
		local at = spot(ctx, k * 10 - 3, (k % 2 * 2 - 1) * width * 0.14)
		local tilt = 0.3 * (k % 2 * 2 - 1)
		local cf = CF(at + V(0, 5.6, 0)) * ctx.CF.Rotation * A(0, 0, tilt) * A(PI / 2, 0, 0) * A(0, 0, PI / 2)
		-- khe: viền tím sáng phía sau, ruột đen phía trước
		Shapes.group(t, Shapes.lens(0.26), { CF = cf, Scale = 12.5, Life = 0.95, Delay = delay, Grow = 0.1, Hold = 0.6 })
		Shapes.group({ Light = t.Ink, Color = t.Ink, Deep = t.Color, Ink = t.Ink }, Shapes.lens(0.16), { CF = cf * CF(0, 0, 0) + ctx.Look * -0.5, Scale = 11, Life = 0.95, Delay = delay, Grow = 0.1, Hold = 0.6, Matte = true })
		Shapes.scorch(t, at, width * 0.3, 1.1, ctx.Feet, { Delay = delay })
		Themes.motes(t, at + V(0, 3, 0), 6, 4, { Delay = delay + 0.05, Over = 0.3 })
	end
	Shapes.cracks(t, spot(ctx, 3), range * 0.9, ctx.Feet, { Count = 2, Dir = ctx.Look, Spread = 0.2, Steps = 7, Delay = 0.05, Width = 1, Life = 1.4 })
	boom(ctx, ctx.Origin, 1.3)
	Pixels.flash(ctx.Origin + ctx.Look * 8, t.Color, 56, 9, 0.7)
end

-- ===== Nổ quanh người =====
local function novaHits(ctx, hit: (number, Vector3, Vector3) -> ())
	for i = 1, ctx.Info.Hits do
		task.delay(0.15 + (i - 1) * 0.22, function()
			local c = ctx.At()
			hit(i, c, groundAt(ctx, c))
		end)
	end
end

function Skill.nova(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range or info.Radius
	novaHits(ctx, function(i, c, feet)
		if info.Hits < 4 then
			local r = range * (0.45 + 0.55 * i / info.Hits)
			impact(ctx, feet, r, { Puffs = 7, Double = i == info.Hits, Power = 1.5 })
			Themes.spikes(t, feet, r * 0.7, 6 + i, 5 * ctx.Big, 0.04, feet.Y)
		else
			Shapes.shock(t, feet, range, ctx.Feet, { Height = 2.4, Light = true })
			Shapes.stroke(t, { CF = CFrame.lookAt(c, c + ctx.Look) * A(rnd(-0.3, 0.3), i * 1.4, 0), Radius = range * 0.5, From = -100, To = 130, Width = 3, Life = 0.32, Sweep = 0.1 })
			Themes.motes(t, feet + V(0, 1, 0), range * 0.7, 6)
			boom(ctx, c, 0.8)
		end
	end)
end

-- Nện đất: khe nứt dung nham toả ra, đá tảng dựng lên quanh người, bụi vàng hắt ngang
SIGN["Ground Slam"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	-- lấy đà: vệt kiếm bổ thẳng từ trên xuống
	Shapes.stroke(t, { CF = ctx.CF * CF(0, 1, 0) * A(0, 0, rad(88)), Radius = 6.4, From = -150, To = 60, Width = 2.8, Life = 0.32, Sweep = 0.13 })
	novaHits(ctx, function(_, _, feet)
		impact(ctx, feet, range, { Height = 4, Puffs = 7, Cracks = 8, Rocks = 12, Double = true })
		Shapes.dust(feet + V(0, 0.6, 0), range * 0.75, 14, { Size = 1.5, Color = t.Smoke[1], Life = 0.65 })
		for i = 0, 6 do
			local a = i / 7 * PI2 + 0.2
			local dir = V(math.cos(a), 0, math.sin(a))
			local rock = if i % 2 == 0 then rgb(150, 124, 104) else rgb(116, 96, 92)
			if dir:Dot(ctx.Look) > -0.55 then -- chừa phía máy quay
				Shapes.slab(groundAt(ctx, feet + dir * range * 0.46), dir, 4 + i % 3, rock, { Delay = 0.03 })
			end
			Shapes.slab(groundAt(ctx, feet + A(0, 0.45, 0) * dir * range * 0.8), dir, 2.6 + i % 2, rock, { Delay = 0.1 })
		end
	end)
end

-- Bùng sao: ngôi sao khổng lồ trải trên đất, sao nhỏ bắn ra năm hướng
SIGN["Star Burst"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	local star = Shapes.star(5, 0.46, 0.05)
	novaHits(ctx, function(_, c, feet)
		impact(ctx, feet, range, { Height = 2.6, Puffs = 4, Double = true, Clean = true, Soft = true, Size = 0.8 })
		Shapes.group(t, star, { CF = Shapes.plane(feet, range * 0.7, ctx.Feet, 0.7, ctx.Look) * Shapes.Upright, Scale = range * 0.6, Life = 0.9, Grow = 0.2, Hold = 0.4, Spin = V(1.2, 0, 0), Alpha = 0.3, Fade = true })
		for i = 0, 4 do
			local a = i / 5 * PI2 + 0.3
			local dir = V(math.cos(a), 0, math.sin(a))
			local goal = groundAt(ctx, feet + dir * range * 0.95) + V(0, 1.2, 0)
			Projectiles.launch(c, function()
				return goal
			end, { Shape = "star", Theme = t, Time = 0.45, Scale = 1.3, Curve = V(0, 11, 0), Trail = 12, Tail = 0.9, Land = function(at)
				Shapes.flare(t, at, 4.4, { Life = 0.2 })
				Shapes.sparks(t, at, 4, { Speed = 22 })
				Shapes.loop(t, { CF = CF(groundAt(ctx, at) + V(0, 0.6, 0)), Radius = 4, Width = 0.4, Life = 0.35, Lite = true })
			end })
		end
		Themes.motes(t, feet, range * 0.7, 14, { Delay = 0.1, Over = 0.4 })
	end)
end

-- Bông tuyết khổng lồ dưới chân và hai vòng tinh thể băng mọc lan ra
SIGN["Frost Nova"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	novaHits(ctx, function(_, _, feet)
		impact(ctx, feet, range, { Height = 3, Puffs = 5, Double = true })
		Shapes.group(t, Shapes.mark("Ice"), { CF = Shapes.plane(feet, range * 0.7, ctx.Feet, 0.6, ctx.Look), Scale = range * 0.6, Life = 1.2, Grow = 0.12, Hold = 0.5, Alpha = 0.15, Fade = true })
		Themes.spikes(t, feet, range * 0.48, 5, 4.4, 0.03, feet.Y)
		Themes.spikes(t, feet, range * 0.86, 9, 7.8, 0.12, feet.Y)
		Themes.motes(t, feet + V(0, 1, 0), range * 0.8, 14, { Delay = 0.1, Over = 0.5 })
	end)
end

-- Ba cú giậm: khe dung nham và vòng lửa lan dần
SIGN["War Stomp"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	novaHits(ctx, function(i, _, feet)
		local last = i == info.Hits
		local r = info.Range * (0.4 + 0.2 * i)
		impact(ctx, feet, r, { Puffs = 2 + i, Height = 2.6 + i, Power = 1.5, Light = not last, Cracks = if last then 5 else 3, Clean = not last, Rocks = 2 + i * 2, Double = last })
		local n = amount(3 + i)
		for k = 1, n do
			local a = k / n * PI2 + i
			Shapes.flame(t, groundAt(ctx, feet + V(math.cos(a), 0, math.sin(a)) * r * 0.78), 3.6 + i * 1.1, 0.03, 0.7)
		end
	end)
end

-- Bộc phá: hào quang lửa vàng bốc cuộn quanh người rồi nổ tung, sáu lưỡi kiếm sáng văng ra
SIGN["Burst"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	Shapes.gust(t, ctx.At, 4.4, { Life = 0.5, High = 5, Count = 5 })
	novaHits(ctx, function(_, c, feet)
		impact(ctx, feet, range, { Height = 5, Puffs = 5, Double = true, Power = 2.4, Cracks = 8, Rocks = 10 })
		Shapes.pillar(t, feet, 44, 1.7, { Life = 0.7, Extend = 0.05, Pulse = true, Twist = 2 })
		-- hào quang: lửa vàng liếm lên quanh thân
		local many7 = amount(7)
		for i = 1, many7 do
			local a = i / many7 * PI2
			Shapes.flame(t, feet + V(math.cos(a), 0, math.sin(a)) * 3.4, 6 + (i % 3) * 1.6, 0.02 + (i % 3) * 0.06, 0.8)
		end
		for i = 0, 5 do
			local a = i / 6 * PI2 + 0.3
			local dir = V(math.cos(a), 0, math.sin(a))
			local from = CFrame.lookAt(c + dir * 3, c + dir * 4) * A(-0.25, 0, PI / 2)
			local far = groundAt(ctx, c + dir * range * 0.88) + V(0, 2.6, 0)
			Shapes.ray(t, from.Position, far, { Width = 1.6, Life = 0.4, Extend = 0.1, Lite = true })
			Shapes.group(t, Shapes.SwordLite, { CF = from, To = CFrame.lookAt(far, far + dir - V(0, 1.1, 0)) * A(0, 0, PI / 2), Scale = 7.5, Life = 0.95, Grow = 0.1, Hold = 0.8, Flash = true })
		end
		Themes.motes(t, feet, 6, 14, { Delay = 0.1, Over = 0.6 })
	end)
end

-- Bão cát: lốc cát khổng lồ quấn quanh người, lưỡi cát quét từng nhịp
SIGN["Sandstorm"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	local life = 0.15 + info.Hits * 0.22 + 0.55
	local function feet()
		return groundAt(ctx, ctx.At())
	end
	Shapes.tornado(t, feet, 19, math.min(11, range * 0.5), { Life = life, Turn = 11, Levels = 6, Per = 8, Matte = true })
	Shapes.scorch(t, feet(), range * 0.5, life + 0.4, ctx.Feet, { Color = t.Deep })
	novaHits(ctx, function(i, c, floor)
		Shapes.shock(t, floor, range, ctx.Feet, { Height = 3, Offset = i, Light = i % 2 == 0 })
		Shapes.stroke(t, { CF = CFrame.lookAt(c, c + ctx.Look) * CF(0, -0.6, 0) * A(rnd(-0.12, 0.12), i * 1.7, rad(8)), Radius = range * 0.66, From = -110, To = 120, Width = 3.2, Life = 0.34, Sweep = 0.12, Lite = i % 2 == 0 })
		Shapes.dust(floor + V(0, 0.8, 0), range * 0.85, 9, { Size = 1.7, Color = t.Smoke[1], Life = 0.6 })
		Themes.motes(t, floor + V(0, 0.6, 0), range * 0.8, 6)
		boom(ctx, c, 1.1)
	end)
	Pixels.flash(ctx.Origin + V(0, 6, 0), t.Color, 56, 8, life)
end

-- Vũ điệu hoa: bông hoa khổng lồ nở dưới chân, bão cánh hoa và vệt quạt hồng
SIGN["Dance of Petals"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	local life = 0.15 + info.Hits * 0.22 + 0.5
	Shapes.blaze(t, ctx.Origin, range * 0.5, ctx.Feet, { Life = 0.5, Soft = true })
	Shapes.group(t, Shapes.flower(6), { CF = Shapes.plane(ctx.Origin, range * 0.6, ctx.Feet, 0.6, ctx.Look), Scale = range * 0.36, Life = life + 0.2, Grow = 0.14, Hold = 0.6, Spin = V(0, 1.4, 0), Alpha = 0.3, Fade = true })
	-- cánh hoa cuộn quanh người thành ba tầng
	local n = amount(22)
	for i = 1, n do
		local a, r, y, s = i * 2.4, range * (0.3 + (i % 5) * 0.13), (i % 6) * 1.7 - 1.5, rnd(0.9, 1.5)
		for half = 0, 1 do
			spawn({
				Shape = "Cylinder", Pos = ctx.Origin, Life = life, Size = V(0.1, s, s), Colors = { if (i + half) % 3 == 0 then WHITE elseif half == 0 then t.Light else t.Color }, Grow = 0.1, Hold = 0.85,
				Fn = function(p)
					local b = a + p.T * (8.5 - r * 0.14)
					return CF(ctx.At() + V(math.cos(b) * r, y + math.sin(p.T * 6 + i), math.sin(b) * r)) * A(p.T * 6 + i, b, p.T * 7) * CF(0, 0, half * s * 0.5)
				end,
			})
		end
	end
	Shapes.gust(t, ctx.At, range * 0.42, { Life = life, High = 7, Count = 5, Width = 0.8 })
	novaHits(ctx, function(i, c, feet)
		local s = if i % 2 == 0 then 1 else -1
		Shapes.stroke(t, { CF = CFrame.lookAt(c, c + ctx.Look) * A(rnd(-0.15, 0.15), i * 1.9, rad(16 * s)), Radius = range * 0.5, From = -110 * s, To = 120 * s, Width = 3, Life = 0.32, Sweep = 0.1, Lite = i % 2 == 1 })
		if i % 2 == 0 then
			Shapes.shock(t, feet, range, ctx.Feet, { Height = 2, Offset = i, Light = true })
		end
		boom(ctx, c, 0.9)
	end)
	task.delay(life - 0.25, function()
		local at = groundAt(ctx, ctx.At())
		Shapes.loop(t, { CF = CF(at + V(0, 1, 0)), Radius = range, From = 0.2, Width = 1.2, Life = 0.55, Core = true })
		Themes.motes(t, at + V(0, 2, 0), range * 0.7, 16, { Over = 0.2 })
	end)
	Pixels.flash(ctx.Origin + V(0, 5, 0), t.Color, 54, 8, life)
end

-- Nghìn bóng: sân bóng tối, phân thân lao vào từ mọi hướng, vết chém chữ X, nhát cuối xé toạc
SIGN["Thousand Shadows"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	local life = 0.15 + info.Hits * 0.22 + 0.5
	Shapes.scorch(t, ctx.Origin, range * 0.86, life + 0.3, ctx.Feet, { Spikes = 12 })
	Shapes.scorch(t, ctx.Origin, range * 0.5, life + 0.3, ctx.Feet, { Lift = 0.44, Spikes = 0 })
	Shapes.border(t, ctx.Origin, range * 0.95, life, ctx.Feet, { Turn = -1.4, Count = 12 })
	Shapes.puffs(t, ctx.Origin - V(0, 1.6, 0), 9, 8, { Dark = true, Flat = true, Life = 0.7 })
	novaHits(ctx, function(i, c, _)
		local a = i / info.Hits * PI2 * 2
		local out = V(math.cos(a), 0, math.sin(a))
		local character = ctx.Player.Character
		local from, to = c + out * range * 0.62, c - out * range * 0.5
		if character then
			Effects.ghost(character, t.Color, 0.4, CFrame.lookAt(from, V(c.X, from.Y, c.Z)))
		end
		Shapes.ray(t, from + V(0, 0.5, 0), to + V(0, 1.5, 0), { Width = 1.5, Life = 0.32, Extend = 0.05 })
		for s = -1, 1, 2 do
			Shapes.group(t, Shapes.lens(0.1), { CF = Shapes.facing(c + out * range * 0.36 + V(0, 1.5, 0)) * A(s * 0.85 + rnd(-0.2, 0.2), 0, 0) * A(PI / 2, 0, 0), Scale = 14, Life = 0.28, Delay = (s + 1) * 0.03, Grow = 0.2, Hold = 0.4 })
		end
		Themes.motes(t, c + out * range * 0.4, 4, 3)
		Shapes.stroke(t, { CF = CFrame.lookAt(c, c + out) * A(0, 0, rad(if i % 2 == 0 then 28 else -28)), Radius = 8.5, From = -110, To = 110, Width = 2.6, Life = 0.26, Sweep = 0.06, Lite = true })
		boom(ctx, c, 0.95)
	end)
	task.delay(life - 0.35, function()
		local c = ctx.At()
		impact(ctx, groundAt(ctx, c), range, { Height = 4, Puffs = 6, Power = 2, Cracks = 8, Double = true })
		for s = -1, 1, 2 do
			Shapes.group(t, Shapes.lens(0.07), { CF = Shapes.facing(c + V(0, 3, 0)) * A(s * 0.75, 0, 0) * A(PI / 2, 0, 0), Scale = 30, Life = 0.36, Grow = 0.14, Hold = 0.45 })
		end
	end)
	Pixels.flash(ctx.Origin + V(0, 5, 0), t.Color, 56, 9, life)
end

-- ===== Mưa đòn =====
-- Each: số viên mỗi nhịp, Boom: cỡ nổ, Tail: cỡ đuôi, Stick: hình cắm lại trên đất
local RAIN = {
	["Meteor Rain"] = { Shape = "meteor", Scale = 1.5, Each = 2, Boom = 8, Trail = 26, Tail = 1, Rock = true, Fire = true },
	["Arrow Rain"] = { Shape = "arrow", Scale = 1.8, Each = 3, Boom = 4, Stick = "arrow", Target = true, Trail = 6 },
	["Falling Sakura"] = { Shape = "petal", Scale = 2.4, Each = 3, Boom = 4.4, Stick = "flower", Tree = true },
	["Falling Stars"] = { Shape = "star", Scale = 2.4, Each = 2, Boom = 6.5, Trail = 20, Tail = 0.9, Star = true },
	["Blizzard"] = { Shape = "shard", Scale = 2.2, Each = 2, Boom = 5, Stick = "crystal", Cloud = true },
	["Doomsday Black Hole"] = { Shape = "orb", Scale = 1.6, Each = 2, Boom = 6.5, Hole = true, Trail = 24 },
	["Ten Thousand Swords"] = { Shape = "sword", Scale = 2, Each = 2, Boom = 4.4, Stick = "sword", Gate = true, Trail = 6 },
}
local FALL = {
	Fire = { Shape = "meteor", Scale = 1.2, Each = 2, Boom = 6 }, Neutral = { Shape = "star", Scale = 1.6, Each = 2, Boom = 6 }, Ice = { Shape = "shard", Scale = 1.8, Each = 2, Boom = 5, Stick = "crystal" },
	Nature = { Shape = "thorn", Scale = 2, Each = 2, Boom = 5 }, Light = { Shape = "sword", Scale = 1.7, Each = 2, Boom = 5, Stick = "sword" }, Earth = { Shape = "meteor", Scale = 1.2, Each = 2, Boom = 6, Rock = true },
	Wind = { Shape = "shuriken", Scale = 2, Each = 3, Boom = 5 }, Dark = { Shape = "orb", Scale = 1.6, Each = 2, Boom = 5 },
}

-- Hố đen: cầu đen tuyền, vành sáng gắt ôm quanh, đĩa vật chất nghiêng xoay và các mảnh rơi vào tâm
local function blackHole(ctx, eye: Vector3, size: number, life: number)
	local t = ctx.Theme
	local violet = t.Element ~= "Dark"
	Shapes.orb(t, size, { At = eye, Life = life, Core = if violet then t.Ink else rgb(8, 2, 16), Rim = t.Color, Flat = true, Matte = true, Grow = 0.16, Hold = 0.88, End = 1.3 })
	-- vành sáng luôn quay về máy quay
	Shapes.loop(t, { Frame = function()
		return Shapes.facing(eye) * A(0, 0, PI / 2)
	end, Radius = size * 1.08, Width = size * 0.16, Life = life, Even = true, Core = true, From = 0.2 })
	-- hai đĩa vật chất
	for i = 0, 1 do
		Shapes.loop(t, { CF = CF(eye) * A(0.3 - i * 0.12, 0, 0.32), Radius = size * (1.75 + i * 0.5), Width = size * (0.3 - i * 0.12), Life = life, Even = true, Core = i == 0, From = 0.2, Tone = 1.2 + i * 0.6, Lite = i == 1 })
		Shapes.group(t, Shapes.hoop(14, 0.07, 0.03, 0.8 + i, true), { CF = CF(eye) * A(0.3 - i * 0.12, 0, 0.32), Scale = size * (2 + i * 0.5), Life = life, Spin = V(0, 6 - i * 2.4, 0), Grow = 0.16, Hold = 0.88 })
	end
	Pixels.emitter(16, function()
		local a, r = math.random() * PI2, size * rnd(2.4, 4)
		local y = rnd(-1, 1) * size * 0.8
		spawn({
			Pos = eye, Life = rnd(0.45, 0.8), Colors = { t.Deep, t.Color, t.Light, WHITE },
			SizeFn = function(_, k)
				return V(0.24, 0.24, 0.5 + 2.4 * k) * (1.1 - k * 0.5)
			end,
			Fn = function(_, k)
				local b, q = a + k * k * 3, r * (1 - k * 0.85)
				local at = eye + V(math.cos(b) * q, y * (1 - k) + math.sin(b) * q * 0.2, math.sin(b) * q)
				return CFrame.lookAt(at, eye)
			end,
		})
	end, life - 0.4)
end

-- Chòm sao treo trên trời: các chấm sao nối bằng nét sáng mảnh
local STARS = { V(-0.9, 0, 0.3), V(-0.5, 0, -0.45), V(-0.1, 0, 0.1), V(0.35, 0, -0.5), V(0.6, 0, 0.35), V(0.95, 0, -0.1) }
local function constellation(ctx, center: Vector3, size: number, life: number)
	local t = ctx.Theme
	local prev
	for i, star in STARS do
		local at = center + ctx.CF.RightVector * star.X * size - ctx.Look * star.Z * size * 0.5 + V(0, star.Z * size * 0.4, 0)
		local delay = i * 0.04
		Shapes.group(t, Shapes.gem(5), { Frame = function(_, T)
			return Shapes.facing(at) * A(T * 1.4 + i, 0, 0)
		end, Scale = if i % 2 == 0 then 2.6 else 1.9, Life = life - delay, Delay = delay, Grow = 0.08, Hold = 0.88, Flash = 0.06 })
		Shapes.glow(t, at, 3.4, { Life = life - delay, Delay = delay, Grow = 0.1, Hold = 0.85, Low = true, Power = 0.7 })
		if prev then
			Pixels.beam({ From = prev, To = at, W0 = 0.22, W1 = 0.22, Color = { WHITE, t.Light }, Emission = 0.8, Life = life - delay, Delay = delay, Fade = 0.85, Segments = 1 })
		end
		prev = at
	end
end

function Skill.rain(ctx)
	local info = ctx.Info
	local range = info.Range
	local center = spot(ctx, info.Cast or range * 0.8) -- Cast: quãng người chơi ngắm
	local style: any = RAIN[info.Name or ""] or (if info.Ammo == "arrow" then RAIN["Arrow Rain"] else FALL[ctx.Theme.Element])
	if style.Fire then
		ctx.Theme = FIRE
	end
	local t = ctx.Theme
	local whole = 0.35 + (info.Hits - 1) * 0.3 -- lúc nhịp cuối chạm đất
	-- tín hiệu bắn từ người lên trời
	Shapes.ray(t, ctx.Origin + V(0, 2, 0), ctx.Origin + V(0, 44, 0) + ctx.Look * 14, { Width = 1.6, Life = 0.42, Extend = 0.1 })
	Shapes.flare(t, ctx.Origin + V(0, 3.4, 0), 4.4, { Life = 0.2 })
	Shapes.border(t, center, range * 0.95, whole + 0.5, ctx.Feet, { Turn = 0.6 })
	Shapes.scorch(t, center, range * 0.6, whole + 0.7, ctx.Feet, { Color = if HARD[t.Element] then nil else t.Deep })
	if style.Target then
		-- tâm ngắm: vòng trong và bốn vạch
		Shapes.border(t, center, range * 0.42, whole + 0.4, ctx.Feet, { Turn = -0.8, Count = 4, Wide = 0.8 })
		for i = 1, amount(8) do -- loạt tên bắn vọt lên trước
			local side = (i - 4.5) * 0.9
			local from = ctx.CF * CF(side * 0.4, 2.4, -1)
			local cf = CFrame.lookAt(from.Position, from.Position + V(0, 1, 0) + ctx.Look * 0.35 + ctx.CF.RightVector * side * 0.05)
			spawn({ CF = cf, To = cf * CF(0, 0, -50), Size = V(0.24, 0.24, 5), Life = 0.3, Delay = i * 0.02, Colors = { WHITE, t.Light }, Ease = "Linear" })
		end
	elseif not style.Hole and not style.Gate then
		mark(ctx, center, range * 0.5, whole + 0.4, { Turn = -1, Glow = false })
	end
	local high = center + V(0, 34, 0)
	if style.Hole then
		high = center + V(0, 17, 0)
		blackHole(ctx, high, 7, whole + 0.35)
		Shapes.pillar(t, center, 14, 1.6, { Life = whole + 0.3, Pulse = true, Hold = 0.85 })
		task.delay(whole + 0.3, function()
			Themes.blast(t, high, 13, { Motes = 14, Count = 14 })
			Shapes.loop(t, { CF = CF(high) * A(0.3, 0, 0.3), Radius = 30, From = 0.1, Width = 2.2, Life = 0.7, Core = true })
			impact(ctx, center, range, { Height = 5, Puffs = 6, Power = 2.6, Cracks = 9, Double = true })
		end)
	elseif style.Cloud then
		-- mây tuyết khối xếp lớp: đáy xanh sẫm, đỉnh trắng, cả đám trôi chậm
		local many20 = amount(20)
		for i = 1, many20 do
			local a, r = i * 2.4, range * 0.66 * math.sqrt(i / many20)
			local top = i % 2
			local at = center + V(math.cos(a) * r, 25 + top * 2.6 + rnd(-0.6, 0.6), math.sin(a) * r)
			local wide = rnd(10, 14) * (1.15 - 0.4 * i / many20)
			spawn({ CF = CF(at) * A(0, rnd(-0.3, 0.3), 0), To = CF(at + V(4, 0, 2)) * A(0, rnd(-0.2, 0.2), 0), Size = V(wide, wide * 0.4, wide * 0.85), Life = whole + 0.5, Delay = i * 0.01, Colors = { if top == 1 then t.Smoke[1] else t.Smoke[2]:Lerp(t.Deep, 0.35) }, Matte = true, Grow = 0.12, Hold = 0.84, Ease = "Linear" })
		end
		Pixels.emitter(22, function()
			-- tuyết quất chéo
			local at = center + V(rnd(-1, 1) * range, rnd(4, 22), rnd(-1, 1) * range)
			spawn({ CF = CFrame.lookAt(at, at + V(1, -1.3, 0.5)), To = CFrame.lookAt(at, at + V(1, -1.3, 0.5)) * CF(0, 0, -12), Size = V(0.14, 0.14, 2.6), Life = 0.35, Colors = { WHITE, t.Light }, Ease = "Linear", Alpha = 0.15, Low = true })
		end, whole)
	elseif style.Star then
		constellation(ctx, center + V(0, 26, 0), range * 0.7, whole + 0.5)
	elseif style.Gate then
		-- cổng vàng trên trời; nhát cuối là thanh kiếm khổng lồ
		local gate = CF(center + V(0, 32, 0)) * A(0.3, 0, 0)
		Shapes.group(t, Shapes.sigil(8, true), { CF = gate, Scale = range * 0.6, Life = whole + 0.5, Grow = 0.1, Hold = 0.9, Spin = V(0, 1.4, 0) })
		Shapes.loop(t, { CF = gate, Radius = range * 0.66, Width = 1, Life = whole + 0.5, Even = true, Core = true })
		Shapes.glow(t, gate.Position, range * 0.5, { Life = whole + 0.5, Hold = 0.8, Power = 0.5 })
		local down = CF(center) * A(-PI / 2, 0, 0) * A(0, 0, 0.5)
		Shapes.group(t, Shapes.Sword, { CF = down * CF(0, 0, 62), To = down * CF(0, 0, 13), Ease = "In", Scale = 34, Life = 0.4, Delay = whole - 0.4, Grow = 0.2, Hold = 1 })
		Shapes.group(t, Shapes.Sword, { CF = down * CF(0, 0, 13), Scale = 34, Life = 1, Delay = whole, Grow = 0, Hold = 0.7, Fade = true })
		task.delay(whole, function()
			impact(ctx, center, range, { Height = 6, Puffs = 6, Power = 3, Cracks = 9, Double = true })
			Shapes.pillar(t, center, 50, 2.4, { Life = 0.6, Twist = 2 })
		end)
	elseif style.Tree then
		Shapes.gust(t, center + V(0, 2, 0), range * 0.7, { Life = whole + 0.3, High = 9, Count = 5, Width = 0.8 })
		Pixels.emitter(12, function()
			Themes.motes(t, center + V(0, rnd(6, 20), 0), range * 0.8, 2)
		end, whole)
	end
	for i = 1, info.Hits do
		for j = 1, style.Each do
			local a, r = math.random() * PI2, math.sqrt(math.random()) * range * 0.85
			local target = groundAt(ctx, center + V(math.cos(a) * r, 0, math.sin(a) * r))
			local from = if style.Hole then high elseif style.Target then target - ctx.Look * 16 + V(0, 52, 0) else target + V(-13, 52, 9)
			Projectiles.launch(from, function()
				return target
			end, {
				Shape = style.Shape, Theme = t, Time = 0.34, Delay = (i - 1) * 0.3 + (j - 1) * 0.05, Scale = style.Scale, Trail = style.Trail or 14, Tail = style.Tail, Lite = j > 1,
				Curve = if style.Hole then V(math.cos(a), 0.5, math.sin(a)) * 13 else nil,
				Land = function(at)
					local lead = j == 1
					if lead then
						Themes.blast(t, at + V(0, 1.2, 0), style.Boom, { Small = true, Count = 5, Motes = 3, Floor = at.Y })
						Shapes.loop(t, { CF = Shapes.plane(at, 4, ctx.Feet, 0.6), Radius = style.Boom * 1.1, From = 0.1, Width = 0.7, Life = 0.42, Core = true, Lite = true })
						boom(ctx, at, if ctx.Ult then 1.3 else 1)
					else
						Shapes.puffs(t, at + V(0, 1, 0), style.Boom * 0.42, 3)
						Shapes.sparks(t, at, 3, { Speed = 24 })
					end
					if style.Rock and lead then
						Shapes.cracks(t, at, style.Boom * 0.9, ctx.Feet, { Count = 5, Steps = 2, Width = 0.7 })
						Shapes.debris(t, at, 5, { Color = rgb(112, 84, 78) })
					elseif style.Star and lead then
						Shapes.group(t, Shapes.gem(5), { CF = Shapes.plane(at, 4, ctx.Feet, 0.6) * Shapes.Upright, Scale = 4.6, Life = 0.7, Grow = 0.2, Hold = 0.55, Spin = V(2, 0, 0), Fade = true })
						Shapes.pillar(t, at, 24, 0.6, { Life = 0.4 })
					end
					if style.Stick == "sword" then
						Shapes.group(t, Shapes.SwordLite, { CF = CF(at + V(0, 3, 0)) * A(0, a, 0) * A(-PI / 2 + rnd(-0.2, 0.2), 0, 0), Scale = 8.6, Life = 0.7, Grow = 0, Hold = 0.75 })
					elseif style.Stick == "crystal" then
						Themes.spike(t, at, 5, 0)
					elseif style.Stick == "flower" and lead then
						Shapes.group(t, Shapes.flower(5), { CF = Shapes.plane(at, 4, ctx.Feet, 0.6), Scale = 4.4, Life = 0.8, Grow = 0.2, Hold = 0.65, Spin = V(0, 1.5, 0) })
					elseif style.Stick == "arrow" then
						local stuck = CFrame.lookAt(at + V(0, 2.4, 0) - ctx.Look * 0.7, at) * A(0, 0, a)
						Shapes.group(t, Shapes.ArrowLite, { CF = stuck, Scale = 7, Life = 0.95, Grow = 0, Hold = 0.75 })
					end
				end,
			})
		end
	end
end

-- ===== Tăng sức mạnh =====
-- Mặt quỷ hiện sau lưng: sừng cong, mắt xếch, nanh, mặt phẳng XY nhìn theo -Z
local ONI = Shapes.made("oni", function(list)
	for s = -1, 1, 2 do
		for i = 0, 4 do -- sừng cong năm đốt, nhỏ dần
			local a = 0.35 + i * 0.3
			Shapes.put(list, "Block", CF(s * (0.52 + math.sin(a) * 0.42), 0.42 + i * 0.2, 0) * A(0, 0, s * -(0.75 - i * 0.3)), V(0.24 - i * 0.04, 0.27, 0.2 - i * 0.03), 2.8 - i * 0.45)
		end
		Shapes.tri(list, CF(s * 0.8, 1.38, 0) * A(0, 0, s * 0.5) * A(0, PI / 2, 0), 0.1, 0.34, 0.08, 0.6)
		-- mắt xếch và gờ mày
		Shapes.tri(list, CF(s * 0.12, 0.02, 0.06) * A(0, 0, s * -1.25) * A(0, PI / 2, 0), 0.2, 0.52, 0.08, 0.4)
		Shapes.put(list, "Block", CF(s * 0.36, 0.26, 0.04) * A(0, 0, s * 0.42), V(0.6, 0.1, 0.1), 2.4)
		-- nanh
		Shapes.tri(list, CF(s * 0.28, -0.3, 0.05) * A(PI, 0, s * 0.15) * A(0, PI / 2, 0), 0.13, 0.4, 0.08, 0.6)
		Shapes.tri(list, CF(s * 0.1, -0.3, 0.05) * A(PI, 0, 0) * A(0, PI / 2, 0), 0.1, 0.2, 0.08, 1)
	end
	Shapes.put(list, "Block", CF(0, -0.26, 0.03), V(0.72, 0.08, 0.1), 2.2)
end)
function Skill.buff(ctx)
	local info, t = ctx.Info, ctx.Theme
	local character = ctx.Player.Character
	local root = Effects.rootOf(ctx.Player)
	if not character or not root then
		return
	end
	Shapes.inhale(t, ctx.At, 10, 18, 0.42)
	Shapes.gust(t, ctx.At, 4, { Life = 0.5, High = 4, Count = 4 })
	task.delay(0.44, function()
		local feet = groundAt(ctx, ctx.At())
		impact(ctx, feet, 18, { Height = 5, Puffs = 3, Power = 2.6, Cracks = 7, Rocks = 7 })
		Shapes.pillar(t, feet, 40, 1.7, { Life = 0.5, Pulse = true, Twist = 2 })
		Shapes.group(t, ONI, {
			Frame = function(k, T)
				local c = ctx.At()
				return CFrame.lookAt(c, c - ctx.Look) * CF(math.sin(T * 40) * 0.08, 6 + k * 1, -2)
			end, Scale = 3.4, Life = 1.6, Grow = 0.12, Hold = 0.7, Flash = true, Fade = true,
		})
		local many9 = amount(7)
		for i = 1, many9 do
			local a = i / many9 * PI2
			Shapes.flame(t, groundAt(ctx, feet + V(math.cos(a), 0, math.sin(a)) * 5.4), 5 + (i % 3) * 1.5, 0.05 + (i % 3) * 0.05, 0.9)
		end
	end)
	local highlight = Instance.new("Highlight")
	highlight.Name = "Rage"
	highlight.FillColor = t.Color
	highlight.FillTransparency = 0.6
	highlight.OutlineColor = t.Light
	highlight.Parent = character
	-- hào quang đi theo người: vòng sáng dưới chân, lưỡi lửa liếm quanh người, sáu mảnh than bay vòng
	Shapes.group(t, Shapes.mark(t.Element), { Frame = function(_, T)
		local at = groundAt(ctx, ctx.At())
		return CF(at + V(0, 0.5, 0)) * A(0, T * 1.5, 0)
	end, Scale = 3.4, Life = info.Duration - 0.5, Delay = 0.5, Grow = 0.03, Hold = 0.97 })
	local aura: any
	aura = Pixels.emitter(9, function()
		if not root.Parent then
			aura.Stop()
			return
		end
		Themes.motes(t, root.Position - V(0, 2.4, 0), 2.2, 1)
		if math.random() < 0.3 then
			local a = math.random() * PI2
			Shapes.flame(t, groundAt(ctx, root.Position) + V(math.cos(a), 0, math.sin(a)) * 2.4, rnd(2, 3.4), 0, 0.5)
		end
	end, info.Duration)
	for i = 0, 5 do
		local a = i / 6 * PI2
		spawn({
			Pos = root.Position, Size = 0.5 + (i % 2) * 0.25, Life = info.Duration, Delay = 0.45, Colors = { if i % 2 == 0 then t.Light else t.Color }, Hold = 0.97, Grow = 0.02,
			Fn = function(p)
				if not root.Parent then
					p.Life = 0
					return nil
				end
				local b = a + p.T * 3
				return CF(root.Position + V(math.cos(b) * 3.2, math.sin(p.T * 2 + i * 1.7) * 1.6 - 0.4, math.sin(b) * 3.2)) * A(p.T * 3 + i, p.T * 2, 0)
			end,
		})
	end
	task.delay(info.Duration, function()
		highlight:Destroy()
		if root.Parent then
			Shapes.sparks(t, root.Position, 8, { Speed = 24 })
			Pixels.burst(root.Position, t.Color, 8, { Colors = t.Colors })
		end
	end)
end

-- ===== Hồi máu =====
local HEALING = { WHITE, rgb(146, 255, 126), rgb(24, 184, 84) }
local MEND = { Light = HEALING[2], Color = HEALING[2], Deep = HEALING[3], Ink = HEALING[3], Element = "Nature" }
-- Dấu cộng khối: mặt sáng, viền đậm trong mờ, bay lên và xoay chậm
local CROSS = Shapes.made("cross", function(list)
	Shapes.put(list, "Block", CF(), V(0.32, 1, 0.3), 0)
	Shapes.put(list, "Block", CF(), V(1, 0.32, 0.3), 0)
	Shapes.put(list, "Block", CF(), V(0.5, 1.2, 0.2), 1.6)
	Shapes.put(list, "Block", CF(), V(1.2, 0.5, 0.2), 1.6)
end)
local function cross(at: Vector3, size: number, delay: number, rise: number)
	Shapes.group(MEND, CROSS, { Frame = function(k, T)
		return Shapes.standing(at + V(0, rise * k, 0)) * A(0, PI / 2 + math.sin(T * 4) * 0.4, 0)
	end, Scale = size, Life = 1, Delay = delay, Grow = 0.16, Hold = 0.65 })
end

local function blessing(ctx, range: number)
	local feet = groundAt(ctx, ctx.Origin)
	local many7 = amount(7)
	for i = 1, many7 do
		local a = i / many7 * PI2
		cross(feet + V(math.cos(a), 0, math.sin(a)) * range * rnd(0.25, 0.6) + V(0, 1.4, 0), 1.9, rnd(0.1, 0.6), 8)
	end
	for _, ally in Players:GetPlayers() do
		local root = Effects.rootOf(ally)
		if root and (root.Position - ctx.Origin).Magnitude <= range then
			Shapes.gust(MEND, function()
				return if root.Parent then root.Position - V(0, 2.6, 0) else ctx.Origin
			end, 2.6, { Life = 0.9, High = 4, Count = 3, Delay = 0.15 })
		end
	end
end

function Skill.heal(ctx)
	local info, t = ctx.Info, ctx.Theme
	local feet = groundAt(ctx, ctx.Origin)
	mark(ctx, feet, info.Range * 0.4, 1.4)
	Shapes.pillar(t, feet, 40, 2.4, { Life = 1, Extend = 0.12, Hold = 0.65, Twist = 2 })
	Shapes.shock(t, feet, info.Range, ctx.Feet, { Life = 0.8, Delay = 0.1, Height = 2.6 })
	blessing(ctx, info.Range)
	Pixels.flash(ctx.Origin + V(0, 5, 0), t.Color, 58, 8, 0.9)
	boom(ctx, feet, 1.2)
end

-- Hơi thở của rừng: cổ thụ khổng lồ vụt mọc, dây leo cuốn lên, lá bay và vòng nhựa sống lan ra
SIGN["Breath of the Forest"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local feet = groundAt(ctx, ctx.Origin)
	local base = groundAt(ctx, ctx.Origin + ctx.Look * 10)
	mark(ctx, feet, 6, 1.4)
	Shapes.group(t, Shapes.Tree, { CF = CF(base - V(0, 0.6, 0)), Scale = 22, Life = 2.2, Grow = 0.12, Hold = 0.86, Flash = 0.04 })
	Shapes.scorch(t, base, 8, 2.2, ctx.Feet, { Color = t.Deep })
	Shapes.cracks(t, base, 15, ctx.Feet, { Count = 6, Life = 1.8, Width = 1.1 })
	Shapes.helix(t, CFrame.lookAt(base, base + V(0, 1, 0), V(1, 0, 0)), { Length = 20, Radius = 5, Radius2 = 9, Turns = 1.4, Count = 2, Width = 1.1, Life = 1.3, Speed = 3, Extend = 0.4 })
	Shapes.dust(base + V(0, 0.6, 0), 9, 12, { Size = 1.5, Color = rgb(150, 116, 84), Life = 0.7 })
	for i = 0, 1 do
		Shapes.shock(t, feet, info.Range * (0.6 + i * 0.4), ctx.Feet, { Life = 0.8, Height = 2.6, Delay = i * 0.25, Light = true })
	end
	for i = 0, 4 do
		local a = i / 5 * PI2 + 0.4
		Themes.spike(t, groundAt(ctx, feet + V(math.cos(a), 0, math.sin(a)) * info.Range * 0.55), 4.4, 0.1 + i * 0.04)
	end
	Pixels.emitter(9, function()
		Themes.motes(t, base + V(0, rnd(5, 16), 0), 11, 1)
	end, 1.5)
	blessing(ctx, info.Range)
	Pixels.flash(base + V(0, 12, 0), t.Color, 60, 8, 1.2)
	boom(ctx, feet, 1.6)
end

-- Cứu rỗi: cột sáng, đôi cánh thánh khổng lồ, vầng hào quang và lông vũ rơi
SIGN["Holy Salvation"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local feet = groundAt(ctx, ctx.Origin)
	Shapes.group(t, Shapes.Wings, {
		Frame = function(k, T)
			local c = ctx.At()
			return CFrame.lookAt(c, c + ctx.Look) * CF(0, 2 + k * 1.5, 1.6) * A(math.sin(T * 5) * 0.06, 0, 0)
		end, Scale = 10.5, Life = 1.8, Grow = 0.14, Hold = 0.82, Flash = 0.08,
	})
	-- vầng hào quang hai lớp và tia nắng toả sau đầu
	Shapes.loop(t, { Frame = function(T)
		return CF(ctx.At() + V(0, 7.4 + T * 0.8, 0)) * A(0.35, 0, 0)
	end, Radius = 3, Width = 0.6, Life = 1.8, Even = true, Core = true })
	Shapes.group(t, Shapes.mark("Light"), {
		Frame = function(k)
			local c = ctx.At()
			return CFrame.lookAt(c, c + ctx.Look) * CF(0, 9 + k * 1.5, 3) * A(PI / 2, 0, 0)
		end, Scale = 5.4, Life = 1.8, Grow = 0.14, Hold = 0.82, Spin = V(0, 0.8, 0),
	})
	Shapes.pillar(t, feet + ctx.Look * 2.5, 60, 1.7, { Life = 1.3, Extend = 0.1, Hold = 0.7, Twist = 2, Spin = 4 })
	mark(ctx, feet, info.Range * 0.34, 1.7, { Turn = 1 })
	for i = 0, 1 do
		Shapes.shock(t, feet, info.Range * (0.65 + i * 0.35), ctx.Feet, { Life = 0.8, Delay = 0.1 + i * 0.22, Height = 3, Light = i == 0 })
	end
	-- lông vũ lả tả
	for i = 1, amount(12) do
		local a, r = i * 2.4, rnd(3, 13)
		local at = ctx.Origin + V(math.cos(a) * r, rnd(9, 15), math.sin(a) * r)
		spawn({ Pos = at, Size = V(0.1, 0.42, 1.5), Life = rnd(1, 1.6), Delay = rnd(0.15, 0.6), Colors = { WHITE, t.Light }, Hold = 0.7, Fn = function(_, k)
			return CF(at + V(math.sin(k * 9 + i) * 1.3, -k * 9, math.cos(k * 7) * 0.8)) * A(math.sin(k * 9 + i) * 0.7, a, 1.2)
		end })
	end
	blessing(ctx, info.Range)
	Pixels.flash(ctx.Origin + V(0, 6, 0), t.Color, 60, 10, 1.2)
	boom(ctx, feet, 1.8)
end

-- ===== Lướt chém =====
function Skill.dash(ctx)
	local info, t = ctx.Info, ctx.Theme
	local character = ctx.Player.Character
	local range, width = info.Range, info.Width
	Shapes.dust(spot(ctx, 0) + V(0, 0.5, 0), 5, 9, { Dir = -ctx.Look * 0.5, Size = 1.1, Color = t.Smoke[1] })
	Shapes.loop(t, { CF = ctx.CF * CF(0, 0, -2) * A(PI / 2, 0, 0), Radius = 4.6, From = 0.2, Width = 0.6, Life = 0.34, Core = true })
	-- bóng mờ rải dọc đường
	if character then
		for i = 0, 2 do
			task.delay(i * 0.05, function()
				if character.Parent then
					Effects.ghost(character, t.Color, 0.42, CFrame.lookAt(ctx.Origin + ctx.Look * range * i / 3, ctx.Origin + ctx.Look * range))
				end
			end)
		end
	end
	Shapes.wake(t, ctx.CF * CF(0, 0, -1), { Range = range, Wide = width * 0.8, High = 3, Count = 14, Time = 0.12, Long = 8 })
	Shapes.lane(t, spot(ctx, 1), ctx.Look, range, width * 0.5, ctx.Feet, { Time = 0.12, Life = 0.7, Step = 5 })
	for h = 1, info.Hits do
		local delay = 0.1 + (h - 1) * 0.16
		local side = if h % 2 == 1 then 1 else -1
		-- đường kiếm dài suốt quãng lướt: thoi mảnh sắc và quầng mềm
		local cf = ctx.CF * CF(0, 0.9, -range / 2) * A(0, side * 0.06, rad(side * 24))
		Shapes.group(t, Shapes.lens(0.07), { CF = cf, Scale = range * 1.06, Life = 0.46, Delay = delay, Grow = 0.1, Hold = 0.3 })
		Shapes.ray(t, (cf * CF(0, 0, range * 0.52)).Position, (cf * CF(0, 0, -range * 0.52)).Position, { Width = 2.4, Life = 0.42, Delay = delay, Extend = 0.05 })
		for k = 1, if info.Hits > 1 then 2 else 3 do
			local at = ctx.Origin + ctx.Look * range * k / (if info.Hits > 1 then 2.6 else 3.6)
			local s = if (k + h) % 2 == 0 then 1 else -1
			Themes.motes(t, groundAt(ctx, at) + V(0, 0.8, 0), width * 0.4, 3, { Delay = delay + k * 0.02 })
			Shapes.stroke(t, { CF = CFrame.lookAt(at, at + ctx.Look) * A(0, 0, rad(50 * s)), Radius = width * 0.6, From = -110 * s, To = 110 * s, Width = 2.2, Life = 0.3, Sweep = 0.06, Delay = delay + k * 0.03, Lite = true, Sparks = 3 })
		end
		task.delay(delay, boom, ctx, ctx.Origin, 1)
	end
	task.delay(0.24, function()
		local tail = spot(ctx, range)
		Shapes.shock(t, tail, 9, ctx.Feet, { Height = 2.2, Life = 0.4 })
		Shapes.flare(t, tail + V(0, 3, 0), 5.4)
		if t.Rose then
			Shapes.group(t, Shapes.flower(5), { CF = Shapes.plane(tail, 5, ctx.Feet, 0.6), Scale = 6, Life = 0.9, Grow = 0.2, Hold = 0.6, Spin = V(0, 2, 0), Fade = true })
			Themes.motes(t, tail + V(0, 1, 0), 6, 12)
		elseif t.Element == "Earth" then
			-- hàm răng cát cắn lại từ hai bên
			for s = -1, 1, 2 do
				for i = -1, 1 do
					local at = groundAt(ctx, tail + ctx.CF.RightVector * s * 4.4 + ctx.Look * i * 2.6)
					Shapes.group(t, Shapes.Spike, { CF = CFrame.lookAt(at, at + ctx.Look) * A(0, 0, s * 0.55), Scale = 5.4 - math.abs(i), Life = 0.7, Delay = 0.03 * (i + 1), Grow = 0.16, Hold = 0.7 })
				end
			end
			Shapes.dust(tail + V(0, 0.6, 0), 8, 10, { Size = 1.3, Color = t.Smoke[1] })
		else
			Themes.spikes(t, tail, 5, 5, 4.4, 0.02, tail.Y)
		end
	end)
	Pixels.flash(ctx.Origin + ctx.Look * range * 0.5, t.Color, 46, 8, 0.4)
	Sound.play("swing", 1.3)
end

-- ===== Nhảy giáng =====
function Skill.leap(ctx)
	local info, t = ctx.Info, ctx.Theme
	local feet = groundAt(ctx, ctx.Origin)
	local time = SkillFx.LeapTime
	Shapes.shock(t, feet, 9, ctx.Feet, { Height = 2.4, Life = 0.4 })
	Shapes.dust(feet + V(0, 0.5, 0), 7, 10, { Size = 1.3, Color = t.Smoke[1] })
	Shapes.cracks(t, feet, 6, ctx.Feet, { Count = 5, Steps = 2, Width = 0.7 })
	if info.Name == "Sky Dive" then
		Shapes.group(t, Shapes.Wings, {
			Frame = function(_, T)
				local c = ctx.At()
				return CFrame.lookAt(c, c + ctx.Look) * CF(0, 1, 1) * A(math.sin(T * 14) * 0.25, 0, 0)
			end, Scale = 6.4, Life = time + 0.25, Grow = 0.14, Hold = 0.8,
		})
	end
	-- đuôi lửa bám theo người lúc bay
	local path = {}
	Shapes.comet(t, function(T)
		local root = Effects.rootOf(ctx.Player)
		if root then
			path[#path + 1] = { T, root.Position }
		end
		for i = #path, 1, -1 do
			if path[i][1] <= T then
				return path[i][2]
			end
		end
		return ctx.At()
	end, { Width = 2.6, Lag = 0.14, Life = time })
	Pixels.trail(function()
		local root = Effects.rootOf(ctx.Player)
		return root and root.Position - V(0, 1.5, 0)
	end, t.Color, time, { Colors = { t.Light, t.Color, t.Deep }, Size = 1, Life = 0.5, Rate = 40, Spread = 1.2 })
	-- vòng đích (Range trong gói tin là quãng nhảy thật)
	local goal = spot(ctx, info.Range)
	Shapes.border(t, goal, info.Radius * 0.9, time + 0.1, ctx.Feet, { Turn = 3 })
	mark(ctx, goal, info.Radius * 0.5, time + 0.1, { Turn = 5, Glow = false })
	-- vũ khí ánh sáng khổng lồ giáng xuống cùng lúc đáp
	local drop = CF(goal) * A(-PI / 2, 0, 0)
	local fall = goal
	if info.Name == "Sky Dive" then
		-- mũi giáo rồng: lưỡi sáng dài cắm thẳng
		Shapes.group(t, Shapes.Sword, { CF = drop * CF(0, 0, 60), To = drop * CF(0, 0, 9), Ease = "In", Scale = 20, Life = 0.32, Delay = time - 0.3, Grow = 0.2, Hold = 1 })
		Shapes.group(t, Shapes.Sword, { CF = drop * CF(0, 0, 9), Scale = 20, Life = 0.7, Delay = time, Grow = 0, Hold = 0.6, Fade = true })
	else
		Shapes.group(t, Shapes.Axe, { CF = drop * CF(0, 0, 30) * A(0, PI / 2, 0), To = drop * CF(0, 0, 5) * A(0, PI / 2, 0), Ease = "In", Scale = 9, Life = 0.3, Delay = time - 0.28, Grow = 0.2, Hold = 1 })
	end
	Shapes.ray(t, fall + V(0, 44, 0), fall, { Width = 3, Life = 0.4, Delay = time - 0.14, Extend = 0.14 })
	task.delay(time, function()
		local at = groundAt(ctx, ctx.At())
		if (at - goal).Magnitude > 12 then
			at = goal
		end
		impact(ctx, at, info.Radius, { Height = 4.6, Puffs = 5, Double = true, Power = 2.6, Cracks = 7, Rocks = 8 })
		Themes.spikes(t, at, info.Radius * 0.45, 4, 5.4, 0.02, at.Y)
		Themes.spikes(t, at, info.Radius * 0.82, 7, 6.8, 0.1, at.Y)
	end)
end

-- ===== Hố hút =====
-- Xoáy nước trên mặt đất: ba cánh dải mềm và mảnh khối cuộn vào tâm, càng lúc càng nhanh. grain: mảnh cát đục
local function whirl(ctx, center: Vector3, radius: number, life: number, grain: boolean?)
	local t = ctx.Theme
	Shapes.scorch(t, center, radius * 0.8, life + 0.2, ctx.Feet, { Color = if grain then t.Deep else nil })
	local flat = Shapes.plane(center, radius * 0.7, ctx.Feet, 0.7)
	for arm = 0, 2 do
		for j = 1, 2 do -- cánh xoáy: dải cong từ mép vào tâm
			Pixels.beam({
				Life = life, Delay = arm * 0.03, Grow = 0.08, Hold = 0.88, Fade = 0.86, Segments = 12, Emission = if j == 1 then 0.2 else 0.7, Z = j * 0.2, Color = if j == 1 then { t.Deep, t.Color, t.Light } else { t.Light, WHITE }, Alpha = if j == 1 then { 0.9, 0.35, 0.1 } else { 1, 0.4, 0.1 },
				Fn = function(k, T)
					local b = arm / 3 * PI2 - T * (3.4 + k * 3)
					local a1 = flat * A(0, b, 0) * CF(0, 0, -radius * 0.94)
					local a2 = flat * A(0, b - 2, 0) * CF(0, 0, -radius * 0.16)
					return a1, a2, radius * 0.8, radius * 0.2, radius * 0.2 * (if j == 1 then 1 else 0.3), 0.4
				end,
			})
		end
		local n = amount(7)
		for i = 1, n do
			local f = i / n
			local a, r, cube = arm / 3 * PI2 + f * 2.1, radius * (0.16 + 0.8 * f), rnd(0.7, 1.3) + f * 0.5
			spawn({
				Pos = center, Life = life, Delay = f * 0.12, Size = if grain then V(cube, cube, cube) else V(0.24, 0.24, radius * 0.17), Colors = { if i % 2 == 0 then t.Color elseif grain then t.Smoke[1] else t.Light }, Matte = grain and i % 3 > 0, Grow = 0.08, Hold = 0.9,
				Fn = function(p, k)
					local b = a - p.T * (3.4 + k * 5)
					local q = r * (1 - k * 0.25)
					local x, z = center.X + math.sin(-b) * q, center.Z - math.cos(b) * q
					local at = V(x, Shapes.ground(x, z, ctx.Feet) + 0.7, z)
					local cf = CFrame.lookAt(at, at + (V(center.X, at.Y, center.Z) - at):Cross(V(0, 1, 0)) + V(0.001, 0, 0))
					return if grain then cf * A(p.T * 3 + i, p.T * 2, 0) else cf
				end,
			})
		end
	end
end

function Skill.vortex(ctx)
	local info, t = ctx.Info, ctx.Theme
	local center = spot(ctx, info.Range)
	local life, radius = info.Duration + 0.1, info.Radius
	Shapes.ray(t, ctx.Origin + V(0, 1.5, 0), center + V(0, 3, 0), { Width = 1.6, Life = 0.4, Extend = 0.1 })
	whirl(ctx, center, radius, life)
	Shapes.border(t, center, radius * 0.96, life, ctx.Feet, { Turn = -1.4, Wide = 0.7 })
	if t.Element == "Wind" then
		Shapes.tornado(t, function()
			return center
		end, 21, radius * 0.6, { Life = life, Turn = 9, Levels = 6, Per = 7, Close = 0.3, Ribbons = 10 })
	elseif t.Element == "Ice" then
		-- ngục băng: vòng tinh thể khổng lồ nghiêng vào trong, bông tuyết xoay trên cao
		local n = amount(10)
		for i = 1, n do
			local a = i / n * PI2
			local at = groundAt(ctx, center + V(math.cos(a), 0, math.sin(a)) * radius * 0.8)
			Shapes.group(t, Shapes.Crystal, { CF = CFrame.lookAt(at - V(0, 0.5, 0), V(center.X, at.Y - 0.5, center.Z)) * A(-0.3, 0, 0), Scale = 10 + (i % 3) * 2, Life = life, Delay = i * 0.03, Grow = 0.08, Hold = 0.93, Flash = 0.05 })
		end
		Shapes.group(t, Shapes.mark("Ice"), {
			Frame = function(_, T)
				return CF(center + V(0, 13, 0)) * A(PI / 2 - 0.5, 0, 0) * A(0, T * 1.6, 0)
			end, Scale = 6, Life = life, Grow = 0.1, Hold = 0.9,
		})
		Shapes.glow(t, center + V(0, 13, 0), 6, { Life = life, Hold = 0.8, Power = 0.7 })
		Shapes.gust(t, center + V(0, 1, 0), radius * 0.55, { Life = life, High = 8, Count = 4, Width = 0.8 })
	elseif info.Name == "Gravity Well" then
		-- hệ sao thu nhỏ: ngôi sao trắng ở giữa, ba hành tinh có vành chạy quanh, chòm sao trên cao
		local sun = center + V(0, 7, 0)
		Shapes.orb(t, 2.2, { At = sun, Life = life, Grow = 0.08, Hold = 0.92 })
		Shapes.group(t, Shapes.gem(8), { Frame = function(_, T)
			return Shapes.facing(sun) * CF(-0.4, 0, 0) * A(T * 2, 0, 0)
		end, Scale = 4.4, Life = life, Grow = 0.08, Hold = 0.9 })
		constellation(ctx, center + V(0, 15, 0), 8, life)
		for i, tint in { rgb(96, 190, 255), rgb(255, 150, 210), rgb(255, 206, 96) } do
			local other = Themes.of("Neutral", tint)
			local lean = CF(sun) * A(0.5 - i * 0.34, i * 2, 0.3)
			local function orbit(T: number): Vector3
				local a = i * 2.1 + T * (3.6 - i * 0.5) * (1 + T * 0.3)
				return (lean * CF(math.cos(a) * (4.6 + i * 2.1), 0, math.sin(a) * (4.6 + i * 2.1))).Position
			end
			Shapes.loop(t, { CF = lean, Radius = 4.6 + i * 2.1, From = 0.6, Width = 0.18, Life = life, Even = true, Lite = true })
			Shapes.orb(other, 0.8 + i * 0.22, { Frame = function(_, T)
				return orbit(T)
			end, Life = life, Grow = 0.1, Hold = 0.92 })
			Shapes.loop(other, { Frame = function(T)
				return CF(orbit(T)) * A(0.5, 0, 0.3)
			end, Radius = 1.7 + i * 0.3, From = 0.8, Width = 0.36, Life = life, Even = true, Lite = true })
			Shapes.comet(other, orbit, { Width = 1, Lag = 0.3, Life = life, Lite = true })
		end
	else
		blackHole(ctx, center + V(0, if t.Element == "Dark" then 8.5 else 7.4, 0), if t.Element == "Dark" then 5 else 3.6, life)
	end
	Pixels.emitter(14, function()
		-- mảnh vụn bị kéo vào tâm
		local a = math.random() * PI2
		local from = center + V(math.cos(a), 0, math.sin(a)) * radius * rnd(0.7, 1) + V(0, rnd(1, 5), 0)
		local to = center + V(0, rnd(4, 9), 0)
		spawn({ CF = CFrame.lookAt(from, to), To = CFrame.lookAt(to, to + (to - from)), Ease = "In", Size = V(0.24, 0.24, rnd(1.4, 2.8)), Life = rnd(0.4, 0.7), Colors = { t.Deep, t.Color, t.Light }, Hold = 0.7 })
	end, info.Duration)
	for i = 1, info.Hits do
		task.delay(info.Duration / info.Hits * (i - 0.5), function()
			Shapes.loop(t, { CF = Shapes.plane(center, radius * 0.7, ctx.Feet, 0.8), Radius = radius * 0.12, From = 7.6, Width = 0.7, Life = 0.4, Lite = true })
			boom(ctx, center, 0.5)
		end)
	end
	Pixels.flash(center + V(0, 7, 0), t.Color, 56, 7, life)
	task.delay(life, function()
		Themes.blast(t, center + V(0, 6, 0), radius * 0.46 * ctx.Big, { Motes = 12, Count = 12 })
		impact(ctx, center, radius, { Height = 4.6, Puffs = 5, Power = 2.6, Double = true })
	end)
end

-- ===== Vùng dưới chân =====
function Skill.zone(ctx)
	local info, t = ctx.Info, ctx.Theme
	local center, radius, life = groundAt(ctx, ctx.Origin), info.Radius, info.Duration + 0.3
	Shapes.blaze(t, center, radius * 0.8, ctx.Feet, { Life = 0.5, Soft = true })
	Shapes.border(t, center, radius, life, ctx.Feet, { Turn = if t.Element == "Earth" then 1.4 else 0.4, Wide = 1 })
	if t.Element == "Earth" then
		whirl(ctx, center, radius, life, true)
	else
		Shapes.scorch(t, center, radius * 0.8, life, ctx.Feet, { Color = if t.Element == "Dark" then t.Ink elseif t.Element == "Nature" then rgb(84, 60, 40) else t.Deep, Spikes = 10 })
		mark(ctx, center, radius * 0.6, life, { Turn = 0.5, Glow = false })
	end
	if t.Element == "Dark" then
		-- trăng khuyết tím treo trên trời đêm, quầng sáng quanh trăng
		local sky = center + ctx.Look * 12 + V(0, 15, 0)
		Shapes.group(t, Shapes.crescent(1.45, 0.5, 13), {
			Frame = function(_, T)
				return Shapes.facing(sky + V(0, math.sin(T * 2) * 0.4, 0)) * A(0, 0, PI / 2) * A(0, 0.9, 0) * CF(0, 0, -1)
			end, Scale = 4.6, Life = life, Grow = 0.06, Hold = 0.92,
		})
		Shapes.glow(t, sky, 8, { Life = life, Hold = 0.85, Power = 0.7, Tone = 0.6 })
		Shapes.puffs(t, center + V(0, 0.6, 0), radius * 0.6, 7, { Dark = true, Flat = true, Life = 0.9 })
	elseif t.Element == "Light" then
		Shapes.pillar(t, center, 44, 1.8, { Life = 1.1, Extend = 0.1, Twist = 2 })
		for i = 0, 5 do -- kiếm thánh canh vòng, tia sáng nối các kiếm
			local a = i / 6 * PI2 + PI / 6
			local b = (i + 1) / 6 * PI2 + PI / 6
			local at = groundAt(ctx, center + V(math.cos(a), 0, math.sin(a)) * radius * 0.8)
			local next = groundAt(ctx, center + V(math.cos(b), 0, math.sin(b)) * radius * 0.8)
			Shapes.group(t, Shapes.SwordLite, { CF = CF(at + V(0, 3.8, 0)) * A(0, -a + PI / 2, 0) * A(-PI / 2, 0, 0), Scale = 9, Life = life, Delay = 0.1 + i * 0.05, Grow = 0.05, Hold = 0.93, Flash = 0.04 })
			Pixels.beam({ From = at + V(0, 5.4, 0), To = next + V(0, 5.4, 0), W0 = 0.3, W1 = 0.3, Color = { t.Light, WHITE, t.Light }, Emission = 0.7, Life = life - 0.4, Delay = 0.35, Fade = 0.9, Segments = 1 })
		end
	elseif t.Element == "Nature" then
		-- rễ lớn mọc quanh mép, cong vào trong
		local many6 = amount(6)
		for i = 1, many6 do
			local a = i / many6 * PI2
			local at = groundAt(ctx, center + V(math.cos(a), 0, math.sin(a)) * radius * 0.86)
			Themes.spike(t, at, 6.4, 0.04 * i)
		end
	end
	Pixels.emitter(8, function()
		Themes.motes(t, center + V(0, 0.8, 0), radius * 0.9, 1)
	end, info.Duration)
	for i = 1, info.Hits do
		task.delay(0.25 + (i - 1) * info.Duration / info.Hits, function()
			for _ = 1, amount(3) do
				local a, r = math.random() * PI2, math.sqrt(rnd(0.08, 1)) * radius * 0.9
				local at = groundAt(ctx, center + V(math.cos(a) * r, 0, math.sin(a) * r))
				Themes.spike(t, at, rnd(4.6, 7), rnd(0, 0.12))
				Shapes.dust(at + V(0, 0.4, 0), 2.4, 3, { Size = 0.8, Color = t.Smoke[1], Life = 0.4 })
				if t.Element == "Dark" then
					-- lưỡi kiếm vụt ra từ bóng tối
					Shapes.group(t, Shapes.lens(0.1), { CF = CF(at + V(0, 4, 0)) * A(rnd(-0.6, 0.6), a, rnd(-0.8, 0.8)), Scale = 11, Life = 0.3, Grow = 0.2, Hold = 0.4 })
				end
			end
			if i % 2 == 1 then
				Shapes.loop(t, { CF = Shapes.plane(center, radius * 0.7, ctx.Feet, 0.8), Radius = radius * 0.95, From = 0.15, Width = 0.9, Life = 0.7, Core = true })
			end
			if t.Element == "Light" then
				cross(center + V(rnd(-0.5, 0.5) * radius, 1.4, rnd(-0.5, 0.5) * radius), 1.8, 0, 6)
			end
			boom(ctx, center, 0.55)
		end)
	end
	Pixels.flash(center + V(0, 5, 0), t.Color, radius * 2.6, 7, 1)
end

-- ===== Đạn đuổi =====
local AMMO = { Earth = "scarab", Nature = "thorn", Dark = "shuriken", Light = "sword", Ice = "shard", Fire = "meteor", Wind = "shuriken", Neutral = "orb" }
local AMMOSIZE = { sword = 1.9, arrow = 1.9, orb = 1.5, scarab = 1.7, shuriken = 1.7, shard = 1.6, meteor = 1.1, thorn = 1.7, star = 1.8 }
function Skill.volley(ctx)
	local info, t = ctx.Info, ctx.Theme
	local targets = info.Targets or {}
	local shape = info.Ammo or AMMO[t.Element]
	local front = ctx.CF * CF(0, 3, -3.6)
	if shape == "arrow" then
		bow(ctx, 4.4 * ctx.Big, 0.3 + info.Hits * 0.07)
	elseif ctx.Magic then
		-- vòng phép dựng đứng trước mặt, đạn bay ra từ đó
		Shapes.group(t, Shapes.mark(t.Element), { CF = front * A(PI / 2 - 0.2, 0, 0), Scale = 3.6 * ctx.Big, Life = 0.34 + info.Hits * 0.07, Grow = 0.2, Hold = 0.75, Spin = V(0, 5, 0), Flash = true })
		Shapes.loop(t, { CF = front * A(PI / 2 - 0.2, 0, 0), Radius = 4.2 * ctx.Big, Width = 0.4, Life = 0.34 + info.Hits * 0.07, Even = true, Core = true })
	elseif t.Element == "Dark" then
		Shapes.puffs(t, ctx.Origin - V(0, 1, 0), 4.4, 5, { Dark = true, Flat = true })
	end
	Shapes.flare(t, front.Position, 5)
	Shapes.gust(t, ctx.At, 3.4, { Life = 0.4, High = 2, Count = 3 })
	for i = 1, info.Hits do
		local target = targets[i]
		local a = (i / info.Hits - 0.5) * 2.4
		-- không có đích: bay thẳng theo hướng ngắm tới hết tầm rồi nổ
		local ahead = ctx.Origin + ctx.Look * info.Range + ctx.CF.RightVector * math.sin(a) * 2.5
		Shapes.loop(t, { CF = front * A(PI / 2, 0, 0), Radius = 2.4, From = 0.2, Width = 0.35, Life = 0.22, Delay = (i - 1) * 0.07, Lite = true })
		Projectiles.launch(function()
			return ctx.At() + V(0, 3, 0) + ctx.Look * 3
		end, function()
			if target then
				return Effects.place(target)
			end
			return ahead
		end, {
			Shape = shape, Theme = t, Speed = SHOT_SPEED, Delay = (i - 1) * 0.07, Trail = 26, Tail = 0.8, Scale = (AMMOSIZE[shape] or 1.7) * ctx.Big, Lite = info.Hits > 6,
			Curve = ctx.CF.RightVector * math.sin(a) * 19 + V(0, 4 + math.cos(a) * 9, 0), -- xoè rộng ra rồi mới chụm vào đích
			Land = function(at)
				Shapes.flare(t, at, 6 * ctx.Big, { Turn = i, Life = 0.22 })
				Shapes.puffs(t, at, 3.6, 4, { Life = 0.42 })
				Shapes.sparks(t, at, 4, { Speed = 30, Life = 0.32 })
				if i % 2 == 1 then
					Shapes.loop(t, { CF = Shapes.plane(groundAt(ctx, at), 4, ctx.Feet, 0.6), Radius = 6, From = 0.15, Width = 0.6, Life = 0.4, Core = true, Lite = true })
				end
				Pixels.flash(at, t.Color, 24, 6, 0.2)
				Themes.motes(t, at, 1.8, 3)
			end,
		})
	end
	Pixels.flash(ctx.Origin + ctx.Look * 4, t.Color, 36, 7, 0.4)
	boom(ctx, ctx.Origin, 0.6)
end

-- ===== Tia nảy =====
function Skill.chain(ctx)
	local info, t = ctx.Info, ctx.Theme
	local targets = info.Targets or {}
	-- quả cầu tụ trên đầu có vành quay, tia bắn ra từ đó
	local charge = 0.4 + math.max(3, #targets) * 0.12
	local function above(): Vector3
		return ctx.At() + V(0, 7, 0)
	end
	Shapes.orb(t, 1.1 * ctx.Big, { Frame = above, Life = charge, Grow = 0.2 })
	Shapes.group(t, Shapes.mark(t.Element), {
		Frame = function(_, T)
			local at = above()
			return CFrame.lookAt(at, at + ctx.Look) * A(PI / 2 - 0.25, 0, 0) * A(0, T * 4, 0)
		end, Scale = 3 * ctx.Big, Life = charge, Grow = 0.2, Hold = 0.8,
	})
	if t.Element == "Dark" then
		-- lưỡi hái quét một vòng mở màn
		Shapes.stroke(t, { CF = ctx.CF * CF(0, 0.4, 0) * A(0, 0, rad(-10)), Radius = 9, From = -150, To = 150, Width = 3, Life = 0.36, Sweep = 0.14 })
	end
	local last = above()
	local function strike(at: Vector3, i: number)
		Shapes.bolt(t, last, at, { Size = 1.15 * ctx.Big, Life = 0.34, Jag = 1.8 })
		Shapes.flare(t, at, 6 * ctx.Big, { Turn = i, Life = 0.24 })
		Shapes.puffs(t, at, 3, 3, { Life = 0.4 })
		Shapes.sparks(t, at, 5, { Speed = 32, Life = 0.34 })
		last = at
		Sound.play("hit", 1.4)
	end
	if #targets == 0 then
		-- không có đích: tia nhảy từng chặng theo hướng ngắm tới hết tầm rồi nổ
		for i = 1, 3 do
			task.delay((i - 1) * 0.12, function()
				local at = ctx.Origin + ctx.Look * info.Range * i / 3 + ctx.CF.RightVector * (if i == 1 then 2 elseif i == 2 then -2 else 0)
				strike(at, i)
				if i == 3 then
					Themes.blast(t, at, 6, { Small = true, Count = 5, Motes = 5, Floor = groundAt(ctx, at).Y })
					boom(ctx, at, 0.8)
				end
			end)
		end
		return
	end
	for i, target in targets do
		task.delay((i - 1) * 0.12, function()
			local at = Effects.place(target)
			if not at then
				return
			end
			if (at - last).Magnitude < 1 then
				last = at + V(rnd(-5, 5), 18, rnd(-5, 5)) -- đánh lại đúng con cũ: tia giáng từ trên xuống
			end
			strike(at, i)
			local floor = groundAt(ctx, at)
			Shapes.scorch(t, floor, 3.6, 0.9, ctx.Feet, { Spikes = 5 })
			Shapes.loop(t, { CF = Shapes.plane(floor, 4, ctx.Feet, 0.6), Radius = 5.4, From = 0.15, Width = 0.6, Life = 0.4, Core = true, Lite = true })
			if t.Element == "Dark" then
				Themes.spike(t, floor, 5 * ctx.Big, 0.03)
				-- linh hồn bay về người gặt
				Projectiles.launch(at, ctx.At, { Shape = "orb", Theme = t, Speed = 60, Scale = 0.9, Curve = V(rnd(-6, 6), 9, 0), Trail = 12 })
			else
				Shapes.pillar(t, floor, 26, 0.7, { Life = 0.36 })
			end
			Themes.motes(t, at - V(0, 1, 0), 2, 4)
			Pixels.flash(at, t.Color, 30, 8, 0.2)
			boom(ctx, at, 0.6)
		end)
	end
end

-- ===== Quạt trước mặt =====
function Skill.cone(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, half = info.Range, info.Arc / 2
	for h = 1, info.Hits do
		local delay = 0.04 + (h - 1) * 0.2
		local s = if h % 2 == 1 then 1 else -1
		local tilt = A(0, 0, rad(7 * s))
		-- ba lớp vệt chém nối nhau ra xa dần, lớp ngoài cùng to nhất
		for i, layer in { { 0.42, 2.4, 0 }, { 0.68, 3.4, 0.05 }, { 0.92, 4.6, 0.1 } } do
			Shapes.stroke(t, { Frame = function()
				local at = ctx.At()
				return CFrame.lookAt(at, at + ctx.Look) * CF(0, 0.2 + i * 0.35, 0) * tilt
			end, Radius = range * layer[1], From = half * s, To = -half * s, Width = layer[2] * ctx.Big, Life = 0.42, Sweep = 0.13, Delay = delay + layer[3], Lite = i == 1, Sparks = 5 })
		end
		-- hoa xoay tít bung ra theo hình quạt
		local n = amount(5)
		for i = 1, n do
			local a = rad(((i - 0.5) / n * 2 - 1) * half * 0.86) * s
			local from = ctx.CF * A(0, a, 0)
			local start, stop = from * CF(0, 0.8, -3), from * CF(0, 0.4, -range * 0.94)
			Shapes.group(t, if t.Rose then Shapes.flower(5) else Shapes.lens(0.2), { CF = start, To = stop, Life = 0.5, Delay = delay + i / n * 0.1, Scale = 2.4 * ctx.Big, Grow = 0.16, Hold = 0.72, Spin = V(0, 16 * s, 0) })
			Shapes.comet(t, function(T)
				return start.Position:Lerp(stop.Position, 1 - (1 - math.min(1, T / 0.5)) ^ 2)
			end, { Width = 1.1, Lag = 0.12, Life = 0.46, Delay = delay + i / n * 0.1, Lite = true })
			Themes.motes(t, stop.Position - V(0, 1, 0), 4, 4, { Delay = delay + 0.2, Over = 0.25 })
		end
		task.delay(delay, boom, ctx, ctx.Origin, 0.9)
	end
	Shapes.dust(spot(ctx, 4), 6, 6, { Dir = ctx.Look * 0.6, Color = t.Smoke[1] })
	Pixels.flash(ctx.Origin + ctx.Look * range * 0.5, t.Color, 44, 7, 0.45)
	Sound.play("swing", 1.2)
end

-- ===== Chuỗi nổ chạy dọc đường ngắm =====
local function march(ctx, burst: (number, number, Vector3, number) -> ())
	local info = ctx.Info
	for i = 1, info.Hits do
		local delay = 0.12 + (i - 1) * 0.07
		local at = spot(ctx, info.Range * (i - 0.35) / info.Hits, (i % 2 * 2 - 1) * info.Width * 0.12)
		burst(i, delay, at, i / info.Hits)
		task.delay(delay, boom, ctx, at, 0.55 + 0.7 * i / info.Hits)
	end
end
-- dung nham: đất nứt dài, lửa phụt cao dần, giọt nham thạch bắn ra
function Skill.fissure(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	Shapes.stroke(t, { CF = ctx.CF * CF(0, 2, -1) * A(0, 0, PI / 2), Radius = 7.6, From = 130, To = -60, Width = 3.4, Life = 0.34, Sweep = 0.1, Sparks = 7 })
	Shapes.cracks(t, spot(ctx, 2), range, ctx.Feet, { Count = 3, Dir = ctx.Look, Spread = 0.16, Steps = 6, Width = 1.7, Life = 1.7, From = 0.02 })
	march(ctx, function(i, delay, at, f)
		local high = (5 + 6 * f) * ctx.Big
		for s = -1, 1 do
			Shapes.flame(t, at + ctx.CF.RightVector * s * width * 0.24, high * (if s == 0 then 1.15 else 0.7), delay + math.abs(s) * 0.04, 0.6)
		end
		Pixels.beam({ From = at + V(0, high * 1.7, 0), To = at, W0 = width * 0.1, W1 = width * 0.55, Color = { t.Light, t.Color, t.Deep }, Alpha = { 1, 0.45, 0.2 }, Life = 0.5, Delay = delay, Grow = 0.15, Hold = 0.4, End = 0.3, Emission = 0.6, Segments = 6 })
		Shapes.loop(t, { CF = Shapes.plane(at, width * 0.4, ctx.Feet, 0.6), Radius = width * 0.5, From = 0.2, Width = 0.7, Life = 0.4, Delay = delay, Core = true, Lite = true })
		Shapes.puffs(t, at + V(0, 1, 0), width * 0.34, 4, { Delay = delay + 0.04, Life = 0.6 })
		for _ = 1, amount(4) do -- giọt nham thạch
			local a = math.random() * PI2
			spawn({ Shape = "Ball", Pos = at + V(0, 1, 0), Vel = V(math.cos(a) * rnd(6, 16), rnd(22, 38), math.sin(a) * rnd(6, 16)), Gravity = 80, Floor = at.Y + 0.3, Bounce = 0.2, Size = rnd(0.6, 1.3), Life = rnd(0.6, 0.95), Delay = delay, Colors = { WHITE, t.Light, t.Color, t.Deep }, Hold = 0.6, Steps = 16 })
		end
	end)
	Pixels.flash(ctx.Origin + ctx.Look * range * 0.5, t.Color, 56, 9, 0.8)
end
-- chiếu chỉ: kiếm vàng khổng lồ lần lượt cắm xuống, mỗi thanh một cột sáng
SIGN["Royal Decree"] = function(ctx)
	local info, t = ctx.Info, ctx.Theme
	local width = info.Width
	-- vòng ấn mở ra trước mặt như con dấu
	local seal = ctx.CF * CF(0, 3.4, -4.4) * A(PI / 2 - 0.15, 0, 0)
	Shapes.group(t, Shapes.mark("Light"), { CF = seal, Scale = 4.6 * ctx.Big, Life = 0.7, Grow = 0.16, Hold = 0.7, Spin = V(0, 3, 0), Flash = true })
	Shapes.loop(t, { CF = seal, Radius = 5.2 * ctx.Big, Width = 0.5, Life = 0.7, Even = true, Core = true })
	march(ctx, function(i, delay, at, f)
		local size = (12 + 6 * f) * ctx.Big
		local down = CF(at) * A(0, i * 0.7, 0) * A(-PI / 2, 0, 0)
		Shapes.group(t, Shapes.Sword, { CF = down * CF(0, 0, 46), To = down * CF(0, 0, size * 0.4), Ease = "In", Scale = size, Life = 0.16, Delay = math.max(0, delay - 0.14), Grow = 0, Hold = 1 })
		Shapes.group(t, Shapes.Sword, { CF = down * CF(0, 0, size * 0.4), Scale = size, Life = 0.75, Delay = delay, Grow = 0, Hold = 0.6, Fade = true })
		Shapes.ray(t, at + V(0, 46, 0), at, { Width = 2.4, Life = 0.36, Delay = math.max(0, delay - 0.08), Extend = 0.08, Lite = true })
		Shapes.loop(t, { CF = Shapes.plane(at, width * 0.4, ctx.Feet, 0.6), Radius = width * 0.56, From = 0.15, Width = 0.8, Life = 0.5, Delay = delay, Core = true })
		Shapes.flare(t, at + V(0, 2, 0), 6, { Delay = delay, Life = 0.24, Turn = i })
		Shapes.puffs(t, at, width * 0.3, 3, { Delay = delay, Flat = true })
		Themes.motes(t, at, width * 0.4, 3, { Delay = delay + 0.1, Over = 0.3 })
	end)
	Pixels.flash(ctx.Origin + ctx.Look * info.Range * 0.5, t.Color, 60, 9, 0.8)
end

-- ===== Phi luân đi rồi về =====
local CHAKRAM = Shapes.made("chakram", function(list)
	for _, piece in Shapes.hoop(18, 0.24, 0.1, 1.4) do
		table.insert(list, piece)
	end
	for _, piece in Shapes.hoop(18, 0.07, 0.14, 0) do
		table.insert(list, { piece[1], piece[2] * CF(0, 0, 0.1), piece[3], 0, false, 0 })
	end
	for i = 0, 5 do -- lưỡi cong ngoài vành
		Shapes.tri(list, A(0, i / 6 * PI2, 0) * CF(0, 0, -1) * A(0, 0.7, 0) * Shapes.Flat, 0.34, 0.56, 0.07, { 0.8, 2.2 })
	end
	Shapes.put(list, "Block", CF(), V(1.8, 0.09, 0.16), 2.4)
end)
function Skill.boomerang(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	local time = range / WAVE_SPEED
	Shapes.stroke(t, { CF = ctx.CF * CF(0, 0.8, 0), Radius = 5.4, From = 100, To = -100, Width = 2.2, Life = 0.28, Sweep = 0.08, Lite = true })
	for s = -1, 1, 2 do
		local function path(T: number): Vector3
			local k = math.clamp(T / (time * 2), 0, 1)
			local along = math.sin(k * PI) ^ 0.85 -- vút đi, khựng ở cuối tầm rồi quay về
			local base = ctx.Origin:Lerp(ctx.At(), k * k)
			return base + ctx.Look * (2 + range * along) + ctx.CF.RightVector * s * math.sin(k * PI2) * width * 0.62 + V(0, 0.6 + along * 0.8, 0)
		end
		Shapes.group(t, CHAKRAM, { Frame = function(_, T)
			return CF(path(T)) * A(0.16, 0, s * 0.3) * A(0, -s * T * 30, 0)
		end, Life = time * 2 + 0.05, Scale = 2.5 * ctx.Big, Grow = 0.1, Hold = 0.94 })
		Shapes.comet(t, path, { Width = 2.6 * ctx.Big, Lag = 0.16, Life = time * 2 + 0.1 })
		for k = 1, 6 do
			local when = time * 2 * k / 7
			local at = path(when)
			Shapes.sparks(t, at, 2, { Speed = 24, Life = 0.3, Delay = when })
			Shapes.dust(groundAt(ctx, at) + V(0, 0.5, 0), 3, 2, { Delay = when, Size = 1, Color = t.Smoke[1] })
		end
	end
	local far = spot(ctx, range)
	Shapes.loop(t, { CF = CF(far + V(0, 3, 0)) * ctx.CF.Rotation, Radius = width * 0.6, From = 0.2, Width = 0.8, Life = 0.4, Delay = time * 0.9, Core = true })
	Shapes.gust(t, far, width * 0.4, { Life = 0.5, High = 4, Count = 3, Delay = time * 0.8 })
	task.delay(time, boom, ctx, far, 0.7)
	task.delay(time * 2, Sound.play, "swing", 0.9)
	Pixels.flash(ctx.Origin + ctx.Look * range * 0.5, t.Color, 40, 6, time * 2)
end

-- ===== Loạt chém nhanh =====
function Skill.flurry(ctx)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width
	local character = ctx.Player.Character
	Shapes.puffs(t, ctx.Origin - V(0, 1.6, 0), 4, 5, { Dark = true, Flat = true })
	for h = 1, info.Hits do
		local delay = 0.03 + (h - 1) * 0.08
		local s = if h % 2 == 1 then 1 else -1
		local function front(): CFrame
			local at = ctx.At()
			return CFrame.lookAt(at, at + ctx.Look)
		end
		-- đường kiếm mảnh sắc xé chéo trước mặt, mỗi nhát một góc
		local roll, turn = rad(s * (24 + (h * 37) % 52)), rad((h * 53) % 40 - 20)
		local along = -range * (0.42 + 0.12 * (h % 3))
		Shapes.group(t, Shapes.lens(0.085), { Frame = function()
			return front() * CF(0, 1, along) * A(0, turn, 0) * A(0, 0, roll) * A(0, PI / 2 - 0.25 * s, 0)
		end, Scale = width * 1.9 * ctx.Big, Life = 0.2, Delay = delay, Grow = 0.25, Hold = 0.35 })
		Shapes.stroke(t, { Frame = function()
			return front() * CF(0, 0.6, along * 0.35) * A(0, 0, roll)
		end, Radius = range * 0.52, From = 85 * s, To = -85 * s, Width = 2.6, Life = 0.24, Sweep = 0.05, Delay = delay, Lite = h % 2 == 0, Sparks = 3 })
		if h % 2 == 1 and character then -- bóng phân thân hai bên cùng chém
			task.delay(delay, function()
				if character.Parent then
					local at = front() * CF(s * (h % 4 + 2.4), 0, -range * 0.24 - h * 0.5)
					Effects.ghost(character, t.Color, 0.3, at * A(0, s * 0.5, 0))
				end
			end)
		end
		task.delay(delay, function()
			Sound.play("swing", 1.3 + h * 0.05)
			if mine(ctx) then
				Effects.shake(0.3)
			end
		end)
	end
	-- nhát kết: chữ X lớn
	local last = 0.05 + info.Hits * 0.08
	for s = -1, 1, 2 do
		Shapes.group(t, Shapes.lens(0.12), { CF = ctx.CF * CF(0, 1.6, -range * 0.6) * A(0, 0, s * 0.75) * A(0, PI / 2, 0), Scale = width * 2 * ctx.Big, Life = 0.36, Delay = last, Grow = 0.14, Hold = 0.45, Flash = true })
	end
	Shapes.sparks(t, ctx.Origin + ctx.Look * range * 0.6, 7, { Dir = ctx.Look * 0.7, Speed = 44, Life = 0.36, Delay = last })
	task.delay(last, boom, ctx, ctx.Origin + ctx.Look * range * 0.6, 1.1)
	Pixels.flash(ctx.Origin + ctx.Look * range * 0.5, t.Color, 40, 8, 0.6)
end

-- ===== Cây hoa bắn gai =====
function Skill.turret(ctx)
	local info, t = ctx.Info, ctx.Theme
	local center, radius, life = spot(ctx, info.Cast), info.Radius, info.Duration + 0.5
	local tall = 7 * ctx.Big
	-- hạt giống ném tới rồi nảy mầm
	Projectiles.launch(ctx.Origin + V(0, 1.4, 0), function()
		return center
	end, { Shape = "thorn", Theme = t, Time = 0.2, Scale = 1.2, Curve = V(0, 9, 0), Trail = 16 })
	Shapes.border(t, center, radius, life, ctx.Feet, { Turn = 0.6, Wide = 0.7, Count = 6 })
	Themes.spikes(t, center, 3.2, 4, 3, 0.16, center.Y)
	Shapes.dust(center + V(0, 0.5, 0), 5, 6, { Delay = 0.16, Color = t.Smoke[1] })
	local shots = {}
	for i = 1, info.Hits do
		shots[i] = 0.3 + (i - 1) * info.Duration / info.Hits
	end
	local function head(T: number): CFrame
		local kick = 0
		for _, at in shots do -- mỗi phát bắn hoa giật nảy
			if T > at and T < at + 0.25 then
				kick = math.sin((T - at) / 0.25 * PI)
			end
		end
		return CF(center + V(math.sin(T * 2.2) * 0.4, tall * (1 + kick * 0.16), math.cos(T * 1.8) * 0.4)) * A(math.sin(T * 2) * 0.12, T * 1.6 + kick * 0.6, math.cos(T * 1.7) * 0.12)
	end
	Pixels.beam({ Life = life, Delay = 0.14, Grow = 0.08, Hold = 0.94, Fade = 0.94, Segments = 10, Emission = 0.1, Color = { t.Ink, t.Deep, t.Color }, Fn = function(_, T)
		local top = head(T).Position
		return CF(center) * A(0, 0, PI / 2), CF(top) * A(0, 0, PI / 2 + math.sin(T * 2.2) * 0.5), tall * 0.5, tall * 0.3, 1.1, 0.6
	end })
	for i, layer in { { 5, 4.6, 0 }, { 6, 3, 0.5 } } do
		Shapes.group(if i == 1 then Themes.of("Nature", rgb(255, 120, 180)) else t, Shapes.flower(layer[1]), { Frame = function(_, T)
			return head(T) * CF(0, layer[3], 0) * A(0, i * 0.5, 0)
		end, Scale = layer[2] * ctx.Big, Life = life, Delay = 0.16, Grow = 0.1, Hold = 0.93, Flash = 0.05 })
	end
	Pixels.emitter(7, function()
		Themes.motes(t, center + V(0, 1, 0), radius * 0.6, 1)
	end, info.Duration)
	for i, at in shots do
		task.delay(at, function()
			local from = head(at).Position
			local n = amount(7)
			for k = 1, n do
				local a = (k + i * 0.5) / n * PI2
				local goal = groundAt(ctx, center + V(math.cos(a), 0, math.sin(a)) * radius * 0.94)
				Projectiles.launch(from, function()
					return goal
				end, { Shape = "thorn", Theme = t, Time = 0.24, Scale = 1.15, Curve = V(0, 2.4, 0), Trail = 8, Lite = true, Land = if k % 2 == 0 then function(where)
					Shapes.sparks(t, where + V(0, 0.4, 0), 2, { Speed = 18, Life = 0.25 })
				end else nil })
			end
			Shapes.loop(t, { CF = CF(from), Radius = 4.6, From = 0.2, Width = 0.5, Life = 0.3, Core = true, Lite = true })
			Pixels.flash(from, t.Color, 26, 5, 0.2)
			boom(ctx, center, 0.4)
		end)
	end
end

-- ===== Vũ khí xoay quanh người =====
local ORBIT = {
	Fire = { Shapes.Axe, 4, 7 }, Nature = { Shapes.flower(5), 5, 2.8 }, Light = { Shapes.SwordLite, 6, 10 },
}
function Skill.orbit(ctx)
	local info, t = ctx.Info, ctx.Theme
	local kind = ORBIT[t.Element] or ORBIT.Light
	local count, radius, life = kind[2], info.Radius, info.Duration + 0.2
	local petals = t.Element == "Nature"
	impact(ctx, groundAt(ctx, ctx.Origin), radius, { Height = 3, Puffs = 4, Power = 1.2, Clean = true, Cracks = if t.Element == "Fire" then 6 else 0 })
	local function place(T: number, k: number, a: number): (Vector3, number)
		local r = radius * 0.7 * math.min(1, k * 9)
		local b = a + T * 5.4
		return ctx.At() + V(math.cos(b) * r, 0.4 + math.sin(T * 4 + a) * 0.7, math.sin(b) * r), b
	end
	-- vệt sáng nối đuôi từng vũ khí thành một vòng liền
	for i = 1, count do
		local a = i / count * PI2
		for j = 1, 2 do
			Pixels.beam({
				Life = life, Grow = 0.05, Hold = 0.93, Fade = 0.92, Segments = 12, Emission = if j == 1 then 0.25 else 0.9, Z = j * 0.2, Color = if j == 1 then { t.Color, t.Deep } else { WHITE, t.Light }, Alpha = if j == 1 then { 0.05, 0.4, 1 } else { 0, 0.5, 1 },
				Fn = function(k, T)
					local at, b = place(T, k, a)
					local r, span = radius * 0.7 * math.min(1, k * 9), PI2 / count * 0.82
					local tail = place(T - span / 5.4, k, a)
					local c = 4 / 3 * math.tan(span / 4) * r
					local d = b - span
					local one = CFrame.lookAt(at, at + V(math.sin(b), 0, -math.cos(b))) * A(0, PI / 2, 0)
					local two = CFrame.lookAt(tail, tail + V(math.sin(d), 0, -math.cos(d))) * A(0, PI / 2, 0)
					return one, two, c, c, if j == 1 then 2.4 else 0.6, 0.1
				end,
			})
		end
		Shapes.group(t, kind[1], {
			Frame = function(k, T)
				local at, b = place(T, k, a)
				-- chiều bay là tiếp tuyến; rìu nằm ngang chĩa lưỡi ra ngoài, kiếm lao mũi tới trước, hoa vừa bay vừa xoay
				local cf = CFrame.lookAt(at, at + V(-math.sin(b), 0, math.cos(b)))
				return if petals then cf * A(0.5, T * 9, 0) elseif t.Element == "Fire" then cf * A(0, 0, PI) else cf * A(0, 0, 0.9)
			end, Scale = kind[3], Life = life, Grow = 0.06, Hold = 0.93,
		})
	end
	Shapes.group(t, Shapes.mark(t.Element, true), { Frame = function(_, T)
		local at = ctx.At()
		return CF(at.X, groundAt(ctx, at).Y + 0.5, at.Z) * A(0, -T * 1.4, 0)
	end, Scale = radius * 0.46, Life = life, Grow = 0.05, Hold = 0.94 })
	Pixels.emitter(12, function()
		local a = math.random() * PI2
		local at = ctx.At() + V(math.cos(a), 0, math.sin(a)) * radius * 0.7
		if t.Element == "Fire" and math.random() < 0.35 then
			Shapes.flame(t, groundAt(ctx, at), rnd(2.4, 4), 0, 0.5)
		else
			Themes.motes(t, at - V(0, 0.6, 0), 1.2, 1)
		end
	end, info.Duration)
	for i = 1, info.Hits do
		task.delay(0.2 + (i - 1) * info.Duration / info.Hits, function()
			Shapes.stroke(t, { Frame = function()
				return CF(ctx.At()) * A(0, -i * 1.9, 0)
			end, Radius = radius * 0.84, From = 70, To = -110, Width = 2.6, Life = 0.34, Sweep = 0.1, Lite = true, Sparks = 3 })
			Sound.play("swing", 1.1)
			if mine(ctx) then
				Effects.shake(0.35)
			end
		end)
	end
end

-- ===== Khiên =====
-- Khiên thánh năm cạnh: viền sáng, mặt trong mờ, thập tự nổi giữa
local PLATE = Shapes.made("plate", function(list)
	Shapes.put(list, "Block", CF(), V(0.9, 0.86, 0.06), 1.8, false, 0.35)
	Shapes.tri(list, CF(0, -0.42, 0) * A(0, PI / 2, 0) * A(PI, 0, 0), 0.9, 0.56, 0.06, 1.8, false, 0.35)
	Shapes.put(list, "Block", CF(0, 0.45, 0), V(1.06, 0.09, 0.12), 0.8)
	for s = -1, 1, 2 do
		Shapes.put(list, "Block", CF(s * 0.49, 0, 0), V(0.08, 0.92, 0.12), 1.2)
		Shapes.put(list, "Block", CF(s * 0.245, -0.72, 0) * A(0, 0, s * -0.7), V(0.08, 0.76, 0.12), 1.8)
	end
	Shapes.put(list, "Block", CF(0, -0.08, 0), V(0.1, 0.86, 0.14), 0)
	Shapes.put(list, "Block", CF(0, 0.1, 0), V(0.56, 0.1, 0.14), 0)
end)
-- Vảy rồng: phiến nhọn chồng lớp, sống giữa rực lửa
local SCALE = Shapes.made("scale", function(list)
	for i = 0, 2 do
		local w, y = 0.86 - i * 0.14, 0.34 - i * 0.34
		Shapes.tri(list, CF(0, y, -i * 0.05) * A(0, PI / 2, 0) * A(PI, 0, 0), w, 0.66, 0.08, { 2.5 + i * 0.2, 3.1 }, false, 0, true)
		Shapes.tri(list, CF(0, y, -i * 0.05) * A(0, PI / 2, 0), w, 0.22, 0.08, { 2.2, 2.7 }, false, 0, true)
		Shapes.tri(list, CF(0, y + 0.06, -i * 0.05 - 0.05) * A(0, PI / 2, 0) * A(PI, 0, 0), w * 0.24, 0.6, 0.06, 1)
	end
end)
function Skill.guard(ctx)
	local info, t = ctx.Info, ctx.Theme
	local feet = groundAt(ctx, ctx.Origin)
	local scales = t.Element == "Fire"
	task.delay(0.1, function()
		if info.Radius then
			impact(ctx, feet, info.Radius, { Height = 4, Puffs = 5, Double = true, Power = 2.2, Rocks = if scales then 8 else nil })
			Themes.spikes(t, feet, info.Radius * 0.7, 6, 5.8, 0.05, feet.Y)
		end
	end)
	-- khiên xoay quanh người suốt thời gian chiêu
	local count = if scales then 6 else 4
	for i = 1, count do
		local a = i / count * PI2
		Shapes.group(t, if scales then SCALE else PLATE, {
			Frame = function(_, T)
				local c = ctx.At()
				local b = a + T * 1.7
				local at = c + V(math.cos(b) * 4, 0.7 + math.sin(T * 3 + i) * 0.2, math.sin(b) * 4)
				return CFrame.lookAt(at, at + V(math.cos(b), if scales then -0.25 else 0, math.sin(b)))
			end, Scale = if scales then 2.5 else 2.3, Life = info.Duration, Delay = 0.1, Grow = 0.03, Hold = 0.96, Flash = 0.03,
		})
	end
	-- hai vòng sáng mảnh ôm lấy khiên
	for i = 0, 1 do
		Shapes.loop(t, { Frame = function(T)
			return CF(ctx.At() + V(0, if i == 0 then -2 else 3, 0)) * A(math.sin(T * 2 + i) * 0.1, T, 0)
		end, Radius = 4.2, Width = 0.3, Life = info.Duration, Delay = 0.1, Even = true, Core = true, Lite = true })
	end
	if t.Element == "Light" then
		Shapes.pillar(t, feet, 40, 1.4, { Life = 0.7, Delay = 0.1 })
		Shapes.group(t, Shapes.Wings, {
			Frame = function(k)
				local c = ctx.At()
				return CFrame.lookAt(c, c + ctx.Look) * CF(0, 1.6 + k, 1.4)
			end, Scale = 6.4, Life = 1.2, Delay = 0.1, Grow = 0.14, Hold = 0.8, Flash = true,
		})
		for i = 1, 3 do
			cross(ctx.Origin + V(rnd(-3, 3), 0, rnd(-3, 3)), 1.7, i * 0.1, 7)
		end
	else
		local many5 = amount(5)
		for i = 1, many5 do
			local a = i / many5 * PI2
			Shapes.flame(t, feet + V(math.cos(a), 0, math.sin(a)) * 4.4, 4.6, 0.12, 0.8)
		end
	end
end

-- ===== Tư thế tung chiêu =====
function SkillFx.pose(player: Player, skill)
	local pattern, hits = skill.Pattern, skill.Hits or 1
	if pattern == "nova" and hits >= 4 then
		Motion.play(player, "spin", 0.15 + hits * 0.22)
	elseif pattern == "orbit" then
		Motion.play(player, "spin", 1.1)
	elseif pattern == "zone" or pattern == "fissure" then
		Motion.play(player, "nova")
	elseif pattern == "cone" then
		Motion.play(player, "wave") -- chiêu quạt có hướng: vung về phía ngắm, không xoay cả người
	elseif pattern == "boomerang" then
		Motion.play(player, "wave")
	elseif pattern == "turret" then
		Motion.play(player, "rain")
	else
		Motion.play(player, pattern)
	end
end

-- Vẽ một chiêu. info theo gói tin "Skill" của server
function SkillFx.cast(player: Player, info, origin: Vector3, look: Vector3)
	local draw = SIGN[info.Name or ""] or Skill[info.Pattern]
	if not draw or not Pixels.near(origin, 320) then
		return
	end
	local hero = Heroes.ById[player:GetAttribute("Hero") or "novice"] or Heroes.ById.novice
	local ult = ULTS[info.Name or ""] ~= nil
	-- chiêu không có màu riêng thì lấy sắc của nhân vật thay cho màu chung của hệ
	local base = Elements.ById[info.Element or "Neutral"]
	local plain = base ~= nil and (not info.Color or info.Color == base.Color)
	local color = if plain and hero.Element == info.Element then hero.Ult.Color else info.Color
	local rank = SkillLevels.rank(info.Lv or 1)
	local pattern = info.Pattern
	local ctx: any = {
		Magic = CASTER[hero.Style] == true or pattern == "heal", Player = player, Info = info, Origin = origin, Look = look, Theme = Themes.of(info.Element, color), Ult = ult, Rank = rank, Big = (if ult then 1.35 else 1) * (1 + 0.07 * (rank - 1)),
		CF = CFrame.lookAt(origin, origin + look), Feet = origin.Y - 2.9,
	}
	-- vị trí hiện tại của người tung chiêu, mất nhân vật thì giữ chỗ cuối cùng
	local lastAt = origin
	function ctx.At(): Vector3
		local root = Effects.rootOf(player)
		if root and (root.Position - lastAt).Magnitude < 90 then
			lastAt = root.Position
		end
		return lastAt
	end
	local t, feet = ctx.Theme, groundAt(ctx, origin)
	-- nạp lực: chiêu phép hiện ấn của hệ, chiêu tay chân hắt bụi và gió cuốn chân
	if ctx.Magic then
		mark(ctx, feet, if ult then 6.4 else 3.8, if ult then 0.95 else 0.6, { Turn = 4 })
	else
		Shapes.dust(feet + V(0, 0.4, 0), if ult then 5.4 else 3.6, if ult then 9 else 5, { Size = 0.8, Color = t.Smoke[1], Life = 0.4 })
		Shapes.gust(t, ctx.At, if ult then 4.4 else 3, { Life = 0.34, High = 1.6, Count = if ult then 3 else 2 })
	end
	Shapes.inhale(t, ctx.At, if ult then 9 else 6, if ult then 14 else 7, if ult then 0.24 else 0.16)
	if ult then
		SkillFx.Ultimate:Fire(player, info.Name, t.Color)
		Effects.shout(player, string.upper(info.Name) .. "!", t.Color, true)
		if mine(ctx) then
			screenFlash(t.Color, 1)
			Effects.push(-14)
			Effects.kick(2)
			Sound.play("reveal", 0.8)
			task.delay(0.22, Effects.push, 18)
		end
	elseif mine(ctx) then
		Effects.shout(player, info.Name, t.Color)
	end
	draw(ctx)
	if rank > 1 then
		Pixels.spare(SkillRank.draw, ctx, { ground = groundAt, spot = spot, moon = moon, place = Effects.place, rune = mark })
	end
end

function SkillFx.start()
	Net.on("Skill", function(player: Player, info, origin: Vector3, look: Vector3)
		if player ~= localPlayer then
			if not State.Data.Settings.OtherFx then
				return
			end
			SkillFx.pose(player, info) -- người chơi trên máy này đã diễn tư thế ngay lúc bấm phím
			Pixels.light(SkillFx.cast, player, info, origin, look)
			return
		end
		SkillFx.cast(player, info, origin, look)
	end)
end

return SkillFx
