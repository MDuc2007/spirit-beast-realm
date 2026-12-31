--[[
	Khu boss riêng của từng đảo: cổng vào có biển tên, tường hoặc hào bao quanh, sân đấu bằng phẳng và một công trình lớn ở cuối sân.
	Mỗi hàm nhận at = tâm sân (nơi boss đứng), -Z là lối vào phía đường mòn, +Z là cuối sân. Hào, vành đá nằm ở Zones.Lair + WorldMap.
	Trong bán kính Zones.ArenaRadius không đặt gì ngoài nền mỏng, để boss và người chơi không vướng.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local WorldMap = require(Shared.WorldMap)
local Build = require(script.Parent.Build)

local part, pillar = Build.part, Build.pillar
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local M = Enum.Material
local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local NEON = { Material = M.Neon, Collide = false, Shadow = false }
local SIDES = { -1, 1 }

-- Hộp có đáy ở y, giữa x và z
local function blk(m, cf: CFrame, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, opts: any?): any
	return part(m, V(w, h, d), cf * CF(x, y + h / 2, z), color, opts)
end

-- Tấm nền mỏng, mặt trên ở độ cao top
local function slab(m, cf: CFrame, x: number, z: number, w: number, d: number, top: number, color: Color3, material: Enum.Material, turn: number?)
	return part(m, V(w, 1, d), cf * CF(x, top - 0.5, z) * A(0, turn or 0, 0), color, { Material = material, Shadow = false })
end
local function disc(m, cf: CFrame, r: number, top: number, color: Color3, material: Enum.Material)
	return pillar(m, r, 1, cf * CF(0, top - 0.5, 0), color, { Material = material, Shadow = false })
end

-- Chuỗi đốt nối các điểm, to dần từ w0 về w1: rễ, cành, sừng, xương
local function chain(m, cf: CFrame, points: { Vector3 }, w0: number, w1: number, color: Color3, opts: any?)
	local n = #points - 1
	for i = 1, n do
		local a, b = points[i], points[i + 1]
		local w = w0 + (w1 - w0) * (if n > 1 then (i - 1) / (n - 1) else 0)
		part(m, V(w, w, (b - a).Magnitude + w * 0.5), cf * CFrame.lookAt((a + b) / 2, b), color, opts)
	end
end

-- Vị trí trên vòng tròn quanh sân: góc 0 = lối vào, -Z của kết quả hướng ra ngoài
local function around(at: CFrame, a: number, r: number): CFrame
	return at * A(0, a, 0) * CF(0, 0, -r)
end

-- Tường hai bên, từ góc a0 tới a1: post(cf, i) ở các mốc, seg(cf, dài, i) giữa hai mốc
local function rampart(at: CFrame, r: number, a0: number, a1: number, n: number, post, seg)
	local step = (a1 - a0) / n
	for _, s in SIDES do
		for i = 0, n do
			post(around(at, s * (a0 + i * step), r), i, s)
			if i < n and seg then
				seg(around(at, s * (a0 + (i + 0.5) * step), r * cos(step / 2)), 2 * r * sin(step / 2), i, s)
			end
		end
	end
end

local function flame(m, cf: CFrame, color: Color3, hot: Color3, s: number, real: boolean?)
	local core = part(m, V(2.6 * s, 3.4 * s, 2.6 * s), cf * CF(0, 1.7 * s, 0) * A(0, rad(45), 0), color, NEON)
	part(m, V(1.4 * s, 2.8 * s, 1.4 * s), cf * CF(0, 3 * s, 0), hot, NEON)
	Build.light(core, color, 34, 2)
	if real then
		Build.emitter(core, "fire_main.dds", color, { Rate = 14, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(5, 9), Size = NumberSequence.new(3 * s, 0) })
	end
end

local GLOW = table.clone(NEON) -- của bốn khu mới: bảng NEON bị một khu cũ biến thành hình trụ
-- Trụ đứng dùng chung bảng opts với các khối hộp: Build.pillar ghi Shape vào bảng nhận được nên phải đưa bản sao
local function column(m, r: number, h: number, cf: CFrame, color: Color3, opts: any?): any
	return pillar(m, r, h, cf, color, if opts then table.clone(opts) else nil)
end

local Area = {}

-- ===== Đồng cỏ: hồ thạch hoàng gia, Slime khổng lồ đội vương miện ngồi trên ngai =====
local function crown(m, cf: CFrame, w: number, d: number, h: number, gold: Color3, gem: Color3)
	blk(m, cf, 0, 0, 0, w, h * 0.42, d, gold, { Material = M.Metal })
	for _, z in SIDES do
		for i = -1, 1 do
			blk(m, cf, i * (w / 2 - w * 0.09), h * 0.42, z * (d / 2 - d * 0.1), w * 0.18, h * (if i == 0 then 0.58 else 0.44), d * 0.2, gold, { Material = M.Metal })
		end
	end
	return blk(m, cf, 0, h * 0.08, -d / 2 - 0.3, w * 0.16, h * 0.28, 0.8, gem, NEON)
end

function Area.meadow(m, at, sign)
	local slime, deep = rgb(84, 200, 255), rgb(44, 128, 228)
	local gold, stone, red = rgb(255, 204, 78), rgb(228, 232, 242), rgb(206, 54, 76)
	local gel = { Material = M.SmoothPlastic }
	disc(m, at, 46, 0.3, stone, M.Limestone)
	disc(m, at, 42, 0.42, rgb(198, 220, 240), M.Pavement)
	disc(m, at, 18, 0.54, gold, M.SmoothPlastic)
	disc(m, at, 16, 0.66, deep, M.SmoothPlastic)
	slab(m, at, 0, -44, 15, 56, 0.6, gold, M.SmoothPlastic)
	slab(m, at, 0, -44, 12, 56, 0.72, deep, M.Fabric)
	slab(m, at, 0, 5, 18, 4, 0.8, gold, M.SmoothPlastic)
	for i = -1, 1 do
		slab(m, at, i * 7, -1, 4, if i == 0 then 12 else 9, 0.8, gold, M.SmoothPlastic)
	end

	-- ngai vàng phía sau
	local s = at * CF(0, -2, 64)
	blk(m, s, 0, 0, 20, 54, 50, 6, stone, { Material = M.Limestone })
	blk(m, s, 0, 50, 20, 57, 2.4, 7.4, gold, { Material = M.Metal })
	blk(m, s, 0, 6, 17, 45, 43, 1.4, red, { Material = M.Fabric })
	blk(m, s, 0, 52.4, 20, 34, 6, 6, stone, { Material = M.Limestone })
	blk(m, s, 0, 58.4, 20, 36, 2, 7.4, gold, { Material = M.Metal })
	blk(m, s, 0, 60.4, 20, 16, 5, 6, gold, { Material = M.Metal })
	local gem = part(m, V(8, 8, 3), s * CF(0, 58, 16.4) * A(0, 0, rad(45)), rgb(255, 96, 120), NEON)
	Build.light(gem, rgb(255, 190, 120), 60, 2)
	for _, x in SIDES do
		blk(m, s, x * 28, 0, 20, 7, 60, 8, stone, { Material = M.Limestone })
		part(m, V(8, 8, 8), s * CF(x * 28, 63, 20), gold, { Material = M.Metal, Shape = "Ball" })
		blk(m, s, x * 27, 0, 6, 13, 14, 30, stone, { Material = M.Limestone })
		blk(m, s, x * 27, 14, 6, 14.4, 2, 31.4, gold, { Material = M.Metal })
	end
	-- thân thạch phình ở dưới, mỗi tầng hai hộp chéo cho tròn góc
	for i, l in { { 50, 34, 0, 9 }, { 46, 31, 9, 8 }, { 39, 26, 17, 7 }, { 30, 20, 24, 5 } } do
		local c = deep:Lerp(slime, (i - 1) / 3)
		blk(m, s, 0, l[3], 0, l[1], l[4], l[2] - 8, c, gel)
		blk(m, s, 0, l[3], 0, l[1] - 8, l[4], l[2], c:Lerp(WHITE, 0.05), gel)
	end
	for _, x in SIDES do
		blk(m, s, x * 9.5, 10, -15.6, 6, 9.5, 2, rgb(26, 34, 84), gel)
		blk(m, s, x * 9.5 - 1.4, 15.4, -16.8, 2.2, 3, 0.8, WHITE, NEON)
		blk(m, s, x * 16, 8, -15.6, 5, 2.4, 2, rgb(255, 150, 190), gel)
		blk(m, s, x * 5, 7.4, -17.2, 2.2, 2.2, 1, rgb(26, 34, 84), gel)
	end
	blk(m, s, 0, 5.6, -17.2, 9, 2.2, 1, rgb(26, 34, 84), gel)
	blk(m, s, -13, 24, -10.6, 7, 2.6, 1.4, WHITE, gel)
	blk(m, s, -18, 19, -12.6, 2.6, 3, 1.4, WHITE, gel)
	crown(m, s * CF(0, 29, 0), 23, 15, 12, gold, red)

	-- tường đá trắng, thạch chảy tràn qua
	rampart(at, 72, 0.36, pi - 0.5, 4, function(p, i)
		blk(m, p, 0, -2.6, 0, 5.4, 14.6, 5.4, stone, { Material = M.Limestone })
		blk(m, p, 0, 12, 0, 6.6, 1.4, 6.6, gold, { Material = M.Metal })
		blk(m, p, 0, 13.4, 0, 4.4, 3.4, 4.4, if i % 2 == 0 then slime else deep, gel)
	end, function(p, long, i)
		blk(m, p, 0, -2.6, 0, long - 4, 10, 3, stone, { Material = M.Limestone })
		blk(m, p, 0, 7.4, 0, long - 4, 1.2, 3.8, deep, gel)
		blk(m, p, (i % 2 - 0.5) * long * 0.4, 3.6 - i % 2 * 1.4, 0, 6, 5.4 + i % 2 * 1.4, 4.4, slime, gel)
	end)
	-- slime con trong hồ
	for i, a in { 0.75, 1.35, 2.05, -0.95, -1.6, -2.2 } do
		local p = around(at, a, 58) * CF(0, -2, 0) * A(0, pi + (i % 3 - 1) * 0.4, 0)
		local w = 6 + i % 3 * 1.6
		local c = ({ rgb(120, 226, 120), rgb(255, 150, 190), rgb(255, 206, 96) })[i % 3 + 1]
		blk(m, p, 0, 0, 0, w, w * 0.62, w * 0.86, c, gel)
		blk(m, p, 0, w * 0.62, 0, w * 0.66, w * 0.2, w * 0.56, c:Lerp(WHITE, 0.16), gel)
		for _, x in SIDES do
			blk(m, p, x * w * 0.2, w * 0.22, -w * 0.44, w * 0.13, w * 0.26, 0.4, rgb(26, 34, 84), { Collide = false })
		end
	end

	-- cổng: hai tháp mái xanh, vương miện trên xà
	local g = at * CF(0, 0, -72)
	for _, x in SIDES do
		blk(m, g, x * 17, -1, 0, 12, 4, 12, rgb(188, 196, 214), { Material = M.Limestone })
		blk(m, g, x * 17, 3, 0, 9, 24, 9, stone, { Material = M.Limestone })
		blk(m, g, x * 17, 10, -4.8, 5, 12, 0.6, deep, { Material = M.Fabric, Collide = false })
		blk(m, g, x * 17, 14, -5.2, 2.8, 2.8, 0.6, gold, NEON)
		blk(m, g, x * 17, 27, 0, 11.4, 1.8, 11.4, gold, { Material = M.Metal })
		for i = 0, 2 do
			blk(m, g, x * 17, 28.8 + i * 3.4, 0, 10 - i * 3, 3.4, 10 - i * 3, deep:Lerp(slime, i * 0.4), gel)
		end
		local orb = part(m, V(3, 3, 3), g * CF(x * 17, 40.4, 0), rgb(255, 226, 140), NEON)
		Build.light(orb, rgb(255, 210, 130), 30, 1.4)
	end
	local beam = blk(m, g, 0, 19, 0, 26, 5, 6, stone, { Material = M.Limestone })
	blk(m, g, 0, 24, 0, 26, 1.4, 7, gold, { Material = M.Metal })
	for i, x in { -9, -4, 3, 8 } do
		blk(m, g, x, 19.6 - (i * 5 % 4) - 2, 0, 3.4, 4 + (i * 5 % 4), 6.8, slime, { Material = M.SmoothPlastic, Collide = false })
	end
	crown(m, g * CF(0, 25.4, 0), 13, 7, 9, gold, red)
	sign(beam, rgb(150, 224, 255), 17)
end

-- ===== Rừng: cây cổ thụ héo có khuôn mặt, tường rễ gai =====
function Area.forest(m, at, sign)
	local bark, dark, moss = rgb(98, 74, 60), rgb(66, 50, 46), rgb(96, 132, 62)
	local glow, black = rgb(168, 255, 84), rgb(22, 20, 24)
	local wood, leaf = { Material = M.Wood }, { Material = M.LeafyGrass, Shape = "Ball", Collide = false }
	disc(m, at, 46, 0.3, rgb(104, 88, 62), M.Ground)
	disc(m, at, 38, 0.42, rgb(84, 104, 58), M.LeafyGrass)
	disc(m, at, 21, 0.54, glow, M.Neon)
	disc(m, at, 19.8, 0.66, rgb(82, 68, 56), M.Slate)
	for i = 0, 3 do
		slab(m, at, 0, 0, 36, 1, 0.78, glow, M.Neon, i * pi / 4)
	end
	disc(m, at, 9, 0.9, rgb(98, 82, 64), M.Slate)

	-- thân cây
	local t = at * CF(0, 0, 70)
	for i, r in { 18, 15.5, 13.5, 12, 11 } do
		pillar(m, r, 13, t * CF(sin(i * 2) * 0.8, i * 12 - 8, i * 0.6), if i % 2 == 0 then bark else bark:Lerp(dark, 0.35), wood)
	end
	for i = 0, 6 do
		local a = i / 7 * pi * 2
		local d = V(sin(a), 0, cos(a))
		chain(m, t, { d * 12 + V(0, 15, 0), d * 19 + V(0, 5, 0), d * 25 + V(0, -2, 0) }, 8, 5, if i % 2 == 0 then bark else dark, wood)
	end
	-- mặt: mày cau, hốc mắt phát sáng, miệng há
	blk(m, t, 0, 9, -16.6, 19, 13, 3, black, {})
	local throat = blk(m, t, 0, 11, -18.2, 13, 8, 0.4, glow, { Material = M.Neon, Transparency = 0.35, Collide = false, Shadow = false })
	Build.light(throat, glow, 50, 2.4)
	for i = -2, 2 do
		blk(m, t, i * 3.6, if i % 2 == 0 then 18 else 16.6, -18.6, 2.2, if i % 2 == 0 then 4.4 else 5.8, 1.4, rgb(214, 196, 150), wood)
		if i % 2 ~= 0 then
			blk(m, t, i * 3.4, 8.6, -18.6, 2.2, 4.4, 1.4, rgb(214, 196, 150), wood)
		end
	end
	blk(m, t, 0, 23, -16.8, 4.4, 8, 5, bark:Lerp(WHITE, 0.1), wood)
	for _, x in SIDES do
		blk(m, t, x * 8, 27, -14.6, 9, 8, 3, black, {})
		part(m, V(6.4, 3.6, 0.8), t * CF(x * 7.8, 30.4, -16.4) * A(0, 0, rad(x * 18)), glow, NEON)
		part(m, V(13, 4, 5), t * CF(x * 8, 35.6, -15) * A(0, 0, rad(x * 20)), bark:Lerp(WHITE, 0.1), wood)
		-- tay cành vươn ôm lấy sân
		chain(m, t, { V(x * 10, 42, -4), V(x * 30, 52, -14), V(x * 48, 46, -34), V(x * 53, 30, -48) }, 8, 4.4, bark, wood)
		for k = -1, 1 do
			chain(m, t, { V(x * 53, 31, -48), V(x * (52 + k * 5), 18, -51 - k * k * 2 + k * 3) }, 2.4, 2, dark, wood)
		end
		blk(m, t, x * 36, 41, -20, 0.6, 9, 0.6, dark, { Material = M.Wood, Collide = false })
		local lamp = blk(m, t, x * 36, 37, -20, 4, 4.6, 4, glow, NEON)
		Build.light(lamp, glow, 40, 1.8)
	end
	-- tán trơ cành, còn vài cụm lá úa
	for i = 0, 6 do
		local a = i / 7 * pi * 2 + 0.2
		local d, up = V(sin(a), 0, cos(a)), 74 + i % 3 * 9
		chain(m, t, { V(0, 56, 2), d * 17 + V(0, up - 8, 2), d * 27 + V(0, up + 12, 2) }, 7, 3.4, if i % 2 == 0 then bark else dark, wood)
		chain(m, t, { d * 17 + V(0, up - 8, 2), d * 33 + V(0, up - 5, 2) }, 3, 3, dark, wood)
		if i % 2 == 0 then
			part(m, V(20, 10, 20), t * CF(d * 28 + V(0, up + 1, 2)), rgb(142, 120, 50):Lerp(rgb(92, 116, 58), i / 6), leaf)
		end
	end

	-- tường rễ: hai lớp rễ uốn so le, gai nhọn chĩa ra ngoài
	local function root(a0: number, a1: number, r: number, h: number, w: number, c: Color3)
		local function on(a: number, y: number)
			return V(-sin(a) * r, y, -cos(a) * r)
		end
		chain(m, at, { on(a0, -2), on((a0 + a1) / 2, h), on(a1, -2) }, w, w, c, wood)
	end
	for _, s in SIDES do
		for i = 0, 4 do
			local a = 0.4 + i * 0.43
			root(s * a, s * (a + 0.46), 60, 9 + i % 2 * 5, 7, if i % 2 == 0 then bark else dark)
			local p = around(at, s * (a + 0.2), 66)
			part(m, V(4, 20 + i % 2 * 6, 4), p * CF(0, 7, 0) * A(rad(-20), 0, rad(i % 3 * 10 - 10)), dark, wood)
			part(m, V(9, 7, 6), p * CF(0, 2, 2), moss, { Material = M.LeafyGrass })
			-- nấm phát sáng dưới chân tường
			local n = around(at, s * (a + 0.43), 52)
			blk(m, n, 0, -0.4, 0, 1.4, 3.6 + i % 2 * 2, 1.4, rgb(232, 226, 200), {})
			blk(m, n, 0, 3.2 + i % 2 * 2, 0, 5, 1.8, 5, if i % 2 == 0 then glow else rgb(120, 240, 200), NEON)
		end
	end

	-- cổng: hai thân cây xoắn vào nhau thành vòm
	local g = at * CF(0, 0, -62)
	for _, x in SIDES do
		chain(m, g, { V(x * 17, -2, 0), V(x * 15, 13, 0), V(x * 11, 24, 0), V(x * 2, 31, 0) }, 8, 6, bark, wood)
		chain(m, g, { V(x * 21, -2, 3), V(x * 20, 16, 3), V(x * 24, 30, 1), V(x * 21, 39, -2) }, 5, 2.4, dark, wood)
		chain(m, g, { V(x * 8, 28, 0), V(x * 9, 41, 2) }, 3, 3, dark, wood)
		for k = 1, 2 do
			blk(m, g, x * (4 + k * 3), 19 - k * 3 + x, 0, 0.8, 9 + k, 0.8, moss, { Material = M.LeafyGrass, Collide = false })
			blk(m, g, x * (4 + k * 3), 18 - k * 3 + x, 0, 1.5, 1.8, 1.5, glow, NEON)
		end
		blk(m, g, x * 17, -0.5, -7, 1.8, 5, 1.8, rgb(232, 226, 200), {})
		local cap = blk(m, g, x * 17, 4, -7, 6.4, 2.2, 6.4, rgb(120, 240, 200), NEON)
		Build.light(cap, rgb(140, 250, 170), 28, 1.5)
	end
	local board = blk(m, g, 0, 25, -4, 13, 5, 1.2, rgb(132, 98, 66), { Material = M.WoodPlanks })
	sign(board, rgb(190, 255, 130), 15)
	local mist = part(m, V(80, 1, 80), at * CF(0, 1, 0), glow, { Transparency = 1, Collide = false, Shadow = false })
	Build.emitter(mist, "smoke_main.dds", rgb(150, 210, 110), { Rate = 8, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.6, 1.6), Size = NumberSequence.new(9), Transparency = NumberSequence.new(0.86), LightEmission = 0.2 })
end

-- ===== Sa mạc: sân lăng mộ, mặt nạ Pharaoh khổng lồ =====
function Area.desert(m, at, sign)
	local sand, pale, dark = rgb(238, 194, 122), rgb(252, 226, 168), rgb(196, 142, 84)
	local gold, blue, cyan, night = rgb(255, 200, 66), rgb(38, 92, 190), rgb(96, 236, 255), rgb(38, 32, 48)
	local stone, metal, paint = { Material = M.Sandstone }, { Material = M.Metal }, { Material = M.SmoothPlastic }
	slab(m, at, 0, 0, 108, 114, 0.3, pale, M.Limestone)
	for _, s in SIDES do
		slab(m, at, s * 45, 2, 2.4, 94, 0.42, blue, M.SmoothPlastic)
		slab(m, at, s * 27.5, -45, 37.4, 2.4, 0.42, blue, M.SmoothPlastic)
	end
	slab(m, at, 0, -44, 15, 40, 0.46, gold, M.SmoothPlastic)
	slab(m, at, 0, -44, 12, 40, 0.56, sand, M.Sandstone)
	-- mặt trời giữa sân
	for i = 0, 3 do
		slab(m, at, 0, 0, 58, 3, 0.5, gold, M.SmoothPlastic, i * pi / 4 + pi / 8)
	end
	disc(m, at, 20, 0.62, gold, M.SmoothPlastic)
	disc(m, at, 17.6, 0.74, blue, M.SmoothPlastic)
	disc(m, at, 9, 0.86, gold, M.SmoothPlastic)

	-- tường thành: chân sẫm, thân, viền xanh vàng
	local function wall(x: number, z: number, w: number, d: number)
		blk(m, at, x, -2, z, w + 2, 5, d + 2, dark, stone)
		blk(m, at, x, 3, z, w, 11, d, sand, stone)
		blk(m, at, x, 9, z, w + 0.6, 1.6, d + 0.6, blue, paint)
		blk(m, at, x, 14, z, w + 2, 2, d + 2, pale, stone)
	end
	for _, s in SIDES do
		wall(s * 56, -2, 5, 108)
		wall(s * 42, -57, 24, 5)
		-- cột nhọn dọc hai bên sân
		for i = -1, 1 do
			local o = at * CF(s * 50.4, 0, i * 27 - 2)
			blk(m, o, 0, 0, 0, 6.4, 3, 6.4, dark, stone)
			blk(m, o, 0, 3, 0, 4.4, 17, 4.4, pale, stone)
			blk(m, o, 0, 20, 0, 3.4, 11, 3.4, pale, stone)
			blk(m, o, 0, 14, 0, 4.8, 2.4, 4.8, blue, paint)
			part(m, V(2.6, 4.4, 2.6), o * CF(0, 32.6, 0), gold, NEON)
		end
	end

	-- lăng: nền, cửa phát sáng, sáu cột sơn
	local t = at * CF(0, 0, 70)
	for i = 0, 2 do
		blk(m, t, 0, i * 2 - 1.6, -14.6 + i * 1.4, 34 - i * 3, 2, 6, pale:Lerp(sand, i * 0.4), stone)
	end
	blk(m, t, 0, -2, 1, 82, 6, 26, dark, stone)
	blk(m, t, 0, 4, 2, 76, 15, 22, sand, stone)
	blk(m, t, 0, 19, 1.4, 81, 2.4, 26, blue, paint)
	blk(m, t, 0, 21.4, 1.4, 83, 2, 28, gold, metal)
	blk(m, t, 0, 4, -9.6, 17, 15, 2, gold, metal)
	blk(m, t, 0, 4, -10.8, 12.6, 12.6, 1, night, {})
	local door = blk(m, t, 0, 4, -11.5, 8, 10, 0.4, cyan, { Material = M.Neon, Transparency = 0.3, Collide = false, Shadow = false })
	Build.light(door, cyan, 44, 2.2)
	for _, s in SIDES do
		for i = 0, 2 do
			local x = s * (14 + i * 11)
			blk(m, t, x, 4, -9.6, 4, 15, 4, if i % 2 == 0 then rgb(214, 78, 62) else rgb(44, 150, 140), paint)
			blk(m, t, x, 15.6, -9.6, 5.4, 2, 5.4, gold, metal)
		end
	end
	-- mặt nạ: khăn sọc vàng xanh xoè rộng, mặt vàng
	local h = t * CF(0, 23.4, 2)
	for i, w in { 50, 51, 50, 47, 43, 38, 31, 22 } do
		blk(m, h, 0, (i - 1) * 4.6, 0, w, 4.6, 20 - i * 0.6, if i % 2 == 0 then blue else gold, if i % 2 == 0 then paint else metal)
	end
	local skin = rgb(255, 214, 112)
	blk(m, h, 0, 4, -10.5, 22, 25, 5, skin, metal)
	blk(m, h, 0, 1, -10.5, 15, 4, 5, skin, metal)
	blk(m, h, 0, 28, -11, 25, 3.4, 6, gold, metal)
	for _, s in SIDES do
		for i = 0, 3 do
			blk(m, h, s * 16, i * 4.6 - 8, -11, 8, 4.6, 5, if i % 2 == 0 then gold else blue, if i % 2 == 0 then metal else paint)
		end
		blk(m, h, s * 5.4, 17, -13.2, 7, 4, 1, night, {})
		blk(m, h, s * 5.4, 17.6, -13.9, 5, 2.6, 0.6, cyan, NEON)
		blk(m, h, s * 5.8, 22.4, -13.2, 8, 1.4, 1, blue, paint)
		blk(m, h, s * 10, 16, -13.1, 3, 1.4, 1, blue, paint)
	end
	blk(m, h, 0, 11, -13.8, 3.4, 9, 2.4, skin, metal)
	blk(m, h, 0, 6.6, -13.2, 9, 1.8, 1, rgb(176, 108, 48), paint)
	blk(m, h, 0, -5, -13, 4.4, 6.4, 4, blue, paint)
	blk(m, h, 0, -5.6, -13, 5, 1.8, 4.6, gold, metal)
	-- rắn hổ mang trên trán
	blk(m, h, 0, 29, -15, 2.4, 9, 2.4, gold, metal)
	blk(m, h, 0, 34, -15.6, 5.6, 4.6, 1.6, blue, paint)
	blk(m, h, 0, 37, -17, 2.6, 2.4, 4, gold, metal)
	local eye = blk(m, h, 0, 31, -16.4, 2, 2, 0.6, rgb(255, 80, 70), NEON)
	Build.light(eye, rgb(255, 206, 110), 60, 1.6)

	-- chó rừng canh cửa
	for _, s in SIDES do
		local d = at * CF(s * 33, 0, 47)
		blk(m, d, 0, -1, 0, 9, 5, 17, pale, stone)
		blk(m, d, 0, 4, 0.6, 5.4, 5, 14, night, {})
		blk(m, d, 0, 4, -7, 6, 1.8, 3.4, night, {})
		blk(m, d, 0, 8, -5, 4.6, 7, 4.6, night, {})
		blk(m, d, 0, 11, -5, 5.2, 1.6, 5.2, gold, metal)
		blk(m, d, 0, 14, -6.4, 4.4, 4, 5, night, {})
		blk(m, d, 0, 14, -10, 2.4, 2.2, 3.6, night, {})
		for _, x in SIDES do
			blk(m, d, x * 1.5, 18, -5.4, 1.3, 4.4, 1.6, night, {})
			blk(m, d, x * 1.4, 16, -9, 0.9, 0.9, 0.4, cyan, NEON)
		end
	end

	-- cổng tháp thót lên trên, đĩa mặt trời có cánh
	local g = at * CF(0, 0, -58)
	for _, s in SIDES do
		for i = 0, 2 do
			blk(m, g, s * (20 - i * 0.2), i * 11 - 2, 0, 19 - i * 2, 11, 13 - i * 1.4, if i == 1 then pale else sand, stone)
		end
		blk(m, g, s * 19.6, 31, 0, 17.4, 2, 12, blue, paint)
		blk(m, g, s * 19.6, 33, 0, 19, 2.4, 13.4, gold, metal)
		blk(m, g, s * 20, 5, -6.6, 5, 20, 1.2, blue, paint)
		blk(m, g, s * 20, 20, -7.2, 3, 3, 1, gold, NEON)
		blk(m, g, s * 20, 8, -7.2, 1.6, 10, 1, gold, metal)
		local b = g * CF(s * 13, 0, -11)
		blk(m, b, 0, -0.5, 0, 2.4, 6, 2.4, dark, stone)
		blk(m, b, 0, 5.5, 0, 4.6, 1.6, 4.6, gold, metal)
		flame(m, b * CF(0, 7, 0), cyan, WHITE, 0.9)
		-- cánh
		for i = 0, 2 do
			blk(m, g, s * (7.6 - i * 0.8), 25.6 - i * 2, -5.6, 9 - i * 2, 1.8, 1, ({ gold, blue, cyan })[i + 1], paint)
		end
	end
	local beam = blk(m, g, 0, 20, 0, 24, 9, 8, sand, stone)
	blk(m, g, 0, 29, 0, 24, 1.8, 9.4, gold, metal)
	pillar(m, 3.6, 1.6, g * CF(0, 25, -5.6) * A(rad(90), 0, 0), rgb(255, 150, 60), NEON)
	sign(beam, rgb(255, 222, 120), 15)
end

-- ===== Tuyết: cung điện băng, hào băng, vành gai băng =====
function Area.snow(m, at, sign)
	local ice, deep, pale = rgb(158, 218, 252), rgb(84, 156, 232), rgb(226, 244, 255)
	local glow, snow = rgb(140, 240, 255), rgb(250, 253, 255)
	local solid, clear, cold = { Material = M.Ice }, { Material = M.Glass, Transparency = 0.12 }, { Material = M.Snow }
	disc(m, at, 46, 0.3, rgb(188, 224, 246), M.Glacier)
	disc(m, at, 42, 0.42, rgb(226, 240, 252), M.Ice)
	-- bông tuyết giữa sân
	for i = 0, 5 do
		local a = i * pi / 3
		if i < 3 then
			slab(m, at, 0, 0, 3, 66, 0.54, deep, M.Glass, a)
		end
		for _, s in SIDES do
			slab(m, at * A(0, a, 0), s * 4, -23, 2.4, 12, 0.6, deep, M.Glass, s * -0.8)
		end
	end
	disc(m, at, 9, 0.7, glow, M.Neon)
	disc(m, at, 7.6, 0.8, rgb(226, 240, 252), M.Ice)

	-- tháp vuông xoay so le, mái nhọn nhiều tầng
	local p = at * CF(0, 0, 72)
	local function tower(x: number, z: number, y: number, w: number, tall: number, roof: number, c: Color3)
		local cf = p * CF(x, 0, z)
		blk(m, cf, 0, y, 0, w, tall, w, c, solid)
		blk(m, cf * A(0, pi / 4, 0), 0, y, 0, w * 0.96, tall, w * 0.96, c:Lerp(WHITE, 0.14), solid)
		blk(m, cf, 0, y + tall, 0, w * 1.4, 2, w * 1.4, snow, cold)
		for i = 0, roof - 1 do
			local s = w * 1.16 * (1 - i / roof)
			blk(m, cf * A(0, i * pi / 4, 0), 0, y + tall + 2 + i * w * 0.62, 0, s, w * 0.62, s, deep:Lerp(ice, i / roof), clear)
		end
		blk(m, cf, 0, y + tall * 0.62, -w * 0.62, w * 0.26, tall * 0.2, w * 0.2, glow, NEON)
	end
	blk(m, p, 0, -2, 0, 88, 8, 30, deep:Lerp(ice, 0.4), solid)
	blk(m, p, 0, 6, 0, 90, 1.2, 32, snow, cold)
	for i = 0, 2 do
		blk(m, p, 0, i * 2 - 1.6, -20 + i * 1.8, 26 - i * 2, 2.6, 6, pale:Lerp(ice, i * 0.3), solid)
	end
	blk(m, p, 0, 7, 3, 42, 26, 22, ice, solid)
	blk(m, p, 0, 33, 3, 45, 2.4, 25, snow, cold)
	for i = -2, 2 do
		blk(m, p, i * 9.6, 35.4, -8, 4.4, 4, 3, pale, solid)
	end
	tower(0, 6, 33, 15, 26, 6, ice)
	for _, s in SIDES do
		tower(s * 24, -2, 4, 11, 36, 5, pale)
		tower(s * 39, -8, 2, 8, 22, 4, ice)
		for i = 0, 2 do
			-- mảnh băng xoè sau cung điện
			chain(m, p, { V(s * (9 + i * 12), 6, 15), V(s * (22 + i * 19), 74 - i * 17, 20) }, 8 - i, 8, deep:Lerp(ice, 0.3 + i * 0.25), clear)
		end
		blk(m, p, s * 13.6, 14, -8.4, 3.4, 10, 1, glow, NEON)
	end
	-- cửa vòm và ngai băng
	blk(m, p, 0, 7, -8.4, 15, 19, 2, pale, solid)
	local door = blk(m, p, 0, 7, -9.8, 10, 14, 0.8, glow, { Material = M.Neon, Transparency = 0.2, Collide = false, Shadow = false })
	Build.light(door, glow, 56, 2.2)
	part(m, V(8, 8, 1.2), p * CF(0, 26, -9.4) * A(0, 0, pi / 4), glow, NEON)

	-- vành gai băng ngả ra ngoài
	rampart(at, 69, 0.34, pi - 0.72, 5, function(q, i, s)
		local tall = 17 + (i * 7) % 5 * 3
		blk(m, q, 0, -2, 0, 14, 4.6, 9, snow, cold)
		part(m, V(5.4, tall, 5.4), q * CF(0, tall / 2 - 2, 0) * A(rad(-14), rad(45), 0), if i % 2 == 0 then ice else deep:Lerp(ice, 0.4), clear)
		part(m, V(4, tall * 0.7, 4), q * CF(5, tall * 0.3 - 1, 1) * A(rad(-10), 0, rad(-22)), pale, solid)
		part(m, V(3.4, tall * 0.56, 3.4), q * CF(-5, tall * 0.24 - 1, -1) * A(rad(-8), 0, rad(24)), ice, solid)
	end)

	-- cổng băng nhọn, bông tuyết phát sáng trên đỉnh
	local g = at * CF(0, 0, -66)
	for _, s in SIDES do
		blk(m, g, s * 18, -1, 0, 16, 4, 11, snow, cold)
		chain(m, g, { V(s * 17, -2, 0), V(s * 14.6, 19, 0), V(s * 1.6, 34, 0) }, 8, 6, ice, solid)
		chain(m, g, { V(s * 21, -2, 2), V(s * 27, 27, 1) }, 5.4, 5, deep:Lerp(ice, 0.3), clear)
		chain(m, g, { V(s * 15, 18, 0), V(s * 19, 38, 0) }, 4, 4, pale, clear)
		for i = 0, 2 do
			blk(m, g, s * (3 + i * 3.6), 19 + (2 - i) * 2 - i % 2 * 2, 0, 1.4, 7 + i % 2 * 2, 1.4, pale, { Material = M.Ice, Collide = false })
		end
		local lamp = part(m, V(3, 3, 3), g * CF(s * 12.4, 10, -4) * A(0, 0, pi / 4), glow, NEON)
		Build.light(lamp, glow, 30, 1.5)
	end
	local bar = blk(m, g, 0, 24.6, 0, 17, 3, 5, pale, solid)
	for i = 0, 2 do
		part(m, V(1.8, 16, 1.4), g * CF(0, 43, 0) * A(0, 0, i * pi / 3), glow, NEON)
	end
	for i = 0, 5 do
		part(m, V(4.6, 1.4, 1.2), g * CF(0, 43, 0) * A(0, 0, i * pi / 3) * CF(0, 5.4, 0), WHITE, NEON)
	end
	sign(bar, rgb(190, 240, 255), 31)
end

-- ===== Núi lửa: sọ rồng phun dung nham, xương sườn ôm lấy sân =====
function Area.volcano(m, at, sign)
	local bone, shade, dark = rgb(244, 230, 200), rgb(208, 186, 152), rgb(58, 46, 58)
	local lava, hot, black = rgb(255, 104, 34), rgb(255, 212, 90), rgb(26, 18, 26)
	local rock, ivory = { Material = M.Basalt }, { Material = M.Limestone }
	disc(m, at, 46, 0.3, rgb(66, 54, 64), M.Basalt)
	disc(m, at, 42, 0.42, rgb(86, 70, 78), M.Slate)
	-- vết nứt dung nham toả từ tâm
	for i = 0, 6 do
		local a = i / 7 * pi * 2
		local bend = if i % 2 == 0 then 0.34 else -0.3
		slab(m, at * A(0, a, 0), 0, -20, 1.5, 15, 0.54, lava, M.Neon, bend)
		slab(m, at * A(0, a, 0), -sin(bend) * 7.4 + sin(bend) * 6, -33, 1.2, 14, 0.54, lava, M.Neon, -bend * 0.9)
	end
	disc(m, at, 14, 0.56, lava, M.Neon)
	disc(m, at, 12.6, 0.68, rgb(66, 54, 64), M.Basalt)

	-- sọ rồng nhô ra từ vách đá, mắt cao hơn mõm để nhìn từ sân vẫn thấy
	local k = at * CF(0, 1, 84)
	local horn = rgb(150, 116, 96)
	blk(m, k, 0, 19, 8, 46, 25, 30, bone, ivory)
	blk(m, k, 0, 44, 11, 34, 4, 22, bone, ivory)
	blk(m, k, 0, 17, -16, 31, 10, 22, bone, ivory)
	blk(m, k, 0, 17, -31, 24, 7, 9, shade, ivory)
	blk(m, k, 0, 27, -12, 11, 5, 18, shade, ivory)
	blk(m, k, 0, 5, 4, 28, 15, 20, black, {})
	blk(m, k, 0, -7, -13, 31, 8, 42, bone, ivory)
	blk(m, k, 0, -6, -35, 22, 8, 5, shade, ivory)
	for _, s in SIDES do
		part(m, V(20, 6, 10), k * CF(s * 13, 42.5, -7) * A(0, 0, rad(s * 17)), shade, ivory)
		blk(m, k, s * 14, 28, -7.6, 13, 11, 2, black, {})
		local eye = part(m, V(8.6, 5.4, 1), k * CF(s * 13.6, 34, -8.8) * A(0, 0, rad(s * 17)), hot, NEON)
		Build.light(eye, lava, 40, 2)
		part(m, V(2, 5, 0.6), k * CF(s * 12.6, 34, -9.4), black, { Collide = false })
		blk(m, k, s * 8, 24, -33, 5, 2.6, 6, bone, ivory)
		blk(m, k, s * 22, 11, 8, 5, 12, 20, shade, ivory)
		blk(m, k, s * 17.4, -1, 8, 4, 17, 8, shade, ivory)
		-- răng: hàm trên dài dần về mũi, hàm dưới xen kẽ
		for i = 0, 3 do
			local z = -27 + i * 6.6
			blk(m, k, s * 14, 9.4 + i, z, 3, 8 - i, 3.4, WHITE, ivory)
			if i < 3 then
				blk(m, k, s * 14, 1, z + 3.3, 2.6, 6 - i, 2.6, WHITE, ivory)
			end
		end
		blk(m, k, s * 9.4, 10, -33.6, 4.4, 7, 4, WHITE, ivory)
		blk(m, k, s * 9.4, 5, -33.6, 2.6, 5, 2.6, WHITE, ivory)
		blk(m, k, s * 3.4, 11.6, -34, 3, 5.6, 3, WHITE, ivory)
		chain(m, k, { V(s * 17, 40, 12), V(s * 34, 50, 6), V(s * 45, 64, -8), V(s * 45, 80, -24) }, 11, 4, horn, ivory)
		chain(m, k, { V(s * 22, 26, 8), V(s * 36, 28, -2), V(s * 40, 33, -18) }, 7, 3.6, horn, ivory)
	end
	for i = 0, 2 do
		part(m, V(4, 11 - i * 2, 6), k * CF(0, 50 - i * 2.4, 12 - i * 9) * A(rad(24), 0, 0), horn, ivory)
	end
	-- dung nham trào khỏi miệng xuống hào
	local pour = blk(m, k, 0, 1, -16, 17, 2, 42, lava, NEON)
	blk(m, k, 0, 2.4, -14, 8, 1.4, 38, hot, NEON)
	blk(m, k, 0, -5, -38, 17, 8, 2, lava, NEON)
	blk(m, k, 0, -5, -38.6, 7, 8.8, 2, hot, NEON)
	Build.light(pour, lava, 60, 3)
	Build.emitter(pour, "fire_main.dds", lava, { Rate = 26, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(6, 12), Size = NumberSequence.new(5, 0) })

	-- xương sườn hai bên sân
	for _, s in SIDES do
		for i = 0, 3 do
			local z = -30 + i * 20
			local x = 55 - math.abs(z) * 0.12
			chain(m, at, { V(s * x, -4, z), V(s * (x + 5), 17, z), V(s * (x - 1), 34, z), V(s * (x - 15), 45, z) }, 5.4, 3.2, if i % 2 == 0 then bone else shade, ivory)
			blk(m, at, s * x, -3, z, 9, 5, 8, dark, rock)
		end
	end

	-- cổng đá vỏ chai, hai vuốt rồng khép lại phía trên
	local g = at * CF(0, 0, -68)
	for _, s in SIDES do
		blk(m, g, s * 19, -2, 0, 14, 8, 13, dark, rock)
		blk(m, g, s * 18, 6, 0, 9.4, 17, 9, dark:Lerp(BLACK, 0.2), rock)
		blk(m, g, s * 25, 4, 2, 7, 14, 8, dark, rock)
		blk(m, g, s * 18, 8, -4.7, 1.2, 12, 0.6, lava, NEON)
		blk(m, g, s * 19.6, 13, -4.7, 3.4, 1.2, 0.6, lava, NEON)
		chain(m, g, { V(s * 20, 21, 1), V(s * 20, 32, 1), V(s * 14, 42, 0), V(s * 5, 46, -1) }, 6, 2.8, bone, ivory)
		blk(m, g, s * 12.6, -0.4, -9, 3, 5.4, 3, dark, rock)
		blk(m, g, s * 12.6, 5, -9, 5.4, 1.8, 5.4, dark:Lerp(BLACK, 0.3), rock)
		flame(m, g * CF(s * 12.6, 6.6, -9), lava, hot, 1.2, true)
	end
	local beam = blk(m, g, 0, 20, 0, 30, 5, 6, dark, rock)
	blk(m, g, 0, 20.8, -3.2, 26, 1, 0.6, lava, NEON)
	for i = -2, 2 do
		blk(m, g, i * 5, 25, 0, 2.6, 7 - math.abs(i) * 1.6, 3, dark:Lerp(BLACK, 0.2), rock)
	end
	sign(beam, rgb(255, 170, 90), 17)
end

-- ===== Pha lê: bàn tay hư không nâng quả cầu đen, đá lơ lửng =====
function Area.crystal(m, at, sign)
	local stone, dark, black = rgb(98, 76, 150), rgb(56, 40, 98), rgb(18, 10, 34)
	local violet, magenta, cyan = rgb(176, 84, 255), rgb(255, 92, 220), rgb(110, 240, 255)
	local slate, gem = { Material = M.Slate }, { Material = M.Glass, Transparency = 0.12 }
	disc(m, at, 46, 0.3, dark, M.Slate)
	disc(m, at, 43, 0.42, stone, M.Slate)
	disc(m, at, 34, 0.54, violet, M.Neon)
	disc(m, at, 32.6, 0.66, dark, M.Slate)
	-- sao sáu cánh
	for i = 0, 5 do
		slab(m, at * A(0, i * pi / 3, 0), 0, -14.6, 50, 1.2, 0.78, if i % 2 == 0 then magenta else cyan, M.Neon)
	end
	disc(m, at, 9, 0.9, violet, M.Neon)
	disc(m, at, 7.6, 1, black, M.Slate)

	-- bệ thờ
	local t = at * CF(0, 0, 71)
	for i = 0, 3 do
		pillar(m, 22 - i * 4, 3.4, t * CF(0, i * 3 - 1.6, 0), if i % 2 == 0 then dark else stone, slate)
	end
	for i = 0, 2 do
		blk(m, t, 0, i * 2.4 - 1.8, -21 + i * 3, 12, 2.6, 5, stone:Lerp(WHITE, 0.1), slate)
	end
	pillar(m, 10.6, 0.6, t * CF(0, 9.4, 0), violet, { Material = M.Neon, Shadow = false })
	-- quả cầu hư không và các vòng quay
	local heart = t * CF(0, 42, 0)
	local orb = part(m, V(27, 27, 27), heart, black, { Material = M.SmoothPlastic, Shape = "Ball" })
	Build.light(orb, violet, 60, 3)
	Build.emitter(orb, "sparkles_main.dds", violet, { Rate = 20, Lifetime = NumberRange.new(1.5, 2.6), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(1.6, 0) })
	part(m, V(17, 17, 28.4), heart, violet, NEON)
	part(m, V(11, 11, 29.4), heart, black, { Material = M.SmoothPlastic, Collide = false })
	part(m, V(4, 9, 30), heart, magenta, NEON)
	local function ring(cf: CFrame, r: number, n: number, w: number, c: Color3)
		local wheel = Build.model(m, "Ring")
		wheel:AddTag("SpinZ")
		wheel.PrimaryPart = part(wheel, V(1, 1, 1), cf, c, { Transparency = 1, Collide = false, Shadow = false })
		for i = 0, n - 1 do
			local a = i / n * pi * 2
			part(wheel, V(2 * r * math.tan(pi / n) * (if i % 3 == 2 then 0.55 else 1.02), w, w), cf * A(0, 0, a) * CF(0, r, 0), c, NEON)
		end
	end
	ring(heart * A(rad(16), rad(18), 0), 22, 12, 1.8, cyan)
	ring(heart * A(rad(72), 0, rad(14)), 27, 12, 1.4, magenta)
	-- năm ngón tay đá nâng quả cầu
	for i = 0, 4 do
		local a = pi + (i - 2) * 1.05
		local d = V(sin(a), 0, -cos(a))
		if i ~= 2 then
			d = V(sin((i - 2) * 1.15), 0, cos((i - 2) * 1.15))
		end
		local reach = if i == 2 then 74 else 60 - math.abs(i - 2) * 5
		chain(m, t, { d * 13 + V(0, 4, 0), d * 27 + V(0, 22, 0), d * 29 + V(0, 42, 0), d * 17 + V(0, reach, 0) }, 9, 4, if i % 2 == 0 then dark else stone, slate)
		part(m, V(2.4, 9, 2.4), t * CF(d * 14 + V(0, reach + 3, 0)) * A(0, rad(45), 0), if i % 2 == 0 then magenta else cyan, NEON)
	end
	-- cột sáng lên trời
	part(m, V(3.4, 90, 3.4), heart * CF(0, 58, 0), violet, { Material = M.Neon, Transparency = 0.4, Collide = false, Shadow = false })

	-- bia đá lơ lửng quanh hào, mảnh pha lê bên dưới
	rampart(at, 62, 0.46, pi - 0.72, 4, function(p, i)
		local y = 7 + i * 5 % 4
		blk(m, p, 0, y, 0, 7, 17, 4.6, if i % 2 == 0 then stone else dark, slate)
		blk(m, p, 0, y + 17, 0, 4.6, 4, 3.6, dark, slate)
		blk(m, p, 0, y - 3, 0, 4, 3, 3, dark, slate)
		blk(m, p, 0, y + 4, 0, 1.6, 9, 5.2, if i % 2 == 0 then cyan else magenta, NEON)
		part(m, V(3, 5, 3), p * CF(0, y + 25, 0) * A(0, rad(45), 0), if i % 2 == 0 then magenta else cyan, NEON)
	end, function(p, _, i, s)
		-- mảng đất vỡ trôi phía ngoài, mọc pha lê
		local q = p * CF(0, 12 + i * 7 % 9, -9) * A(0, i + s, 0)
		blk(m, q, 0, 0, 0, 9, 3, 8, stone, slate)
		blk(m, q, 0, -4, 0, 5, 4, 5, dark, slate)
		part(m, V(2.8, 9, 2.8), q * CF(0, 6, 0) * A(rad(8), rad(45), rad(-10)), ({ violet, cyan, magenta })[i % 3 + 1], gem)
	end)

	-- cổng vòm vỡ, các khúc lơ lửng, vách sáng tím ở giữa
	local g = at * CF(0, 0, -68)
	for _, s in SIDES do
		blk(m, g, s * 18, -2, 0, 14, 6, 13, dark, slate)
		blk(m, g, s * 17, 4, 0, 8, 13, 8, stone, slate)
		part(m, V(8, 8, 8), g * CF(s * 16.6, 22.6, 0) * A(0, rad(s * 8), rad(s * 8)), stone, slate)
		part(m, V(8, 7, 7.4), g * CF(s * 13.4, 31.6, 0) * A(0, rad(s * -10), rad(s * 32)), dark, slate)
		part(m, V(8, 6, 6.8), g * CF(s * 6.4, 38, 0) * A(0, 0, rad(s * 62)), stone, slate)
		blk(m, g, s * 17, 6, -4.2, 1.6, 9, 0.6, violet, NEON)
		local shard = part(m, V(4, 15, 4), g * CF(s * 24, 7, -2) * A(rad(6), rad(45), rad(s * -16)), violet, gem)
		part(m, V(3, 10, 3), g * CF(s * 21, 5, -6) * A(rad(14), 0, rad(s * -8)), cyan, gem)
		Build.light(shard, violet, 34, 2)
	end
	local key = part(m, V(6, 8, 6), g * CF(0, 41, 0) * A(0, rad(45), 0), magenta, NEON)
	sign(key, rgb(224, 170, 255), 12)
end

-- ===== Đầm lầy: vạc phù thuỷ khổng lồ, chòi trên chân gà, hàng cây chết và bia mộ =====
function Area.swamp(m, at, sign)
	local mud, moss, bark, dark = rgb(74, 76, 58), rgb(92, 124, 66), rgb(84, 74, 70), rgb(52, 46, 52)
	local glow, purple, bone, iron = rgb(170, 255, 90), rgb(150, 84, 214), rgb(222, 214, 184), rgb(58, 58, 72)
	local wood, stone, metal = { Material = M.Wood }, { Material = M.Slate }, { Material = M.Metal }
	disc(m, at, 46, 0.3, mud, M.Ground)
	disc(m, at, 39, 0.42, rgb(92, 104, 70), M.LeafyGrass)
	disc(m, at, 24, 0.54, purple, M.Neon)
	disc(m, at, 22.8, 0.66, rgb(70, 66, 72), M.Slate)
	-- vòng phép sao năm cánh
	for i = 0, 4 do
		local a = i / 5 * pi * 2
		slab(m, at * A(0, a, 0) * CF(0, 0, -7), 0, 0, 43, 1.1, 0.78, glow, M.Neon)
	end
	disc(m, at, 6, 0.9, rgb(70, 66, 72), M.Slate)

	-- vạc lớn trên đống củi
	local t = at * CF(0, 0, 68)
	for i = 0, 4 do
		part(m, V(4, 4, 30), t * CF(0, 1, 0) * A(0, i / 5 * pi, 0), if i % 2 == 0 then bark else dark, wood)
	end
	for i, l in { { 11, 3 }, { 15, 5 }, { 17, 9 }, { 15.4, 4 }, { 13, 2 } } do
		local y = ({ 4, 7, 12, 21, 25 })[i]
		column(m, l[1], l[2], t * CF(0, y + l[2] / 2, 0), if i % 2 == 0 then iron:Lerp(WHITE, 0.08) else iron, metal)
	end
	column(m, 16, 2, t * CF(0, 28, 0), iron:Lerp(WHITE, 0.2), metal)
	local brew = column(m, 13.6, 0.8, t * CF(0, 29.2, 0), glow, GLOW)
	Build.light(brew, glow, 60, 2.6)
	Build.emitter(brew, "smoke_main.dds", rgb(170, 236, 110), { Rate = 12, Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(4, 8), Size = NumberSequence.new(6, 12), Transparency = NumberSequence.new(0.7, 1), LightEmission = 0.4 })
	for i, b in { { 5, 3, 5 }, { -6, -2, 6.4 }, { 1, -7, 4 }, { -3, 7, 4.6 }, { 8, -5, 3.4 } } do
		part(m, V(b[3], b[3], b[3]), t * CF(b[1], 30, b[2]), if i % 2 == 0 then rgb(214, 255, 150) else glow, { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
	end
	for _, x in SIDES do
		-- quai vạc, mặt đầu lâu trên thành vạc
		chain(m, t, { V(x * 16, 22, 0), V(x * 22, 25, 0), V(x * 22, 17, 0), V(x * 17, 14, 0) }, 2.6, 2.6, iron, metal)
		blk(m, t, x * 4.6, 16, -17, 5, 5, 2, BLACK, {})
		blk(m, t, x * 4.6, 17, -18, 2.6, 2.6, 0.6, glow, GLOW)
		blk(m, t, x * 3, 10, -16.6, 2.4, 3, 2, bone, stone)
		blk(m, t, x * 9, 3, -14, 5, 5, 5, rgb(255, 146, 64), GLOW)
	end
	blk(m, t, 0, 12, -16.6, 17, 11, 1.4, bone, stone)
	blk(m, t, 0, 10, -16.6, 2.4, 3, 2, bone, stone)
	-- muôi gỗ thò ra
	chain(m, t, { V(4, 26, 3), V(15, 46, 8), V(20, 56, 10) }, 3, 2.4, bark, wood)

	-- chòi phù thuỷ trên hai chân gà sau vạc
	local h = at * CF(-34, 0, 60) * A(0, rad(-24), 0)
	for _, x in SIDES do
		chain(m, h, { V(x * 6, -2, -2), V(x * 7, 9, 3), V(x * 5, 18, 0) }, 3, 3.6, rgb(206, 160, 82), wood)
		for k = -1, 1 do
			blk(m, h, x * 6 + k * 3, -1, -5 + math.abs(k), 1.6, 2, 7, rgb(206, 160, 82), wood)
		end
	end
	blk(m, h, 0, 18, 0, 22, 2, 19, dark, wood)
	blk(m, h, 0, 20, 0, 17, 14, 14, bark, { Material = M.WoodPlanks })
	blk(m, h, 0, 20, -7.6, 5, 9, 1, dark, wood)
	for _, x in SIDES do
		local pane = blk(m, h, x * 5.6, 25, -7.4, 3.4, 4, 0.8, glow, GLOW)
		if x == 1 then
			Build.light(pane, glow, 30, 1.6)
		end
	end
	for i = 0, 5 do
		local w = 25 - i * 4
		part(m, V(w, 4, w * 0.86), h * CF(i * i * 0.2, 36 + i * 3.8, 0) * A(0, i * 0.08, rad(i * -2)), if i % 2 == 0 then purple:Lerp(BLACK, 0.55) else dark, wood)
	end
	-- cây chết khổng lồ phía đối diện
	local d = at * CF(36, 0, 58)
	chain(m, d, { V(0, -3, 0), V(-2, 14, 2), V(1, 30, 0), V(-6, 46, -4) }, 9, 5, bark, wood)
	for _, q in { { V(1, 28, 0), V(14, 38, -6), V(18, 52, -8) }, { V(-2, 36, -2), V(-15, 42, -12), V(-22, 40, -22) }, { V(0, 20, 0), V(9, 25, 9), V(13, 36, 12) } } do
		chain(m, d, q, 4, 2.4, dark, wood)
	end
	for i, p in { V(-20, 30, -20), V(14, 30, -6) } do
		blk(m, d * CF(p), 0, 4, 0, 0.5, 6, 0.5, dark, { Material = M.Wood, Collide = false })
		local lamp = blk(m, d * CF(p), 0, 0, 0, 3.6, 4.4, 3.6, if i == 1 then rgb(255, 200, 96) else glow, GLOW)
		Build.light(lamp, lamp.Color, 34, 1.6)
	end

	-- tường: gốc cây cụt và rễ, bia mộ ở giữa
	rampart(at, 67, 0.42, pi - 0.72, 5, function(p, i, s)
		local tall = 15 + i * 7 % 4 * 4
		chain(m, p, { V(0, -3, 0), V(s * 1.6, tall * 0.5, -1), V(s * -1, tall, 1) }, 5.6, 4, if i % 2 == 0 then bark else dark, wood)
		chain(m, p, { V(s * 1, tall * 0.7, 0), V(s * 8, tall + 3, -3) }, 2.6, 2, dark, wood)
		blk(m, p, 0, -1.6, 0, 9, 3.6, 8, moss, { Material = M.LeafyGrass })
	end, function(p, long, i)
		chain(m, p, { V(-long / 2, -1, 0), V(0, 2.6 + i % 2, 0), V(long / 2, -1, 0) }, 5, 5, dark, wood)
		local g = p * CF(0, 0, 9) * A(0, 0, rad(i * 5 % 13 - 6))
		blk(m, g, 0, -1, 0, 5.4, 7, 1.8, rgb(138, 144, 142), stone)
		blk(m, g, 0, 6, 0, 3.8, 1.4, 1.8, rgb(138, 144, 142), stone)
		blk(m, g, 0, 2, 1, 1, 3.6, 0.3, glow, GLOW)
	end)

	-- cổng: hai thân cây ngả vào nhau, đầu lâu thú treo giữa
	local g = at * CF(0, 0, -64)
	for _, x in SIDES do
		chain(m, g, { V(x * 18, -3, 0), V(x * 19, 13, 0), V(x * 14, 25, 0), V(x * 3, 32, 0) }, 7.4, 5, bark, wood)
		chain(m, g, { V(x * 18, 18, 0), V(x * 27, 28, 2), V(x * 26, 40, 0) }, 4, 2.4, dark, wood)
		blk(m, g, x * 18, -1.6, -1, 13, 4, 11, moss, { Material = M.LeafyGrass })
		blk(m, g, x * 9, 23, -1, 0.5, 5, 0.5, dark, { Material = M.Wood, Collide = false })
		local lamp = blk(m, g, x * 9, 18.6, -1, 3.4, 4.4, 3.4, rgb(255, 200, 96), GLOW)
		Build.light(lamp, rgb(255, 200, 96), 30, 1.6)
		-- sừng của đầu lâu
		chain(m, g, { V(x * 5, 31, -4), V(x * 12, 34, -5), V(x * 13, 42, -6) }, 2.6, 1.6, bone, stone)
		blk(m, g, x * 2.6, 29, -7.2, 2.6, 2.8, 0.6, glow, GLOW)
	end
	local skull = blk(m, g, 0, 26, -4, 10, 9, 6, bone, stone)
	blk(m, g, 0, 21.6, -5, 6, 5, 4, bone, stone)
	sign(skull, rgb(190, 255, 130), 13)
	local mist = part(m, V(80, 1, 80), at * CF(0, 1, 0), glow, { Transparency = 1, Collide = false, Shadow = false })
	Build.emitter(mist, "smoke_main.dds", rgb(150, 196, 150), { Rate = 8, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.6, 1.6), Size = NumberSequence.new(9), Transparency = NumberSequence.new(0.86), LightEmission = 0.2 })
end

-- ===== Anh đào: sân thành của tướng quân, lầu ba tầng, tường trắng mái ngói, cổng torii =====
function Area.sakura(m, at, sign)
	local red, wood, white, tile = rgb(206, 54, 58), rgb(110, 72, 54), rgb(248, 242, 236), rgb(66, 70, 92)
	local gold, pink, rose, stone = rgb(255, 204, 92), rgb(255, 178, 208), rgb(244, 132, 178), rgb(158, 158, 170)
	local plank, plaster, slate = { Material = M.WoodPlanks }, { Material = M.SmoothPlastic }, { Material = M.Slate }
	local leaf = { Material = M.LeafyGrass, Shape = "Ball", Collide = false }
	slab(m, at, 0, 0, 104, 104, 0.3, rgb(232, 226, 216), M.Sand)
	-- vân cát vườn khô quanh sàn đấu
	for i = 0, 2 do
		disc(m, at, 45 - i * 3, 0.36 + i * 0.06, if i % 2 == 0 then rgb(206, 198, 190) else rgb(236, 230, 222), M.Sand)
	end
	disc(m, at, 35, 0.6, wood, M.WoodPlanks)
	disc(m, at, 33.4, 0.7, rgb(166, 112, 80), M.WoodPlanks)
	slab(m, at, 0, -52, 14, 34, 0.5, stone, M.Pavement)
	-- hoa anh đào năm cánh giữa sàn
	for i = 0, 4 do
		local p = at * A(0, i / 5 * pi * 2, 0) * CF(0, 0, -9)
		column(m, 6, 0.3, p * CF(0, 0.72, 0), pink, { Material = M.SmoothPlastic, Shadow = false })
		slab(m, p, 0, -1, 1, 7, 0.96, rose, M.SmoothPlastic)
	end
	disc(m, at, 4.4, 1, gold, M.Neon)

	-- mái ngói cong: các lớp nhỏ dần, bốn góc hếch lên
	local function roof(cf: CFrame, w: number, d: number, h: number)
		blk(m, cf, 0, 0, 0, w, 1.4, d, red, plank)
		for i = 0, 2 do
			blk(m, cf, 0, 1.4 + i * h / 3, 0, w - 2 - i * w * 0.14, h / 3, d - 2 - i * d * 0.2, if i % 2 == 0 then tile else tile:Lerp(WHITE, 0.1), slate)
		end
		for _, x in SIDES do
			for _, z in SIDES do
				part(m, V(5, 1.6, 5), cf * CF(x * (w / 2 - 0.6), 1.9, z * (d / 2 - 0.6)) * A(rad(z * -16), 0, rad(x * 16)), gold, { Material = M.Metal })
			end
		end
	end
	-- lầu thành
	local k = at * CF(0, 0, 74)
	for i = 0, 2 do
		blk(m, k, 0, -3 + i * 4, 1 + i, 70 - i * 5, 4, 34 - i * 4, if i % 2 == 0 then stone else stone:Lerp(BLACK, 0.12), slate)
	end
	for i = 0, 3 do
		blk(m, k, 0, -2 + i * 2.6, -20 + i * 2, 16, 3, 4, stone:Lerp(WHITE, 0.15), slate)
	end
	for i, l in { { 48, 20, 13 }, { 36, 16, 11 }, { 23, 12, 10 } } do
		local w, d, h = l[1], l[2], l[3]
		local y = ({ 9, 28, 45 })[i]
		blk(m, k, 0, y, 3, w, h, d, white, plaster)
		blk(m, k, 0, y, 3, w + 0.8, 1.6, d + 0.8, wood, plank)
		for _, x in SIDES do
			blk(m, k, x * w / 2, y, 3 - d / 2, 2, h, 2, wood, plank)
			local pane = blk(m, k, x * w * 0.28, y + 3.4, 2.8 - d / 2, w * 0.2, h * 0.42, 0.8, rgb(255, 214, 130), GLOW)
			if i < 3 then
				Build.light(pane, rgb(255, 206, 130), 30, 1.2)
			end
		end
		roof(k * CF(0, y + h, 3), w + 14, d + 13, 6)
	end
	blk(m, k, 0, 9, -7.6, 11, 11, 1.4, wood, plank)
	blk(m, k, 0, 10, -8.4, 8, 9, 0.6, rgb(60, 40, 44), plank)
	blk(m, k, 0, 62, 3, 14, 2, 2, gold, { Material = M.Metal })
	for _, x in SIDES do
		chain(m, k, { V(x * 7, 63, 3), V(x * 10, 68, 3), V(x * 7, 72, 3) }, 2.4, 1.4, gold, { Material = M.Metal })
		-- cờ dài hai bên cửa
		blk(m, k, x * 16, 8, -9.4, 0.8, 20, 0.8, wood, plank)
		blk(m, k, x * 16, 10, -10.2, 6, 17, 0.4, red, { Material = M.Fabric, Collide = false })
		blk(m, k, x * 16, 18, -10.6, 3, 3, 0.4, white, { Material = M.Fabric, Collide = false })
	end

	-- hai cây anh đào lớn ở góc sân
	for _, x in SIDES do
		local c = at * CF(x * 46, 0, 40)
		chain(m, c, { V(0, -2, 0), V(x * 2, 11, 1), V(x * -1, 21, -1) }, 6, 4, wood, { Material = M.Wood })
		chain(m, c, { V(x * 1, 13, 0), V(x * -11, 22, -9) }, 3, 3, wood, { Material = M.Wood })
		chain(m, c, { V(x * 1, 15, 0), V(x * 10, 24, 6) }, 3, 3, wood, { Material = M.Wood })
		for i, q in { { 0, 28, 0, 22 }, { -12, 25, -10, 16 }, { 11, 27, 7, 17 }, { 4, 34, -5, 15 }, { -6, 32, 8, 14 } } do
			part(m, V(q[4], q[4] * 0.62, q[4]), c * CF(x * q[1], q[2], q[3]), if i % 2 == 0 then rose:Lerp(WHITE, 0.2) else pink, leaf)
		end
	end
	local air = part(m, V(90, 1, 90), at * CF(0, 26, 0), pink, { Transparency = 1, Collide = false, Shadow = false })
	Build.emitter(air, "sparkles_main.dds", rgb(255, 176, 210), { Rate = 14, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(1, 3), Acceleration = V(1.4, -1.6, 0.6), Size = NumberSequence.new(0.8, 0.5) })

	-- tường trắng mái ngói, đèn đá trước mỗi cột
	rampart(at, 66, 0.36, pi - 0.72, 5, function(p, i)
		blk(m, p, 0, -2.6, 0, 4.6, 16, 4.6, wood, plank)
		blk(m, p, 0, 13.4, 0, 6.4, 1.6, 6.4, tile, slate)
		if i % 2 == 1 then
			local l = p * CF(0, 0, 9)
			blk(m, l, 0, -1, 0, 3.6, 2, 3.6, stone, slate)
			blk(m, l, 0, 1, 0, 1.6, 4, 1.6, stone, slate)
			local lamp = blk(m, l, 0, 5, 0, 2.6, 2.4, 2.6, rgb(255, 214, 130), GLOW)
			Build.light(lamp, rgb(255, 206, 130), 26, 1.4)
			blk(m, l, 0, 7.4, 0, 4.4, 1.2, 4.4, stone, slate)
		end
	end, function(p, long)
		blk(m, p, 0, -2.6, 0, long - 4, 5, 3.4, stone, slate)
		blk(m, p, 0, 2.4, 0, long - 4, 7, 2.4, white, plaster)
		blk(m, p, 0, 9.4, 0, long - 3, 1.4, 5.4, tile, slate)
		blk(m, p, 0, 10.8, 0, long - 3, 1.2, 2.8, tile:Lerp(WHITE, 0.12), slate)
	end)

	-- cổng torii
	local g = at * CF(0, 0, -66)
	for _, x in SIDES do
		column(m, 3.6, 5, g * CF(x * 15, 0.4, 0), tile, slate)
		column(m, 2.6, 28, g * CF(x * 15, 16, 0), red, plank)
		blk(m, g, x * 6, 21.6, -0.2, 1, 5, 2.4, red, plank)
		-- trống trận hai bên
		blk(m, g, x * 26, -1.6, 0, 8, 4, 6, wood, plank)
		column(m, 4.6, 6, g * CF(x * 26, 6.4, 0) * A(rad(90), 0, 0), red, plank)
		column(m, 4, 6.6, g * CF(x * 26, 6.4, 0) * A(rad(90), 0, 0), white, plaster)
		part(m, V(9, 2.6, 5.4), g * CF(x * 22, 32.4, 0) * A(0, 0, rad(x * 12)), tile, slate)
		-- lồng đèn treo
		blk(m, g, x * 9.4, 17.6, 0, 0.5, 2.6, 0.5, wood, { Material = M.Wood, Collide = false })
		local lamp = column(m, 1.8, 4, g * CF(x * 9.4, 15.8, 0), rgb(255, 128, 96), GLOW)
		Build.light(lamp, rgb(255, 170, 120), 26, 1.5)
	end
	blk(m, g, 0, 19.6, 0, 38, 2.6, 3, red, plank)
	local beam = blk(m, g, 0, 27, 0, 42, 3, 4, red, plank)
	blk(m, g, 0, 30, 0, 38, 2.6, 5.4, tile, slate)
	blk(m, g, 0, 22.2, -1.6, 7, 4.8, 1, gold, { Material = M.Metal })
	sign(beam, rgb(255, 196, 218), 12)
end

-- ===== Cao nguyên sấm: đỉnh núi thu lôi, tổ chim sấm bện bằng đồng, vòng cột sét =====
function Area.thunder(m, at, sign)
	local rock, dark, pale = rgb(98, 108, 134), rgb(62, 70, 94), rgb(150, 160, 186)
	local copper, green, volt, cyan = rgb(206, 128, 78), rgb(96, 170, 150), rgb(255, 230, 96), rgb(150, 236, 255)
	local stone, metal = { Material = M.Slate }, { Material = M.Metal }
	disc(m, at, 46, 0.3, dark, M.Slate)
	disc(m, at, 43, 0.42, rock, M.Slate)
	disc(m, at, 31, 0.54, copper, M.Metal)
	disc(m, at, 29.4, 0.66, dark, M.Slate)
	-- tia chớp khắc nổi toả ra ba hướng
	for i = 0, 5 do
		local q = at * A(0, i / 6 * pi * 2, 0)
		local c = if i % 2 == 0 then volt else copper
		slab(m, q, -1.6, -12, 1.8, 9, 0.78, c, if i % 2 == 0 then M.Neon else M.Metal, 0.42)
		slab(m, q, 0.2, -17, 6, 1.6, 0.8, c, if i % 2 == 0 then M.Neon else M.Metal, 0.2)
		slab(m, q, 0.4, -22.4, 1.8, 10, 0.78, c, if i % 2 == 0 then M.Neon else M.Metal, 0.42)
	end
	disc(m, at, 6.6, 0.86, volt, M.Neon)
	disc(m, at, 5.2, 0.96, dark, M.Slate)

	-- cột thu lôi: đế đá, thân đồng, vòng sứ, đầu cầu sáng
	local function rod(cf: CFrame, tall: number, lit: boolean?)
		blk(m, cf, 0, -2, 0, 7, 6, 7, dark, stone)
		blk(m, cf, 0, 4, 0, 5, 2, 5, copper, metal)
		blk(m, cf, 0, 6, 0, 1.8, tall, 1.8, copper, metal)
		for i = 1, 3 do
			column(m, 2.6 - i * 0.3, 1.2, cf * CF(0, 6 + tall * i / 4, 0), if i % 2 == 0 then green else pale, metal)
		end
		local ball = part(m, V(4, 4, 4), cf * CF(0, 7.6 + tall, 0), volt, { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
		part(m, V(0.9, 9, 0.9), cf * CF(0, 13 + tall, 0), copper, metal)
		if lit then
			Build.light(ball, volt, 40, 1.8)
		end
	end
	for _, s in SIDES do
		for i = 0, 3 do
			rod(around(at, s * (0.6 + i * 0.56), 55), 20 + i * 5, i % 2 == 0)
		end
	end
	-- cung điện nối đầu các cột
	for _, s in SIDES do
		for i = 0, 2 do
			local a = around(at, s * (0.6 + i * 0.56), 55) * CF(0, 27.6 + i * 5, 0)
			local b = around(at, s * (1.16 + i * 0.56), 55) * CF(0, 32.6 + i * 5, 0)
			local p, q = a.Position, b.Position
			local mid = (p + q) / 2
			local k1, k2 = p:Lerp(mid, 0.6) + V(0, 2.6, 0), q:Lerp(mid, 0.6) - V(0, 2.6, 0)
			for _, e in { { p, k1 }, { k1, k2 }, { k2, q } } do
				part(m, V(0.6, 0.6, (e[2] - e[1]).Magnitude), CFrame.lookAt((e[1] + e[2]) / 2, e[2]), cyan, { Material = M.Neon, Collide = false, Shadow = false, Transparency = 0.15 })
			end
		end
	end

	-- mỏm đá và tổ chim sấm
	local t = at * CF(0, 0, 80)
	for i, l in { { 30, 13 }, { 26, 11 }, { 21, 9 } } do
		local y = ({ -3, 10, 21 })[i]
		column(m, l[1], l[2], t * CF(0, y + l[2] / 2, 0), if i % 2 == 0 then dark else rock, stone)
		blk(m, t * A(0, i * 0.7, 0), 0, y, 0, l[1] * 1.5, l[2] * 0.8, l[1] * 1.5, rock:Lerp(dark, i / 4), stone)
	end
	-- vành tổ: cành đồng gác chéo hai tầng
	for i = 0, 13 do
		local a = i / 14 * pi * 2
		local p = t * A(0, a, 0) * CF(0, 32 + i % 2 * 2.6, -20)
		part(m, V(18, 2.6, 2.6), p * A(rad(8), rad(i % 3 * 9 - 9), rad(if i % 2 == 0 then 12 else -10)), if i % 3 == 0 then green else copper, metal)
		if i % 2 == 0 then
			part(m, V(1.8, 13, 1.8), p * CF(3, 3, -1) * A(rad(-26), 0, rad(18)), rgb(122, 88, 70), { Material = M.Wood })
		end
	end
	for i, e in { { -7, -3, 10 }, { 7, -2, 11 }, { 0, 7, 12 } } do
		local egg = part(m, V(e[3], e[3] * 1.3, e[3]), t * CF(e[1], 35, e[2]) * A(rad(i * 7 - 12), 0, rad(8 - i * 6)), if i == 2 then cyan else rgb(214, 226, 250), { Material = M.SmoothPlastic, Shape = "Ball" })
		if i == 2 then
			Build.light(egg, cyan, 50, 2)
		end
	end
	-- hai cánh đá khổng lồ dang sau tổ
	for _, s in SIDES do
		chain(m, t, { V(s * 14, 28, 9), V(s * 27, 47, 10), V(s * 43, 58, 6) }, 7, 5, dark, stone)
		for i = 0, 4 do
			local x, y = 18 + i * 6, 36 + i * 5
			part(m, V(5, 25 - i * 2, 2.4), t * CF(s * x, y - 6, 8 - i * 0.6) * A(0, 0, rad(s * (8 + i * 5))), if i % 2 == 0 then rock else pale, stone)
			part(m, V(1.2, 19 - i * 2, 0.6), t * CF(s * x, y - 6, 6.4 - i * 0.6) * A(0, 0, rad(s * (8 + i * 5))), volt, GLOW)
		end
	end
	rod(t * CF(0, 32, 14), 38, true)

	-- cổng: hai tháp cuộn dây, vòng cung điện phía trên
	local g = at * CF(0, 0, -66)
	for _, s in SIDES do
		blk(m, g, s * 18, -3, 0, 13, 9, 12, dark, stone)
		blk(m, g, s * 18, 6, 0, 8, 4, 8, rock, stone)
		for i = 0, 4 do
			column(m, 4.4 - i * 0.3, 1.8, g * CF(s * 18, 11 + i * 3.2, 0), copper, metal)
			column(m, 3, 1.4, g * CF(s * 18, 12.6 + i * 3.2, 0), if i % 2 == 0 then volt else dark, if i % 2 == 0 then GLOW else stone)
		end
		local ball = part(m, V(8, 8, 8), g * CF(s * 18, 30, 0), copper, { Material = M.Metal, Shape = "Ball" })
		part(m, V(8.6, 1.4, 8.6), g * CF(s * 18, 30, 0), volt, GLOW)
		Build.light(ball, volt, 36, 2)
		chain(m, g, { V(s * 14, 31, 0), V(s * 9, 36, -1), V(s * 6, 33, 1), V(s * 1, 38, 0) }, 1, 0.8, cyan, GLOW)
	end
	local beam = blk(m, g, 0, 21, 0, 28, 4, 4, dark, stone)
	blk(m, g, 0, 21.8, -2.3, 24, 1, 0.6, volt, GLOW)
	blk(m, g, 0, 25, 0, 30, 1.4, 5, copper, metal)
	sign(beam, rgb(255, 236, 140), 21)
end

-- ===== Thánh địa: sân cẩm thạch mặt trời, ngai bình minh dưới vầng hào quang, hàng cột vàng trắng =====
function Area.sky(m, at, sign)
	local white, cream, gold = rgb(250, 248, 252), rgb(236, 228, 216), rgb(246, 196, 84)
	local light, blue, cloud = rgb(255, 240, 160), rgb(120, 196, 255), rgb(255, 255, 255)
	local marble, metal = { Material = M.Marble }, { Material = M.Metal }
	local puff = { Material = M.SmoothPlastic, Shape = "Ball", Collide = false, Shadow = false }
	disc(m, at, 46, 0.3, cream, M.Marble)
	disc(m, at, 43, 0.42, white, M.Marble)
	disc(m, at, 30, 0.54, gold, M.SmoothPlastic)
	disc(m, at, 28.6, 0.66, white, M.Marble)
	for i = 0, 7 do
		slab(m, at * A(0, i / 8 * pi * 2, 0), 0, -18, if i % 2 == 0 then 3.4 else 1.6, 17, 0.78, if i % 2 == 0 then gold else blue, M.SmoothPlastic)
	end
	disc(m, at, 10, 0.8, gold, M.SmoothPlastic)
	disc(m, at, 8, 0.92, light, M.Neon)
	disc(m, at, 6.6, 1.02, white, M.Marble)
	slab(m, at, 0, -53, 15, 34, 0.5, gold, M.SmoothPlastic)
	slab(m, at, 0, -53, 12, 34, 0.62, white, M.Marble)

	-- cầu thang và ngai
	local t = at * CF(0, 0, 70)
	for i = 0, 4 do
		blk(m, t, 0, -2 + i * 2.6, i * 1.6 - 3, 60 - i * 7, 3, 34 - i * 5, if i % 2 == 0 then white else cream, marble)
	end
	blk(m, t, 0, 8.6, -7, 11, 1, 16, blue, { Material = M.Fabric })
	blk(m, t, 0, 11.4, 7, 14, 6, 10, white, marble)
	blk(m, t, 0, 17.4, 5.6, 11, 1.4, 8, blue, { Material = M.Fabric })
	blk(m, t, 0, 11.4, 12.6, 15, 32, 3, white, marble)
	blk(m, t, 0, 18, 10.8, 10, 21, 1, gold, metal)
	blk(m, t, 0, 43.4, 12.6, 9, 5, 3, gold, metal)
	local gem = part(m, V(5, 5, 2), t * CF(0, 41, 10.4) * A(0, 0, rad(45)), blue, GLOW)
	Build.light(gem, light, 50, 2)
	for _, s in SIDES do
		blk(m, t, s * 8, 11.4, 5.6, 3, 11, 10, gold, metal)
		part(m, V(4, 4, 4), t * CF(s * 8, 24, 1.6), light, { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
		-- cánh cẩm thạch xoè từ lưng ngai
		for i = 0, 5 do
			part(m, V(5, 33 - i * 3, 2), t * CF(s * (12 + i * 6), 44 - i * 2.4, 14) * A(0, 0, rad(s * -(14 + i * 11))), if i % 2 == 0 then white else cream, marble)
			part(m, V(2, 5, 2.4), t * CF(s * (12 + i * 6), 44 - i * 2.4, 14) * A(0, 0, rad(s * -(14 + i * 11))) * CF(0, 18 - i * 1.5, 0), gold, metal)
		end
	end
	-- vầng hào quang lớn quay chậm sau ngai
	local heart = t * CF(0, 52, 19)
	local wheel = Build.model(m, "Ring")
	wheel:AddTag("SpinZ")
	wheel.PrimaryPart = part(wheel, V(1, 1, 1), heart, gold, { Transparency = 1, Collide = false, Shadow = false })
	for i = 0, 15 do
		local a = i / 16 * pi * 2
		part(wheel, V(2 * 25 * math.tan(pi / 16) * 1.02, 2.4, 2.4), heart * A(0, 0, a) * CF(0, 25, 0), light, GLOW)
		if i % 2 == 0 then
			part(wheel, V(2, if i % 4 == 0 then 13 else 8, 1.6), heart * A(0, 0, a) * CF(0, if i % 4 == 0 then 33 else 30.4, 0), gold, { Material = M.Metal, Collide = false })
		end
	end

	-- hàng cột, xà ngang; cách một nhịp có lửa thiêng
	rampart(at, 66, 0.4, pi - 0.78, 5, function(p, i)
		blk(m, p, 0, -2.6, 0, 7, 5, 7, cream, marble)
		column(m, 2.6, 22, p * CF(0, 13.4, 0), white, marble)
		blk(m, p, 0, 2.4, 0, 6, 1.2, 6, gold, metal)
		blk(m, p, 0, 23.4, 0, 6.6, 2, 6.6, gold, metal)
		if i % 2 == 0 then
			flame(m, p * CF(0, 29, 0), light, WHITE, 1.1)
		end
	end, function(p, long, i)
		blk(m, p, 0, 25.4, 0, long + 2, 2.6, 5, white, marble)
		blk(m, p, 0, -2.6, 0, long - 6, 6, 3, white, marble)
		blk(m, p, 0, 3.4, 0, long - 6, 1, 3.8, gold, metal)
		-- mây dạt vào chân tường
		part(m, V(15, 7, 9), p * CF(2, 0, -7), cloud, puff)
		part(m, V(10, 5, 8), p * CF(-6, -0.4, -8 - i % 2 * 2), cloud:Lerp(blue, 0.12), puff)
	end)
	-- tượng thiên sứ canh hai bên bậc thềm
	for _, s in SIDES do
		local g = at * CF(s * 37, 0, 41)
		blk(m, g, 0, -2, 0, 8, 6, 8, cream, marble)
		blk(m, g, 0, 4, 0, 5.4, 11, 4.4, white, marble)
		blk(m, g, 0, 15, 0, 6.6, 6, 4, white, marble)
		blk(m, g, 0, 21, 0, 3.6, 4, 3.6, white, marble)
		part(m, V(6, 0.8, 6), g * CF(0, 27, 0), light, GLOW)
		blk(m, g, 0, 6, -4, 1.2, 19, 1.2, gold, metal)
		blk(m, g, 0, 25, -4, 2, 5, 1.2, light, GLOW)
		for _, x in SIDES do
			part(m, V(3.4, 15, 1.6), g * CF(x * 5, 18, 2.6) * A(0, 0, rad(x * -26)), white, marble)
			part(m, V(3, 11, 1.4), g * CF(x * 8, 16, 2.8) * A(0, 0, rad(x * -46)), cream, marble)
		end
	end

	-- cổng vòm
	local g = at * CF(0, 0, -66)
	for _, s in SIDES do
		blk(m, g, s * 17, -2.6, 0, 12, 6, 12, cream, marble)
		column(m, 3.6, 24, g * CF(s * 15, 15, 0), white, marble)
		column(m, 2.6, 20, g * CF(s * 21, 13, 0), white, marble)
		blk(m, g, s * 17.4, 27, 0, 15, 2.4, 9, gold, metal)
		part(m, V(9, 4, 6), g * CF(s * 12.6, 33, 0) * A(0, 0, rad(s * -48)), white, marble)
		part(m, V(10, 4, 6), g * CF(s * 5.4, 38, 0) * A(0, 0, rad(s * -18)), white, marble)
		flame(m, g * CF(s * 21, 29.4, 0), light, WHITE, 1)
		for i = 0, 2 do
			part(m, V(3, 13 - i * 2, 1.6), g * CF(s * (22 + i * 3.4), 37 - i * 2, 1) * A(0, 0, rad(s * -(24 + i * 16))), if i % 2 == 0 then white else gold, if i % 2 == 0 then marble else metal)
		end
		part(m, V(13, 6, 9), g * CF(s * 25, 0, -6), cloud, puff)
	end
	local key = part(m, V(6, 6, 6.6), g * CF(0, 41, 0) * A(0, 0, rad(45)), gold, metal)
	part(m, V(3, 3, 7.4), g * CF(0, 41, 0) * A(0, 0, rad(45)), light, GLOW)
	sign(key, rgb(255, 236, 170), 11)
end

-- Biển tên boss trên cổng
local function bossSign(zone, area: any)
	local boss
	for _, def in Enemies.List do
		if def.Boss and def.Zone == zone.Id then
			boss = def
		end
	end
	return function(board: BasePart, color: Color3, offset: number)
		local gui = Build.label(board, boss.Name, `{area.Name} • Boss Lv.{boss.Level}`, color, offset, 320)
		gui.Size = UDim2.fromScale(26, 6.6)
	end
end

return function(parent: Instance, zone)
	local m = Build.model(parent, "Arena")
	local front = WorldMap.LairFront[zone.Id]
	local at = WorldMap.ground(zone.Arena.X, zone.Arena.Y)
	Area[zone.Id](m, CFrame.lookAt(at, at + V(front.X, 0, front.Y)), bossSign(zone, zone.Lair))
	return m
end
