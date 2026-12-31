--[[
	Lớp hiệu ứng thêm theo bậc chiêu (Config/SkillLevels). Bậc I không thêm gì, bậc sau giữ nguyên lớp của bậc trước:
	  II   vòng sáng dâng quanh người + hình phụ đi kèm chiêu
	  III  vòng phép ngoài, đất nứt rực sáng, tàn lửa còn bốc lên sau đòn
	  MAX  vòng phép vàng và nhát kết viền vàng: cột sáng, sao lớn, sóng xung kích
	SkillFx gọi draw trong Pixels.spare nên khi kho khối đầy thì các lớp này nhường chỗ cho hình chính của chiêu.
	Hẹn giờ bằng Delay, không dùng task.delay, để cờ nhường chỗ còn tác dụng.
]]
local Pixels = require(script.Parent.Pixels)
local Projectiles = require(script.Parent.Projectiles)
local Shapes = require(script.Parent.Shapes)
local Themes = require(script.Parent.Themes)

local SkillRank = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rnd, spawn, amount = Pixels.rnd, Pixels.spawn, Pixels.amount
local WHITE = Color3.new(1, 1, 1)
local PI, PI2 = math.pi, math.pi * 2
local GOLD = Themes.of("Light", Color3.fromRGB(255, 200, 60))

-- ===== Mảnh dùng chung =====
-- Khe nứt chạy từ from tới to
local function crack(ctx, from: Vector3, to: Vector3, delay: number, life: number?)
	local dir = to - from
	if dir.Magnitude > 1 then
		Shapes.cracks(ctx.Theme, from, dir.Magnitude, ctx.Feet, { Count = 1, Dir = dir.Unit, Steps = 4, From = 0.02, Delay = delay, Life = life or 1.3, Width = 0.9 })
	end
end

-- Đất nứt toả tròn quanh một điểm
local function cracks(ctx, kit, center: Vector3, radius: number, count: number, delay: number)
	Shapes.cracks(if ctx.Rank > 3 then GOLD else ctx.Theme, center, radius, ctx.Feet, { Count = count, Delay = delay, Width = 0.8 })
end

-- Vòng sáng mềm trên đất
local function ripple(theme, ctx, at: Vector3, radius: number, delay: number, width: number?)
	Shapes.loop(theme, { CF = Shapes.plane(at, radius * 0.7, ctx.Feet, 0.8), Radius = radius, From = 0.12, Width = width or 0.8, Life = 0.55, Delay = delay, Core = true, Lite = true })
end

-- Tàn sáng bốc lên trong một vùng, rải trong over giây
local function embers(ctx, center: Vector3, radius: number, count: number, delay: number, over: number)
	local t = ctx.Theme
	for i = 1, amount(count) do
		local a, r = math.random() * PI2, math.sqrt(math.random()) * radius
		local at = center + V(math.cos(a) * r, 0.6, math.sin(a) * r)
		spawn({ CF = CF(at), To = CF(at + V(rnd(-1.5, 1.5), rnd(5, 11), rnd(-1.5, 1.5))) * A(0, 3, 0), Size = rnd(0.35, 0.7), Life = rnd(0.7, 1.2), Delay = delay + math.random() * over, Colors = if ctx.Rank > 3 and i % 3 == 0 then { WHITE, GOLD.Color, GOLD.Deep } else { t.Light, t.Color, t.Deep }, Hold = 0.4 })
	end
end

-- Nhát kết của bậc MAX: cột sáng, sao vàng lớn hướng về máy quay, sóng xung kích
local function finale(ctx, at: Vector3, radius: number, delay: number)
	Shapes.pillar(GOLD, at, 46, math.clamp(radius * 0.06, 0.7, 1.4), { Life = 0.55, Delay = delay, Extend = 0.06, Pulse = true, Hold = 0.4, Twist = 1 })
	Shapes.group(GOLD, Shapes.gem(8), { Frame = function(k)
		return Shapes.facing(at + V(0, 12 + k * 5, 0)) * A(k * 2.4, 0, 0)
	end, Scale = math.clamp(radius * 0.18, 2.4, 3.6), Life = 0.75, Delay = delay, Grow = 0.22, Hold = 0.62, Flash = 0.1 })
	Shapes.shock(GOLD, at, radius * 1.05, ctx.Feet, { Delay = delay + 0.05, Height = 3.4, Life = 0.7, Count = 14, Light = true })
	ripple(GOLD, ctx, at, radius * 0.75, delay + 0.17, 1.2)
	embers(ctx, at, radius * 0.7, 12, delay + 0.1, 0.4)
end

-- ===== Lớp riêng theo dạng chiêu. Mỗi hàm nhận ctx và kit (hàm dùng chung của SkillFx) =====
local Layer = {}

-- Đòn thẳng: hai lưỡi sáng bay kèm hai bên, đường đi nứt ra, cuối đường nổ vàng
local function line(ctx, kit, speed: number)
	local info, t = ctx.Info, ctx.Theme
	local range, width = info.Range, info.Width or 8
	local time = range / speed
	for s = -1, if info.Pattern == "wave" then -2 else 1, 2 do
		local from = ctx.CF * CF(s * width * 1.05, 1.2, -3) * A(0, 0, s * 0.3)
		Shapes.group(t, Shapes.lens(0.16), { CF = from, To = from + ctx.Look * (range - 4), Ease = "Linear", Life = time * 1.05, Delay = 0.06, Scale = width * 1.15, Grow = 0.14, Hold = 0.88, End = 0.3 })
	end
	if ctx.Rank > 2 then
		for i = 0, 1 do
			crack(ctx, kit.spot(ctx, range * (0.06 + i * 0.46), (i * 2 - 1) * width * 0.12), kit.spot(ctx, range * (0.5 + i * 0.46), (1 - i * 2) * width * 0.12), time * (0.3 + i * 0.5), 1.4)
		end
		for i = 1, math.floor(range / 14) do
			Themes.spike(t, kit.spot(ctx, i * 14 - 4, (i % 2 * 2 - 1) * -width * 0.7), 5.5, i * 14 / range * time + 0.04)
		end
		embers(ctx, kit.spot(ctx, range * 0.5), range * 0.36, 10, time * 0.6, 0.5)
	end
	if ctx.Rank > 3 then
		finale(ctx, kit.spot(ctx, range * 0.97), width * 1.5, time * 0.95)
	end
end
function Layer.beam(ctx, kit)
	line(ctx, kit, 150)
end
function Layer.wave(ctx, kit)
	-- lưỡi thứ hai đuổi theo sau, cao hơn lưỡi đầu
	local info = ctx.Info
	for i = 1, info.Hits do
		kit.moon(ctx, { Width = info.Width * 1.7 * ctx.Big, Roll = if ctx.Theme.Element == "Wind" then -14 else 0, Rise = 7, Delay = (i - 1) * 0.3 + 0.15, Range = info.Range * 0.95, Time = info.Range / 100, Count = 9 })
	end
	line(ctx, kit, 100)
end

-- chiêu dạng mới: bụi vàng, gai của hệ và nhát kết ở chỗ đòn trúng
local function around(ctx, kit, at: Vector3, radius: number, delay: number)
	ripple(ctx.Theme, ctx, at, radius, delay)
	if ctx.Rank > 2 then
		Themes.spikes(ctx.Theme, at, radius * 0.8, 6, 5.4, delay + 0.05, at.Y)
		embers(ctx, at, radius * 0.8, 10, delay, 0.5)
	end
	if ctx.Rank > 3 then
		finale(ctx, at, radius, delay + 0.05)
	end
end
function Layer.cone(ctx, kit)
	around(ctx, kit, kit.spot(ctx, ctx.Info.Range * 0.6), ctx.Info.Range * 0.4, 0.3)
end
function Layer.flurry(ctx, kit)
	around(ctx, kit, kit.spot(ctx, ctx.Info.Range * 0.6), ctx.Info.Width * 0.7, 0.05 + ctx.Info.Hits * 0.08)
end
function Layer.turret(ctx, kit)
	around(ctx, kit, kit.spot(ctx, ctx.Info.Cast), ctx.Info.Radius * 0.9, 0.3)
end
function Layer.boomerang(ctx, kit)
	around(ctx, kit, kit.spot(ctx, ctx.Info.Range), ctx.Info.Width * 0.8, ctx.Info.Range / 100)
end
function Layer.fissure(ctx, kit)
	line(ctx, kit, 100)
end

function Layer.dash(ctx, kit)
	local info, t = ctx.Info, ctx.Theme
	local range = info.Range
	for s = -1, 1, 2 do
		Shapes.group(t, Shapes.lens(0.1), { CF = ctx.CF * CF(s * info.Width * 0.55, 1, -range / 2) * A(0, s * -0.06, s * 0.5), Scale = range * 0.86, Life = 0.46, Delay = 0.16, Grow = 0.12, Hold = 0.35 })
	end
	if ctx.Rank > 2 then
		crack(ctx, kit.spot(ctx, range * 0.08), kit.spot(ctx, range * 0.96), 0.14, 1.4)
		embers(ctx, kit.spot(ctx, range * 0.5), range * 0.4, 10, 0.2, 0.4)
	end
	if ctx.Rank > 3 then
		local tail = kit.spot(ctx, range)
		for s = -1, 1, 2 do -- chữ X vàng khắc lại ở cuối đường
			Shapes.group(GOLD, Shapes.lens(0.12), { CF = Shapes.facing(tail + V(0, 4, 0)) * A(s * 0.8, 0, 0) * A(PI / 2, 0, 0), Scale = 16, Life = 0.42, Delay = 0.3 + (s + 1) * 0.04, Grow = 0.16, Hold = 0.45 })
		end
		finale(ctx, tail, 11, 0.34)
	end
end

-- Đạn và sét: vòng xung kích dưới từng mục tiêu, cột sáng, phát cuối cỡ lớn
local function shots(ctx, kit, step: number, speed: number?)
	local info, t = ctx.Info, ctx.Theme
	local last, seen, count = nil, {}, 0
	Shapes.loop(t, { CF = ctx.CF * CF(0, 3.2, -5) * A(PI / 2 - 0.25, 0, 0), Radius = 7, From = 0.3, Width = 0.7, Life = 0.5, Core = true, Lite = true })
	local function mark(at: Vector3, i: number)
		local delay = (i - 1) * step + (if speed then (at - ctx.Origin).Magnitude / speed else 0)
		local floor = kit.ground(ctx, at)
		last = { At = at, Floor = floor, Delay = delay }
		if count < 4 then
			count += 1
			ripple(t, ctx, floor, 7.5, delay)
			if ctx.Rank > 2 then
				Themes.spike(t, floor, 6, delay + 0.03)
				cracks(ctx, kit, floor, 6.5, 3, delay)
			end
		end
	end
	for i, target in info.Targets or {} do
		local at = kit.place(target)
		if at and not seen[target] then
			seen[target] = true
			mark(at, i)
		end
	end
	if not last then
		mark(ctx.Origin + ctx.Look * info.Range, if speed then 1 else 3)
	end
	if ctx.Rank > 3 and last then
		finale(ctx, last.Floor, 11, last.Delay + 0.12)
	end
	return last
end
function Layer.volley(ctx, kit)
	local last = shots(ctx, kit, 0.07, 120)
	if ctx.Rank > 3 and last then
		-- viên vàng khổng lồ bay cuối loạt
		Projectiles.launch(function()
			return ctx.At() + V(0, 5, 0)
		end, function()
			return last.At
		end, { Shape = "star", Theme = GOLD, Time = math.max(0.16, last.Delay + 0.08), Delay = 0.04, Scale = 2.6, Curve = V(0, 9, 0), Trail = 30, Tail = 1.1 })
	end
end
function Layer.chain(ctx, kit)
	shots(ctx, kit, 0.12)
end

-- Đòn vào một điểm: cột sáng quanh mép, vòng trong quay ngược, đất nứt, nhát kết ở giữa
local function area(ctx, kit, center: Vector3, radius: number, start: number, finish: number)
	local t = ctx.Theme
	for i = 0, 3 do
		local a = i / 4 * PI2 + PI / 4
		Shapes.pillar(t, kit.ground(ctx, center + V(math.cos(a), 0, math.sin(a)) * radius * 0.95), 20, 0.7, { Life = 0.5, Delay = start + i * 0.05, Extend = 0.08, Hold = 0.5 })
	end
	Shapes.border(t, center, radius * 0.7, math.max(0.5, finish), ctx.Feet, { Turn = -1.4, Count = 9, Wide = 0.7 })
	if ctx.Rank > 2 then
		cracks(ctx, kit, center, radius * 0.95, 5, finish * 0.75)
		embers(ctx, center, radius * 0.8, 12, finish * 0.8, 0.5)
	end
	if ctx.Rank > 3 then
		finale(ctx, center, radius, finish)
	end
end
function Layer.rain(ctx, kit)
	local info = ctx.Info
	area(ctx, kit, kit.spot(ctx, info.Cast or info.Range * 0.8), info.Range, 0.02, 0.38 + (info.Hits - 1) * 0.3)
end
function Layer.vortex(ctx, kit)
	area(ctx, kit, kit.spot(ctx, ctx.Info.Range), ctx.Info.Radius, 0.05, ctx.Info.Duration + 0.1)
end
function Layer.leap(ctx, kit)
	area(ctx, kit, kit.spot(ctx, ctx.Info.Range), ctx.Info.Radius, 0.1, 0.55)
end

-- Nổ quanh người: thêm một vòng sóng, lưỡi liềm văng bốn hướng, đất nứt, cột vàng ở nhịp cuối
local function burst(ctx, kit, radius: number, finish: number)
	local t = ctx.Theme
	local feet = kit.ground(ctx, ctx.Origin)
	ripple(t, ctx, feet, radius, finish + 0.16, 1.2)
	for i = 0, amount(4) - 1 do
		local turn = A(0, i * PI / 2 + PI / 4, 0)
		local from = CF(ctx.Origin) * ctx.CF.Rotation * turn * CF(0, 0.6, -2) * A(0.35, 0, 0)
		Shapes.moon(t, { Frame = function(T)
			return from + (ctx.CF.Rotation * turn).LookVector * radius * 0.8 * math.min(1, T / 0.36)
		end, Radius = 5.5, Span = 1.1, Width = 2.6, Life = 0.4, Delay = finish + 0.03, Lite = true })
	end
	if ctx.Rank > 2 then
		cracks(ctx, kit, feet, radius * 0.95, 6, finish + 0.02)
		embers(ctx, feet, radius * 0.75, 12, finish + 0.1, 0.5)
	end
	if ctx.Rank > 3 then
		finale(ctx, feet, radius, finish + 0.05)
	end
end
function Layer.nova(ctx, kit)
	burst(ctx, kit, ctx.Info.Range or ctx.Info.Radius, 0.15 + (ctx.Info.Hits - 1) * 0.22)
end
function Layer.heal(ctx, kit)
	burst(ctx, kit, ctx.Info.Range, 0.2)
end

-- Chiêu kéo dài: vòng hào quang dưới chân, ba viên ngọc bay quanh, vương miện sao trên đầu
local function lasting(ctx, kit, radius: number, still: boolean)
	local t, life = ctx.Theme, ctx.Info.Duration
	local center = kit.ground(ctx, ctx.Origin)
	if still then
		Shapes.border(t, center, radius * 1.07, life, ctx.Feet, { Turn = -0.8, Count = 11, Wide = 0.6 })
	else
		Shapes.loop(t, { Frame = function()
			local at = ctx.At()
			return CF(at.X, kit.ground(ctx, at).Y + 0.8, at.Z)
		end, Radius = radius, Width = 0.5, Life = life, Even = true, Core = true, Lite = true })
	end
	if ctx.Rank > 2 then
		for i = 1, 3 do
			Shapes.orb(if ctx.Rank > 3 then GOLD else t, 0.62, { Frame = function(_, T)
				local a = i / 3 * PI2 - T * 2.6
				return (if still then center + V(0, 4, 0) else ctx.At() + V(0, 1, 0)) + V(math.cos(a) * 5.4, math.sin(T * 3 + i * 2) * 0.9, math.sin(a) * 5.4)
			end, Life = life, Grow = 0.05, Hold = 0.95 })
		end
		cracks(ctx, kit, center, radius * 0.9, 5, 0.12)
		embers(ctx, center, radius * 0.8, 16, 0.3, life * 0.8)
	end
	if ctx.Rank > 3 then
		Shapes.group(GOLD, Shapes.gem(6), { Frame = function(_, T)
			return Shapes.facing(ctx.At() + V(0, 6.4 + math.sin(T * 2.4) * 0.3, 0)) * A(T * 1.6, 0, 0)
		end, Scale = 2, Life = life, Grow = 0.06, Hold = 0.94, Flash = 0.04 })
		finale(ctx, center, radius, 0.12)
	end
end
function Layer.zone(ctx, kit)
	lasting(ctx, kit, ctx.Info.Radius, true)
end
function Layer.orbit(ctx, kit)
	lasting(ctx, kit, ctx.Info.Radius * 0.95, false)
end
function Layer.guard(ctx, kit)
	lasting(ctx, kit, 5.6, false)
end
function Layer.buff(ctx, kit)
	lasting(ctx, kit, 5.6, false)
end

-- Vẽ các lớp thêm của bậc đang có (ctx.Rank từ 2)
function SkillRank.draw(ctx, kit)
	local t = ctx.Theme
	local feet = kit.ground(ctx, ctx.Origin)
	-- nạp chiêu: vòng sáng dâng từ chân lên đầu, bậc III thêm vòng thứ hai
	for i = 1, math.min(2, ctx.Rank - 1) do
		Shapes.loop(if ctx.Rank > 3 and i == 1 then GOLD else t, { Frame = function(T)
			return CF(ctx.At() + V(0, -2.4 + T * 16, 0))
		end, Radius = 3.6 - i * 0.5, From = 0.8, Width = 0.5, Life = 0.42, Delay = (i - 1) * 0.1, Core = true, Even = true, Lite = true })
	end
	if ctx.Rank > 2 then
		local wide = if ctx.Ult then 9 else 6.4
		Shapes.group(if ctx.Rank > 3 then GOLD else t, if ctx.Rank > 3 then Shapes.mark(t.Element, true) else Shapes.hoop(24, 0.03, 0.03, 1.4, true), { CF = Shapes.plane(feet, wide, ctx.Feet, 0.7, ctx.Look), Scale = wide, Life = 0.75, Grow = 0.2, Hold = 0.75, Spin = V(0, -3.5, 0), Flash = 0.1 })
	end
	local layer = Layer[ctx.Info.Pattern]
	if layer then
		layer(ctx, kit)
	end
end

return SkillRank
