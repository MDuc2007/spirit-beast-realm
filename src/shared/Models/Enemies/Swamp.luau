-- Đầm lầy ma ám: Bog Zombie, Will-o'-Wisp, Plague Toad, Grave Knight, Mire Witch.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, METAL, STEEL = Brush.FLAT, Brush.GLOW, Brush.METAL, Brush.STEEL
local INK, WHITE = Brush.INK, Brush.WHITE
local hi, lo, clear = Brush.hi, Brush.lo, Brush.clear
local BONE, MOSS, MUD = rgb(222, 214, 184), rgb(92, 124, 58), rgb(70, 58, 50)

local Swamp = {}

-- Xác sống đầm lầy: áo rách, rong rêu vắt vai, hai tay chìa ra trước, hàm trễ
Swamp.bogzombie = {
	Size = 1.1, Height = 7.6,
	Parents = { Head = "Body", Jaw = "Head", ArmL = "Body", ArmR = "Body" },
	Moves = { Reach = 1.3 },
	Draw = function(pen, d)
		local skin, dark, cloth = d.A, lo(d.A, 0.3), d.B
		local leg = pen("Leg", 3, 10, 0, true)
		leg.box(1, 0, -5, 5, 2, 7, MUD, FLAT)
		leg.box(1, 2, -2, 4, 4, 5, skin)
		leg.box(1, 5, -3, 5, 5, 6, cloth, FLAT)
		pen("LegR", 3, 10, 0).box(2, 3, -3, 2, 2, 1, BONE, FLAT)
		local b = pen("Body", 0, 10, 0)
		b.drum(-6, 9, -4, 12, 10, 8, cloth, nil, 2)
		b.box(-6, 18, -4, 12, 3, 8, lo(cloth, 0.15), FLAT)
		-- áo toạc ngực, xương sườn phát sáng bên trong
		b.box(-4, 11, -5, 7, 7, 1, dark, FLAT)
		for i = 0, 2 do
			b.box(-4, 12 + i * 2, -6, 6, 1, 1, BONE, FLAT)
		end
		b.box(-1, 12, -6, 1, 6, 1, d.C, GLOW)
		b.box(-6, 7, -4, 3, 2, 8, cloth, FLAT)
		b.box(2, 8, -4, 3, 1, 8, cloth, FLAT)
		-- rong vắt vai
		b.box(1, 20, -5, 6, 2, 10, MOSS, FLAT)
		b.box(4, 13, -5, 2, 7, 1, MOSS, FLAT)
		b.box(2, 16, 4, 3, 5, 1, hi(MOSS), FLAT)
		b.box(-5, 20, 2, 3, 2, 3, hi(MOSS), FLAT)
		-- đầu nghẹo, một mắt lồi
		local h = pen("Head", 0, 21, -1)
		h.drum(-5, 23, -7, 10, 9, 9, skin)
		h.box(-4, 21, -5, 8, 2, 6, dark, FLAT)
		h.box(-4, 27, -8, 3, 3, 1, INK, FLAT)
		h.box(-3, 28, -9, 1, 1, 1, d.C, GLOW)
		h.box(1, 26, -9, 4, 4, 2, d.C, GLOW)
		h.box(2, 27, -10, 1, 2, 1, INK, FLAT)
		h.box(-1, 25, -8, 2, 2, 1, dark, FLAT)
		h.box(-5, 31, -6, 6, 2, 7, MOSS, FLAT)
		h.box(0, 32, -4, 5, 1, 5, hi(MOSS), FLAT)
		h.box(-6, 27, -5, 1, 5, 2, MOSS, FLAT)
		h.box(3, 30, -8, 2, 3, 1, rgb(214, 96, 110), FLAT)
		h.duo(5, 25, -3, 1, 3, 2, dark, FLAT)
		local j = pen("Jaw", 0, 23, -3)
		j.box(-4, 20, -8, 8, 2, 6, skin, FLAT)
		j.box(-3, 22, -8, 6, 1, 1, INK, FLAT)
		j.duo(2, 22, -9, 1, 1, 1, BONE, FLAT)
		-- tay chìa
		local a = pen("Arm", 7, 19, 0, true)
		a.box(6, 16, -4, 4, 5, 6, cloth)
		a.box(6, 16, -11, 3, 3, 8, skin)
		a.box(6, 14, -9, 2, 2, 3, cloth, FLAT)
		a.box(6, 15, -15, 4, 4, 4, dark, FLAT)
		a.box(6, 15, -17, 1, 2, 2, BONE, FLAT)
		a.box(9, 15, -17, 1, 2, 2, BONE, FLAT)
	end,
}

-- Ma trơi: đầu lâu cháy trong ngọn lửa hồn, đèn lồng gỉ, tua sương
Swamp.willowisp = {
	Size = 1.1, Height = 6.8,
	Parents = { Head = "Body", Jaw = "Head", Flame = "Head", Tail = "Body", TailB = "Body", Orbit = "Body" },
	Moves = { Float = true },
	Draw = function(pen, d)
		local fire, pale, mist = d.A, d.C, clear(0.35)
		local b = pen("Body", 0, 13, 0)
		b.drum(-4, 10, -4, 8, 6, 8, d.B, FLAT, 2)
		b.oval(-3, 10, -5, 6, 6, 6, fire, GLOW)
		b.drum(-5, 15, -4, 10, 2, 8, hi(d.B), FLAT, 2)
		local t, u = pen("Tail", 0, 10, 0), pen("TailB", 0, 10, 1)
		t.box(-4, 6, -3, 3, 5, 3, fire, mist)
		t.box(1, 5, -2, 3, 6, 3, d.B, mist)
		t.box(-3, 3, -2, 2, 3, 2, pale, mist)
		u.box(-2, 4, 0, 4, 7, 3, fire, mist)
		u.box(-1, 1, 1, 2, 3, 2, pale, mist)
		-- đầu lâu
		local h = pen("Head", 0, 17, 0)
		h.drum(-5, 18, -6, 10, 9, 10, BONE, nil, 2)
		h.box(-4, 17, -6, 8, 2, 6, lo(BONE, 0.15), FLAT)
		h.duo(1, 20, -7, 3, 4, 1, INK, FLAT)
		h.duo(2, 21, -8, 2, 2, 1, pale, GLOW)
		h.box(-1, 19, -7, 2, 1, 1, INK, FLAT)
		h.box(3, 23, -7, 1, 3, 1, lo(BONE, 0.4), FLAT)
		h.box(2, 25, -7, 1, 2, 1, lo(BONE, 0.4), FLAT)
		local j = pen("Jaw", 0, 17, -2)
		j.box(-3, 14, -6, 6, 2, 5, BONE, FLAT)
		for _, x in { -3, -1, 1 } do
			j.box(x, 16, -6, 1, 1, 1, WHITE, FLAT)
		end
		-- lửa hồn quanh sọ
		local f = pen("Flame", 0, 26, 0)
		f.drum(-6, 24, -4, 12, 4, 11, fire, clear(0.25), 2)
		f.box(-4, 27, -3, 4, 5, 5, fire, GLOW)
		f.box(1, 27, -2, 3, 4, 4, fire, GLOW)
		f.box(-2, 28, 2, 4, 5, 3, hi(fire, 0.3), GLOW)
		f.box(-3, 32, -2, 2, 3, 2, pale, GLOW)
		f.box(2, 31, -1, 1, 3, 1, pale, GLOW)
		f.box(-1, 33, 2, 2, 2, 1, WHITE, GLOW)
		-- đốm lửa con bay quanh
		local o = pen("Orbit", 0, 15, 0)
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2
			local x, z = math.round(math.cos(a) * 11), math.round(math.sin(a) * 11)
			o.box(x - 1, 14 + i * 3, z - 1, 3, 3, 3, fire, GLOW)
			o.box(x, 17 + i * 3, z, 1, 2, 1, pale, GLOW)
		end
	end,
}

-- Cóc dịch bệnh: mụn mủ phát sáng trên lưng, bìu cổ phồng, miệng rộng
Swamp.plaguetoad = {
	Size = 1.1, Height = 4.9,
	Parents = { Head = "Body", Jaw = "Head", Core = "Body" },
	Draw = function(pen, d)
		local hide, dark, belly = d.A, lo(d.A, 0.35), d.B
		local b = pen("Body", 0, 8, 0)
		b.pipe(-8, 3, -5, 16, 10, 14, hide, nil, 3)
		b.box(-6, 2, -6, 12, 7, 13, belly, FLAT)
		b.pipe(-6, 12, -3, 12, 3, 10, hi(hide, 0.12), FLAT, 1)
		for i, s in { { -6, 13, 0, 4 }, { 1, 14, 3, 4 }, { -2, 15, -2, 3 }, { 5, 11, 1, 3 }, { -8, 9, 4, 3 }, { -3, 12, 7, 3 } } do
			b.oval(s[1], s[2], s[3], s[4], s[4], s[4], if i % 2 == 0 then rgb(236, 236, 120) else d.C, GLOW)
			b.box(s[1] - 1, s[2] - 1, s[3], s[4] + 1, 2, s[4], dark, FLAT)
		end
		-- bìu cổ
		pen("Core", 0, 6, -7).oval(-5, 1, -10, 10, 7, 7, hi(d.C, 0.35), clear(0.15))
		-- đầu: mắt lồi hai bên
		local h = pen("Head", 0, 10, -5)
		h.pipe(-8, 8, -12, 16, 6, 9, hide, nil, 2)
		h.box(-7, 8, -13, 14, 2, 1, dark, FLAT)
		h.duo(1, 12, -13, 1, 1, 1, INK, FLAT)
		h.duo(4, 13, -11, 5, 5, 5, hi(hide, 0.1), FLAT)
		h.duo(5, 14, -12, 3, 3, 1, rgb(255, 224, 90), GLOW)
		h.duo(5, 15, -13, 3, 1, 1, INK, FLAT)
		h.duo(4, 17, -12, 5, 1, 5, dark, FLAT)
		h.box(-2, 14, -9, 3, 2, 3, d.C, GLOW)
		local j = pen("Jaw", 0, 8, -5)
		j.pipe(-7, 5, -12, 14, 3, 8, belly, FLAT, 1)
		j.box(-5, 7, -12, 10, 1, 6, rgb(170, 60, 120), FLAT)
		j.box(-2, 7, -15, 4, 1, 4, rgb(226, 110, 160), FLAT)
		j.box(-2, 5, -15, 4, 2, 1, d.C, GLOW)
		-- chân màng, đùi sau to
		local f = pen("FrontLeg", 7, 8, -4, true)
		f.box(6, 3, -6, 4, 6, 5, hide)
		f.box(6, 0, -10, 6, 2, 7, dark, FLAT)
		f.box(6, 0, -12, 1, 1, 2, d.B, FLAT)
		f.box(8, 0, -12, 1, 1, 2, d.B, FLAT)
		f.box(11, 0, -12, 1, 1, 2, d.B, FLAT)
		local g = pen("BackLeg", 8, 8, 6, true)
		g.pipe(7, 3, 1, 5, 8, 10, hide, nil, 1)
		g.box(9, 9, 3, 3, 2, 4, dark, FLAT)
		g.box(8, 0, -3, 6, 2, 11, dark, FLAT)
	end,
}

-- Kỵ sĩ mồ hoang: giáp gỉ, bia mộ làm khiên, kiếm gãy cháy lửa hồn
Swamp.graveknight = {
	Size = 1.1, Height = 8,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Cape = "Body" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local plate, rust, cloth = d.A, rgb(136, 92, 66), lo(d.B, 0.15)
		local stone = rgb(142, 150, 148)
		local leg = pen("Leg", 3, 10, 0, true)
		leg.box(1, 0, -5, 5, 2, 8, d.B, FLAT)
		leg.box(1, 2, -3, 5, 6, 6, plate, METAL)
		leg.box(2, 6, -4, 3, 3, 1, rust, STEEL)
		leg.box(2, 8, -2, 3, 3, 4, BONE, FLAT)
		local b = pen("Body", 0, 11, 0)
		b.drum(-5, 9, -3, 10, 3, 7, cloth, FLAT)
		b.box(-2, 3, -5, 4, 7, 1, cloth, FLAT)
		b.drum(-7, 12, -5, 14, 9, 9, plate, METAL, 2)
		b.box(-1, 12, -6, 2, 8, 1, rust, STEEL)
		b.duo(2, 14, -6, 4, 1, 1, INK, FLAT)
		b.duo(2, 16, -6, 4, 1, 1, INK, FLAT)
		b.duo(2, 15, -6, 3, 1, 1, d.C, GLOW)
		b.box(-6, 11, -5, 12, 1, 9, rust, STEEL)
		b.box(-7, 20, -2, 5, 2, 5, MOSS, FLAT)
		-- mũ sắt móp, một sừng gãy, đầu lâu trong khe mũ
		local h = pen("Head", 0, 21, 0)
		h.drum(-5, 21, -5, 10, 10, 10, plate, METAL)
		h.box(-4, 22, -6, 8, 6, 1, INK, FLAT)
		h.box(-3, 21, -6, 6, 3, 1, BONE, FLAT)
		h.box(-1, 21, -7, 1, 2, 1, INK, FLAT)
		h.duo(1, 25, -7, 2, 2, 1, d.C, GLOW)
		h.box(-5, 28, -6, 10, 1, 2, rust, STEEL)
		h.box(-1, 28, -7, 2, 4, 11, rust, STEEL)
		h.box(5, 27, -2, 3, 3, 3, BONE, FLAT)
		h.box(7, 29, -2, 2, 5, 2, BONE, FLAT)
		h.box(-7, 27, -2, 2, 2, 3, BONE, FLAT)
		local c = pen("Cape", 0, 20, 5)
		c.box(-7, 8, 5, 14, 12, 1, cloth, FLAT)
		c.box(-7, 3, 5, 4, 5, 1, cloth, FLAT)
		c.box(-1, 1, 5, 3, 7, 1, lo(cloth), FLAT)
		c.box(4, 4, 5, 3, 4, 1, cloth, FLAT)
		c.box(-7, 19, 3, 14, 2, 3, rust, STEEL)
		local a = pen("Arm", 9, 19, 0, true)
		a.drum(7, 16, -5, 6, 6, 9, plate, METAL)
		a.box(8, 21, -3, 4, 2, 5, rust, STEEL)
		a.box(8, 12, -2, 3, 5, 4, BONE, FLAT)
		a.box(7, 7, -4, 5, 6, 6, plate, METAL)
		-- kiếm gãy dựng trước người, lửa hồn bọc lưỡi
		local s = pen("ArmR", 9, 19, 0)
		s.box(8, 3, -8, 2, 8, 2, rust, FLAT)
		s.box(5, 11, -8, 8, 2, 2, d.B, STEEL)
		s.box(7, 13, -8, 4, 15, 2, plate, STEEL)
		s.box(7, 28, -8, 2, 3, 2, plate, STEEL)
		s.box(10, 13, -9, 2, 12, 1, d.C, GLOW)
		s.box(6, 17, -9, 1, 9, 1, d.C, GLOW)
		s.box(8, 31, -8, 1, 3, 1, d.C, GLOW)
		s.box(7, 7, -7, 4, 3, 4, d.B, FLAT)
		-- bia mộ làm khiên
		local k = pen("ArmL", -9, 19, 0)
		k.box(-16, 4, -9, 11, 14, 3, stone)
		k.box(-15, 18, -9, 9, 2, 3, stone, FLAT)
		k.box(-13, 20, -9, 5, 1, 3, stone, FLAT)
		k.box(-11, 9, -10, 2, 8, 1, lo(stone, 0.5), FLAT)
		k.box(-13, 13, -10, 6, 2, 1, lo(stone, 0.5), FLAT)
		k.box(-16, 4, -10, 6, 2, 1, MOSS, FLAT)
		k.box(-7, 5, -10, 2, 4, 1, MOSS, FLAT)
	end,
}

-- Trùm: Phù thuỷ đầm lầy. Mũ chóp gãy, tóc rong, gậy đầu lâu, vạc bay sau lưng, váy tan thành bùn
Swamp.mirewitch = {
	Size = 1, Height = 10.6,
	Parents = {
		Head = "Body", Jaw = "Head", Cap = "Head", ArmL = "Body", ArmR = "Body", Cape = "Body", Tail = "Body", TailB = "Body", Orbit = "Body", Halo = "Body",
	},
	Moves = { Float = true, Staff = true },
	Draw = function(pen, d)
		local robe, deep, purple = d.A, lo(d.A, 0.45), d.B
		local skin, wood, gold = rgb(150, 190, 110), rgb(98, 72, 54), rgb(214, 176, 84)
		-- váy nhiều tầng rồi tan thành bùn
		local b = pen("Body", 0, 18, 0)
		b.drum(-9, 9, -8, 18, 5, 16, robe, nil, 3)
		b.drum(-7, 14, -6, 14, 5, 12, robe, nil, 2)
		b.drum(-10, 8, -9, 20, 1, 18, purple, FLAT, 4)
		b.box(-3, 8, -10, 6, 11, 2, purple, FLAT)
		b.box(-1, 9, -11, 2, 9, 1, d.C, GLOW)
		b.drum(-6, 19, -5, 12, 2, 10, wood, FLAT, 2)
		b.box(-2, 18, -7, 4, 4, 2, gold, STEEL)
		b.box(-1, 19, -8, 2, 2, 1, d.C, GLOW)
		b.duo(4, 14, -8, 3, 5, 2, rgb(200, 90, 160), clear(0.15)) -- lọ thuốc
		b.duo(4, 19, -8, 2, 1, 2, wood, FLAT)
		b.drum(-7, 21, -5, 14, 9, 10, deep, nil, 2)
		b.box(-4, 22, -6, 8, 8, 1, purple, FLAT)
		b.duo(1, 23, -7, 2, 1, 1, gold, STEEL)
		b.duo(1, 26, -7, 2, 1, 1, gold, STEEL)
		for _, x in { -5, -2, 1, 4 } do
			b.box(x, 29, -7, 2, 2, 2, BONE, FLAT) -- chuỗi răng
		end
		local t, u = pen("Tail", 0, 9, -2), pen("TailB", 0, 9, 3)
		for i, s in { { -8, -7 }, { -2, -8 }, { 5, -7 }, { -9, 0 }, { 6, 0 }, { -5, 5 }, { 2, 5 } } do
			local q = if i % 2 == 1 then t else u
			q.box(s[1], 4, s[2], 4, 5, 4, if i % 2 == 1 then robe else deep, FLAT)
			q.box(s[1] + 1, 1, s[2], 2, 4, 3, MUD, FLAT)
			q.box(s[1] + 1, 0, s[2] + 1, 2, 1, 2, d.C, GLOW)
		end
		-- mặt: mũi khoằm, cằm nhọn, mắt sáng
		local h = pen("Head", 0, 30, -2)
		h.drum(-5, 31, -8, 10, 9, 10, skin)
		h.duo(1, 35, -9, 3, 2, 1, INK, FLAT)
		h.duo(1, 35, -10, 2, 2, 1, d.C, GLOW)
		h.duo(1, 37, -10, 4, 1, 2, lo(skin, 0.4), FLAT)
		h.box(-1, 33, -12, 2, 3, 4, hi(skin, 0.1), FLAT)
		h.box(-1, 32, -13, 2, 2, 2, hi(skin, 0.1), FLAT)
		h.box(1, 33, -13, 1, 1, 1, rgb(120, 60, 60), FLAT)
		h.duo(5, 33, -4, 3, 2, 2, skin, FLAT)
		-- tóc rong
		h.duo(5, 24, -6, 2, 14, 3, MOSS, FLAT)
		h.duo(6, 21, -2, 2, 15, 4, lo(MOSS, 0.2), FLAT)
		h.box(-5, 22, 2, 10, 17, 2, MOSS, FLAT)
		h.box(-3, 19, 3, 2, 4, 1, hi(MOSS), FLAT)
		h.box(2, 18, 3, 2, 5, 1, hi(MOSS), FLAT)
		local j = pen("Jaw", 0, 32, -4)
		j.box(-3, 29, -9, 6, 2, 6, skin, FLAT)
		j.box(-1, 28, -11, 2, 2, 3, skin, FLAT)
		j.box(-3, 31, -9, 6, 1, 1, INK, FLAT)
		j.box(-2, 31, -10, 1, 1, 1, WHITE, FLAT)
		j.box(1, 31, -10, 1, 1, 1, WHITE, FLAT)
		-- mũ chóp vành rộng, chóp gãy ra sau
		local c = pen("Cap", 0, 39, -3)
		c.drum(-11, 39, -14, 22, 2, 22, deep, nil, 5)
		c.drum(-6, 41, -9, 12, 3, 12, purple, FLAT, 2)
		c.box(-2, 41, -10, 4, 3, 1, gold, STEEL)
		c.box(-1, 42, -11, 2, 1, 1, d.C, GLOW)
		c.drum(-5, 44, -8, 10, 4, 10, deep, nil, 2)
		c.drum(-4, 48, -5, 8, 3, 8, deep, FLAT, 1)
		c.box(-3, 50, -1, 5, 3, 7, deep, FLAT)
		c.box(-2, 49, 5, 3, 3, 4, deep, FLAT)
		c.box(-2, 46, 8, 2, 3, 2, d.C, GLOW)
		-- áo choàng
		local p = pen("Cape", 0, 28, 6)
		p.box(-9, 12, 6, 18, 17, 1, purple, FLAT)
		p.box(-10, 5, 7, 20, 8, 1, lo(purple, 0.25), FLAT)
		p.box(-9, 2, 7, 4, 3, 1, lo(purple, 0.25), FLAT)
		p.box(-1, 1, 7, 4, 4, 1, lo(purple, 0.25), FLAT)
		p.box(6, 3, 7, 3, 2, 1, lo(purple, 0.25), FLAT)
		-- vai lông quạ, tay gầy móng dài
		local a = pen("Arm", 9, 27, 0, true)
		a.drum(7, 24, -5, 7, 6, 10, INK, FLAT, 2)
		a.box(9, 29, -3, 3, 3, 3, lo(purple, 0.4), FLAT)
		a.box(12, 28, -1, 3, 4, 3, INK, FLAT)
		a.box(9, 18, -4, 5, 7, 6, robe)
		a.box(8, 15, -8, 6, 4, 8, robe, FLAT)
		a.box(8, 14, -5, 6, 1, 5, purple, FLAT)
		a.box(9, 15, -11, 4, 3, 4, skin, FLAT)
		-- gậy xoắn đầu lâu thú
		local s = pen("ArmR", 9, 27, 0)
		s.box(10, 1, -12, 2, 30, 2, wood, FLAT)
		s.box(9, 8, -12, 1, 6, 2, MOSS, FLAT)
		s.box(12, 20, -12, 1, 6, 2, MOSS, FLAT)
		s.box(8, 31, -14, 6, 6, 6, BONE)
		s.box(9, 29, -16, 4, 3, 5, BONE, FLAT)
		s.box(9, 33, -15, 1, 2, 1, d.C, GLOW)
		s.box(12, 33, -15, 1, 2, 1, d.C, GLOW)
		s.box(5, 35, -12, 3, 2, 2, wood, FLAT)
		s.box(4, 37, -12, 2, 5, 2, wood, FLAT)
		s.box(14, 35, -12, 3, 2, 2, wood, FLAT)
		s.box(16, 37, -12, 2, 5, 2, wood, FLAT)
		s.oval(8, 39, -14, 6, 6, 6, d.C, GLOW)
		local l = pen("ArmL", -9, 27, 0)
		for _, x in { -13, -11, -9 } do
			l.box(x, 14, -14, 1, 2, 4, BONE, FLAT)
		end
		l.box(-13, 18, -14, 4, 4, 4, d.C, GLOW)
		l.box(-12, 22, -13, 2, 3, 2, WHITE, GLOW)
		-- trăng khuyết phép sau đầu
		local m = pen("Halo", 0, 40, 9)
		for i = 0, 6 do
			local g = math.pi * (0.1 + i * 0.13)
			m.box(math.round(math.cos(g) * 15) - 1, 33 + math.round(math.sin(g) * 15), 9, 3, 3, 1, if i % 2 == 0 then d.C else purple, if i % 2 == 0 then GLOW else FLAT)
		end
		-- vạc con và đốm hồn bay quanh
		local o = pen("Orbit", 0, 18, 0)
		o.drum(16, 14, -4, 8, 6, 8, INK, METAL, 2)
		o.drum(15, 20, -5, 10, 1, 10, rgb(80, 78, 96), STEEL, 2)
		o.box(17, 21, -3, 6, 1, 6, d.C, GLOW)
		o.box(18, 22, -1, 2, 2, 2, d.C, GLOW)
		for i = 1, 3 do
			local g = i / 4 * math.pi * 2
			local x, z = math.round(math.cos(g) * 19), math.round(math.sin(g) * 19)
			o.box(x - 1, 12 + i * 4, z - 1, 3, 3, 3, if i == 2 then rgb(196, 120, 255) else d.C, GLOW)
		end
	end,
}

return Swamp
