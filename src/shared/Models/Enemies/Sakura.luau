-- Đế quốc anh đào: Lost Ashigaru, Kitsune, Lantern Yokai, Red Oni, Crimson Shogun.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, METAL, STEEL = Brush.FLAT, Brush.GLOW, Brush.METAL, Brush.STEEL
local INK, WHITE, GOLD = Brush.INK, Brush.WHITE, Brush.GOLD
local hi, lo = Brush.hi, Brush.lo
local SKIN, STRAW, WOOD = rgb(238, 200, 164), rgb(226, 190, 116), rgb(120, 78, 58)

local Sakura = {}

-- Lính giáo lạc: nón lá rộng, giáp tấm đỏ, cờ hiệu sau lưng, giáo dài
Sakura.ashigaru = {
	Size = 1.1, Height = 7.6,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Cape = "Body" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local red, dark = d.A, d.B
		local leg = pen("Leg", 3, 9, 0, true)
		leg.box(1, 0, -4, 5, 2, 7, STRAW, FLAT)
		leg.box(1, 2, -2, 4, 4, 5, dark, FLAT)
		leg.box(1, 2, -3, 4, 3, 1, red, STEEL)
		leg.box(1, 5, -3, 5, 5, 6, hi(dark, 0.12))
		local b = pen("Body", 0, 10, 0)
		b.drum(-6, 9, -4, 12, 11, 8, dark, nil, 2)
		for i = 0, 3 do
			b.box(-5, 11 + i * 2, -5, 10, 1, 1, red, STEEL)
		end
		b.box(-5, 18, -5, 10, 2, 1, red, STEEL)
		for i = -1, 1 do
			b.box(i * 4 - 2, 5, -5, 3, 5, 1, red, STEEL)
			b.box(i * 4 - 2, 5, 4, 3, 5, 1, red, STEEL)
		end
		b.box(-6, 9, -5, 12, 2, 10, STRAW, FLAT)
		-- mặt trong bóng nón, khăn che miệng
		local h = pen("Head", 0, 20, 0)
		h.drum(-4, 20, -5, 8, 7, 8, SKIN)
		h.box(-4, 20, -6, 8, 3, 1, dark, FLAT)
		h.duo(1, 24, -6, 2, 1, 1, d.C, GLOW)
		h.box(-4, 25, -6, 8, 1, 1, INK, FLAT)
		h.drum(-9, 26, -9, 18, 2, 18, STRAW, nil, 4)
		h.drum(-6, 28, -6, 12, 2, 12, hi(STRAW), FLAT, 3)
		h.drum(-3, 30, -3, 6, 2, 6, STRAW, FLAT, 1)
		h.box(-1, 32, -1, 2, 1, 2, red, FLAT)
		-- cờ sashimono
		local c = pen("Cape", 0, 18, 5)
		c.box(-1, 10, 5, 1, 32, 1, WOOD, FLAT)
		c.box(0, 28, 5, 6, 13, 1, red, FLAT)
		c.box(1, 33, 4, 4, 4, 1, WHITE, FLAT)
		c.box(2, 34, 3, 2, 2, 1, rgb(255, 150, 190), FLAT)
		c.box(-1, 41, 5, 8, 1, 1, WOOD, FLAT)
		local a = pen("Arm", 8, 18, 0, true)
		a.box(6, 15, -4, 5, 5, 7, red, STEEL)
		a.box(6, 17, -5, 6, 1, 9, d.C, STEEL)
		a.box(7, 10, -3, 4, 5, 5, dark, FLAT)
		a.box(7, 8, -5, 4, 3, 5, SKIN, FLAT)
		local s = pen("ArmR", 8, 18, 0)
		s.box(8, 0, -7, 2, 32, 2, WOOD, FLAT)
		s.box(7, 30, -8, 4, 2, 4, red, FLAT)
		s.box(8, 32, -7, 2, 7, 2, rgb(222, 230, 244), STEEL)
		s.box(7, 33, -7, 4, 3, 1, rgb(222, 230, 244), STEEL)
		s.box(8, 39, -7, 1, 2, 1, WHITE, STEEL)
	end,
}

-- Hồ ly: thân thon trắng, mặt nạ đỏ, năm đuôi xoè lửa hồng
Sakura.kitsune = {
	Size = 1.1, Height = 5.2,
	Parents = { Head = "Body", Jaw = "Head", EarL = "Head", EarR = "Head", Tail = "Body", TailB = "Body", Orbit = "Body" },
	Draw = function(pen, d)
		local fur, red, shade = d.A, d.B, rgb(226, 206, 224)
		local b = pen("Body", 0, 9, 0)
		b.pipe(-4, 7, -5, 8, 8, 7, fur, nil, 2)
		b.pipe(-3, 8, 2, 6, 6, 7, fur, nil, 1)
		b.box(-3, 5, -8, 6, 8, 4, WHITE, FLAT)
		b.box(-2, 4, -7, 4, 2, 2, shade, FLAT)
		b.box(-1, 15, -4, 2, 1, 8, red, FLAT)
		-- vòng cổ dây thừng và chuông
		b.box(-4, 12, -8, 8, 2, 3, red, FLAT)
		b.box(-1, 10, -10, 2, 2, 2, GOLD, STEEL)
		local h = pen("Head", 0, 14, -6)
		h.pipe(-4, 13, -13, 8, 7, 7, fur, nil, 1)
		h.box(-2, 13, -17, 4, 3, 5, WHITE)
		h.box(-1, 15, -18, 2, 1, 1, INK, FLAT)
		h.duo(2, 16, -14, 2, 1, 1, rgb(255, 210, 80), GLOW)
		h.duo(2, 17, -14, 3, 1, 1, red, FLAT)
		h.duo(3, 14, -14, 2, 1, 1, red, FLAT)
		h.box(-1, 18, -14, 2, 2, 1, red, FLAT)
		h.duo(4, 12, -11, 2, 5, 3, shade, FLAT)
		pen("Jaw", 0, 13, -12).box(-1, 12, -16, 2, 1, 4, shade, FLAT)
		local e = pen("Ear", 3, 19, -9, true)
		e.box(2, 19, -10, 3, 4, 2, fur, FLAT)
		e.box(3, 23, -10, 2, 3, 2, fur, FLAT)
		e.box(3, 26, -9, 1, 1, 1, red, FLAT)
		e.box(3, 20, -10, 1, 4, 1, red, FLAT)
		local f = pen("FrontLeg", 3, 8, -3, true)
		f.box(1, 2, -4, 3, 7, 4, fur)
		f.box(1, 0, -5, 3, 3, 4, red, FLAT)
		local g = pen("BackLeg", 3, 9, 6, true)
		g.box(2, 5, 4, 3, 6, 6, fur)
		g.box(2, 2, 7, 2, 4, 3, shade, FLAT)
		g.box(2, 0, 5, 3, 2, 4, red, FLAT)
		-- năm đuôi: giữa ở khớp Tail, bốn bên ở TailB
		local t, u = pen("Tail", 0, 12, 8), pen("TailB", 0, 12, 8)
		t.box(-1, 11, 8, 2, 3, 4, fur, FLAT)
		t.pipe(-2, 13, 11, 4, 9, 5, fur, nil, 1)
		t.box(-2, 22, 12, 4, 4, 4, red, FLAT)
		t.box(-1, 26, 13, 2, 2, 2, d.C, GLOW)
		for i, s in { { 3, 12, 10 }, { 7, 9, 9 } } do
			u.duo(s[1] - 2, s[2] - 2, s[3], 4, 3, 4, fur, FLAT)
			u.duo(s[1], s[2], s[3] + 2, 4, 8 - i, 4, fur, FLAT)
			u.duo(s[1] + 1, s[2] + 8 - i, s[3] + 2, 4, 4, 4, red, FLAT)
			u.duo(s[1] + 2, s[2] + 12 - i, s[3] + 3, 2, 2, 2, d.C, GLOW)
		end
		-- lửa hồ ly bay quanh
		local o = pen("Orbit", 0, 14, 0)
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2
			local x, z = math.round(math.cos(a) * 13), math.round(math.sin(a) * 13)
			o.box(x - 1, 14 + i * 2, z - 1, 3, 3, 3, d.C, GLOW)
			o.box(x, 17 + i * 2, z, 1, 2, 1, WHITE, GLOW)
		end
	end,
}

-- Lồng đèn quỷ: lồng đèn giấy đỏ một mắt, miệng rách thè lưỡi, tua rua
Sakura.lanternyokai = {
	Size = 1.1, Height = 6.6,
	Parents = { Head = "Body", Jaw = "Body", Iris = "Body", Tail = "Body", TailB = "Body", ArmL = "Body", ArmR = "Body" },
	Moves = { Float = true },
	Draw = function(pen, d)
		local paper, rim, light = d.A, d.B, d.C
		local b = pen("Body", 0, 18, 0)
		b.drum(-5, 27, -5, 10, 2, 10, rim, FLAT, 2)
		b.box(-1, 29, -1, 2, 3, 2, GOLD, STEEL)
		b.drum(-7, 24, -7, 14, 3, 14, paper, nil, 3)
		b.drum(-8, 17, -8, 16, 7, 16, hi(paper, 0.12), nil, 4)
		b.duo(8, 18, -3, 1, 5, 6, rim, FLAT)
		-- nan tre
		for _, y in { 17, 20, 23 } do
			b.drum(-9, y, -8, 18, 1, 16, lo(paper, 0.3), FLAT, 4)
		end
		b.box(-6, 16, -7, 12, 1, 13, light, GLOW)
		-- một mắt to
		b.box(-4, 19, -9, 8, 6, 1, WHITE, FLAT)
		b.box(-5, 25, -9, 10, 1, 2, rim, FLAT)
		b.box(-3, 26, -9, 7, 1, 1, rim, FLAT)
		local i = pen("Iris", 0, 22, -9)
		i.box(-2, 20, -10, 4, 4, 1, light, GLOW)
		i.box(-1, 20, -11, 2, 4, 1, INK, FLAT)
		-- nửa dưới là hàm, lưỡi dài
		local j = pen("Jaw", 0, 17, 5)
		j.drum(-8, 11, -8, 16, 4, 16, paper, nil, 4)
		j.drum(-6, 9, -6, 12, 2, 12, lo(paper, 0.2), FLAT, 3)
		j.drum(-4, 7, -4, 8, 2, 8, rim, FLAT, 2)
		for _, x in { -6, -3, 1, 4 } do
			j.box(x, 15, -8, 2, 2, 1, WHITE, FLAT)
		end
		j.box(-2, 13, -12, 4, 1, 5, rgb(255, 120, 150), FLAT)
		j.box(-2, 7, -13, 4, 7, 1, rgb(255, 120, 150), FLAT)
		j.box(-1, 5, -13, 2, 2, 1, rgb(226, 80, 120), FLAT)
		local t = pen("Tail", 0, 8, 0)
		t.box(-1, 3, -1, 2, 4, 2, GOLD, FLAT)
		t.box(-1, 0, -1, 1, 3, 1, paper, FLAT)
		t.box(1, 1, 0, 1, 2, 1, paper, FLAT)
		-- tay ma cầm lồng đèn con
		local a = pen("Arm", 9, 18, 0, true)
		a.box(8, 16, -4, 4, 3, 5, rim, FLAT)
		a.box(10, 14, -8, 3, 3, 5, hi(rim, 0.2), FLAT)
		a.box(11, 11, -8, 1, 3, 1, GOLD, FLAT)
		a.drum(9, 6, -10, 5, 5, 5, light, GLOW)
		a.box(10, 5, -9, 3, 1, 3, rim, FLAT)
	end,
}

-- Quỷ đỏ: ngực vạm vỡ, khố da hổ, chuỳ sắt gai, sừng vàng
Sakura.oni = {
	Size = 1.1, Height = 8.4,
	Parents = { Head = "Body", Jaw = "Head", ArmL = "Body", ArmR = "Body" },
	Draw = function(pen, d)
		local red, dark, hair = d.A, lo(d.A, 0.3), rgb(48, 36, 52)
		local tiger, iron = rgb(246, 178, 62), rgb(84, 82, 102)
		local leg = pen("Leg", 5, 9, 0, true)
		leg.box(2, 0, -6, 7, 3, 9, dark, FLAT)
		leg.box(3, 3, -4, 5, 5, 7, red)
		leg.box(2, 0, -7, 2, 2, 1, WHITE, FLAT)
		leg.box(6, 0, -7, 2, 2, 1, WHITE, FLAT)
		leg.box(2, 6, -5, 7, 4, 9, tiger, FLAT)
		leg.box(4, 6, -6, 1, 3, 1, INK, FLAT)
		leg.box(7, 7, -6, 1, 3, 1, INK, FLAT)
		local b = pen("Body", 0, 11, 0)
		b.drum(-8, 9, -5, 16, 4, 11, tiger, FLAT, 2)
		b.box(-2, 4, -6, 4, 7, 1, tiger, FLAT)
		b.box(-8, 12, -6, 16, 2, 12, rgb(236, 226, 206), FLAT)
		b.drum(-8, 14, -5, 16, 5, 10, red, nil, 2)
		b.drum(-10, 18, -6, 20, 9, 12, red, nil, 3)
		b.duo(1, 20, -7, 7, 5, 1, hi(red, 0.15), FLAT)
		b.duo(1, 15, -6, 3, 2, 1, hi(red, 0.12), FLAT)
		b.box(-1, 14, -6, 2, 11, 1, dark, FLAT)
		-- tràng hạt
		for i, x in { -7, -4, -1, 2, 5 } do
			b.box(x, 23 - (if i == 3 then 3 elseif i % 2 == 0 then 2 else 0), -8, 2, 2, 2, d.C, STEEL)
		end
		local h = pen("Head", 0, 27, -2)
		h.drum(-6, 26, -9, 12, 9, 10, red)
		h.duo(1, 30, -10, 4, 2, 1, INK, FLAT)
		h.duo(2, 30, -11, 2, 2, 1, d.C, GLOW)
		h.duo(1, 32, -11, 5, 1, 2, hair, FLAT)
		h.box(-2, 28, -11, 4, 2, 2, dark, FLAT)
		h.duo(6, 29, -5, 2, 3, 3, red, FLAT)
		h.duo(2, 35, -9, 3, 3, 3, d.C, STEEL)
		h.duo(3, 38, -9, 2, 4, 2, hi(d.C, 0.4), STEEL)
		h.drum(-7, 34, -6, 14, 3, 9, hair, FLAT, 2)
		h.box(-6, 24, 0, 12, 11, 4, hair, FLAT)
		h.box(-1, 37, -4, 3, 2, 4, hair, FLAT)
		local j = pen("Jaw", 0, 27, -5)
		j.box(-5, 23, -10, 10, 3, 7, red, FLAT)
		j.box(-4, 26, -10, 8, 1, 1, INK, FLAT)
		j.duo(3, 26, -11, 1, 3, 1, WHITE, FLAT)
		j.box(-3, 21, -10, 6, 2, 3, hair, FLAT)
		local a = pen("Arm", 12, 25, 0, true)
		a.drum(10, 20, -5, 7, 7, 10, red, nil, 2)
		a.box(11, 13, -4, 5, 8, 7, red)
		a.drum(10, 7, -6, 7, 7, 9, dark, FLAT, 2)
		a.box(10, 13, -6, 7, 2, 9, d.C, STEEL)
		-- chuỳ kanabo
		local r = pen("ArmR", 12, 25, 0)
		r.box(12, 8, -11, 3, 3, 7, rgb(120, 60, 56), FLAT)
		r.pipe(11, 7, -23, 5, 5, 12, iron, METAL)
		r.pipe(10, 6, -31, 7, 7, 10, iron, METAL)
		for i = 0, 2 do
			r.box(9, 9, -30 + i * 4, 1, 2, 2, d.C, STEEL)
			r.box(17, 9, -30 + i * 4, 1, 2, 2, d.C, STEEL)
			r.box(13, 13, -30 + i * 4, 2, 1, 2, d.C, STEEL)
		end
		r.box(12, 8, -32, 3, 3, 1, d.C, STEEL)
	end,
}

-- Trùm: Tướng quân Huyết Sắc. Mũ kabuto trăng lưỡi liềm, mặt nạ quỷ, vai giáp lớn, hai kiếm, cành anh đào sau lưng
Sakura.shogun = {
	Size = 1, Height = 10.4,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Cape = "Body", Skirt = "Body", Halo = "Body", Orbit = "Body" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local red, dark, gold = d.A, d.B, rgb(255, 202, 92)
		local plate, cord, pink = hi(d.A, 0.12), rgb(255, 236, 226), d.C
		local steel = rgb(226, 232, 246)
		local leg = pen("Leg", 4, 13, 0, true)
		leg.box(1, 0, -6, 7, 3, 10, dark, FLAT)
		leg.box(2, 3, -4, 5, 7, 7, red, STEEL)
		leg.box(3, 4, -5, 3, 5, 1, gold, STEEL)
		leg.box(1, 9, -5, 7, 3, 8, dark, FLAT)
		leg.box(2, 9, -6, 5, 3, 1, gold, STEEL)
		local b = pen("Body", 0, 15, 0)
		b.drum(-8, 13, -6, 16, 4, 12, dark, FLAT, 2)
		b.drum(-9, 17, -6, 18, 12, 13, dark, nil, 3)
		-- giáp ngực từng nẹp, dây buộc trắng
		for i = 0, 4 do
			b.box(-7, 17 + i * 2, -7, 14, 1, 2, if i % 2 == 0 then red else plate, STEEL)
			b.duo(4, 17 + i * 2, -8, 1, 1, 1, cord, FLAT)
		end
		b.box(-7, 27, -7, 14, 2, 2, gold, STEEL)
		b.box(-3, 20, -8, 6, 6, 1, gold, STEEL)
		b.box(-2, 21, -9, 4, 4, 1, pink, GLOW)
		b.box(-1, 22, -10, 2, 2, 1, WHITE, GLOW)
		b.box(-9, 15, -7, 18, 2, 14, cord, FLAT)
		b.duo(1, 11, -9, 2, 5, 2, cord, FLAT)
		b.box(-6, 29, -4, 12, 2, 9, red, FLAT)
		-- tà giáp
		local k = pen("Skirt", 0, 15, 0)
		for i = 0, 2 do
			for _, s in { { -9, -8 }, { 3, -8 }, { -3, -9 } } do
				k.box(s[1], 12 - i * 3, s[2] - i // 2, 6, 3, 2, if i % 2 == 0 then red else plate, STEEL)
				k.box(s[1], 12 - i * 3, s[2] - 1 - i // 2, 6, 1, 1, if i == 2 then gold else dark, FLAT)
			end
			k.duo(9, 12 - i * 3, -5, 2, 3, 10, if i % 2 == 0 then red else plate, STEEL)
		end
		k.box(-8, 5, 6, 16, 10, 2, red, FLAT)
		-- mặt nạ quỷ trong mũ kabuto
		local h = pen("Head", 0, 31, -1)
		h.drum(-5, 30, -7, 10, 10, 10, dark)
		h.box(-4, 30, -8, 8, 5, 2, red, STEEL)
		h.box(-3, 31, -9, 6, 1, 1, INK, FLAT)
		h.duo(2, 31, -10, 1, 3, 1, WHITE, FLAT)
		h.box(-1, 33, -10, 2, 2, 2, plate, STEEL)
		h.duo(1, 36, -8, 3, 2, 1, INK, FLAT)
		h.duo(1, 36, -9, 3, 1, 1, pink, GLOW)
		h.duo(1, 38, -9, 4, 1, 2, WHITE, FLAT)
		h.box(-2, 26, -8, 4, 4, 2, WHITE, FLAT) -- râu bạc
		h.drum(-7, 39, -9, 14, 3, 13, red, STEEL, 2)
		h.drum(-6, 42, -7, 12, 3, 10, dark, METAL, 2)
		h.box(-1, 42, -8, 2, 4, 11, gold, STEEL)
		h.box(-7, 39, -11, 14, 1, 3, gold, STEEL)
		-- giáp gáy xoè
		for i = 0, 2 do
			h.duo(6 + i, 36 - i * 2, -5, 3, 3, 9, if i % 2 == 0 then red else dark, FLAT)
			h.box(-7 - i, 36 - i * 2, 4 + i, 14 + i * 2, 3, 2, if i % 2 == 0 then red else dark, FLAT)
		end
		-- trăng lưỡi liềm trên trán
		h.box(-3, 42, -11, 6, 2, 1, gold, STEEL)
		h.duo(3, 43, -11, 3, 3, 1, gold, STEEL)
		h.duo(5, 45, -11, 3, 4, 1, gold, STEEL)
		h.duo(7, 48, -11, 2, 4, 1, hi(gold, 0.4), STEEL)
		h.duo(7, 52, -11, 1, 2, 1, WHITE, GLOW)
		h.box(-1, 44, -11, 2, 3, 1, pink, GLOW)
		-- áo choàng hoa anh đào
		local c = pen("Cape", 0, 28, 7)
		c.box(-9, 14, 7, 18, 15, 1, red, FLAT)
		c.box(-11, 4, 8, 22, 11, 1, red, FLAT)
		c.box(-11, 2, 8, 22, 2, 1, gold, FLAT)
		for _, s in { { -7, 20 }, { 3, 16 }, { -4, 9 }, { 6, 7 }, { -9, 5 } } do
			c.box(s[1], s[2] + 1, 9, 3, 1, 1, pink, FLAT)
			c.box(s[1] + 1, s[2], 9, 1, 3, 1, pink, FLAT)
		end
		-- vai giáp xếp tầng
		local a = pen("Arm", 11, 28, 0, true)
		for i = 0, 3 do
			a.box(9 + i, 28 - i * 3, -6, 6, 3, 12, if i % 2 == 0 then red else plate, STEEL)
			a.box(14 + i, 28 - i * 3, -6, 1, 1, 12, gold, STEEL)
		end
		a.box(9, 31, -5, 5, 1, 10, gold, STEEL)
		a.box(9, 17, -4, 5, 9, 7, dark, FLAT)
		a.drum(9, 11, -7, 6, 8, 9, red, METAL)
		a.box(9, 17, -7, 7, 1, 9, gold, STEEL)
		a.box(9, 10, -9, 5, 4, 5, dark, FLAT)
		-- katana dài dựng trước người
		local s = pen("ArmR", 11, 28, 0)
		s.box(11, 4, -10, 2, 11, 2, dark, FLAT)
		s.box(11, 6, -11, 1, 7, 1, cord, FLAT)
		s.box(9, 15, -12, 6, 1, 6, gold, STEEL)
		s.box(11, 16, -10, 2, 24, 2, steel, STEEL)
		s.box(12, 40, -10, 2, 6, 1, steel, STEEL)
		s.box(13, 46, -10, 1, 2, 1, WHITE, STEEL)
		s.box(10, 17, -10, 1, 25, 1, pink, GLOW)
		-- kiếm ngắn tay trái chĩa ra trước
		local l = pen("ArmL", -11, 28, 0)
		l.box(-13, 11, -12, 3, 2, 5, dark, FLAT)
		l.box(-14, 10, -13, 5, 4, 1, gold, STEEL)
		l.box(-12, 11, -27, 1, 3, 14, steel, STEEL)
		l.box(-12, 10, -26, 1, 1, 13, pink, GLOW)
		-- cành anh đào toả sau lưng thành hào quang
		local g = pen("Halo", 0, 30, 9)
		g.duo(4, 30, 9, 8, 2, 1, WOOD, FLAT)
		g.duo(11, 32, 9, 2, 7, 1, WOOD, FLAT)
		g.duo(12, 38, 9, 6, 2, 1, WOOD, FLAT)
		g.duo(6, 32, 9, 2, 13, 1, WOOD, FLAT)
		for i, q in { { 9, 38 }, { 16, 39 }, { 4, 44 }, { 12, 30 }, { 18, 34 } } do
			g.duo(q[1], q[2], 8, 5, 4, 3, if i % 2 == 0 then hi(pink, 0.4) else pink, FLAT)
			g.duo(q[1] + 1, q[2] + 3, 9, 3, 2, 2, rgb(255, 224, 236), FLAT)
		end
		-- cánh hoa bay quanh
		local o = pen("Orbit", 0, 18, 0)
		for i = 0, 5 do
			local q = i / 6 * math.pi * 2
			o.box(math.round(math.cos(q) * 19), 8 + i % 3 * 8, math.round(math.sin(q) * 19), 2, 1, 2, if i % 2 == 0 then pink else hi(pink, 0.5), FLAT)
		end
	end,
}

return Sakura
