-- Ngôn ngữ hình ảnh của từng hệ nguyên tố: bảng màu, hạt bay, cột mọc từ đất, cú nổ. Mọi chiêu ghép từ các mảnh này và Shapes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local Pixels = require(script.Parent.Pixels)
local Shapes = require(script.Parent.Shapes)

local Themes = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local rnd, spawn = Pixels.rnd, Pixels.spawn
local WHITE = Color3.new(1, 1, 1)
local PI2 = math.pi * 2

-- Bốn nấc màu của một màu bất kỳ: sáng, thân, đậm, gần đen. Màu nhạt được kéo cho đậm lên để nổi trên cỏ, cát, tuyết; nấc đậm ngả sang sắc lạnh.
local function vivid(main: Color3, turn: number?): { Color3 }
	local h, s, v = main:ToHSV()
	s = if s < 0.12 then s else math.clamp(s * 1.35, 0.72, 1)
	if h > 0.04 and h < 0.19 then -- vàng, cam: nấc đậm là cam cháy, không phải nâu
		h = math.min(h, 0.125)
		return { Color3.fromHSV(h + 0.01, 0.42, 1), Color3.fromHSV(math.max(0.06, h - 0.012), 0.9, 1), Color3.fromHSV(math.max(0.015, h - 0.075), 0.98, 0.88), Color3.fromHSV(math.max(0.01, h - 0.085), 0.9, 0.34) }
	end
	return {
		Color3.fromHSV(h, s * 0.34, 1), Color3.fromHSV(h, s, math.max(v, 0.96)),
		Color3.fromHSV((h + (turn or 0)) % 1, math.min(1, s * 1.12), 0.58), Color3.fromHSV((h + (turn or 0)) % 1, math.min(1, s), 0.18),
	}
end

-- main = màu của chiêu, trả về { sáng, thân, đậm, gần đen }
local PALETTE = {
	Neutral = function(main)
		local h, s = main:ToHSV()
		if s < 0.12 then
			return { rgb(190, 240, 255), rgb(64, 172, 255), rgb(34, 70, 206), rgb(16, 24, 78) }
		end
		return vivid(main, if h <= 0.04 or h > 0.9 then -0.03 else 0.06)
	end,
	Fire = function(main)
		return { rgb(255, 214, 92), main:Lerp(rgb(255, 118, 18), 0.75), rgb(206, 34, 20), rgb(70, 16, 22) }
	end,
	Ice = function(main)
		return { rgb(206, 246, 255), main:Lerp(rgb(64, 184, 255), 0.75), rgb(44, 88, 224), rgb(20, 34, 104) }
	end,
	Nature = function(main)
		local h = main:ToHSV()
		if h > 0.75 or h < 0.06 then -- cánh hoa: hồng
			return { rgb(255, 208, 230), rgb(255, 104, 172), rgb(196, 32, 122), rgb(84, 14, 62) }
		end
		return { rgb(226, 255, 132), rgb(122, 226, 52), rgb(22, 134, 62), rgb(12, 54, 40) }
	end,
	Earth = function()
		return { rgb(255, 228, 150), rgb(255, 176, 58), rgb(176, 98, 38), rgb(74, 42, 28) }
	end,
	Wind = function()
		return { rgb(206, 255, 240), rgb(60, 232, 200), rgb(8, 132, 150), rgb(8, 48, 74) }
	end,
	Light = function(main)
		local h = main:ToHSV()
		if h > 0.6 and h < 0.85 then -- phép sao: tím
			return { rgb(226, 184, 255), rgb(146, 86, 255), rgb(76, 34, 200), rgb(32, 16, 94) }
		end
		return { rgb(255, 234, 138), rgb(255, 190, 36), rgb(228, 112, 14), rgb(112, 50, 12) }
	end,
	Dark = function()
		return { rgb(232, 160, 255), rgb(166, 66, 255), rgb(84, 18, 176), rgb(22, 8, 46) }
	end,
}
-- Khói của từng hệ: { sáng, tối }
local SMOKE = {
	Neutral = { rgb(222, 224, 236), rgb(140, 146, 176) }, Fire = { rgb(126, 92, 88), rgb(62, 48, 58) }, Ice = { rgb(236, 248, 255), rgb(150, 200, 244) }, Nature = { rgb(176, 214, 130), rgb(84, 132, 84) },
	Earth = { rgb(232, 200, 150), rgb(164, 120, 84) }, Wind = { rgb(186, 236, 222), rgb(110, 184, 180) }, Light = { rgb(255, 246, 220), rgb(236, 200, 140) }, Dark = { rgb(98, 58, 142), rgb(44, 26, 74) },
}
local ROSE = { rgb(255, 226, 238), rgb(228, 140, 184) }

local made: { [string]: any } = {}
function Themes.of(element: string?, color: Color3?)
	local def = Elements.ById[element or "Neutral"] or Elements.ById.Neutral
	local main = color or def.Color
	local key = `{def.Id}/{main}`
	if not made[key] then
		local colors = PALETTE[def.Id](main)
		local h, s = main:ToHSV()
		local smoke = SMOKE[def.Id]
		if def.Id == "Nature" and (h > 0.75 or h < 0.06) then
			smoke = ROSE
		elseif def.Id == "Light" and h > 0.6 and h < 0.85 then
			smoke = { rgb(196, 176, 246), rgb(104, 82, 184) }
		elseif def.Id == "Neutral" and s > 0.3 and (h < 0.19 or h > 0.95) then
			smoke = { rgb(214, 190, 168), rgb(132, 108, 104) }
		end
		made[key] = { Element = def.Id, Light = colors[1], Color = colors[2], Deep = colors[3], Ink = colors[4], Colors = { WHITE, colors[1], colors[2], colors[3] }, Smoke = smoke, Rose = smoke == ROSE }
	end
	return made[key]
end

Themes.ground = Shapes.ground

-- ===== Hạt đặc trưng bay quanh một vùng =====
local Motes = {}
local function flatOffset(radius: number): (Vector3, number)
	local a, r = math.random() * PI2, math.sqrt(math.random()) * radius
	return V(math.cos(a) * r, 0, math.sin(a) * r), a
end
-- đốm sáng nhỏ xoay nghiêng, bay theo đà
local function speck(t, at: Vector3, vel: Vector3, size: number, life: number, delay: number?, o)
	o = o or {}
	spawn({ CF = CF(at) * A(0.78, rnd(0, 3), 0.6), Vel = vel, Gravity = o.Gravity or 0, Drag = o.Drag or 0.8, Spin = V(3, 4, 0), Size = size, Life = life, Colors = o.Colors or { WHITE, t.Light, t.Color, t.Deep }, Hold = 0.35, Delay = delay, Low = o.Low })
end

function Motes.Neutral(t, p, radius, delay)
	speck(t, p + flatOffset(radius), V(rnd(-3, 3), rnd(6, 14), rnd(-3, 3)), rnd(0.35, 0.75), rnd(0.5, 0.9), delay, { Gravity = 6 })
end
-- tàn lửa bốc lên, lượn qua lượn lại
function Motes.Fire(t, p, radius, delay)
	local at, phase, rise = p + flatOffset(radius), rnd(0, 6), rnd(5, 11)
	spawn({
		Pos = at, Size = rnd(0.35, 0.85), Life = rnd(0.55, 1.1), Colors = { t.Light, t.Color, t.Color, t.Deep }, Hold = 0.4, Delay = delay,
		Fn = function(p2, k)
			return CF(at + V(math.sin(p2.T * 7 + phase) * 0.7, rise * k, math.cos(p2.T * 6 + phase) * 0.7)) * A(0.78, p2.T * 3, 0.6)
		end,
	})
end
-- mảnh băng rơi chậm, lấp lánh
function Motes.Ice(t, p, radius, delay)
	spawn({
		CF = CF(p + flatOffset(radius) + V(0, rnd(1, 6), 0)) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(-2, 2), rnd(-2, 3), rnd(-2, 2)), Gravity = 5, Spin = V(1.5, 2, 0),
		Size = V(0.24, rnd(0.5, 1.1), 0.24), Life = rnd(0.7, 1.2), Colors = { WHITE, t.Light, t.Color }, Hold = 0.6, Delay = delay,
	})
end
-- lá nhọn (hoặc cánh hoa tròn) bay xoắn rồi rơi
function Motes.Nature(t, p, radius, delay)
	local offset, a = flatOffset(radius)
	local start, side, life = p + offset + V(0, rnd(0.5, 5), 0), V(-math.sin(a), 0, math.cos(a)) * rnd(3, 7), rnd(0.8, 1.4)
	local phase, s = rnd(0, 6), rnd(0.55, 1)
	local shades = if t.Rose then { WHITE, t.Light, t.Color } else { t.Light, t.Color, t.Deep }
	for half = -1, 1, 2 do
		spawn({
			Shape = if t.Rose then "Cylinder" else "Wedge", Pos = start, Life = life, Colors = if half < 0 then shades else { shades[2], shades[2], shades[3] }, Hold = 0.75, Delay = delay, Steps = 8,
			Size = if t.Rose then V(0.08, s * 0.85, s * 0.85) else V(0.1, s * 1.5, s * 0.42), Matte = not t.Rose and half > 0,
			Fn = function(p2, k)
				local at = start + side * k + V(math.sin(p2.T * 5 + phase) * 1.1, 2.4 * k - 5 * k * k, math.cos(p2.T * 4 + phase) * 1.1)
				local cf = CF(at) * A(p2.T * 4 + phase, p2.T * 3, 0.5)
				return if t.Rose then cf * CF(0, 0, half * s * 0.26) else cf * CF(0, 0, half * s * 0.21) * (if half < 0 then CF() else A(0, math.pi, 0))
			end,
		})
	end
end
-- đá vụn nảy trên đất
function Motes.Earth(t, p, radius, delay)
	local stone = math.random() < 0.65
	spawn({
		CF = CF(p + flatOffset(radius)) * A(0, rnd(0, 3), 0), Vel = V(rnd(-7, 7), rnd(10, 26), rnd(-7, 7)), Gravity = 62, Floor = p.Y, Bounce = 0.3, Spin = V(rnd(-5, 5), 0, rnd(-5, 5)),
		Size = V(rnd(0.4, 1.1), rnd(0.4, 0.8), rnd(0.4, 1)), Life = rnd(0.6, 1), Colors = if stone then { t.Smoke[1], t.Smoke[2] } else { WHITE, t.Light, t.Color }, Matte = stone, Rock = stone, Hold = 0.7, Delay = delay,
	})
end
-- sợi gió mảnh xoáy quanh tâm
function Motes.Wind(t, p, radius, delay)
	local a, r, y = math.random() * PI2, radius * rnd(0.4, 1), rnd(0.3, 6)
	local spinSpeed = rnd(3.5, 6)
	spawn({
		Pos = p, Life = rnd(0.35, 0.65), Size = V(0.14, 0.14, rnd(1.6, 3.4)), Colors = { WHITE, t.Light, t.Color }, Hold = 0.5, Delay = delay, Alpha = 0.1, Fade = true,
		Fn = function(_, k)
			local b = a + k * spinSpeed
			local at = p + V(math.cos(b) * r, y + k * 2.5, math.sin(b) * r)
			return CFrame.lookAt(at, at + V(-math.sin(b), 0.1, math.cos(b)))
		end,
	})
end
-- tia sáng bốn cánh lấp lánh bay lên
function Motes.Light(t, p, radius, delay)
	local at = p + flatOffset(radius) + V(0, rnd(0, 2), 0)
	local s, rise, life, phase = rnd(0.9, 1.7), rnd(5, 10), rnd(0.7, 1.1), rnd(0, 3)
	for i = 1, 2 do
		spawn({
			Pos = at, Life = life, Colors = { WHITE, WHITE, t.Light, t.Color }, Delay = delay,
			SizeFn = function(p2, k)
				local w = s * (0.45 + 0.55 * math.abs(math.sin(p2.T * 9 + phase))) * (1 - k * k)
				return if i == 1 then V(0.12, math.max(0.05, w * 1.5), 0.14) else V(0.12, 0.14, math.max(0.05, w))
			end,
			Fn = function(_, k)
				return Shapes.facing(at + V(0, rise * k, 0))
			end,
		})
	end
end
-- mảnh tối bị hút ngược vào tâm, kéo vệt
function Motes.Dark(t, p, radius, delay)
	local offset = flatOffset(radius) + V(0, rnd(-0.5, 5), 0)
	local swirl = rnd(1.2, 2.4)
	spawn({
		Pos = p + offset, Rod = true, Life = rnd(0.4, 0.8), Colors = if math.random() < 0.4 then { t.Color, t.Deep, t.Ink } else { WHITE, t.Light, t.Color, t.Deep }, Delay = delay,
		SizeFn = function(_, k)
			return V(0.3, 0.3, 0.5 + 1.8 * k) * (1.1 - k * 0.7)
		end,
		Fn = function(_, k)
			local s, q, left = math.sin(k * swirl), math.cos(k * swirl), 1 - k * k * 0.9
			local at = p + V(0, 1.4 * k, 0) + V(offset.X * q - offset.Z * s, offset.Y, offset.X * s + offset.Z * q) * left
			local to = p + V(0, 1.4, 0)
			return if (to - at).Magnitude > 0.1 then CFrame.lookAt(at, to) else CF(at)
		end,
	})
end

-- count hạt đặc trưng của hệ quanh position. opts: Delay, Over (rải đều trong bao nhiêu giây)
function Themes.motes(t, position: Vector3, radius: number, count: number, opts)
	if not Pixels.near(position) then
		return
	end
	local make = Motes[t.Element]
	local n = Pixels.amount(if t.Element == "Light" or t.Element == "Nature" then count * 0.6 else count)
	local delay, over = opts and opts.Delay or 0, opts and opts.Over or 0
	for _ = 1, n do
		make(t, position, radius, delay + math.random() * over)
	end
end

-- ===== Cột / gai mọc lên từ mặt đất. at = điểm trên mặt đất, h = chiều cao =====
local Spikes = {}
local function sprout(t, pieces, at: Vector3, h: number, delay: number?, o)
	o = o or {}
	Shapes.group(t, pieces, {
		CF = CF(at - V(0, 0.3, 0)) * A(rnd(-1, 1) * (o.Lean or 0.3), rnd(0, 3), rnd(-1, 1) * (o.Lean or 0.3)), Scale = h, Life = o.Life or 0.8, Delay = delay, Grow = 0.14, Hold = o.Hold or 0.78, Flash = true, Alpha = o.Alpha,
	})
end
-- mũi năng lượng: mặt sáng mặt đậm, lõi trắng
local BOLT = Shapes.made("neutral", function(list)
	Shapes.tri(list, CF(), 0.24, 1, 0.07, { 1, 2.2 })
	Shapes.tri(list, A(0, math.pi / 2, 0), 0.24, 0.94, 0.07, { 1.6, 2.6 })
	Shapes.put(list, "Block", CF(0, 0.32, 0), V(0.09, 0.62, 0.05), 0)
	Shapes.tri(list, CF(), 0.5, 0.8, 0.03, 2, true, 0.7)
end)
function Spikes.Neutral(t, at, h, delay)
	sprout(t, BOLT, at, h, delay, { Life = 0.6, Hold = 0.55 })
end
function Spikes.Fire(t, at, h, delay)
	Shapes.flame(t, at, h, delay)
end
-- băng: cụm tinh thể đứng lại một lúc rồi tan
function Spikes.Ice(t, at, h, delay)
	sprout(t, Shapes.Crystal, at, h * 1.1, delay, { Life = 1.15, Hold = 0.85 })
end
-- dây leo gai cuộn lên, đầu nở lá
local VINE = Shapes.made("vine", function(list)
	local x, y, a = 0, 0, 0
	for i = 0, 5 do
		local w, long = 0.17 - i * 0.022, 0.24 - i * 0.012
		a = math.sin(i * 1.25) * 0.75
		local cf = CF(x, y, 0) * A(0, i * 0.5, a)
		Shapes.put(list, "Block", cf * CF(0, long / 2, 0), V(w, long * 1.12, w), 2.7 + (i % 2) * 0.5, false, 0, true)
		if i % 2 == 1 then
			Shapes.tri(list, cf * CF(w * 0.4, long * 0.5, 0) * A(0, math.pi / 2, 0) * A(1.1, 0, 0), 0.07, 0.15, 0.05, 1.2)
		else
			Shapes.tri(list, cf * CF(-w * 0.4, long * 0.6, 0) * A(0, 0, 1) * A(0, 0.4, 0), 0.15, 0.26, 0.03, { 1.2, 2 })
		end
		local tip = cf * CF(0, long, 0)
		x, y = tip.Position.X, tip.Position.Y
	end
	Shapes.tri(list, CF(x, y - 0.02, 0) * A(0, 0, 0.5), 0.16, 0.24, 0.03, { 1, 1.8 })
	Shapes.tri(list, CF(x, y - 0.02, 0) * A(0, 1.57, -0.6), 0.16, 0.22, 0.03, { 1, 2 })
end)
local BLOOM = Shapes.made("rosevine", function(list)
	for _, piece in VINE do
		table.insert(list, { piece[1], piece[2], piece[3], if type(piece[4]) == "number" and piece[4] > 2.4 then rgb(74, 138, 78) else piece[4], piece[5], piece[6], piece[7] })
	end
	for i = 0, 4 do
		local a = i / 5 * PI2
		Shapes.put(list, "Ball", CF(math.cos(a) * 0.11, 1.12, math.sin(a) * 0.11), V(0.2, 0.2, 0.2), 1.4 + (i % 2) * 0.5)
	end
	Shapes.put(list, "Ball", CF(0, 1.2, 0), V(0.13, 0.13, 0.13), rgb(255, 226, 96))
end)
function Spikes.Nature(t, at, h, delay)
	sprout(t, if t.Rose then BLOOM else VINE, at, h, delay, { Life = 1, Hold = 0.82 })
end
-- đá tảng trồi lên
function Spikes.Earth(t, at, h, delay)
	local a = rnd(0, PI2)
	Shapes.slab(at, V(math.cos(a), 0, math.sin(a)), h * 0.85, t.Smoke[2], { Delay = delay })
end
-- gió: ngọn xoáy nhỏ vút lên
function Spikes.Wind(t, at, h, delay)
	Shapes.helix(t, CFrame.lookAt(at, at + V(0, 1, 0), V(1, 0, 0)), { Length = h * 1.1, Radius = h * 0.12, Radius2 = h * 0.34, Turns = 1.1, Count = 1, Width = 0.7, Life = 0.55, Delay = delay, Speed = 12 })
	for i = 1, Pixels.amount(3) do
		local a = i * 2.1 + rnd(0, 1)
		spawn({
			Pos = at, Life = 0.5, Delay = (delay or 0) + i * 0.03, Size = V(0.18, 0.18, h * 0.34), Colors = { WHITE, t.Light, t.Color }, Hold = 0.5, Alpha = 0.1, Fade = true,
			Fn = function(_, k)
				local b, r = a + k * 7, h * (0.1 + 0.26 * k)
				local where = at + V(math.cos(b) * r, h * k, math.sin(b) * r)
				return CFrame.lookAt(where, where + V(-math.sin(b), 0.4, math.cos(b)))
			end,
		})
	end
end
-- ánh sáng: cột mảnh giáng xuống, chân loé
function Spikes.Light(t, at, h, delay)
	Shapes.pillar(t, at, h * 2.4, h * 0.13, { Life = 0.45, Delay = delay, Extend = 0.06 })
end
-- bóng tối: lưỡi đen viền tím
function Spikes.Dark(t, at, h, delay)
	sprout(t, Shapes.Blade, at, h * 1.1, delay, { Life = 0.8, Lean = 0.22 })
end

function Themes.spike(t, at: Vector3, height: number, delay: number?)
	Spikes[t.Element](t, at, height, delay)
end

-- Vòng gai mọc quanh tâm. feet để tính mặt đất từng gai
function Themes.spikes(t, center: Vector3, radius: number, count: number, height: number, delay: number?, feet: number?)
	if not Pixels.near(center) then
		return
	end
	local n = Pixels.amount(count)
	local offset = math.random() * PI2
	for i = 1, n do
		local a = offset + i / n * PI2
		local x, z = center.X + math.cos(a) * radius, center.Z + math.sin(a) * radius
		Themes.spike(t, V(x, Themes.ground(x, z, feet or center.Y), z), height * rnd(0.8, 1.2), delay)
	end
end

-- ===== Cú nổ: chớp trắng -> khối nổ và khói -> tia lửa kéo vệt -> hạt của hệ. opts: Delay, Small, Clean (bỏ vết sẫm), Motes, Count, Floor =====
local COLD = { Ice = true, Wind = true, Light = true, Nature = true }
function Themes.blast(t, position: Vector3, radius: number, opts)
	if not Pixels.near(position) then
		return
	end
	opts = opts or {}
	local delay = opts.Delay
	local floor = opts.Floor
	Pixels.flash(position, t.Color, radius * 3, 7, 0.4)
	Shapes.flare(t, position, radius * (if opts.Small then 1 else 1.3), { Delay = delay, Life = if opts.Small then 0.18 else 0.24, Turn = rnd(-0.4, 0.4) })
	if floor and not opts.Clean then
		local ground = V(position.X, floor, position.Z)
		if COLD[t.Element] then
			Shapes.scorch(t, ground, radius * 0.7, 0.9, floor, { Delay = delay, Color = t.Deep, Spikes = 5 })
		else
			Shapes.scorch(t, ground, radius * 0.8, 1.3, floor, { Delay = delay })
		end
	end
	Shapes.puffs(t, position, radius * 0.7, if opts.Small then 6 else 11, { Delay = delay })
	Shapes.sparks(t, position, opts.Count or 7, { Delay = delay, Speed = radius * 5, Life = 0.42, Size = math.clamp(radius * 0.14, 0.6, 1.5) })
	Themes.motes(t, position - V(0, radius * 0.15, 0), radius * 0.7, opts.Motes or 8, { Delay = (delay or 0) + 0.04, Over = 0.15 })
	if not opts.Small then
		Pixels.sparkle(position, t.Color, 14, radius * 3)
	end
end

return Themes
