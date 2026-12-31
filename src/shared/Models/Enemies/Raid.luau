-- Trùm raid: Stone Colossus, Storm Leviathan, World Eater và pha lê khiên.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, STEEL = Brush.FLAT, Brush.GLOW, Brush.STEEL
local INK, WHITE = Brush.INK, Brush.WHITE
local hi, lo, clear = Brush.hi, Brush.lo, Brush.clear

local Raid = {}

-- Tượng đá khổng lồ: đầu moai, cột đền gãy trên vai, cây mọc sau lưng, rune tròn trên ngực
Raid.raid_colossus = {
	Size = 0.95, Height = 9.2,
	Parents = { Head = "Body", Jaw = "Head", ArmL = "Body", ArmR = "Body" },
	Draw = function(pen, d)
		local stone, dark, pale = d.A, lo(d.A, 0.35), hi(d.A, 0.3)
		local moss, leaf = d.B, hi(d.B, 0.25)
		local leg = pen("Leg", 7, 11, 0, true)
		leg.drum(2, 0, -7, 11, 4, 13, dark, FLAT, 2)
		leg.box(3, 4, -5, 9, 8, 9, stone)
		leg.box(3, 7, -6, 9, 1, 11, d.C, GLOW)
		leg.box(9, 3, -7, 4, 2, 5, moss, FLAT)
		for _, x in { 3, 6, 9 } do
			leg.box(x, 0, -8, 2, 2, 2, pale, FLAT)
		end
		local b = pen("Body", 0, 13, 0)
		b.box(-9, 11, -5, 18, 4, 10, dark, FLAT)
		b.box(-3, 6, -7, 6, 9, 3, pale)
		b.box(-1, 8, -8, 2, 5, 1, d.C, GLOW)
		b.box(-6, 15, -4, 12, 1, 8, d.C, GLOW)
		b.drum(-10, 16, -6, 20, 5, 12, stone, FLAT, 2)
		b.drum(-14, 21, -8, 28, 11, 16, stone, nil, 3)
		for _, s in { { -14, 22, -4, 1, 5, 1 }, { 9, 21, -8, 1, 4, 1 }, { -9, 27, -8, 1, 3, 1 }, { 6, 17, -6, 1, 3, 1 } } do
			b.box(s[1], s[2], s[3], s[4], s[5], s[6], dark, FLAT)
		end
		-- vòng rune
		b.box(-5, 20, -9, 10, 8, 2, dark, FLAT)
		b.box(-4, 19, -9, 8, 10, 2, dark, FLAT)
		b.art({
			"..cccc..",
			".c....c.",
			"c..cc..c",
			"c.c..c.c",
			"c..cc..c",
			".c....c.",
			"..cccc..",
		}, { c = { d.C, GLOW } }, -4, 20, -10)
		b.duo(6, 31, -7, 8, 2, 12, moss, FLAT)
		b.duo(8, 29, -9, 4, 3, 2, leaf, FLAT)
		b.duo(9, 26, -9, 1, 3, 1, moss, FLAT)
		-- cây cổ và phế tích sau lưng
		b.box(-10, 16, 8, 20, 12, 2, dark)
		b.box(-1, 18, 10, 2, 8, 1, d.C, GLOW)
		b.duo(1, 23, 10, 3, 1, 1, d.C, GLOW)
		b.box(-1, 31, 4, 3, 9, 3, rgb(112, 82, 60), FLAT)
		b.drum(-7, 38, 0, 15, 4, 12, moss, FLAT, 3)
		b.drum(-5, 42, 2, 10, 3, 8, leaf, FLAT, 2)
		b.box(-8, 32, 7, 4, 3, 3, leaf, FLAT)
		-- đầu moai
		local h = pen("Head", 0, 30, -6)
		h.box(-5, 28, -14, 10, 11, 9, pale)
		h.box(-6, 36, -15, 12, 3, 10, stone, FLAT)
		h.box(-6, 39, -13, 12, 2, 8, moss, FLAT)
		h.box(-4, 41, -12, 6, 1, 5, leaf, FLAT)
		h.duo(1, 33, -14, 4, 3, 1, INK, FLAT)
		h.duo(2, 33, -15, 2, 2, 1, d.C, GLOW)
		h.box(-1, 30, -16, 2, 6, 3, stone)
		h.duo(5, 29, -12, 2, 8, 4, stone, FLAT)
		h.box(-1, 37, -16, 2, 2, 1, d.C, GLOW)
		h.duo(6, 35, -10, 3, 3, 4, dark, FLAT)
		h.duo(8, 37, -10, 2, 5, 3, pale, FLAT)
		local j = pen("Jaw", 0, 28, -8)
		j.box(-6, 25, -15, 12, 3, 9, stone)
		j.box(-4, 28, -15, 8, 1, 2, INK, FLAT)
		j.box(-5, 23, -14, 3, 2, 3, moss, FLAT)
		j.box(1, 23, -14, 4, 2, 3, leaf, FLAT)
		-- tay
		local a = pen("Arm", 17, 28, 0, true)
		a.drum(13, 23, -7, 11, 8, 14, dark, nil, 3)
		a.box(15, 31, -5, 7, 1, 10, moss, FLAT)
		a.box(16, 22, -3, 5, 1, 6, d.C, GLOW)
		a.box(15, 16, -4, 7, 6, 8, stone)
		a.drum(13, 7, -7, 11, 9, 13, stone, nil, 2)
		a.box(13, 13, -8, 11, 2, 15, dark, FLAT)
		a.box(17, 9, -8, 3, 3, 1, d.C, GLOW)
		a.box(13, 0, -9, 11, 7, 13, pale)
		for _, x in { 15, 18, 21 } do
			a.box(x, 1, -10, 2, 4, 1, dark, FLAT)
		end
		-- cột đền gãy trên vai
		local r = pen("ArmR", 17, 28, 0)
		r.box(15, 32, -4, 5, 1, 5, pale, FLAT)
		r.box(16, 33, -3, 3, 7, 3, pale)
		r.box(16, 40, -3, 2, 1, 3, pale, FLAT)
		r.box(20, 32, 1, 3, 4, 3, stone, FLAT)
		local l = pen("ArmL", -17, 28, 0)
		l.box(-22, 32, -3, 3, 5, 3, pale, FLAT)
		l.box(-18, 32, 0, 3, 3, 3, stone, FLAT)
		l.box(-23, 37, -4, 5, 2, 5, pale, FLAT)
	end,
}

-- Hải long bão: thân cuộn vòng, vây màng, râu dài, sừng tia sét, mây dông dưới chân
Raid.raid_leviathan = {
	Size = 1, Height = 9.6,
	Parents = {
		Neck = "Body", Head = "Neck", Jaw = "Head", EarL = "Head", EarR = "Head", WingL = "Neck", WingR = "Neck", Tail = "Body", Orbit = "Body",
	},
	Moves = { Coil = true },
	Draw = function(pen, d)
		local scale, dark, pale = d.A, lo(d.A, 0.4), hi(d.A, 0.16)
		local belly, fin, bolt = hi(d.B, 0.45), rgb(74, 160, 220), d.C
		local b = pen("Body", 0, 6, 0)
		-- hai vòng thân cuộn
		b.drum(-15, 0, -11, 30, 2, 27, belly, FLAT, 6)
		b.drum(-16, 2, -12, 32, 5, 29, scale, FLAT, 6)
		b.drum(-15, 7, -11, 30, 1, 27, pale, FLAT, 6)
		b.drum(-14, 8, -7, 22, 1, 20, belly, FLAT, 6)
		b.drum(-15, 9, -8, 24, 5, 22, scale, FLAT, 6)
		b.drum(-14, 14, -7, 22, 1, 20, pale, FLAT, 6)
		-- sọc vảy chéo và vây lưng men theo vòng cuộn
		for _, x in { -9, -3, 3 } do
			b.box(x, 4, -13, 3, 3, 1, fin, FLAT)
			b.box(x + 1, 2, -13, 3, 2, 1, fin, FLAT)
			b.box(x - 2, 11, -9, 2, 3, 1, fin, FLAT)
		end
		b.duo(16, 3, -3, 1, 4, 3, fin, FLAT)
		b.duo(16, 3, 4, 1, 4, 3, fin, FLAT)
		b.box(12, 8, -5, 2, 4, 5, fin, FLAT)
		b.box(12, 8, 2, 2, 5, 5, fin, FLAT)
		b.box(11, 8, -9, 2, 2, 3, bolt, GLOW)
		b.box(4, 15, 9, 3, 3, 2, fin, FLAT)
		-- mây dông
		local fog = rgb(196, 208, 232)
		for i, s in { { -19, -14, 9, 4 }, { 9, -16, 10, 5 }, { -20, 6, 7, 5 }, { 13, 8, 8, 4 }, { -6, 15, 10, 4 } } do
			b.box(s[1], 0, s[2], s[3], s[4] - 1, 6, if i % 2 == 0 then hi(fog, 0.5) else fog, FLAT)
			b.box(s[1] + 2, s[4] - 1, s[2] + 1, s[3] - 4, 2, 4, hi(fog, 0.7), FLAT)
		end
		-- đuôi vểnh lên, chẽ vây
		local t = pen("Tail", 12, 5, 12)
		t.box(11, 3, 12, 6, 6, 8, scale)
		t.box(13, 8, 16, 5, 8, 5, scale)
		t.box(14, 15, 15, 4, 6, 4, pale)
		t.box(11, 20, 16, 4, 7, 2, fin, FLAT)
		t.box(17, 20, 16, 4, 7, 2, fin, FLAT)
		t.box(9, 25, 16, 3, 5, 1, belly, FLAT)
		t.box(20, 25, 16, 3, 5, 1, belly, FLAT)
		t.box(15, 21, 16, 2, 4, 2, bolt, GLOW)
		-- cổ chữ S
		local n = pen("Neck", 0, 14, 4)
		n.drum(-7, 13, -1, 14, 8, 13, scale, nil, 3)
		n.drum(-6, 20, -4, 12, 8, 12, scale, nil, 2)
		n.drum(-5, 27, -8, 10, 7, 12, scale, nil, 2)
		for i, s in { { 13, -3 }, { 16, -3 }, { 19, -5 }, { 22, -6 }, { 25, -6 }, { 28, -10 }, { 31, -10 } } do
			n.box(-4, s[1], s[2], 8, 2, 3, if i % 2 == 0 then belly else lo(belly, 0.16), FLAT)
		end
		for _, s in { { 15, 12, 6 }, { 22, 8, 7 }, { 29, 4, 6 } } do
			n.box(-1, s[1], s[2], 2, s[3], 3, fin, FLAT)
			n.box(-1, s[1] + 2, s[2] + 3, 2, s[3] - 3, 1, bolt, GLOW)
		end
		-- vây ngực lớn như cánh
		local w = pen("Wing", 6, 20, 4, true)
		w.box(6, 20, 3, 5, 3, 3, dark, FLAT)
		w.box(10, 23, 3, 5, 3, 2, dark, FLAT)
		w.box(14, 26, 3, 5, 3, 2, dark, FLAT)
		w.box(18, 29, 3, 3, 4, 2, bolt, STEEL)
		for i, s in { { 7, 13, 8 }, { 10, 12, 12 }, { 13, 14, 13 }, { 16, 18, 12 } } do
			w.box(s[1], s[2] + 3, 4, 3, s[3] - 3, 1, fin, FLAT)
			w.box(s[1], s[2] + i % 2, 4, 3, 3, 1, belly, FLAT)
			w.box(s[1], s[2], 3, 1, s[3], 1, dark, FLAT)
		end
		-- đầu
		local h = pen("Head", 0, 33, -5)
		h.pipe(-6, 32, -15, 12, 9, 12, scale, nil, 2)
		h.pipe(-4, 32, -25, 8, 5, 11, pale, nil, 1)
		h.box(-2, 37, -23, 4, 1, 8, dark, FLAT)
		h.duo(2, 36, -26, 2, 2, 3, scale, FLAT)
		h.duo(2, 37, -16, 4, 3, 2, bolt, GLOW)
		h.duo(3, 37, -17, 1, 3, 1, INK, FLAT)
		h.duo(6, 36, -14, 1, 3, 3, bolt, GLOW)
		h.duo(1, 40, -18, 5, 2, 7, dark, FLAT)
		h.duo(3, 29, -25, 1, 3, 1, WHITE, FLAT)
		h.duo(3, 30, -21, 1, 2, 1, WHITE, FLAT)
		h.duo(3, 30, -18, 1, 2, 1, WHITE, FLAT)
		-- sừng tia sét, râu
		h.duo(3, 41, -10, 3, 5, 3, bolt, STEEL)
		h.duo(5, 45, -9, 4, 2, 3, bolt, STEEL)
		h.duo(7, 47, -8, 2, 5, 2, hi(bolt, 0.5), STEEL)
		h.duo(5, 32, -25, 4, 1, 1, bolt, FLAT)
		h.duo(8, 28, -25, 1, 5, 1, bolt, FLAT)
		h.duo(9, 23, -24, 1, 6, 1, bolt, FLAT)
		h.box(-1, 41, -13, 2, 4, 8, fin, FLAT)
		h.box(-1, 43, -8, 2, 4, 5, fin, FLAT)
		local e = pen("Ear", 6, 36, -7, true)
		for i, s in { { 40, 8 }, { 36, 9 }, { 32, 7 } } do
			e.box(6, s[1], -6 + i, s[2], 1, 2, dark, FLAT)
			e.box(6, s[1] - 3, -5 + i, s[2] - 1, 3, 1, if i == 2 then belly else fin, FLAT)
		end
		local j = pen("Jaw", 0, 32, -13)
		j.box(-3, 28, -23, 6, 2, 12, belly, FLAT)
		j.box(-2, 30, -22, 4, 1, 9, rgb(214, 70, 110), FLAT)
		j.duo(2, 30, -23, 1, 2, 1, WHITE, FLAT)
		j.box(-1, 25, -21, 2, 3, 3, bolt, FLAT)
		-- cầu sấm bay quanh
		local o = pen("Orbit", 0, 22, 0)
		for i = 0, 2 do
			local g = i / 3 * math.pi * 2 + 0.6
			local x, z = math.round(math.cos(g) * 19), math.round(math.sin(g) * 19)
			o.box(x - 1, 21 + i * 3, z - 1, 3, 3, 3, bolt, GLOW)
			o.box(x - 2, 22 + i * 3, z, 5, 1, 1, WHITE, GLOW)
			o.box(x, 19 + i * 3, z, 1, 7, 1, WHITE, GLOW)
		end
	end,
}

-- Kẻ nuốt thế giới: miệng hố giữa bụng, bốn mắt, da đầy sao, tay trái bóp một hành tinh
Raid.raid_worldeater = {
	Size = 0.9, Height = 9.4,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Cape = "Body", Orbit = "Body", Maw = "Body" },
	Draw = function(pen, d)
		local skin, dark, pale = d.A, d.B, hi(d.A, 0.18)
		local flare, bone, gold = rgb(150, 52, 170), rgb(244, 224, 240), rgb(255, 204, 96)
		local leg = pen("Leg", 6, 12, 0, true)
		leg.box(2, 6, -4, 8, 8, 9, skin)
		leg.box(3, 2, 0, 6, 5, 5, dark, FLAT)
		leg.box(2, 0, -6, 8, 3, 10, pale, FLAT)
		leg.box(2, 0, -8, 2, 2, 2, bone, FLAT)
		leg.box(5, 0, -8, 2, 2, 2, bone, FLAT)
		leg.box(8, 0, -8, 2, 2, 2, bone, FLAT)
		leg.box(5, 9, -5, 3, 3, 1, flare, FLAT)
		-- thân: vai rộng, miệng khổng lồ
		local b = pen("Body", 0, 14, 0)
		b.drum(-10, 12, -6, 20, 10, 13, skin, nil, 3)
		b.drum(-14, 21, -7, 28, 12, 15, skin, nil, 4)
		b.box(-8, 13, -8, 16, 12, 2, flare, FLAT)
		b.box(-6, 11, -8, 12, 16, 2, flare, FLAT)
		b.box(-7, 14, -8, 14, 10, 1, dark, FLAT)
		b.box(-5, 12, -8, 10, 14, 1, dark, FLAT)
		b.box(-3, 17, -9, 6, 4, 2, d.C, GLOW)
		b.box(-2, 16, -9, 4, 6, 2, d.C, GLOW)
		b.box(-1, 18, -10, 2, 2, 1, WHITE, GLOW)
		local m = pen("Maw", 0, 19, -8)
		for i, x in { -5, -2, 1, 4 } do
			local long = if i == 1 or i == 4 then 2 else 4
			m.box(x - 1, 26 - long, -10, 2, long, 2, bone, FLAT)
			m.box(x - 1, 11, -10, 2, long - 1, 2, bone, FLAT)
		end
		m.duo(6, 19, -10, 2, 2, 2, bone, FLAT)
		m.duo(6, 15, -10, 2, 2, 2, bone, FLAT)
		-- sao trên da
		for i, s in { { 9, 28, -7 }, { 11, 24, -5 }, { 7, 30, -7 }, { 13, 27, 0 }, { 9, 15, -4 } } do
			b.duo(s[1], s[2], s[3], 1, 1, 1, if i % 2 == 0 then d.C else WHITE, GLOW)
		end
		b.duo(9, 29, -8, 4, 2, 2, pale, FLAT)
		b.box(-1, 15, 8, 2, 15, 1, d.C, GLOW)
		for i, y in { 17, 22, 27 } do
			b.box(-1, y, 8, 2, 3, 4 + i % 2, bone, FLAT)
		end
		-- đầu nhỏ, bốn mắt, sừng ôm vương miện
		local h = pen("Head", 0, 33, -4)
		h.drum(-5, 31, -12, 10, 9, 10, pale, nil, 2)
		h.duo(1, 35, -13, 4, 2, 1, d.C, GLOW)
		h.duo(2, 38, -13, 2, 1, 2, d.C, GLOW)
		h.duo(1, 35, -13, 1, 1, 1, WHITE, GLOW)
		h.duo(1, 37, -13, 4, 1, 1, dark, FLAT)
		h.box(-4, 32, -12, 8, 1, 1, INK, FLAT)
		h.duo(1, 31, -13, 1, 2, 1, bone, FLAT)
		h.duo(3, 31, -13, 1, 3, 1, bone, FLAT)
		h.box(-5, 40, -12, 10, 2, 10, gold, STEEL)
		h.box(-1, 41, -13, 2, 5, 2, gold, STEEL)
		h.duo(4, 42, -12, 1, 3, 2, gold, STEEL)
		h.box(-1, 42, -14, 2, 2, 1, d.C, GLOW)
		h.duo(5, 37, -8, 5, 4, 4, dark, FLAT)
		h.duo(9, 38, -8, 4, 6, 4, dark, FLAT)
		h.duo(10, 44, -8, 3, 5, 3, flare, FLAT)
		h.duo(8, 48, -8, 3, 3, 2, d.C, GLOW)
		-- tay
		local a = pen("Arm", 15, 29, 0, true)
		a.drum(12, 24, -6, 10, 9, 12, pale, nil, 2)
		a.box(14, 33, -3, 3, 5, 3, bone, FLAT)
		a.box(18, 32, 0, 3, 4, 3, bone, FLAT)
		a.box(13, 16, -4, 7, 9, 7, dark, FLAT)
		a.drum(12, 8, -9, 9, 9, 12, skin, nil, 2)
		a.box(12, 14, -10, 9, 2, 14, gold, STEEL)
		a.box(15, 10, -10, 3, 3, 1, d.C, GLOW)
		local r = pen("ArmR", 15, 29, 0)
		r.box(12, 5, -12, 9, 4, 9, dark, FLAT)
		for _, x in { 12, 15, 18 } do
			r.box(x, 1, -14, 2, 5, 3, bone, FLAT)
			r.box(x, 0, -15, 1, 2, 2, d.C, GLOW)
		end
		-- hành tinh trong tay trái, bị cắn một góc
		local l = pen("ArmL", -15, 29, 0)
		l.box(-21, 7, -11, 9, 3, 9, dark, FLAT)
		local sea, land = rgb(62, 142, 240), rgb(96, 206, 112)
		l.drum(-21, 11, -21, 10, 8, 10, sea, FLAT, 2)
		l.box(-19, 10, -19, 6, 10, 6, sea, FLAT)
		l.box(-21, 14, -19, 4, 4, 1, land, FLAT)
		l.box(-20, 15, -21, 4, 3, 1, land, FLAT)
		l.box(-16, 12, -21, 3, 2, 1, land, FLAT)
		l.box(-18, 19, -18, 4, 1, 3, WHITE, FLAT)
		l.box(-13, 16, -21, 2, 3, 3, d.C, GLOW)
		l.box(-22, 9, -13, 2, 6, 2, bone, FLAT)
		l.box(-12, 9, -13, 2, 6, 2, bone, FLAT)
		-- áo choàng tinh vân
		local c = pen("Cape", 0, 31, 8)
		c.box(-13, 14, 9, 26, 17, 1, flare, FLAT)
		c.box(-15, 5, 10, 30, 10, 1, lo(flare, 0.3), FLAT)
		for i = -2, 2 do
			c.box(i * 6 - 2, 1 + i % 2 * 2, 10, 4, 5, 1, dark, FLAT)
			c.box(i * 5 - 1, 10 + (i * 7) % 12, 11, 1, 1, 1, WHITE, GLOW)
		end
		c.box(-9, 17, 10, 7, 3, 1, d.C, FLAT)
		c.box(2, 21, 10, 8, 3, 1, hi(flare, 0.3), FLAT)
		-- hành tinh bay quanh
		local o = pen("Orbit", 0, 26, 0)
		o.drum(16, 34, 10, 6, 5, 6, rgb(255, 176, 96), FLAT)
		o.box(14, 36, 12, 10, 1, 2, hi(gold, 0.4), FLAT)
		o.box(18, 36, 8, 2, 1, 10, hi(gold, 0.4), FLAT)
		o.drum(-22, 38, 6, 5, 5, 5, rgb(146, 226, 236), FLAT)
		o.box(-2, 40, 19, 4, 4, 4, rgb(214, 200, 224), FLAT)
		o.box(-2, 42, 19, 2, 1, 1, dark, FLAT)
	end,
}

-- Pha lê nuôi khiên: lõi sáng trong vỏ kính, bệ đá khắc rune
Raid.raidcrystal = {
	Size = 1.15, Height = 8,
	Parents = {},
	Draw = function(pen, d)
		local rock, pale = rgb(84, 80, 120), rgb(126, 122, 170)
		local b = pen()
		b.drum(-9, 0, -9, 18, 2, 18, rock, FLAT, 3)
		b.drum(-7, 2, -7, 14, 2, 14, pale, FLAT, 3)
		for _, s in { { -1, -10 }, { -1, 9 } } do
			b.box(s[1] - 1, 0, s[2], 4, 2, 1, d.C, GLOW)
		end
		b.duo(9, 0, -2, 1, 2, 4, d.C, GLOW)
		b.duo(7, 2, -8, 2, 6, 2, rock)
		b.duo(7, 2, 6, 2, 6, 2, rock)
		b.duo(6, 8, -7, 2, 2, 2, d.A, GLOW)
		b.duo(6, 8, 5, 2, 2, 2, d.A, GLOW)
		-- trụ pha lê thuôn hai đầu
		local glass = clear(0.2)
		b.box(-2, 5, -2, 4, 24, 4, d.C, GLOW)
		b.drum(-3, 6, -3, 6, 4, 6, d.B, glass)
		b.drum(-5, 10, -5, 10, 13, 10, d.A, glass, 2)
		b.drum(-4, 23, -4, 8, 4, 8, hi(d.A, 0.25), glass)
		b.box(-2, 29, -2, 4, 3, 4, hi(d.A, 0.5), FLAT)
		b.box(-1, 32, -1, 2, 2, 2, WHITE, FLAT)
		b.box(-4, 13, -6, 2, 8, 1, WHITE, FLAT)
		b.duo(5, 4, -1, 3, 9, 3, d.B)
		b.duo(6, 13, 0, 1, 2, 1, d.C, FLAT)
		b.box(-3, 4, 5, 3, 11, 3, d.B)
		b.box(1, 4, -8, 3, 6, 3, d.B, FLAT)
		local o = pen("Orbit", 0, 18, 0)
		for i = 0, 3 do
			local g = i / 4 * math.pi * 2 + 0.7
			local x, z, y = math.round(math.cos(g) * 9), math.round(math.sin(g) * 9), 14 + i % 2 * 6
			o.box(x - 1, y, z - 1, 2, 5, 2, d.A, FLAT)
			o.box(x - 1, y + 5, z - 1, 1, 1, 1, WHITE, FLAT)
			o.box(x, y - 1, z, 1, 1, 1, d.B, FLAT)
		end
	end,
}

return Raid
