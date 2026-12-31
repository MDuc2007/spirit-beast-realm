-- Thánh địa trên mây: Sky Sentry, Sky Templar, Sun Lion, Seraph Orb, Fallen Archon.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, METAL, STEEL = Brush.FLAT, Brush.GLOW, Brush.METAL, Brush.STEEL
local INK, WHITE = Brush.INK, Brush.WHITE
local hi, lo, clear = Brush.hi, Brush.lo, Brush.clear

local Sky = {}

-- Vệ binh trời: tượng cẩm thạch có cánh, mặt nạ một khe sáng, mũi thương thay chân
Sky.skysentry = {
	Size = 1.05, Height = 6.2,
	Parents = { Head = "Body", WingL = "Body", WingR = "Body", TipL = "WingL", TipR = "WingR", Tail = "Body", Halo = "Head" },
	Draw = function(pen, d)
		local white, gold, shade = d.A, d.B, lo(d.A, 0.18)
		local b = pen("Body", 0, 14, 0)
		b.drum(-5, 13, -4, 10, 8, 8, white, nil, 2)
		b.box(-4, 17, -5, 8, 3, 1, gold, STEEL)
		b.box(-1, 14, -5, 2, 6, 1, gold, STEEL)
		b.box(-1, 16, -6, 2, 2, 1, d.C, GLOW)
		b.drum(-4, 11, -3, 8, 2, 6, gold, STEEL)
		b.duo(4, 18, -4, 3, 4, 8, shade, FLAT)
		-- thân dưới thon thành mũi thương
		local t = pen("Tail", 0, 11, 0)
		t.drum(-3, 7, -3, 6, 4, 6, white)
		t.drum(-2, 4, -2, 4, 3, 4, shade, FLAT)
		t.box(-1, 1, -1, 2, 3, 2, gold, STEEL)
		t.box(-1, 0, -1, 1, 1, 1, d.C, GLOW)
		local h = pen("Head", 0, 21, 0)
		h.drum(-4, 21, -5, 8, 8, 8, white)
		h.box(-3, 24, -6, 6, 1, 1, INK, FLAT)
		h.box(-2, 24, -7, 4, 1, 1, d.C, GLOW)
		h.box(-1, 21, -6, 2, 3, 1, gold, STEEL)
		h.box(-4, 27, -6, 8, 1, 9, gold, STEEL)
		h.box(-1, 28, -5, 2, 3, 7, d.C, FLAT)
		local o = pen("Halo", 0, 31, 0)
		o.box(-4, 32, -4, 8, 1, 1, gold, GLOW)
		o.box(-4, 32, 3, 8, 1, 1, gold, GLOW)
		o.duo(4, 32, -3, 1, 1, 6, gold, GLOW)
		local w = pen("Wing", 5, 19, 2, true)
		w.box(5, 18, 1, 6, 3, 3, white, FLAT)
		w.box(5, 14, 2, 3, 5, 1, white, FLAT)
		w.box(8, 12, 2, 3, 7, 1, shade, FLAT)
		w.box(5, 21, 1, 6, 1, 3, gold, STEEL)
		local x = pen("Tip", 11, 20, 2, true)
		x.box(11, 19, 1, 6, 3, 3, white, FLAT)
		x.box(11, 11, 2, 3, 9, 1, white, FLAT)
		x.box(14, 13, 2, 3, 7, 1, shade, FLAT)
		x.box(17, 16, 2, 3, 6, 1, white, FLAT)
		x.box(11, 10, 2, 9, 1, 1, d.C, GLOW)
		x.box(20, 19, 2, 2, 3, 1, gold, FLAT)
	end,
}

-- Thánh kỵ sĩ: giáp trắng viền vàng, áo choàng xanh, kiếm ánh sáng, khiên mặt trời
Sky.templar = {
	Size = 1.1, Height = 8.2,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Cape = "Body" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local plate, blue, gold = d.A, d.B, rgb(246, 196, 84)
		local leg = pen("Leg", 3, 10, 0, true)
		leg.box(1, 0, -5, 5, 2, 8, gold, STEEL)
		leg.box(1, 2, -3, 5, 6, 6, plate, METAL)
		leg.box(2, 6, -4, 3, 3, 1, gold, STEEL)
		leg.box(1, 8, -2, 4, 3, 5, blue, FLAT)
		local b = pen("Body", 0, 11, 0)
		b.drum(-6, 9, -4, 12, 3, 8, gold, STEEL)
		b.box(-3, 3, -5, 6, 8, 1, blue, FLAT)
		b.box(-1, 4, -6, 2, 5, 1, d.C, GLOW)
		b.drum(-7, 12, -5, 14, 9, 9, plate, METAL, 2)
		b.box(-1, 13, -6, 2, 7, 1, gold, STEEL)
		b.box(-3, 16, -6, 6, 2, 1, gold, STEEL)
		b.box(-1, 16, -7, 2, 2, 1, d.C, GLOW)
		b.drum(-5, 20, -4, 10, 2, 8, gold, STEEL)
		local h = pen("Head", 0, 22, 0)
		h.drum(-5, 21, -5, 10, 10, 10, plate, METAL)
		h.box(-4, 26, -6, 8, 1, 1, INK, FLAT)
		h.box(-1, 22, -6, 2, 8, 1, gold, STEEL)
		h.duo(1, 26, -7, 3, 1, 1, d.C, GLOW)
		h.duo(2, 23, -6, 1, 1, 1, INK, FLAT)
		h.box(-5, 30, -5, 10, 1, 10, gold, STEEL)
		h.duo(5, 27, -2, 1, 4, 4, gold, STEEL)
		h.duo(6, 28, 0, 1, 5, 4, WHITE, FLAT)
		h.duo(6, 32, 2, 1, 3, 3, WHITE, FLAT)
		h.box(-1, 31, -4, 2, 4, 9, blue, FLAT)
		h.box(-1, 28, 5, 2, 6, 3, blue, FLAT)
		local c = pen("Cape", 0, 20, 5)
		c.box(-7, 6, 5, 14, 14, 1, blue, FLAT)
		c.box(-8, 2, 6, 16, 5, 1, lo(blue, 0.15), FLAT)
		c.box(-8, 1, 6, 16, 1, 1, gold, FLAT)
		c.box(-1, 9, 6, 2, 8, 1, gold, FLAT)
		c.box(-3, 13, 6, 6, 2, 1, gold, FLAT)
		local a = pen("Arm", 9, 20, 0, true)
		a.drum(6, 17, -5, 7, 6, 10, plate, METAL)
		a.box(6, 16, -5, 7, 1, 10, gold, STEEL)
		a.box(8, 23, -3, 4, 1, 6, gold, STEEL)
		a.box(7, 12, -2, 4, 4, 5, blue, FLAT)
		a.box(7, 7, -4, 5, 6, 6, plate, METAL)
		local s = pen("ArmR", 9, 20, 0)
		s.box(8, 3, -8, 2, 8, 2, blue, FLAT)
		s.box(7, 1, -8, 4, 2, 2, gold, STEEL)
		s.box(4, 11, -8, 10, 2, 2, gold, STEEL)
		s.box(7, 13, -8, 4, 18, 2, d.C, GLOW)
		s.box(8, 13, -9, 2, 20, 1, WHITE, GLOW)
		s.box(8, 31, -8, 2, 3, 2, d.C, GLOW)
		-- khiên tròn mặt trời
		local k = pen("ArmL", -9, 20, 0)
		k.box(-15, 7, -9, 10, 10, 2, plate, METAL)
		k.box(-14, 5, -9, 8, 14, 2, plate, METAL)
		k.box(-13, 9, -10, 6, 6, 1, gold, STEEL)
		k.box(-12, 10, -11, 4, 4, 1, d.C, GLOW)
		for _, q in { { -11, 16, 2, 2 }, { -11, 6, 2, 2 }, { -15, 11, 2, 2 }, { -7, 11, 2, 2 } } do
			k.box(q[1], q[2], -10, q[3], q[4], 1, gold, STEEL)
		end
	end,
}

-- Sư tử mặt trời: bờm tia nắng, giáp vai vàng, cánh nhỏ, đuôi lửa
Sky.sunlion = {
	Size = 1.1, Height = 5.8,
	Parents = { Head = "Body", Jaw = "Head", EarL = "Head", EarR = "Head", Tail = "Body", WingL = "Body", WingR = "Body", Halo = "Head" },
	Draw = function(pen, d)
		local fur, mane, light = d.A, d.B, d.C
		local gold = rgb(255, 206, 92)
		local b = pen("Body", 0, 10, 0)
		b.pipe(-6, 7, -6, 12, 10, 8, fur, nil, 2)
		b.pipe(-5, 8, 2, 10, 8, 8, fur, nil, 2)
		b.box(-4, 6, -5, 8, 1, 13, WHITE, FLAT)
		b.duo(6, 11, -5, 1, 5, 6, gold, STEEL)
		b.duo(7, 13, -3, 1, 2, 2, light, GLOW)
		b.box(-4, 16, 1, 8, 1, 7, mane, FLAT)
		-- bờm: hai vòng khối rồi các tia
		local h = pen("Head", 0, 14, -6)
		h.drum(-7, 9, -9, 14, 14, 5, mane, nil, 3)
		h.drum(-8, 11, -7, 16, 10, 5, lo(mane, 0.12), FLAT, 2)
		h.pipe(-4, 11, -14, 8, 9, 6, fur, nil, 1)
		h.box(-3, 11, -18, 6, 5, 5, WHITE)
		h.box(-1, 15, -19, 3, 1, 2, rgb(180, 96, 70), FLAT)
		h.duo(2, 17, -15, 2, 2, 1, INK, FLAT)
		h.duo(2, 17, -16, 2, 1, 1, rgb(110, 210, 255), GLOW)
		h.duo(1, 19, -15, 3, 1, 1, mane, FLAT)
		h.box(-1, 19, -16, 2, 2, 1, light, GLOW)
		local o = pen("Halo", 0, 16, -5)
		o.box(-1, 23, -7, 2, 5, 2, light, GLOW)
		o.duo(5, 21, -7, 3, 4, 2, gold, GLOW)
		o.duo(8, 15, -7, 5, 2, 2, light, GLOW)
		o.duo(7, 9, -7, 3, 3, 2, gold, GLOW)
		local j = pen("Jaw", 0, 11, -13)
		j.box(-2, 9, -17, 4, 2, 5, WHITE, FLAT)
		j.duo(1, 11, -17, 1, 1, 1, WHITE, FLAT)
		pen("Ear", 5, 20, -8, true).box(4, 20, -10, 3, 3, 2, fur, FLAT)
		local f = pen("FrontLeg", 4, 10, -3, true)
		f.box(2, 4, -5, 5, 7, 5, fur)
		f.box(3, 2, -4, 3, 3, 3, fur, FLAT)
		f.box(2, 0, -6, 5, 3, 6, gold, STEEL)
		local g = pen("BackLeg", 4, 10, 7, true)
		g.box(2, 5, 5, 4, 8, 6, fur)
		g.box(3, 2, 8, 3, 4, 3, lo(fur, 0.12), FLAT)
		g.box(2, 0, 6, 5, 2, 5, gold, STEEL)
		local t = pen("Tail", 0, 14, 10)
		t.box(-1, 13, 10, 2, 2, 6, fur, FLAT)
		t.box(-1, 14, 15, 2, 5, 2, fur, FLAT)
		t.box(-2, 18, 14, 4, 5, 4, mane, FLAT)
		t.box(-1, 22, 15, 2, 3, 2, light, GLOW)
		local w = pen("Wing", 6, 16, 0, true)
		w.box(6, 16, -2, 5, 2, 5, WHITE, FLAT)
		w.box(6, 15, 3, 5, 1, 3, light, FLAT)
		w.box(11, 17, -2, 4, 2, 5, WHITE, FLAT)
		w.box(11, 16, 3, 3, 1, 4, gold, FLAT)
		w.box(15, 18, -2, 3, 1, 3, light, FLAT)
	end,
}

-- Thiên nhãn: cầu mắt trong các vòng vàng lồng nhau, sáu cánh
Sky.seraphorb = {
	Size = 1.05, Height = 6.4,
	Parents = { Iris = "Body", Lid = "Body", WingL = "Body", WingR = "Body", Halo = "Body", Orbit = "Body", Tail = "Body" },
	Draw = function(pen, d)
		local white, gold, blue = d.A, d.B, d.C
		local b = pen("Body", 0, 17, 0)
		b.drum(-5, 11, -5, 10, 2, 10, lo(white, 0.12), FLAT, 2)
		b.drum(-6, 13, -6, 12, 9, 12, white, nil, 3)
		b.drum(-5, 22, -5, 10, 2, 10, white, FLAT, 2)
		b.drum(-7, 16, -5, 14, 2, 12, gold, STEEL, 3)
		b.box(-5, 11, -7, 10, 2, 4, gold, STEEL)
		local i = pen("Iris", 0, 17, 0)
		i.box(-3, 14, -7, 6, 7, 1, blue, GLOW)
		i.box(-4, 15, -7, 8, 5, 1, blue, GLOW)
		i.box(-2, 15, -8, 4, 5, 1, rgb(48, 96, 206), FLAT)
		i.box(-1, 15, -9, 2, 5, 1, INK, FLAT)
		i.box(-2, 19, -10, 2, 2, 1, WHITE, GLOW)
		local l = pen("Lid", 0, 19, -1)
		l.box(-5, 22, -8, 10, 2, 7, gold, STEEL)
		l.duo(5, 20, -7, 1, 3, 6, gold, STEEL)
		l.box(-1, 24, -8, 2, 4, 2, blue, GLOW)
		-- sáu cánh: hai lên, hai ngang, hai xuống
		local w = pen("Wing", 6, 17, 2, true)
		w.box(6, 16, 2, 7, 3, 2, white, FLAT)
		w.box(13, 16, 2, 5, 2, 2, lo(white, 0.08), FLAT)
		w.box(18, 17, 2, 2, 1, 1, gold, FLAT)
		w.box(6, 14, 3, 6, 2, 1, gold, FLAT)
		w.box(5, 21, 2, 4, 3, 2, white, FLAT)
		w.box(8, 23, 2, 4, 4, 2, white, FLAT)
		w.box(11, 26, 2, 3, 4, 1, lo(white, 0.08), FLAT)
		w.box(5, 10, 2, 4, 3, 2, white, FLAT)
		w.box(8, 7, 2, 4, 4, 2, white, FLAT)
		w.box(11, 4, 2, 3, 4, 1, lo(white, 0.08), FLAT)
		local h = pen("Halo", 0, 30, 0)
		h.box(-4, 30, -4, 8, 1, 1, gold, GLOW)
		h.box(-4, 30, 3, 8, 1, 1, gold, GLOW)
		h.duo(4, 30, -3, 1, 1, 6, gold, GLOW)
		-- vòng mắt nhỏ quay quanh
		local o = pen("Orbit", 0, 17, 0)
		for k = 0, 7 do
			local g = k / 8 * math.pi * 2
			local x, z = math.round(math.cos(g) * 14), math.round(math.sin(g) * 14)
			o.box(x - 1, 13, z - 1, 3, 2, 3, gold, STEEL)
			if k % 2 == 0 then
				o.box(x, 15, z, 1, 1, 1, blue, GLOW)
			end
		end
		local t = pen("Tail", 0, 11, 0)
		t.box(-1, 6, -1, 2, 5, 2, gold, STEEL)
		t.box(-1, 3, -1, 2, 3, 2, blue, GLOW)
	end,
}

-- Trùm: Tổng thần sa ngã. Bốn cánh (hai trắng, hai cháy sém), hào quang vỡ, xích gãy, thương mặt trời, áo tan thành ánh sáng
Sky.archon = {
	Size = 1, Height = 10.4,
	Parents = {
		Head = "Body", ArmL = "Body", ArmR = "Body", WingL = "Body", WingR = "Body", TipL = "WingL", TipR = "WingR", Halo = "Body", Orbit = "Body", Tail = "Body", TailB = "Body", Skirt = "Body",
	},
	Moves = { Float = true, Staff = true },
	Draw = function(pen, d)
		local white, gold, light = d.A, d.B, d.C
		local shade, ash, ember = lo(d.A, 0.16), rgb(74, 62, 88), rgb(255, 132, 70)
		local skin = rgb(250, 232, 214)
		local b = pen("Body", 0, 20, 0)
		b.drum(-6, 17, -4, 12, 4, 9, gold, STEEL, 2)
		b.drum(-8, 21, -5, 16, 10, 11, white, METAL, 2)
		b.duo(1, 25, -6, 6, 4, 1, hi(gold, 0.3), STEEL)
		b.duo(1, 21, -6, 4, 3, 1, shade, STEEL)
		b.box(-2, 23, -7, 4, 5, 2, gold, STEEL)
		b.box(-1, 24, -8, 2, 3, 1, light, GLOW)
		-- vết nứt sa ngã trên ngực
		b.box(4, 22, -7, 1, 3, 1, ember, GLOW)
		b.box(5, 24, -7, 1, 4, 1, ember, GLOW)
		b.box(6, 27, -7, 1, 2, 1, ember, GLOW)
		b.drum(-5, 31, -4, 10, 2, 8, gold, STEEL)
		-- váy giáp, dải áo sáng
		local k = pen("Skirt", 0, 18, 0)
		k.drum(-8, 13, -6, 16, 5, 13, white, nil, 3)
		k.box(-3, 5, -8, 6, 13, 2, gold, FLAT)
		k.box(-2, 6, -9, 4, 10, 1, white, FLAT)
		k.box(-1, 9, -10, 2, 4, 1, light, GLOW)
		k.duo(5, 8, -7, 4, 8, 2, shade, FLAT)
		k.duo(5, 8, -8, 4, 1, 1, gold, STEEL)
		local t, u = pen("Tail", 0, 13, -1), pen("TailB", 0, 13, 3)
		for i, s in { { -8, -5 }, { 5, -5 }, { -8, 1 }, { 5, 1 }, { -4, 5 }, { 1, 5 } } do
			local q = if i % 2 == 1 then t else u
			q.box(s[1], 6, s[2], 3, 8, 3, if i % 3 == 0 then shade else white, FLAT)
			q.box(s[1], 2, s[2], 2, 4, 2, light, clear(0.25))
			q.box(s[1] + 1, 0, s[2], 1, 2, 1, gold, GLOW)
		end
		-- đầu: mũ có cánh, khăn che mắt, tóc dài
		local h = pen("Head", 0, 32, -1)
		h.drum(-4, 32, -6, 8, 9, 8, skin)
		h.box(-4, 36, -7, 8, 2, 1, INK, FLAT)
		h.duo(1, 36, -8, 2, 1, 1, light, GLOW)
		h.box(3, 33, -7, 1, 3, 1, ember, GLOW)
		h.box(-2, 34, -7, 4, 1, 1, rgb(206, 140, 130), FLAT)
		h.drum(-5, 39, -7, 10, 3, 10, gold, STEEL)
		h.box(-1, 38, -9, 2, 6, 2, light, GLOW)
		h.duo(5, 37, -4, 1, 4, 4, gold, STEEL)
		h.duo(6, 39, -2, 1, 5, 4, white, FLAT)
		h.duo(6, 43, 1, 1, 4, 3, white, FLAT)
		h.box(-5, 26, 2, 10, 15, 3, rgb(255, 238, 190), FLAT)
		h.duo(4, 28, -4, 1, 9, 6, rgb(255, 238, 190), FLAT)
		h.box(-3, 22, 4, 6, 5, 1, rgb(240, 214, 150), FLAT)
		-- hào quang vỡ một góc
		local o = pen("Halo", 0, 40, 6)
		for i = 0, 13 do
			if i ~= 2 and i ~= 3 then
				local g = i / 14 * math.pi * 2
				local x, y = math.round(math.cos(g) * 14), 40 + math.round(math.sin(g) * 14)
				o.box(x - 2, y - 2, 6, 4, 4, 1, if i % 2 == 0 then gold else light, if i % 2 == 0 then STEEL else GLOW)
				if i % 2 == 0 then
					o.box(math.round(math.cos(g) * 18) - 1, 40 + math.round(math.sin(g) * 18) - 1, 6, 2, 2, 1, light, GLOW)
				end
			end
		end
		o.box(12, 53, 6, 3, 2, 1, ember, GLOW)
		-- tay: vai cánh, găng vàng, xích gãy
		local a = pen("Arm", 11, 29, 0, true)
		a.drum(8, 26, -6, 8, 7, 12, white, METAL, 2)
		a.box(8, 25, -6, 9, 1, 12, gold, STEEL)
		a.box(13, 31, -4, 3, 5, 3, gold, STEEL)
		a.box(15, 34, -3, 2, 4, 2, light, GLOW)
		a.box(10, 19, -3, 5, 7, 6, skin, FLAT)
		a.drum(9, 12, -6, 7, 8, 9, gold, METAL)
		a.box(10, 14, -7, 4, 3, 1, light, GLOW)
		a.box(10, 10, -9, 5, 4, 5, white, FLAT)
		a.box(9, 11, -2, 7, 2, 5, ash, STEEL)
		a.box(12, 7, 1, 2, 4, 1, ash, STEEL)
		a.box(12, 4, 0, 2, 3, 2, ash, STEEL)
		-- thương mặt trời
		local s = pen("ArmR", 11, 29, 0)
		s.box(12, 0, -10, 2, 34, 2, gold, STEEL)
		s.box(9, 33, -10, 8, 2, 2, gold, STEEL)
		s.box(11, 35, -10, 4, 9, 2, light, GLOW)
		s.box(12, 44, -10, 2, 5, 2, WHITE, GLOW)
		s.box(8, 35, -10, 2, 5, 2, gold, STEEL)
		s.box(16, 35, -10, 2, 5, 2, gold, STEEL)
		s.box(12, 36, -11, 2, 6, 1, WHITE, GLOW)
		local l = pen("ArmL", -11, 29, 0)
		l.box(-15, 14, -14, 5, 5, 5, light, GLOW)
		l.box(-14, 13, -13, 3, 7, 3, WHITE, GLOW)
		-- cánh trên trắng vàng, cánh dưới cháy sém
		local w = pen("Wing", 6, 27, 6, true)
		w.box(5, 26, 6, 9, 5, 3, white, FLAT)
		w.box(5, 31, 6, 9, 1, 3, gold, STEEL)
		for i, q in { { 5, 17 }, { 8, 15 }, { 11, 14 } } do
			w.box(q[1], q[2] + 3, 7, 3, 26 - q[2] - 2, 1, if i % 2 == 0 then shade else white, FLAT)
			w.box(q[1], q[2], 7, 3, 3, 1, gold, FLAT)
		end
		w.box(5, 13, 9, 6, 3, 2, ash, FLAT)
		w.box(10, 9, 9, 5, 5, 2, ash, FLAT)
		w.box(14, 5, 9, 4, 5, 1, lo(ash, 0.3), FLAT)
		w.box(10, 8, 10, 5, 1, 1, ember, GLOW)
		w.box(14, 4, 9, 4, 1, 1, ember, GLOW)
		local x = pen("Tip", 14, 30, 6, true)
		x.box(14, 28, 6, 8, 5, 3, white, FLAT)
		x.box(21, 32, 6, 6, 5, 2, white, FLAT)
		x.box(26, 36, 6, 3, 5, 2, gold, STEEL)
		x.box(14, 33, 6, 7, 1, 3, gold, STEEL)
		for i, q in { { 14, 13, 15 }, { 17, 14, 15 }, { 20, 17, 15 }, { 23, 21, 13 }, { 26, 26, 11 } } do
			x.box(q[1], q[2] + 3, 7, 3, q[3] - 3, 1, if i % 2 == 0 then shade else white, FLAT)
			x.box(q[1], q[2], 7, 3, 3, 1, if i % 2 == 0 then light else gold, if i % 2 == 0 then GLOW else FLAT)
		end
		-- mảnh hào quang và lông vũ trôi
		local r = pen("Orbit", 0, 18, 0)
		for i = 0, 4 do
			local g = i / 5 * math.pi * 2
			local px, pz = math.round(math.cos(g) * 20), math.round(math.sin(g) * 20)
			r.box(px - 1, 8 + i % 3 * 6, pz, 2, 5, 1, if i % 2 == 0 then white else gold, FLAT)
			r.box(px, 7 + i % 3 * 6, pz, 1, 7, 1, light, GLOW)
		end
	end,
}

return Sky
