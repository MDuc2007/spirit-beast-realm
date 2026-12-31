-- Hoả Diệm Sơn: Fire Bat, Magma Golem, Fire Demon, Cerberus, Demon Dragon.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, STEEL = Brush.FLAT, Brush.GLOW, Brush.STEEL
local INK, WHITE, GOLD = Brush.INK, Brush.WHITE, Brush.GOLD
local hi, lo = Brush.hi, Brush.lo
local BONE = rgb(240, 222, 184)

local Volcano = {}

-- Dơi lửa: cầu lông tai to, cánh màng rách viền than hồng
Volcano.firebat = {
	Size = 1, Height = 5.9,
	Parents = { Head = "Body", EarL = "Head", EarR = "Head", WingL = "Body", WingR = "Body", TipL = "WingL", TipR = "WingR", Tail = "Body" },
	Draw = function(pen, d)
		local ember, dark = lo(d.B, 0.18), lo(d.A, 0.35)
		local b = pen("Body", 0, 13, 0)
		b.drum(-4, 9, -3, 8, 7, 7, d.A)
		b.box(-3, 9, -4, 6, 5, 2, d.B, FLAT)
		b.box(-2, 8, -4, 4, 1, 2, d.C, FLAT)
		b.duo(1, 6, -1, 2, 3, 2, dark, FLAT)
		b.duo(1, 5, -2, 1, 1, 3, BONE, FLAT)
		local h = pen("Head", 0, 15, -2)
		h.drum(-5, 13, -8, 10, 8, 8, hi(d.A, 0.08))
		h.duo(1, 16, -9, 3, 3, 1, d.C, GLOW)
		h.duo(1, 16, -9, 1, 2, 1, INK, FLAT)
		h.box(-3, 18, -9, 1, 1, 1, WHITE, GLOW)
		h.box(2, 18, -9, 1, 1, 1, WHITE, GLOW)
		h.duo(1, 19, -9, 4, 1, 2, dark, FLAT)
		h.box(-2, 14, -10, 4, 2, 2, d.B, FLAT)
		h.duo(1, 15, -10, 1, 1, 1, dark, FLAT)
		h.box(-3, 13, -9, 6, 1, 1, INK, FLAT)
		h.duo(2, 12, -9, 1, 2, 1, WHITE, FLAT)
		h.box(-2, 21, -5, 4, 2, 3, d.B, FLAT)
		h.box(-1, 23, -5, 2, 2, 2, d.C, GLOW)
		local e = pen("Ear", 4, 20, -4, true)
		e.box(2, 20, -6, 4, 4, 2, d.A, FLAT)
		e.box(3, 24, -6, 3, 3, 2, d.A, FLAT)
		e.box(5, 27, -6, 1, 2, 1, dark, FLAT)
		e.box(3, 21, -6, 2, 3, 1, d.B, FLAT)
		e.box(4, 24, -6, 1, 2, 1, d.B, FLAT)
		local t = pen("Tail", 0, 10, 4)
		t.box(-1, 9, 4, 2, 2, 3, dark, FLAT)
		t.box(-2, 9, 7, 4, 3, 2, d.B, FLAT)
		t.box(-1, 12, 7, 2, 2, 2, d.C, GLOW)
		-- cánh: khúc trong, rồi đầu cánh gập riêng
		local w = pen("Wing", 4, 15, 1, true)
		w.box(4, 15, 0, 3, 2, 2, dark, FLAT)
		w.box(6, 17, 0, 3, 2, 2, dark, FLAT)
		w.box(8, 19, 0, 2, 3, 2, dark, FLAT)
		w.box(9, 22, 0, 1, 2, 1, BONE, FLAT)
		w.box(4, 12, 1, 3, 3, 1, ember, FLAT)
		w.box(4, 10, 2, 3, 2, 1, d.B, FLAT)
		w.box(7, 12, 1, 3, 6, 1, ember, FLAT)
		w.box(7, 9, 2, 3, 3, 1, d.B, FLAT)
		w.box(7, 8, 2, 1, 1, 1, d.C, FLAT)
		w.box(9, 8, 1, 1, 12, 1, dark, FLAT)
		local x = pen("Tip", 10, 20, 1, true)
		x.box(10, 20, 0, 5, 1, 1, dark, FLAT)
		x.box(15, 19, 0, 2, 1, 1, dark, FLAT)
		x.box(17, 17, 0, 1, 2, 1, dark, FLAT)
		x.box(10, 13, 1, 3, 7, 1, ember, FLAT)
		x.box(10, 10, 2, 3, 3, 1, d.B, FLAT)
		x.box(13, 12, 1, 1, 8, 1, dark, FLAT)
		x.box(14, 14, 1, 3, 5, 1, ember, FLAT)
		x.box(14, 12, 2, 3, 2, 1, d.B, FLAT)
		x.box(10, 9, 2, 1, 1, 1, d.C, FLAT)
		x.box(16, 11, 2, 1, 1, 1, d.C, FLAT)
	end,
}

-- Golem dung nham: miệng núi lửa trên lưng, nứt đỏ khắp người, nắm đấm phải khổng lồ
Volcano.magmagolem = {
	Size = 1.15, Height = 8.4,
	Parents = { Head = "Body", Jaw = "Head", ArmL = "Body", ArmR = "Body", Flame = "Body" },
	Draw = function(pen, d)
		local crust, ash, lava = d.A, rgb(104, 88, 96), rgb(238, 76, 24)
		local leg = pen("Leg", 5, 8, 0, true)
		leg.drum(2, 0, -5, 8, 4, 9, crust, FLAT)
		leg.box(3, 4, -4, 6, 5, 7, lo(crust, 0.2), FLAT)
		leg.box(5, 1, -6, 1, 5, 2, lava, GLOW)
		leg.box(7, 0, -6, 2, 2, 2, ash, FLAT)
		local b = pen("Body", 0, 10, 0)
		b.drum(-8, 8, -5, 16, 7, 11, crust, FLAT, 2)
		b.drum(-11, 15, -6, 22, 9, 14, hi(crust, 0.05), nil, 3)
		b.box(-9, 23, -5, 8, 2, 9, ash, FLAT)
		b.box(2, 23, -4, 7, 2, 8, ash, FLAT)
		b.art({
			"b.......b.",
			".bb...bb..",
			"...bcb....",
			"..bcccb...",
			"...ccc.bb.",
			"..b.b....b",
			".b...b....",
		}, { b = { lava, GLOW }, c = { d.C, GLOW } }, -5, 8, -6)
		b.duo(11, 16, -1, 1, 5, 1, lava, GLOW)
		b.box(-5, 10, 6, 1, 8, 2, lava, GLOW)
		b.box(-4, 13, 7, 4, 1, 1, lava, GLOW)
		-- miệng núi lửa
		b.drum(-7, 24, -1, 14, 3, 11, crust, FLAT, 2)
		b.drum(-5, 27, 0, 10, 3, 9, ash, FLAT, 2)
		b.box(-3, 29, 2, 6, 2, 5, d.C, GLOW)
		b.box(1, 25, -2, 2, 5, 2, lava, GLOW)
		b.box(-5, 24, 8, 2, 5, 2, lava, GLOW)
		local f = pen("Flame", 0, 31, 4)
		f.box(-2, 31, 3, 3, 2, 3, d.B, GLOW)
		f.box(1, 33, 5, 1, 1, 1, d.C, GLOW)
		f.box(-3, 34, 3, 2, 2, 2, ash, FLAT)
		-- đầu thấp, hàm đá
		local h = pen("Head", 0, 20, -6)
		h.drum(-6, 17, -13, 12, 7, 8, hi(crust, 0.12))
		h.box(-7, 22, -14, 14, 2, 5, ash, FLAT)
		h.duo(1, 19, -13, 4, 3, 1, INK, FLAT)
		h.duo(2, 19, -13, 3, 2, 1, d.C, GLOW)
		h.box(-1, 18, -14, 2, 4, 2, crust, FLAT)
		h.duo(5, 24, -12, 3, 3, 3, crust, FLAT)
		h.duo(6, 27, -11, 2, 2, 2, lava, FLAT)
		h.box(-5, 16, -13, 10, 1, 6, d.B, GLOW)
		local j = pen("Jaw", 0, 16, -7)
		j.box(-6, 13, -14, 12, 3, 8, crust)
		j.duo(1, 16, -14, 2, 1, 1, ash, FLAT)
		j.duo(4, 16, -14, 2, 2, 1, ash, FLAT)
		-- tay phải to gấp đôi
		local r = pen("ArmR", 13, 21, 0)
		r.drum(10, 17, -6, 9, 8, 11, crust, nil, 2)
		r.box(12, 25, -3, 3, 4, 3, ash, FLAT)
		r.box(15, 24, 0, 3, 3, 3, ash, FLAT)
		r.box(12, 12, -3, 5, 5, 6, lava, FLAT)
		r.drum(10, 2, -8, 11, 10, 12, crust, nil, 2)
		r.box(12, 8, -9, 7, 1, 1, lava, GLOW)
		r.box(15, 4, -9, 1, 4, 1, lava, GLOW)
		r.box(20, 5, -5, 2, 1, 5, lava, GLOW)
		r.box(11, 0, -9, 3, 5, 5, ash, FLAT)
		r.box(17, 0, -9, 3, 5, 5, ash, FLAT)
		local l = pen("ArmL", -13, 21, 0)
		l.drum(-18, 18, -5, 8, 7, 9, crust, FLAT, 2)
		l.box(-15, 25, -2, 3, 3, 3, ash, FLAT)
		l.box(-16, 13, -2, 4, 5, 5, lava, FLAT)
		l.drum(-18, 5, -6, 8, 8, 9, crust, FLAT, 2)
		l.box(-15, 7, -7, 1, 4, 1, lava, GLOW)
		l.box(-17, 2, -7, 3, 4, 4, ash, FLAT)
		l.box(-13, 2, -7, 3, 4, 4, ash, FLAT)
	end,
}

-- Quỷ lửa: chân dê, sừng cong, cánh nhỏ, đuôi mũi mác, đinh ba
Volcano.demon = {
	Size = 1.05, Height = 8,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", WingL = "Body", WingR = "Body", Tail = "Body", Flame = "Head" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local fur, skin, horn = d.B, d.A, rgb(66, 40, 58)
		local leg = pen("Leg", 3, 11, 0, true)
		leg.box(1, 6, -3, 5, 6, 6, fur)
		leg.box(2, 2, 0, 3, 5, 3, lo(fur, 0.2), FLAT)
		leg.box(1, 3, 2, 5, 3, 2, fur, FLAT)
		leg.box(1, 0, -3, 4, 2, 5, INK, FLAT)
		local b = pen("Body", 0, 12, 0)
		b.drum(-4, 11, -3, 8, 5, 6, skin)
		b.drum(-6, 16, -4, 12, 7, 8, skin)
		b.duo(1, 18, -5, 4, 3, 1, hi(skin, 0.16), FLAT)
		b.box(-1, 16, -5, 2, 5, 1, d.C, GLOW)
		b.duo(1, 16, -5, 2, 1, 1, d.C, GLOW)
		b.duo(4, 21, -5, 1, 1, 1, d.C, GLOW)
		b.drum(-5, 10, -4, 10, 2, 8, horn, FLAT)
		b.box(-2, 9, -5, 4, 3, 1, BONE, FLAT)
		b.duo(1, 10, -5, 1, 1, 1, INK, FLAT)
		b.box(-2, 4, -4, 4, 5, 1, rgb(120, 24, 40), FLAT)
		b.box(-1, 2, -4, 2, 2, 1, rgb(120, 24, 40), FLAT)
		b.box(-1, 19, 4, 2, 2, 1, d.C, GLOW)
		local h = pen("Head", 0, 23, 0)
		h.drum(-5, 23, -5, 10, 8, 9, skin)
		h.duo(1, 26, -6, 3, 2, 1, d.C, GLOW)
		h.duo(1, 26, -6, 1, 1, 1, INK, FLAT)
		h.duo(1, 28, -6, 2, 1, 2, horn, FLAT)
		h.duo(3, 29, -6, 2, 1, 2, horn, FLAT)
		h.box(-4, 24, -5, 8, 1, 1, INK, FLAT)
		h.duo(2, 24, -6, 1, 1, 1, WHITE, FLAT)
		h.duo(3, 25, -6, 1, 1, 1, WHITE, FLAT)
		h.box(-1, 20, -6, 2, 3, 2, horn, FLAT)
		h.duo(5, 26, -2, 2, 2, 2, skin, FLAT)
		h.duo(7, 27, -1, 2, 2, 1, skin, FLAT)
		-- sừng
		h.duo(3, 31, -4, 3, 2, 3, horn, FLAT)
		h.duo(5, 32, -4, 3, 3, 3, horn, FLAT)
		h.duo(6, 35, -4, 2, 3, 2, hi(horn, 0.25), FLAT)
		h.duo(5, 38, -4, 2, 2, 1, BONE, FLAT)
		local f = pen("Flame", 0, 31, 0)
		f.box(-3, 31, -3, 6, 2, 5, d.C:Lerp(rgb(255, 90, 30), 0.7), FLAT)
		f.box(-2, 33, -2, 3, 2, 3, d.C:Lerp(rgb(255, 90, 30), 0.35), GLOW)
		f.box(-1, 35, -1, 1, 2, 1, d.C, GLOW)
		-- cánh màng nhỏ
		local w = pen("Wing", 2, 20, 5, true)
		w.box(2, 20, 4, 4, 2, 1, horn, FLAT)
		w.box(5, 22, 4, 4, 2, 1, horn, FLAT)
		w.box(8, 24, 4, 5, 2, 1, horn, FLAT)
		w.box(9, 26, 4, 1, 2, 1, BONE, FLAT)
		w.box(3, 17, 5, 3, 4, 1, rgb(150, 30, 40), FLAT)
		w.box(6, 15, 5, 3, 7, 1, rgb(150, 30, 40), FLAT)
		w.box(9, 17, 5, 2, 7, 1, rgb(196, 58, 40), FLAT)
		w.box(11, 19, 5, 2, 5, 1, rgb(196, 58, 40), FLAT)
		-- đuôi mũi mác
		local t = pen("Tail", 0, 11, 3)
		t.box(-1, 10, 3, 2, 2, 3, skin, FLAT)
		t.box(-1, 7, 5, 2, 4, 2, skin, FLAT)
		t.box(-1, 5, 6, 2, 2, 5, skin, FLAT)
		t.box(-1, 6, 10, 2, 6, 2, skin, FLAT)
		t.box(-2, 12, 10, 4, 2, 2, horn, FLAT)
		t.box(-1, 14, 10, 2, 2, 2, horn, FLAT)
		-- tay
		local a = pen("Arm", 8, 22, 0, true)
		a.box(6, 16, -2, 5, 7, 5, skin)
		a.box(7, 23, -1, 3, 2, 3, horn, FLAT)
		a.box(8, 25, 0, 1, 1, 1, horn, FLAT)
		a.box(6, 11, -3, 5, 5, 6, horn, FLAT)
		a.box(6, 14, -4, 5, 1, 8, GOLD, STEEL)
		a.box(6, 8, -5, 5, 3, 6, skin, FLAT)
		a.box(6, 7, -6, 1, 2, 2, INK, FLAT)
		a.box(10, 7, -6, 1, 2, 2, INK, FLAT)
		-- đinh ba dựng đứng trong tay phải
		local r = pen("ArmR", 8, 22, 0)
		local iron = rgb(92, 78, 104)
		r.box(8, 0, -7, 1, 27, 2, iron, STEEL)
		r.box(7, 26, -7, 3, 2, 2, GOLD, STEEL)
		r.box(4, 28, -7, 9, 2, 2, iron, STEEL)
		r.box(4, 30, -7, 2, 4, 2, iron, STEEL)
		r.box(11, 30, -7, 2, 4, 2, iron, STEEL)
		r.box(8, 30, -7, 1, 6, 2, iron, STEEL)
		r.box(4, 34, -7, 1, 2, 1, d.C, GLOW)
		r.box(12, 34, -7, 1, 2, 1, d.C, GLOW)
		r.box(8, 36, -7, 1, 2, 1, d.C, GLOW)
	end,
}

-- Cerberus: ba đầu, bờm lửa, vòng gai, đuôi rắn
Volcano.hellhound = {
	Size = 1.05, Height = 5.6,
	Parents = {
		Head = "Body", HeadL = "Body", HeadR = "Body", Jaw = "Head", JawL = "HeadL", JawR = "HeadR", Tail = "Body",
	},
	Draw = function(pen, d)
		local hide, pale, fire = d.A, hi(d.A, 0.2), d.B
		local iron = rgb(120, 112, 134)
		local b = pen("Body", 0, 11, 0)
		b.pipe(-7, 6, -5, 14, 11, 8, hide, nil, 2)
		b.pipe(-5, 7, 3, 10, 8, 8, hide, FLAT, 2)
		b.box(-4, 15, 3, 8, 1, 7, lo(hide, 0.3), FLAT)
		b.duo(7, 9, -2, 1, 1, 4, fire, GLOW)
		b.duo(7, 12, -3, 1, 1, 3, fire, GLOW)
		b.duo(5, 10, 5, 1, 1, 4, fire, GLOW)
		-- bờm lửa
		b.box(-8, 15, -5, 16, 4, 6, lo(fire, 0.2), FLAT)
		for i, s in { { -7, 3 }, { -3, 5 }, { 1, 5 }, { 5, 3 } } do
			b.box(s[1], 19, -4 + i % 2, 3, s[2] - 1, 3, fire, FLAT)
			b.box(s[1] + 1, 18 + s[2], -3 + i % 2, 1, 2, 1, d.C, GLOW)
		end
		b.box(-1, 16, 3, 2, 3, 2, fire, FLAT)
		b.box(-1, 16, 7, 2, 2, 2, fire, FLAT)
		-- ba đầu
		for _, s in { { "", 0, 12, -10 }, { "L", -8, 9, -8 }, { "R", 8, 9, -8 } } do
			local x, y, z = s[2] :: number, s[3] :: number, s[4] :: number
			local h = pen("Head" .. s[1], x * 0.7, y + 3, z + 6)
			h.pipe(x - 3, y, z, 6, 6, 6, hide, FLAT, 1)
			h.box(x - 3, y + 1, z + 5, 6, 4, 2, iron, STEEL)
			h.box(x - 3, y + 5, z - 1, 6, 1, 4, lo(hide, 0.35), FLAT)
			h.box(x - 2, y, z - 4, 4, 3, 5, pale, FLAT)
			h.box(x - 1, y + 2, z - 5, 2, 1, 1, INK, FLAT)
			h.box(x - 3, y + 3, z - 1, 2, 2, 1, d.C, GLOW)
			h.box(x + 1, y + 3, z - 1, 2, 2, 1, d.C, GLOW)
			h.box(x - 2, y + 3, z - 1, 1, 1, 1, INK, FLAT)
			h.box(x + 1, y + 3, z - 1, 1, 1, 1, INK, FLAT)
			h.box(x - 2, y - 1, z - 4, 1, 1, 1, WHITE, FLAT)
			h.box(x + 1, y - 1, z - 4, 1, 1, 1, WHITE, FLAT)
			h.box(x - 3, y + 6, z + 2, 2, 3, 1, hide, FLAT)
			h.box(x + 1, y + 6, z + 2, 2, 3, 1, hide, FLAT)
			local j = pen("Jaw" .. s[1], x, y - 1, z)
			j.box(x - 2, y - 2, z - 3, 4, 1, 6, hide, FLAT)
			j.box(x - 1, y - 1, z - 3, 2, 1, 4, fire, GLOW)
		end
		-- chân
		local f = pen("FrontLeg", 6, 11, -2, true)
		f.box(4, 4, -4, 5, 8, 6, hide)
		f.box(4, 0, -6, 5, 4, 7, pale)
		f.box(4, 0, -7, 1, 1, 1, BONE, FLAT)
		f.box(6, 0, -7, 1, 1, 1, BONE, FLAT)
		f.box(8, 0, -7, 1, 1, 1, BONE, FLAT)
		local g = pen("BackLeg", 5, 11, 8, true)
		g.box(3, 5, 5, 5, 8, 7, hide)
		g.box(4, 2, 8, 3, 4, 4, lo(hide, 0.2), FLAT)
		g.box(3, 0, 6, 5, 2, 6, pale, FLAT)
		-- đuôi rắn
		local t = pen("Tail", 0, 13, 10)
		t.box(-1, 11, 11, 3, 3, 4, hide, FLAT)
		t.box(-1, 13, 14, 3, 5, 3, fire, FLAT)
		t.box(-1, 17, 13, 3, 4, 3, hide, FLAT)
		t.box(-2, 20, 10, 5, 3, 6, pale, FLAT)
		t.box(-2, 21, 9, 1, 1, 1, d.C, GLOW)
		t.box(2, 21, 9, 1, 1, 1, d.C, GLOW)
		t.box(0, 20, 8, 1, 1, 2, rgb(255, 80, 110), FLAT)
	end,
}

-- Trùm: Rồng quỷ, cổ dài vảy bụng, cánh màng có xương, sừng, đuôi gai
Volcano.dragon = {
	Size = 1, Height = 9.3,
	Parents = {
		Neck = "Body", Head = "Neck", Jaw = "Head", WingL = "Body", WingR = "Body", TipL = "WingL", TipR = "WingR", Tail = "Body", Tail2 = "Tail",
	},
	Draw = function(pen, d)
		local hide, dark, pale = d.A, lo(d.A, 0.35), hi(d.A, 0.16)
		local belly, seam = d.B, lo(d.B, 0.25)
		local web, web2 = rgb(178, 48, 36), rgb(232, 104, 40)
		local b = pen("Body", 0, 15, 0)
		b.pipe(-8, 8, -9, 16, 15, 11, hide, nil, 3)
		b.pipe(-7, 9, 2, 14, 12, 8, hide, nil, 2)
		b.pipe(-8, 8, 9, 16, 13, 8, hide, nil, 3)
		-- vảy bụng và vảy ức
		for i = 0, 4 do
			b.box(-5, 7, -8 + i * 5, 10, 1, 4, belly, FLAT)
		end
		for i = 0, 3 do
			b.box(-5 + i // 3, 9 + i * 3, -11, 10 - i // 3 * 2, 2, 2, belly, FLAT)
			b.box(-4, 11 + i * 3, -10, 8, 1, 1, seam, FLAT)
		end
		b.duo(8, 13, -5, 1, 5, 4, pale, FLAT)
		b.duo(8, 12, 10, 1, 5, 5, pale, FLAT)
		for _, s in { { 7, 17, 4 }, { 7, 14, 6 }, { 8, 19, -7 } } do
			b.duo(s[1], s[2], s[3], 1, 1, 2, belly, FLAT)
		end
		for i, s in { { 23, -7, 4 }, { 23, -2, 6 }, { 21, 3, 5 }, { 21, 8, 6 }, { 21, 13, 4 } } do
			b.box(-1, s[1], s[2], 2, s[3] - 2, 3, dark, FLAT)
			b.box(-1, s[1] + s[3] - 2, s[2] + 1, 2, 2, 2, if i % 2 == 0 then d.C else belly, GLOW)
		end
		-- cổ ba khúc
		local n = pen("Neck", 0, 19, -8)
		n.pipe(-5, 16, -14, 10, 9, 7, hide, nil, 2)
		n.pipe(-4, 22, -17, 8, 8, 7, hide, nil, 2)
		n.pipe(-4, 28, -19, 8, 7, 7, hide, nil, 1)
		for i, s in { { 17, -15 }, { 20, -15 }, { 23, -18 }, { 26, -18 }, { 29, -20 } } do
			n.box(-3, s[1], s[2], 6, 2, 2, if i % 2 == 0 then seam else belly, FLAT)
		end
		for i, s in { { 25, -9 }, { 29, -11 }, { 34, -13 } } do
			n.box(-1, s[1], s[2], 2, 3, 3, dark, FLAT)
			n.box(-1, s[1] + 2, s[2] + 2, 2, 2, 2, if i == 2 then d.C else belly, GLOW)
		end
		-- đầu
		local h = pen("Head", 0, 34, -17)
		h.pipe(-5, 32, -26, 10, 8, 10, hide, nil, 1)
		h.pipe(-4, 32, -35, 8, 5, 10, hide, nil, 1)
		h.box(-3, 37, -33, 6, 1, 7, pale, FLAT)
		h.duo(2, 37, -35, 2, 2, 3, pale, FLAT)
		h.duo(2, 37, -36, 1, 1, 1, INK, FLAT)
		h.duo(2, 37, -27, 3, 3, 1, d.C, GLOW)
		h.duo(5, 36, -26, 1, 3, 3, d.C, GLOW)
		h.duo(2, 37, -28, 1, 2, 1, INK, FLAT)
		h.duo(5, 36, -26, 1, 2, 1, INK, FLAT)
		h.duo(1, 40, -29, 3, 1, 6, dark, FLAT)
		h.duo(3, 40, -28, 3, 2, 8, dark, FLAT)
		for _, s in { { 3, -35, 3 }, { 3, -31, 2 }, { 3, -28, 1 } } do
			h.duo(s[1], 32 - s[3], s[2], 1, s[3], 1, WHITE, FLAT)
		end
		h.duo(1, 31, -36, 1, 1, 1, WHITE, FLAT)
		-- sừng lớn vuốt ra sau, gai má
		h.duo(3, 40, -21, 3, 3, 4, BONE, FLAT)
		h.duo(4, 42, -18, 3, 3, 4, BONE, FLAT)
		h.duo(5, 44, -15, 2, 3, 3, hi(BONE, 0.4), FLAT)
		h.duo(5, 46, -13, 1, 2, 2, WHITE, FLAT)
		h.duo(5, 33, -20, 3, 2, 4, BONE, FLAT)
		h.duo(7, 34, -17, 2, 1, 3, hi(BONE, 0.4), FLAT)
		h.box(-1, 40, -25, 2, 2, 3, belly, GLOW)
		h.box(-1, 41, -21, 2, 3, 3, belly, GLOW)
		local j = pen("Jaw", 0, 32, -23)
		j.box(-3, 28, -33, 6, 2, 11, dark, FLAT)
		j.box(-4, 28, -27, 8, 3, 5, hide, FLAT)
		j.box(-2, 30, -32, 4, 1, 8, d.C, GLOW)
		j.duo(2, 30, -33, 1, 2, 1, WHITE, FLAT)
		j.duo(2, 30, -30, 1, 1, 1, WHITE, FLAT)
		j.box(-1, 25, -32, 2, 3, 2, BONE, FLAT)
		-- cánh: khung xương, màng hai tông chuyển sáng ở mép
		local w = pen("Wing", 7, 21, -2, true)
		w.box(6, 20, -4, 5, 5, 5, hide)
		w.box(10, 24, -3, 4, 4, 3, hide, FLAT)
		w.box(13, 27, -3, 4, 4, 3, hide, FLAT)
		w.box(16, 30, -3, 4, 5, 3, pale, FLAT)
		w.box(17, 35, -4, 2, 4, 2, BONE, FLAT)
		for i, s in { { 8, 15, 8 }, { 11, 14, 11 }, { 14, 13, 15 }, { 17, 14, 17 } } do
			local x, y, tall = s[1], s[2], s[3]
			w.box(x, y + 5, -1, 3, tall - 5, 1, web, FLAT)
			w.box(x, y + (if i % 2 == 0 then 1 else 0), 0, 3, 5, 1, web2, FLAT)
			if i > 1 then
				w.box(x, y - 1, -2, 1, tall, 1, dark, FLAT)
			end
		end
		local t = pen("Tip", 19, 33, -1, true)
		t.box(20, 33, -3, 5, 2, 2, hide, FLAT)
		t.box(24, 32, -3, 4, 2, 2, hide, FLAT)
		t.box(27, 30, -3, 2, 2, 2, dark, FLAT)
		t.box(29, 27, -3, 1, 3, 2, BONE, FLAT)
		for i, s in { { 20, 15, 18 }, { 23, 18, 15 }, { 26, 22, 9 } } do
			local x, y, tall = s[1], s[2], s[3]
			t.box(x, y + 5, -1, 3, tall - 5, 1, web, FLAT)
			t.box(x, y + i % 2, 0, 3, 5, 1, web2, FLAT)
			t.box(x, y - 1, -2, 1, tall + 1, 1, dark, FLAT)
		end
		-- chân trước, chân sau
		local f = pen("FrontLeg", 9, 14, -5, true)
		f.box(7, 8, -9, 5, 9, 8, hide)
		f.box(8, 3, -8, 4, 6, 5, pale, FLAT)
		f.box(7, 0, -11, 6, 3, 8, hide)
		f.box(12, 7, -4, 1, 3, 3, BONE, FLAT)
		for _, x in { 7, 9, 11 } do
			f.box(x, 0, -13, 1, 2, 2, BONE, FLAT)
		end
		local g = pen("BackLeg", 8, 15, 12, true)
		g.pipe(6, 7, 7, 7, 11, 10, hide, nil, 2)
		g.box(8, 3, 12, 4, 5, 5, pale, FLAT)
		g.box(7, 0, 7, 6, 3, 9, hide)
		for _, x in { 7, 9, 11 } do
			g.box(x, 0, 5, 1, 2, 2, BONE, FLAT)
		end
		-- đuôi cong sang bên, mũi giáo rực lửa
		local p = pen("Tail", 0, 14, 16)
		p.pipe(-5, 9, 16, 10, 9, 6, hide, nil, 2)
		p.pipe(-3, 8, 21, 8, 7, 5, hide, nil, 1)
		p.box(-1, 18, 17, 2, 3, 3, belly, GLOW)
		p.box(0, 15, 22, 2, 3, 3, dark, FLAT)
		local q = pen("Tail2", 2, 11, 25)
		q.pipe(0, 7, 25, 6, 5, 5, hide, nil, 1)
		q.box(3, 7, 29, 4, 4, 5, dark, FLAT)
		q.box(2, 12, 26, 2, 2, 3, belly, GLOW)
		q.box(3, 6, 33, 5, 6, 2, BONE, FLAT)
		q.box(4, 7, 35, 3, 4, 2, d.C, GLOW)
		q.box(5, 8, 37, 1, 2, 1, WHITE, GLOW)
	end,
}

return Volcano
