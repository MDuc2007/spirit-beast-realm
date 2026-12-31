-- Đồng cỏ: Green Slime, Hopping Mushroom, Angry Bee, Grass Beetle, King Slime và Golden Slime của sự kiện.
local Brush = require(script.Parent.Brush)

local rgb, V = Color3.fromRGB, Vector3.new
local FLAT, GLOW, STEEL = Brush.FLAT, Brush.GLOW, Brush.STEEL
local INK, WHITE, GOLD = Brush.INK, Brush.WHITE, Brush.GOLD
local hi, lo, clear = Brush.hi, Brush.lo, Brush.clear
local PINK, MOUTH = rgb(255, 128, 150), rgb(110, 30, 58)

local Meadow = {}

local SMOOTH = not require(script.Parent.Parent.Parent.Look).Pixel

-- ===== Mặt slime: mắt to tròng hai tông, đốm sáng, miệng cười =====
local function slimeFace(p, x: number, y: number, z: number, iris: Color3)
	p.decal(x, y, z, 3, 4, INK, nil, true)
	p.decal(x, y, z, 3, 1, iris, nil, true)
	p.decal(x + 1, y + 1, z, 1, 1, lo(iris, 0.3), nil, true)
	p.decal(-x - 2, y + 2, z, 1, 1, WHITE)
	p.decal(x + 1, y + 2, z, 1, 1, WHITE)
	p.decal(x + 1, y - 1, z, 2, 1, PINK, nil, true)
end

-- Thân thạch hình giọt nước: phình ở giữa, vuốt dần lên đỉnh
local function gel(p, color: Color3, deep: Color3, t: number)
	local skin = clear(t)
	if SMOOTH then
		p.oval(-9, -3, -9, 18, 17, 18, color, skin)
		p.oval(-6, 5, -6, 12, 11, 12, hi(color, 0.25), clear(t + (1 - t) * 0.35))
		p.oval(-8.5, -1, -8.5, 17, 5, 17, deep, skin)
		return
	end
	p.drum(-8, 0, -8, 16, 1, 16, deep, skin, 4)
	p.drum(-9, 1, -9, 18, 6, 18, color, skin, 4)
	p.drum(-8, 7, -8, 16, 3, 16, hi(color, 0.08), skin, 4)
	p.drum(-6, 10, -6, 12, 2, 12, hi(color, 0.2), skin, 3)
	p.drum(-4, 12, -4, 8, 2, 8, hi(color, 0.34), skin, 2)
	p.box(-2, 14, -2, 4, 1, 4, hi(color, 0.5), skin)
end

Meadow.slime = {
	Size = 1.1, Height = 4.2,
	Draw = function(pen, d)
		local b = pen("Body", 0, 0, 0)
		gel(b, d.A, d.B, 0.4)
		-- giọt nhỏ bên cạnh
		b.box(8, 0, -8, 3, 2, 3, d.A, clear(0.4))
		b.box(-10, 0, 5, 3, 1, 3, d.A, clear(0.4))
		slimeFace(b, 2, 3, -9, d.A)
		b.decal(-1, 1, -9, 2, 2, MOUTH)
		b.decal(-1, 1, -9, 2, 1, PINK)
		b.box(-5, 10, -7, 3, 1, 2, WHITE, FLAT)
		b.box(-6, 8, -8, 1, 2, 2, WHITE, FLAT)
		-- lõi và bong bóng
		local c = pen("Core", 0, 6, 1)
		c.drum(-4, 3, -3, 8, 6, 8, d.B, FLAT)
		c.box(-3, 2, -2, 6, 8, 6, hi(d.B, 0.12), FLAT)
		c.box(-2, 7, -4, 2, 2, 2, d.C, FLAT)
		local o = pen("Orbit", 0, 6, 0)
		o.box(5, 8, 1, 2, 2, 2, d.C, FLAT)
		o.box(-6, 4, 3, 1, 1, 1, d.C, FLAT)
		o.box(-3, 10, 4, 1, 1, 1, d.C, FLAT)
		-- mầm lá trên đỉnh
		local s = pen("Sprout", 0, 15, 0)
		local leaf = rgb(66, 168, 74)
		s.box(-1, 15, -1, 1, 3, 1, lo(leaf, 0.2), FLAT)
		s.box(-5, 18, -2, 4, 1, 3, leaf, FLAT)
		s.box(-6, 19, -2, 3, 1, 3, hi(leaf, 0.2), FLAT)
		s.box(0, 18, -2, 5, 1, 3, leaf, FLAT)
		s.box(2, 19, -2, 4, 1, 3, hi(leaf, 0.35), FLAT)
	end,
}

Meadow.goldslime = {
	Size = 1.1, Height = 4.5,
	Draw = function(pen, d)
		local b = pen("Body", 0, 0, 0)
		gel(b, d.A, d.B, 0.2)
		slimeFace(b, 2, 3, -9, rgb(255, 150, 40))
		b.decal(-3, 3, -9, 6, 1, MOUTH)
		b.decal(-2, 2, -9, 4, 1, MOUTH)
		b.decal(1, 3, -9, 1, 1, WHITE)
		b.box(-5, 10, -7, 3, 1, 2, WHITE, FLAT)
		b.box(-6, 8, -8, 1, 2, 2, WHITE, FLAT)
		-- xu vàng và đá quý mắc trong bụng
		local c = pen("Core", 0, 6, 1)
		c.drum(-4, 3, -1, 8, 2, 7, d.B, FLAT)
		c.box(-3, 5, 0, 5, 2, 5, lo(d.B, 0.15), FLAT)
		c.box(-5, 6, -3, 3, 3, 1, hi(d.A, 0.5), STEEL)
		c.box(2, 8, -1, 3, 3, 1, rgb(255, 80, 110), FLAT)
		c.box(1, 3, 6, 3, 3, 1, rgb(80, 220, 255), FLAT)
		-- đống xu dưới chân
		for i, p in { { 7, -9, 4 }, { 9, -7, 3 }, { -11, -4, 4 }, { -10, 4, 3 }, { 6, 7, 4 } } do
			b.box(p[1], 0, p[2], p[3], 1 + i % 2, p[3], if i % 2 == 0 then hi(GOLD, 0.35) else GOLD, STEEL)
		end
		b.box(8, 2, -8, 2, 1, 2, hi(GOLD, 0.5), STEEL)
		-- vương miện lệch
		local k = pen("Crown", 0, 13, 0)
		k.box(-4, 13, -5, 8, 2, 1, GOLD, STEEL)
		k.box(-4, 13, 3, 8, 2, 1, GOLD, STEEL)
		k.duo(3, 13, -4, 1, 2, 7, GOLD, STEEL)
		k.box(-3, 13, -4, 6, 2, 7, rgb(214, 54, 84))
		k.duo(3, 15, -5, 1, 2, 1, GOLD, STEEL)
		k.box(-1, 15, -5, 2, 3, 1, GOLD, STEEL)
		k.duo(3, 15, 3, 1, 2, 1, GOLD, STEEL)
		k.box(-1, 15, 3, 2, 2, 1, GOLD, STEEL)
		k.box(-1, 14, -6, 2, 2, 1, rgb(255, 70, 110), GLOW)
		k.duo(3, 17, -5, 1, 1, 1, d.C, GLOW)
	end,
}

Meadow.mushroom = {
	Size = 1.1, Height = 4.6,
	Draw = function(pen, d)
		local gill, foot = d.B:Lerp(rgb(214, 128, 120), 0.45), d.B:Lerp(rgb(176, 112, 84), 0.55)
		local leg = pen("Leg", 3, 3, 0, true)
		leg.box(1, 0, -4, 4, 2, 6, foot)
		leg.box(1, 2, -2, 4, 1, 4, lo(foot, 0.15), FLAT)
		local b = pen("Body", 0, 3, 0)
		b.drum(-5, 3, -5, 10, 7, 9, d.B)
		b.duo(1, 5, -5, 2, 3, 1, INK, FLAT)
		b.box(-2, 7, -5, 1, 1, 1, WHITE, FLAT)
		b.box(2, 7, -5, 1, 1, 1, WHITE, FLAT)
		b.duo(3, 4, -5, 1, 1, 1, PINK, FLAT)
		b.box(-1, 4, -5, 2, 1, 1, MOUTH, FLAT)
		local arm = pen("Arm", 5, 7, -1, true)
		arm.box(5, 4, -3, 2, 4, 3, hi(d.B, 0.2), FLAT)
		-- mũ: phiến dưới, vành, ba tầng
		local c = pen("Cap", 0, 9, 0)
		if SMOOTH then
			c.drum(-7, 10, -7, 14, 1, 14, gill, FLAT, 6)
			c.oval(-9, 7, -9, 18, 11, 18, d.A, FLAT)
			for _, s in { { 0, 0, 5 }, { 62, 40, 5 }, { 62, 118, 4 }, { 58, 196, 5 }, { 64, 270, 4 }, { 60, 330, 4.5 }, { 76, 0, 3 } } do
				local a, q = math.rad(s[1]), math.rad(s[2])
				local n = V(math.sin(a) * math.sin(q), math.cos(a), -math.sin(a) * math.cos(q))
				local at = V(n.X * 8.3, 12.5 + n.Y * 4.8, n.Z * 8.3)
				c.oval(at.X - s[3] / 2, at.Y - s[3] * 0.3, at.Z - s[3] / 2, s[3], s[3] * 0.6, s[3], d.C, FLAT)
			end
			return
		end
		c.drum(-6, 9, -6, 12, 1, 12, lo(gill, 0.2), FLAT, 2)
		c.drum(-8, 10, -8, 16, 1, 16, gill, FLAT, 3)
		c.drum(-9, 11, -9, 18, 2, 18, lo(d.A, 0.12), FLAT, 3)
		c.drum(-8, 13, -8, 16, 2, 16, d.A, FLAT, 3)
		c.drum(-6, 15, -6, 12, 2, 12, hi(d.A, 0.1), FLAT, 2)
		c.drum(-3, 17, -4, 7, 1, 7, hi(d.A, 0.22), FLAT)
		for _, s in { { -5, 12, -10, 4, 3, 3 }, { 2, 14, -8, 3, 2, 2 }, { 7, 12, -4, 3, 2, 4 }, { -10, 12, 0, 3, 3, 4 }, { -2, 17, -2, 4, 2, 4 }, { 2, 13, 7, 4, 2, 3 }, { -7, 15, 1, 2, 1, 3 }, { -5, 14, 5, 3, 2, 3 } } do
			c.box(s[1], s[2], s[3], s[4], s[5], s[6], d.C, FLAT)
		end
		-- cây nấm con mọc trên mũ
		c.box(4, 16, 2, 2, 3, 2, d.B, FLAT)
		c.box(3, 19, 1, 4, 1, 4, rgb(255, 166, 74), FLAT)
		c.box(4, 20, 2, 2, 1, 2, rgb(255, 204, 120), FLAT)
	end,
}

Meadow.bee = {
	Size = 1.1, Height = 4.9,
	Parents = { Head = "Body", WingL = "Body", WingR = "Body", Tail = "Body" },
	Draw = function(pen, d)
		local fur = rgb(255, 240, 200)
		local b = pen("Body", 0, 13, 0)
		b.pipe(-5, 8, -5, 10, 10, 3, fur, nil, 2)
		b.duo(3, 16, -4, 2, 2, 2, hi(fur, 0.5), FLAT)
		b.duo(4, 9, -6, 1, 3, 2, hi(fur, 0.5), FLAT)
		b.pipe(-5, 8, -2, 10, 10, 2, d.A, nil, 2)
		for i, x in { 2, 3, 2 } do
			b.duo(x, 6, i * 3 - 7, 1, 3, 1, d.B, FLAT)
		end
		b.duo(1, 5, 2, 3, 2, 2, rgb(255, 150, 40), FLAT)
		-- bụng cong xuống, thắt dần tới ngòi
		local t = pen("Tail", 0, 13, 0)
		t.pipe(-5, 8, 0, 10, 10, 2, d.B, nil, 2)
		t.pipe(-5, 7, 2, 10, 10, 3, d.A, nil, 2)
		t.pipe(-4, 7, 5, 8, 8, 2, d.B, nil, 1)
		t.pipe(-3, 7, 7, 6, 6, 2, d.A, nil, 1)
		t.box(-2, 7, 9, 4, 4, 1, d.B, FLAT)
		t.box(-1, 7, 10, 2, 2, 2, rgb(214, 220, 236), STEEL)
		t.box(-1, 7, 12, 2, 1, 1, WHITE, STEEL)
		-- đầu: mắt xếch giận dữ, râu cong
		local h = pen("Head", 0, 12, -5)
		h.pipe(-4, 8, -10, 8, 8, 5, d.A, nil, 1)
		h.box(-3, 15, -9, 6, 1, 3, hi(d.A, 0.3), FLAT)
		h.duo(2, 9, -11, 3, 5, 4, INK, FLAT)
		h.box(-4, 11, -11, 1, 2, 1, WHITE, FLAT)
		h.box(3, 11, -11, 1, 2, 1, WHITE, FLAT)
		h.duo(1, 13, -11, 2, 1, 1, lo(d.A, 0.4), FLAT)
		h.duo(3, 14, -11, 2, 1, 2, lo(d.A, 0.4), FLAT)
		h.box(-1, 9, -10, 2, 1, 1, MOUTH, FLAT)
		h.duo(1, 7, -11, 1, 2, 2, d.B, FLAT)
		h.duo(1, 16, -9, 1, 3, 1, d.B, FLAT)
		h.duo(2, 19, -10, 1, 1, 2, d.B, FLAT)
		h.duo(2, 19, -12, 2, 2, 2, d.B, FLAT)
		-- cánh trong, gân sẫm ở mép trước
		local w = pen("Wing", 2, 18, -2, true)
		local glass = clear(0.38)
		w.box(2, 18, -4, 4, 1, 6, d.C, glass)
		w.box(6, 19, -5, 5, 1, 7, d.C, glass)
		w.box(11, 20, -4, 3, 1, 5, WHITE, glass)
		w.box(2, 18, -5, 4, 1, 1, d.B, FLAT)
		w.box(6, 19, -6, 5, 1, 1, d.B, FLAT)
		w.box(3, 17, 2, 6, 1, 4, d.C, glass)
	end,
}

Meadow.beetle = {
	Size = 1.1, Height = 4,
	Parents = { Head = "Body", ShellL = "Body", ShellR = "Body" },
	Draw = function(pen, d)
		local dark, horn = lo(d.B, 0.42), rgb(255, 226, 150)
		local b = pen("Body", 0, 5, 0)
		b.drum(-7, 3, -7, 14, 3, 17, dark, FLAT, 2)
		b.box(-5, 6, 0, 10, 4, 9, lo(d.C, 0.1), FLAT)
		-- giáp ngực viền vàng
		b.pipe(-7, 5, -6, 14, 6, 5, d.A, nil, 2)
		b.box(-4, 11, -5, 8, 1, 3, hi(d.A, 0.2), FLAT)
		b.pipe(-7, 5, -2, 14, 7, 1, d.C, STEEL, 2)
		b.box(-1, 11, -8, 2, 2, 5, horn, FLAT)
		b.box(-1, 12, -10, 2, 1, 2, hi(horn, 0.4), FLAT)
		-- mai chia đôi
		local s = pen("Shell", 1, 9, -1, true)
		s.box(0, 6, -1, 8, 4, 10, d.A)
		s.box(0, 6, 9, 6, 3, 1, lo(d.A, 0.15), FLAT)
		s.box(0, 10, -1, 6, 2, 9, hi(d.A, 0.12), FLAT)
		s.box(0, 12, 0, 4, 1, 6, hi(d.A, 0.3), FLAT)
		s.box(0, 9, -1, 1, 4, 10, d.B, FLAT)
		s.box(3, 11, 1, 2, 2, 2, d.C, FLAT)
		s.box(6, 8, 4, 2, 2, 2, d.C, FLAT)
		s.box(2, 10, 7, 2, 2, 1, d.C, FLAT)
		-- đầu và sừng hercules
		local h = pen("Head", 0, 6, -7)
		h.pipe(-4, 4, -10, 8, 5, 4, dark, nil, 1)
		h.duo(2, 6, -11, 3, 3, 2, d.C, GLOW)
		h.duo(3, 6, -11, 1, 2, 1, INK, FLAT)
		h.duo(1, 3, -12, 1, 2, 3, horn, FLAT)
		h.box(-1, 6, -13, 2, 2, 4, horn)
		h.box(-1, 8, -14, 2, 3, 2, horn, FLAT)
		h.box(-1, 11, -14, 2, 3, 2, hi(horn, 0.3), FLAT)
		h.duo(1, 14, -14, 1, 2, 2, hi(horn, 0.5), FLAT)
		-- sáu chân gập
		for i, z in { -5, 0, 5 } do
			local leg = pen(if i == 2 then "BackLeg" else "FrontLeg", 5, 5, 0, true)
			leg.box(6, 4, z, 4, 2, 2, d.B, FLAT)
			leg.box(9, 1, z, 2, 4, 2, dark, FLAT)
			leg.box(10, 0, z - 1, 2, 1, 2, horn, FLAT)
		end
	end,
}

Meadow.slimeking = {
	Size = 1, Height = 4.9,
	Parents = { Crown = "Body", Cape = "Body", ArmL = "Body", ArmR = "Body", Core = "Body", Orbit = "Body" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local gel = clear(0.42)
		local red, fur = rgb(206, 40, 74), rgb(255, 250, 240)
		local b = pen("Body", 0, 0, 0)
		b.drum(-13, 0, -12, 26, 1, 24, lo(d.B, 0.05), gel, 6)
		b.drum(-12, 1, -11, 24, 8, 22, d.A, gel, 5)
		b.drum(-11, 9, -10, 22, 3, 20, hi(d.A, 0.1), gel, 5)
		b.drum(-9, 12, -8, 18, 3, 16, hi(d.A, 0.2), gel, 4)
		b.drum(-7, 15, -6, 14, 2, 13, hi(d.A, 0.36), gel, 3)
		for _, q in { { 12, -9, 3 }, { -15, -6, 3 }, { 9, -14, 2 }, { -13, 7, 3 } } do
			b.box(q[1], 0, q[2], q[3], 1, q[3], d.A, gel)
		end
		-- mặt vua: mày rậm, ria bạc, cười hở răng
		b.duo(3, 7, -12, 4, 5, 2, INK)
		b.duo(3, 7, -12, 4, 1, 1, d.A, FLAT)
		b.duo(4, 8, -12, 2, 1, 1, d.B, FLAT)
		b.box(-5, 9, -12, 2, 3, 1, WHITE, FLAT)
		b.box(5, 9, -12, 2, 3, 1, WHITE, FLAT)
		b.duo(2, 13, -12, 4, 1, 3, fur, FLAT)
		b.duo(5, 14, -12, 3, 1, 3, fur, FLAT)
		b.duo(7, 5, -12, 2, 1, 2, PINK, FLAT)
		b.duo(0, 5, -13, 4, 2, 3, fur, FLAT)
		b.duo(4, 6, -13, 2, 1, 3, fur, FLAT)
		b.duo(5, 7, -13, 1, 1, 2, fur, FLAT)
		b.box(-3, 3, -12, 6, 2, 2, MOUTH, FLAT)
		b.box(-2, 3, -12, 3, 1, 1, PINK, FLAT)
		b.box(1, 4, -12, 1, 1, 1, WHITE, FLAT)
		b.box(-9, 11, -11, 4, 1, 1, WHITE, FLAT)
		b.box(-9, 8, -12, 1, 3, 2, WHITE, FLAT)
		-- slime con và bong bóng trong bụng
		local c = pen("Core", 0, 7, 1)
		for _, q in { { -8, 3, -6, rgb(120, 236, 130) }, { 3, 2, -5, rgb(255, 150, 190) }, { -3, 9, 0, rgb(255, 222, 96) } } do
			local x, y, z, color = q[1], q[2], q[3], q[4]
			c.box(x, y, z, 5, 3, 5, color, FLAT)
			c.box(x + 1, y + 3, z + 1, 3, 1, 3, hi(color, 0.4), FLAT)
			c.box(x + 1, y + 1, z - 1, 1, 1, 1, INK, FLAT)
			c.box(x + 3, y + 1, z - 1, 1, 1, 1, INK, FLAT)
		end
		local o = pen("Orbit", 0, 7, 0)
		for _, q in { { 6, 9, 3, 2 }, { -7, 11, 5, 2 }, { 7, 4, 6, 1 }, { -5, 6, 7, 1 }, { 1, 14, 3, 1 } } do
			o.box(q[1], q[2], q[3], q[4], q[4], q[4], hi(d.A, 0.75), FLAT)
		end
		-- áo choàng nhung, cổ lông chồn đốm đen
		local k = pen("Cape", 0, 13, 8)
		k.box(-7, 3, 11, 14, 10, 2, red)
		k.duo(7, 3, 9, 4, 10, 3, red)
		k.duo(11, 3, 2, 2, 9, 8, red)
		for _, x in { 3, 9 } do
			k.duo(x, 3, 14 - x // 3, 1, 8, 1, lo(red, 0.25), FLAT)
		end
		k.box(-8, 1, 12, 16, 2, 2, lo(red, 0.12), FLAT)
		k.duo(8, 1, 10, 4, 2, 3, lo(red, 0.12), FLAT)
		k.duo(12, 1, 1, 2, 2, 10, lo(red, 0.12), FLAT)
		k.box(-9, 0, 12, 18, 1, 3, fur, FLAT)
		k.duo(9, 0, 10, 4, 1, 4, fur, FLAT)
		k.duo(12, 0, 0, 3, 1, 11, fur, FLAT)
		for i = -1, 1 do
			k.box(i * 5 - 1, 0, 14, 1, 1, 1, INK, FLAT)
		end
		k.duo(14, 0, 3, 1, 1, 1, INK, FLAT)
		k.duo(14, 0, 8, 1, 1, 1, INK, FLAT)
		k.drum(-11, 12, -5, 22, 3, 17, fur, nil, 4)
		k.duo(7, 12, -7, 3, 3, 4, fur, FLAT)
		k.duo(10, 13, 1, 1, 1, 1, INK, FLAT)
		k.duo(9, 14, 5, 1, 1, 1, INK, FLAT)
		k.duo(5, 13, 11, 1, 1, 1, INK, FLAT)
		k.box(-2, 5, 12, 4, 3, 2, GOLD, STEEL)
		k.duo(2, 6, 12, 1, 4, 2, GOLD, STEEL)
		k.box(-1, 8, 12, 2, 2, 2, GOLD, STEEL)
		-- vương miện
		local w = pen("Crown", 0, 17, 0)
		w.drum(-6, 17, -6, 12, 1, 12, fur, FLAT, 2)
		w.drum(-6, 18, -6, 12, 2, 12, GOLD, STEEL, 2)
		w.drum(-4, 18, -4, 8, 5, 8, red, nil, 1)
		for _, q in { { -1, -6 }, { -1, 5 } } do
			w.box(q[1] - 1, 20, q[2], 4, 1, 1, GOLD, STEEL)
			w.box(q[1], 21, q[2], 2, 3, 1, hi(GOLD, 0.25), STEEL)
			w.box(q[1], 24, q[2], 2, 1, 1, WHITE, GLOW)
		end
		w.duo(5, 20, -1, 1, 4, 2, hi(GOLD, 0.25), STEEL)
		w.duo(5, 24, -1, 1, 1, 2, WHITE, GLOW)
		for _, z in { -5, 4 } do
			w.duo(4, 20, z, 1, 3, 1, GOLD, STEEL)
			w.duo(4, 23, z, 1, 1, 1, rgb(255, 90, 120), GLOW)
		end
		w.box(-1, 18, -7, 2, 2, 1, rgb(255, 60, 100), GLOW)
		w.duo(3, 18, -7, 1, 1, 1, rgb(90, 240, 255), GLOW)
		w.box(-1, 23, -1, 2, 3, 2, GOLD, STEEL)
		w.box(-2, 24, -1, 4, 1, 2, hi(GOLD, 0.3), STEEL)
		-- tay thạch và quyền trượng
		local r = pen("ArmR", 10, 8, -3)
		r.box(10, 5, -8, 5, 4, 5, hi(d.A, 0.1), gel)
		r.box(12, 1, -7, 1, 14, 2, GOLD, STEEL)
		r.box(11, 13, -8, 3, 1, 4, hi(GOLD, 0.3), STEEL)
		r.box(11, 14, -8, 3, 3, 3, rgb(255, 60, 100), GLOW)
		r.box(10, 15, -7, 1, 3, 1, GOLD, STEEL)
		r.box(14, 15, -7, 1, 3, 1, GOLD, STEEL)
		r.box(12, 17, -7, 1, 2, 1, GOLD, STEEL)
		r.box(12, 0, -7, 1, 1, 2, hi(GOLD, 0.4), STEEL)
		local l = pen("ArmL", -10, 8, -3)
		l.box(-15, 4, -8, 5, 4, 5, hi(d.A, 0.1), gel)
		l.box(-14, 7, -9, 1, 1, 1, WHITE, FLAT)
	end,
}

return Meadow
