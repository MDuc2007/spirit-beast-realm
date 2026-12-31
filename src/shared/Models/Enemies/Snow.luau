-- Băng nguyên: Snow Wolf, Yeti, Ice Spirit, Frost Slime, Ice Queen.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, STEEL = Brush.FLAT, Brush.GLOW, Brush.STEEL
local INK, WHITE = Brush.INK, Brush.WHITE
local hi, lo, clear = Brush.hi, Brush.lo, Brush.clear
local NAVY, ICE, MOUTH = rgb(38, 52, 112), rgb(164, 230, 255), rgb(92, 34, 74)

local Snow = {}

-- Sói tuyết: ngẩng cao đầu, chân dài, gai băng dọc lưng, đuôi cuộn
Snow.icewolf = {
	Size = 1.1, Height = 6.4,
	Parents = { Head = "Body", Jaw = "Head", EarL = "Head", EarR = "Head", Tail = "Body" },
	Draw = function(pen, d)
		local b = pen("Body", 0, 12, 0)
		b.pipe(-4, 9, -6, 8, 9, 7, d.A, nil, 1)
		b.pipe(-3, 10, 1, 6, 6, 8, d.A, nil, 1)
		b.box(-2, 9, 1, 4, 1, 7, d.B, FLAT)
		b.box(-3, 16, 1, 6, 1, 8, d.B, FLAT)
		b.duo(3, 13, 2, 1, 2, 5, d.B, FLAT)
		-- yếm lông
		b.drum(-5, 13, -8, 10, 6, 7, WHITE, nil, 2)
		b.box(-3, 8, -9, 6, 6, 3, WHITE)
		b.box(-2, 6, -9, 4, 2, 2, d.B, FLAT)
		b.duo(4, 11, -7, 2, 3, 3, d.B, FLAT)
		-- gai băng
		for i, s in { { -3, 18, 5 }, { 1, 17, 5 }, { 5, 17, 3 } } do
			b.box(-1, s[2], s[1], 2, s[3], 2, ICE, FLAT)
			b.box(-1, s[2] + s[3], s[1] + 1, 1, 2, 1, d.C, GLOW)
			b.duo(2, 17, s[1] + 1, 1, 4 - i, 1, ICE, FLAT)
		end
		-- đầu: mặt nạ xanh
		local h = pen("Head", 0, 18, -6)
		h.pipe(-4, 17, -13, 8, 7, 7, d.A, nil, 1)
		h.box(-3, 24, -12, 6, 1, 5, d.B, FLAT)
		h.box(-1, 20, -13, 2, 4, 1, d.B, FLAT)
		h.box(-2, 17, -17, 4, 3, 5, WHITE)
		h.box(-1, 20, -16, 2, 1, 4, d.B, FLAT)
		h.box(-1, 19, -18, 2, 1, 1, INK, FLAT)
		h.duo(1, 16, -17, 1, 1, 1, WHITE, FLAT)
		h.duo(1, 20, -14, 3, 2, 1, d.C, GLOW)
		h.duo(1, 20, -14, 1, 1, 1, NAVY, FLAT)
		h.duo(1, 22, -14, 3, 1, 2, d.B, FLAT)
		h.duo(4, 15, -12, 1, 6, 4, WHITE, FLAT)
		h.duo(5, 16, -11, 1, 3, 4, d.B, FLAT)
		local j = pen("Jaw", 0, 16, -12)
		j.box(-2, 15, -16, 4, 1, 5, WHITE, FLAT)
		j.box(-1, 16, -15, 2, 1, 3, rgb(232, 132, 160), FLAT)
		local e = pen("Ear", 3, 23, -9, true)
		e.box(1, 24, -10, 3, 3, 2, d.A, FLAT)
		e.box(2, 27, -10, 2, 2, 2, d.B, FLAT)
		e.box(2, 29, -9, 1, 1, 1, d.B, FLAT)
		e.box(2, 25, -10, 1, 2, 1, rgb(240, 170, 196), FLAT)
		-- chân dài, vó sương
		local f = pen("FrontLeg", 3, 11, -4, true)
		f.box(1, 7, -6, 4, 5, 5, d.A)
		f.box(2, 2, -5, 2, 5, 3, d.B, FLAT)
		f.box(1, 0, -7, 4, 2, 5, WHITE, FLAT)
		local g = pen("BackLeg", 3, 12, 6, true)
		g.box(1, 7, 4, 4, 7, 5, d.A)
		g.box(2, 2, 6, 2, 6, 3, d.B, FLAT)
		g.box(1, 0, 4, 4, 2, 5, WHITE, FLAT)
		-- đuôi cuộn lên
		local t = pen("Tail", 0, 14, 8)
		t.box(-1, 13, 8, 2, 3, 3, d.A, FLAT)
		t.pipe(-3, 13, 10, 6, 7, 5, d.A, nil, 1)
		t.pipe(-3, 19, 9, 6, 6, 6, WHITE, nil, 1)
		t.box(-2, 25, 8, 4, 2, 5, d.B, FLAT)
		t.box(-1, 25, 6, 2, 1, 2, d.B, FLAT)
	end,
}

-- Người tuyết: lưng gù, tay dài chạm đất, mặt xanh, nanh chìa, sừng cong
Snow.yeti = {
	Size = 1.15, Height = 8,
	Parents = { Head = "Body", Jaw = "Head", ArmL = "Body", ArmR = "Body" },
	Draw = function(pen, d)
		local shade, skin = rgb(196, 212, 240), d.B
		local horn, tusk = rgb(74, 92, 148), rgb(255, 250, 230)
		local leg = pen("Leg", 4, 8, 1, true)
		leg.box(1, 3, -3, 7, 6, 8, d.A, FLAT)
		leg.box(1, 2, -4, 7, 2, 9, shade, FLAT)
		leg.box(1, 0, -6, 6, 2, 10, skin)
		leg.box(2, 0, -7, 1, 1, 1, tusk, FLAT)
		leg.box(5, 0, -7, 1, 1, 1, tusk, FLAT)
		-- thân: bụng hẹp, lưng gù, tua lông răng cưa
		local b = pen("Body", 0, 10, 0)
		b.drum(-8, 8, -4, 16, 8, 11, shade, FLAT, 2)
		b.box(-4, 9, -5, 8, 6, 1, hi(skin, 0.3), FLAT)
		b.box(-1, 9, -5, 2, 5, 1, hi(skin, 0.12), FLAT)
		b.drum(-10, 15, -5, 20, 10, 14, d.A, nil, 3)
		b.drum(-7, 25, -3, 14, 2, 11, WHITE, FLAT, 3)
		for i, s in { { -7, 7, -5 }, { 5, 7, -5 }, { -6, 6, 6 }, { 0, 5, 6 }, { 4, 6, 6 } } do
			b.box(s[1], s[2], s[3], 2, 4, 2, if i % 2 == 0 then d.A else shade, FLAT)
		end
		for i, s in { { -7, 12, 8 }, { -3, 14, 9 }, { 1, 12, 9 }, { 5, 14, 8 } } do
			b.box(s[1], s[2], s[3], 3, 6, 1, if i % 2 == 0 then WHITE else shade, FLAT)
		end
		-- đầu thụt trước vai
		local h = pen("Head", 0, 21, -5)
		h.drum(-6, 18, -12, 12, 12, 9, d.A, FLAT)
		h.box(-4, 19, -13, 8, 9, 2, skin)
		h.box(-5, 27, -14, 10, 2, 3, WHITE, FLAT)
		h.duo(1, 26, -14, 2, 1, 1, NAVY, FLAT)
		h.duo(1, 24, -14, 3, 2, 1, WHITE, FLAT)
		h.duo(1, 24, -14, 2, 2, 1, d.C, GLOW)
		h.duo(1, 24, -14, 1, 1, 1, NAVY, FLAT)
		h.box(-1, 22, -15, 2, 2, 2, lo(skin, 0.3), FLAT)
		h.duo(5, 18, -13, 2, 8, 5, shade, FLAT)
		h.duo(6, 20, -10, 1, 7, 4, d.A, FLAT)
		h.box(-2, 30, -10, 4, 2, 4, WHITE, FLAT)
		h.box(-1, 32, -9, 2, 1, 2, shade, FLAT)
		h.duo(5, 28, -9, 4, 2, 3, horn, FLAT)
		h.duo(8, 29, -9, 2, 3, 3, horn, FLAT)
		h.duo(8, 32, -9, 1, 2, 2, hi(horn, 0.5), FLAT)
		h.box(-3, 20, -14, 6, 2, 1, MOUTH, FLAT)
		h.box(-2, 21, -14, 1, 1, 1, WHITE, FLAT)
		h.box(1, 21, -14, 1, 1, 1, WHITE, FLAT)
		local j = pen("Jaw", 0, 20, -8)
		j.box(-4, 18, -15, 8, 2, 3, skin, FLAT)
		j.duo(2, 19, -16, 2, 3, 1, tusk, FLAT)
		j.box(-5, 15, -13, 10, 3, 3, WHITE, FLAT)
		j.box(-3, 13, -13, 6, 2, 2, shade, FLAT)
		-- tay dài
		local a = pen("Arm", 12, 22, 0, true)
		a.drum(9, 18, -5, 7, 7, 10, d.A, FLAT)
		a.box(10, 16, -5, 6, 2, 9, shade, FLAT)
		a.box(11, 11, -3, 4, 5, 6, lo(shade, 0.12), FLAT)
		a.drum(10, 4, -6, 8, 8, 10, d.A, FLAT)
		a.box(10, 3, -7, 3, 2, 11, shade, FLAT)
		a.box(14, 2, -7, 4, 2, 11, WHITE, FLAT)
		a.box(11, 0, -7, 6, 4, 8, skin)
		a.box(11, 0, -9, 2, 3, 2, lo(skin, 0.2), FLAT)
		a.box(15, 0, -9, 2, 3, 2, lo(skin, 0.2), FLAT)
				a.box(12, 25, -2, 2, 3, 2, ICE, FLAT)
		a.box(14, 24, 1, 2, 2, 2, ICE, FLAT)
	end,
}

-- Tinh linh băng: thân dưới là chùm nhũ băng, tóc gai băng, bông tuyết sau lưng
Snow.icespirit = {
	Size = 1.1, Height = 7.9,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Tail = "Body", Halo = "Body" },
	Draw = function(pen, d)
		local face, glass = rgb(226, 246, 255), clear(0.25)
		local b = pen("Body", 0, 16, 0)
		b.drum(-4, 15, -3, 8, 7, 7, d.A)
		b.box(-5, 20, -4, 10, 2, 9, hi(d.A, 0.5), FLAT)
		b.box(-1, 16, -5, 2, 4, 2, d.C, GLOW)
		b.duo(1, 17, -4, 1, 2, 1, d.B, FLAT)
		b.drum(-3, 12, -3, 6, 3, 6, d.B)
		-- chùm nhũ băng thay chân
		local t = pen("Tail", 0, 13, 0)
		t.box(-5, 8, -4, 3, 6, 4, d.A, FLAT)
		t.box(2, 7, -4, 3, 7, 4, d.B, FLAT)
		t.box(-2, 6, -4, 4, 7, 3, hi(d.A, 0.4), FLAT)
		t.box(-4, 7, 1, 3, 6, 3, d.B, FLAT)
		t.box(1, 8, 1, 3, 5, 3, d.A, FLAT)
		t.box(-1, 2, -1, 2, 10, 3, d.A, glass)
		t.box(-4, 5, -3, 1, 3, 2, d.B, glass)
		t.box(3, 4, -3, 1, 3, 2, d.A, glass)
		t.box(-1, 3, -3, 2, 3, 1, WHITE, glass)
		t.box(-1, 0, 0, 1, 2, 1, d.C, GLOW)
		-- mặt to tròn, mắt xanh thẳm
		local h = pen("Head", 0, 23, 0)
		h.drum(-5, 22, -5, 10, 9, 9, face)
		h.duo(1, 24, -5, 3, 4, 1, NAVY, FLAT)
		h.duo(1, 24, -5, 3, 1, 1, d.B, FLAT)
		h.duo(2, 25, -5, 1, 1, 1, d.C, GLOW)
		h.box(-3, 26, -5, 1, 1, 1, WHITE, FLAT)
		h.box(2, 26, -5, 1, 1, 1, WHITE, FLAT)
		h.duo(4, 23, -4, 1, 1, 1, rgb(255, 170, 206), FLAT)
		h.box(-1, 23, -5, 2, 1, 1, NAVY, FLAT)
		-- tóc gai băng hất lên
		h.box(-5, 29, -6, 10, 2, 11, d.B, FLAT)
		h.box(-6, 23, 2, 12, 8, 3, d.B)
		h.duo(5, 25, -3, 1, 5, 5, d.B, FLAT)
		h.box(-2, 31, -4, 3, 6, 3, d.A)
		h.box(-1, 37, -3, 1, 3, 1, d.C, GLOW)
		h.box(-5, 31, -3, 3, 4, 3, hi(d.B, 0.2), FLAT)
		h.box(2, 31, -3, 3, 5, 3, d.B, FLAT)
		h.box(-7, 32, -1, 2, 4, 3, d.A, FLAT)
		h.box(5, 30, -1, 3, 4, 3, d.A, FLAT)
		h.box(-2, 31, 1, 4, 5, 3, d.B, FLAT)
		-- tay mảnh băng
		local a = pen("Arm", 6, 20, 0, true)
		a.box(5, 18, -2, 4, 4, 4, d.B, FLAT)
		a.box(7, 22, -1, 2, 3, 2, ICE, FLAT)
		a.box(6, 13, -3, 3, 6, 3, d.A, FLAT)
		a.box(6, 10, -5, 4, 4, 5, hi(d.A, 0.5), FLAT)
		a.box(6, 7, -6, 1, 4, 2, d.B, FLAT)
		a.box(9, 7, -6, 1, 4, 2, d.B, FLAT)
		-- bông tuyết sau lưng
		local s = pen("Halo", 0, 21, 6)
		s.box(-1, 11, 6, 2, 20, 1, ICE, FLAT)
		s.box(-10, 20, 6, 20, 2, 1, ICE, FLAT)
		for i = 0, 2 do
			local q = 3 + i * 2
			s.duo(q, 21 + q, 6, 2, 2, 1, hi(d.B, 0.2), FLAT)
			s.duo(q, 19 - q, 6, 2, 2, 1, hi(d.B, 0.2), FLAT)
		end
		s.duo(8, 23, 6, 1, 2, 1, WHITE, FLAT)
		s.duo(8, 17, 6, 1, 2, 1, WHITE, FLAT)
		s.duo(2, 12, 6, 2, 1, 1, WHITE, FLAT)
		local o = pen("Orbit", 0, 18, 0)
		for _, p in { { 9, 24, 3 }, { -10, 15, -6 }, { 4, 13, -10 } } do
			o.box(p[1], p[2], p[3], 2, 3, 2, d.C, GLOW)
			o.box(p[1], p[2] - 1, p[3], 1, 1, 1, ICE, FLAT)
		end
	end,
}

-- Slime băng: khối nước đá phủ tuyết, bên trong đông cứng một con cá
Snow.frostslime = {
	Size = 1.05, Height = 4.6,
	Parents = { Cap = "Body", Core = "Body" },
	Draw = function(pen, d)
		local gel, deep = clear(0.42), rgb(44, 84, 168)
		local b = pen("Body", 0, 0, 0)
		b.drum(-10, 0, -9, 20, 1, 19, d.B, gel, 4)
		b.drum(-8, 1, -8, 16, 11, 16, d.A, gel, 2)
		b.box(-9, 0, -11, 3, 1, 2, WHITE, FLAT)
		b.box(5, 0, 8, 5, 2, 3, WHITE, FLAT)
		-- mặt rét run: mí sụp, răng va lập cập
		b.decal(2, 5, -8, 3, 3, NAVY, nil, true)
		b.decal(2, 7, -8, 3, 1, deep, nil, true)
		b.decal(-3, 6, -8, 1, 1, WHITE)
		b.decal(3, 6, -8, 1, 1, WHITE)
		b.decal(2, 5, -8, 3, 1, d.B, nil, true)
		b.decal(-3, 2, -8, 6, 2, NAVY)
		b.decal(-3, 3, -8, 1, 1, WHITE)
		b.decal(-1, 3, -8, 1, 1, WHITE)
		b.decal(1, 3, -8, 1, 1, WHITE)
		b.decal(-2, 2, -8, 1, 1, WHITE)
		b.decal(0, 2, -8, 1, 1, WHITE)
		b.decal(2, 2, -8, 1, 1, WHITE)
		b.decal(5, 4, -8, 1, 1, rgb(255, 150, 190), nil, true)
		-- cá đông trong đá
		local c = pen("Core", 0, 6, 2)
		local fish, fin = rgb(255, 142, 56), rgb(255, 208, 96)
		c.box(-4, 4, 1, 7, 4, 2, fish)
		c.box(-5, 5, 1, 1, 2, 2, fish, FLAT)
		c.box(3, 5, 1, 1, 2, 2, fin, FLAT)
		c.box(4, 4, 1, 2, 4, 1, fin, FLAT)
		c.box(-1, 8, 1, 3, 1, 1, fin, FLAT)
		c.box(-2, 4, 0, 1, 4, 4, WHITE, FLAT)
		c.box(-4, 6, 0, 1, 1, 4, INK, FLAT)
		-- mũ tuyết chảy, gai băng
		local s = pen("Cap", 0, 12, 0)
		s.drum(-9, 11, -9, 18, 3, 18, WHITE, nil, 3)
		s.drum(-6, 14, -6, 12, 2, 12, hi(WHITE, 0), FLAT, 3)
		for _, p in { { -7, 9, -9, 2 }, { -2, 9, -9, 3 }, { 4, 10, -9, 2 } } do
			s.box(p[1], p[2], p[3], p[4], 3, 1, WHITE, FLAT)
		end
		s.duo(8, 9, -3, 1, 3, 3, WHITE, FLAT)
		s.duo(8, 10, 3, 1, 2, 2, WHITE, FLAT)
		s.box(-3, 9, 8, 3, 3, 1, WHITE, FLAT)
		s.box(1, 15, 0, 3, 6, 3, ICE, FLAT)
		s.box(2, 21, 1, 1, 2, 1, d.C, GLOW)
		s.box(4, 14, 3, 2, 4, 2, d.B, FLAT)
		s.box(-3, 15, 1, 2, 4, 2, d.B, FLAT)
		s.box(-5, 14, -2, 2, 3, 2, ICE, FLAT)
	end,
}

-- Trùm: Nữ hoàng băng, váy xoè nhiều tầng, vương miện gai, áo choàng băng, quyền trượng bông tuyết
Snow.icequeen = {
	Size = 0.9, Height = 9.6,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Cape = "Body", Skirt = "Body" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local skin, hair = rgb(255, 236, 234), rgb(206, 226, 255)
		local deep, frost = lo(d.B, 0.35), hi(d.A, 0.55)
		local silver = rgb(214, 228, 250)
		-- váy: ba tầng xoè, viền sương, gấu là mảnh băng
		local s = pen("Skirt", 0, 14, 0)
		s.drum(-12, 2, -10, 24, 4, 20, d.B, FLAT, 5)
		s.drum(-10, 6, -8, 20, 4, 16, hi(d.B, 0.18), FLAT, 4)
		s.drum(-7, 10, -6, 14, 4, 12, d.A, FLAT, 3)
		s.drum(-12, 5, -10, 24, 1, 20, frost, FLAT, 5)
		s.drum(-10, 9, -8, 20, 1, 16, frost, FLAT, 4)
		s.box(-3, 1, -11, 6, 10, 3, frost, FLAT)
		s.box(-2, 9, -9, 4, 5, 3, frost, FLAT)
		s.box(-1, 2, -12, 2, 8, 1, d.B, FLAT)
		s.duo(1, 4, -12, 1, 1, 1, d.B, FLAT)
		s.duo(1, 7, -12, 1, 1, 1, d.B, FLAT)
		s.box(-1, 11, -10, 2, 2, 1, d.C, GLOW)
		for i, q in { { 4, -10 }, { 8, -8 }, { 11, -4 }, { 11, 1 }, { 9, 6 }, { 4, 9 } } do
			s.duo(q[1], -(i % 2), q[2], 2, 3, 2, if i % 2 == 0 then ICE else hi(d.B, 0.3), FLAT)
		end
		for _, q in { { 6, 3, -9 }, { 11, 3, 0 }, { 8, 7, -5 } } do
			s.duo(q[1], q[2], q[3], 1, 1, 1, d.C, GLOW)
		end
		-- thân trên: nịt ngực đan băng
		local b = pen("Body", 0, 16, 0)
		b.drum(-4, 14, -3, 8, 3, 7, deep, FLAT)
		b.drum(-5, 17, -4, 10, 6, 8, d.B)
		b.box(-2, 17, -5, 4, 6, 1, frost, FLAT)
		b.box(-1, 18, -5, 2, 1, 1, d.B, FLAT)
		b.box(-1, 20, -5, 2, 1, 1, d.B, FLAT)
		b.box(-1, 22, -6, 2, 2, 1, d.C, GLOW)
		b.drum(-5, 23, -3, 10, 2, 6, skin, FLAT)
		b.box(-2, 25, -2, 4, 2, 4, skin, FLAT)
		b.drum(-6, 14, -5, 12, 1, 10, silver, STEEL, 2)
		-- cổ áo nan quạt bằng băng
		for i, q in { { 6, 25, 8 }, { 8, 25, 11 }, { 10, 24, 7 } } do
			b.duo(q[1], q[2], 4, 2, q[3], 1, if i % 2 == 0 then ICE else d.B, FLAT)
			b.duo(q[1], q[2] + q[3], 4, 1, 2, 1, WHITE, FLAT)
		end
		-- đầu
		local h = pen("Head", 0, 27, 0)
		h.drum(-4, 26, -4, 8, 9, 8, skin)
		h.duo(1, 28, -4, 2, 4, 1, d.B, FLAT)
		h.duo(1, 31, -4, 3, 1, 1, NAVY, FLAT)
		h.duo(1, 28, -4, 2, 1, 1, d.C, GLOW)
		h.box(-2, 30, -4, 1, 1, 1, WHITE, FLAT)
		h.box(2, 30, -4, 1, 1, 1, WHITE, FLAT)
		h.box(-1, 27, -4, 2, 1, 1, rgb(214, 74, 124), FLAT)
		h.duo(3, 27, -4, 1, 1, 1, rgb(255, 166, 196), FLAT)
		-- tóc dài
		h.drum(-5, 34, -5, 10, 3, 11, hair)
		h.box(-5, 31, -5, 2, 3, 1, hair, FLAT)
		h.box(2, 32, -5, 3, 2, 1, hair, FLAT)
		h.box(-3, 33, -5, 5, 1, 1, hair, FLAT)
		h.duo(4, 24, -3, 2, 11, 4, hair)
		h.duo(5, 19, -4, 2, 6, 3, hi(hair, 0.4), FLAT)
		h.box(-6, 16, 4, 12, 20, 2, hair)
		h.box(-5, 12, 5, 10, 5, 2, lo(hair, 0.1), FLAT)
		h.box(-3, 9, 5, 5, 3, 2, lo(hair, 0.2), FLAT)
		for _, q in { { -4, 14, 16 }, { 0, 12, 20 }, { 3, 15, 17 } } do
			h.box(q[1], q[2], 6, 1, q[3], 1, WHITE, FLAT)
		end
		h.duo(5, 28, -3, 1, 2, 1, d.C, GLOW)
		-- vương miện gai băng
		h.drum(-5, 36, -5, 10, 2, 10, silver, STEEL)
		h.box(-1, 37, -6, 2, 7, 2, ICE, FLAT)
		h.box(-1, 44, -6, 1, 3, 1, WHITE, GLOW)
		h.duo(3, 37, -5, 2, 5, 2, ICE, FLAT)
		h.duo(3, 42, -5, 1, 2, 1, WHITE, GLOW)
		h.duo(5, 37, -2, 2, 6, 2, d.B, FLAT)
		h.duo(6, 43, -2, 1, 2, 1, ICE, FLAT)
		h.duo(5, 37, 2, 2, 4, 2, ICE, FLAT)
		h.box(-1, 36, -7, 2, 2, 1, d.C, GLOW)
		h.duo(3, 36, -6, 1, 1, 1, d.C, GLOW)
		-- áo choàng: cổ lông, thân băng, hoa tuyết
		local c = pen("Cape", 0, 24, 6)
		c.box(-9, 5, 8, 18, 14, 1, d.B, FLAT)
		c.box(-12, 1, 9, 24, 7, 1, lo(d.B, 0.12), FLAT)
		c.box(-13, 0, 10, 26, 2, 1, frost, FLAT)
		c.duo(9, 8, 6, 2, 10, 2, d.B, FLAT)
		c.box(-8, 18, 7, 16, 3, 2, d.B, FLAT)
		c.box(-1, 3, 10, 2, 8, 1, frost, FLAT)
		c.box(-4, 6, 10, 8, 2, 1, frost, FLAT)
		c.duo(2, 9, 10, 1, 1, 1, frost, FLAT)
		c.duo(2, 4, 10, 1, 1, 1, frost, FLAT)
		c.duo(8, 4, 10, 1, 3, 1, frost, FLAT)
		c.duo(7, 5, 10, 3, 1, 1, frost, FLAT)
		for i, x in { 1, 5, 9 } do
			c.duo(x, -1 - i % 2, 10, 2, 2, 1, ICE, FLAT)
		end
		-- tay: vai lông, găng dài, vạt tay áo trong
		local a = pen("Arm", 7, 22, 0, true)
		a.drum(5, 20, -4, 6, 5, 8, WHITE)
		a.box(7, 14, -2, 3, 7, 4, skin, FLAT)
		a.box(7, 8, -4, 3, 7, 4, d.B, FLAT)
		a.box(6, 14, -4, 5, 1, 5, frost, FLAT)
		a.box(7, 6, -5, 3, 3, 3, hi(d.B, 0.3), FLAT)
		a.box(8, 3, 1, 3, 12, 1, d.A, clear(0.25))
		a.box(7, 11, -5, 1, 1, 1, d.C, GLOW)
		-- quyền trượng bông tuyết
		local r = pen("ArmR", 7, 22, 0)
		r.box(9, 6, -7, 4, 3, 3, hi(d.B, 0.3), FLAT)
		r.box(12, 0, -7, 1, 32, 2, silver, STEEL)
		r.box(11, 5, -7, 3, 1, 2, d.B, FLAT)
		r.box(11, 27, -7, 3, 2, 2, d.B, STEEL)
		r.box(12, 29, -7, 1, 13, 1, ICE, FLAT)
		r.box(6, 35, -7, 13, 1, 1, ICE, FLAT)
		for _, q in { { 9, 38 }, { 15, 38 }, { 9, 32 }, { 15, 32 } } do
			r.box(q[1], q[2], -7, 1, 1, 1, ICE, FLAT)
			r.box(q[1] + (if q[1] < 12 then 1 else -1), q[2] + (if q[2] > 35 then -1 else 1), -7, 1, 1, 1, ICE, FLAT)
		end
		r.box(7, 33, -7, 1, 5, 1, hi(d.B, 0.2), FLAT)
		r.box(17, 33, -7, 1, 5, 1, hi(d.B, 0.2), FLAT)
		r.box(10, 40, -7, 5, 1, 1, hi(d.B, 0.2), FLAT)
		r.box(11, 34, -8, 3, 3, 3, d.C, GLOW)
		-- cầu băng trong tay trái
		local l = pen("ArmL", -7, 22, 0)
		l.box(-11, 6, -10, 4, 4, 4, d.C, clear(0.35))
		l.box(-10, 7, -9, 2, 2, 2, WHITE, GLOW)
		-- mảnh băng bay quanh
		local o = pen("Orbit", 0, 20, 0)
		for i = 0, 5 do
			local g = i / 6 * math.pi * 2 + 0.3
			local x, z, y = math.round(math.cos(g) * 14), math.round(math.sin(g) * 14), 6 + i % 3 * 4
			o.box(x - 1, y, z - 1, 2, 5, 2, if i % 2 == 0 then ICE else hi(d.B, 0.3), FLAT)
			o.box(x - 1, y + 5, z - 1, 1, 2, 1, WHITE, GLOW)
			o.box(x, y - 2, z, 1, 2, 1, d.B, FLAT)
		end
	end,
}

return Snow
