-- Rừng cổ thụ: Forest Wolf, Goblin, Treant, Venom Spider, Elder Treant.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, STEEL = Brush.FLAT, Brush.GLOW, Brush.STEEL
local INK, WHITE, GOLD = Brush.INK, Brush.WHITE, Brush.GOLD
local hi, lo = Brush.hi, Brush.lo
local PINK, MOUTH = rgb(232, 132, 140), rgb(98, 28, 50)

local Forest = {}

-- Sói lưng gù: bờm dựng, ức lông sáng, đuôi xù
Forest.wolf = {
	Size = 1.1, Height = 4.8,
	Parents = { Head = "Body", Jaw = "Head", EarL = "Head", EarR = "Head", Tail = "Body" },
	Draw = function(pen, d)
		local pale = rgb(206, 204, 206)
		local b = pen("Body", 0, 9, 0)
		b.pipe(-5, 7, -5, 10, 10, 7, d.A, nil, 2)
		b.pipe(-4, 8, 2, 8, 7, 7, d.A, nil, 1)
		b.box(-3, 7, -3, 6, 1, 11, pale, FLAT)
		b.box(-3, 5, -8, 6, 8, 3, pale)
		b.duo(3, 8, -7, 2, 6, 2, pale, FLAT)
		b.box(-2, 4, -8, 4, 1, 2, WHITE, FLAT)
		-- bờm răng cưa dọc sống lưng
		b.box(-4, 15, -7, 8, 4, 6, d.B)
		b.duo(4, 12, -6, 2, 5, 4, d.B)
		b.box(-3, 19, -5, 6, 1, 3, lo(d.B), FLAT)
		b.box(-3, 17, -1, 6, 1, 3, d.B, FLAT)
		b.box(-2, 18, -1, 4, 1, 2, lo(d.B), FLAT)
		b.box(-2, 15, 2, 4, 1, 6, d.B, FLAT)
		b.box(-1, 16, 3, 2, 1, 2, lo(d.B), FLAT)
		-- đầu cúi thấp, mày cau
		local h = pen("Head", 0, 14, -6)
		h.pipe(-4, 11, -12, 8, 7, 6, d.A, nil, 1)
		h.box(-3, 17, -11, 6, 1, 4, d.B, FLAT)
		h.duo(4, 10, -10, 1, 5, 4, pale, FLAT)
		h.duo(3, 9, -10, 2, 2, 3, pale, FLAT)
		h.box(-2, 12, -16, 4, 3, 5, pale)
		h.box(-1, 14, -16, 2, 1, 5, d.B, FLAT)
		h.box(-1, 14, -17, 2, 1, 1, INK, FLAT)
		h.duo(1, 11, -16, 1, 1, 1, WHITE, FLAT)
		h.duo(2, 14, -12, 2, 2, 1, d.C, GLOW)
		h.duo(2, 14, -12, 1, 1, 1, INK, FLAT)
		h.duo(1, 16, -13, 3, 1, 2, d.B, FLAT)
		h.duo(1, 15, -13, 1, 1, 1, d.B, FLAT)
		local j = pen("Jaw", 0, 11, -11)
		j.box(-2, 10, -15, 4, 1, 5, pale, FLAT)
		j.box(-1, 11, -14, 2, 1, 3, PINK, FLAT)
		local e = pen("Ear", 3, 17, -8, true)
		e.box(2, 17, -9, 3, 3, 2, d.A, FLAT)
		e.box(3, 20, -9, 2, 2, 2, d.B, FLAT)
		e.box(3, 22, -8, 1, 1, 1, d.B, FLAT)
		e.box(3, 18, -9, 1, 2, 1, PINK, FLAT)
		-- chân: vai và đùi dày, bàn chân sáng
		local f = pen("FrontLeg", 4, 9, -3, true)
		f.box(2, 4, -5, 4, 6, 5, d.A)
		f.box(3, 1, -4, 2, 4, 3, lo(d.A, 0.15), FLAT)
		f.box(2, 0, -6, 4, 2, 4, pale, FLAT)
		local g = pen("BackLeg", 3, 10, 6, true)
		g.box(2, 5, 4, 4, 7, 6, d.A)
		g.box(3, 2, 7, 2, 4, 3, lo(d.A, 0.15), FLAT)
		g.box(2, 0, 5, 4, 2, 4, pale, FLAT)
		local t = pen("Tail", 0, 13, 8)
		t.box(-1, 11, 8, 2, 3, 3, d.A, FLAT)
		t.pipe(-3, 8, 10, 6, 6, 5, d.B, nil, 1)
		t.box(-2, 7, 14, 4, 5, 3, pale)
		t.box(-1, 7, 17, 2, 2, 1, WHITE, FLAT)
	end,
}

-- Goblin lùn: đầu to tai dài, bao tải ăn trộm sau lưng, dao cong
Forest.goblin = {
	Size = 1.1, Height = 5,
	Parents = { Head = "Body", EarL = "Head", EarR = "Head", ArmL = "Body", ArmR = "Body" },
	Draw = function(pen, d)
		local skin, vest, red = d.A, d.B, rgb(196, 52, 52)
		local sack, belt = rgb(206, 172, 116), rgb(74, 46, 40)
		local leg = pen("Leg", 3, 6, 0, true)
		leg.box(1, 2, -2, 4, 4, 4, lo(vest, 0.3), FLAT)
		leg.box(1, 0, -5, 4, 2, 7, skin)
		leg.box(1, 0, -6, 3, 1, 1, hi(skin, 0.2), FLAT)
		local b = pen("Body", 0, 6, 0)
		b.drum(-5, 5, -3, 10, 8, 7, vest)
		b.box(-2, 7, -4, 4, 5, 2, hi(skin, 0.22), FLAT)
		b.drum(-5, 5, -4, 10, 2, 9, belt, FLAT)
		b.box(-1, 5, -5, 2, 2, 1, GOLD, STEEL)
		b.box(5, 3, -3, 2, 3, 4, hi(vest, 0.15), FLAT)
		b.box(5, 5, -4, 2, 1, 5, belt, FLAT)
		b.drum(-6, 11, -4, 12, 2, 8, rgb(226, 208, 176), FLAT)
		-- bao tải chiến lợi phẩm
		b.drum(-5, 5, 5, 10, 7, 6, sack, nil, 2)
		b.box(-2, 12, 6, 4, 1, 3, red, FLAT)
		b.box(-3, 13, 5, 6, 2, 5, hi(sack, 0.2), FLAT)
		b.box(-1, 7, 11, 3, 3, 1, vest, FLAT)
		b.box(-1, 15, 6, 2, 1, 2, GOLD, STEEL)
		b.box(1, 14, 8, 1, 2, 1, GOLD, STEEL)
		-- đầu
		local h = pen("Head", 0, 13, -1)
		h.drum(-6, 13, -8, 12, 7, 10, skin)
		h.box(-4, 12, -7, 8, 1, 6, lo(skin, 0.15), FLAT)
		h.duo(1, 16, -8, 4, 2, 1, rgb(255, 240, 130), FLAT)
		h.duo(2, 16, -8, 1, 2, 1, rgb(220, 40, 40), FLAT)
		h.duo(1, 18, -9, 3, 1, 2, lo(skin, 0.4), FLAT)
		h.duo(4, 19, -9, 2, 1, 2, lo(skin, 0.4), FLAT)
		h.box(-1, 14, -11, 2, 4, 3, rgb(178, 150, 84), FLAT)
		h.duo(1, 14, -10, 1, 2, 2, rgb(158, 128, 76), FLAT)
		h.box(-4, 13, -8, 8, 1, 1, MOUTH, FLAT)
		h.duo(3, 13, -9, 1, 2, 1, WHITE, FLAT)
		h.box(-2, 13, -8, 1, 1, 1, WHITE, FLAT)
		-- khăn đỏ buộc đầu
		h.drum(-6, 20, -8, 12, 2, 10, red, FLAT)
		h.box(-4, 22, -6, 8, 1, 6, hi(red, 0.12), FLAT)
		h.box(-2, 19, 2, 3, 2, 2, lo(red, 0.2), FLAT)
		h.box(-1, 15, 3, 2, 4, 1, red, FLAT)
		h.box(-3, 20, -8, 1, 1, 1, WHITE, FLAT)
		h.box(2, 21, -8, 1, 1, 1, WHITE, FLAT)
		local e = pen("Ear", 6, 17, -3, true)
		e.box(6, 15, -4, 3, 4, 2, skin, FLAT)
		e.box(9, 16, -3, 3, 3, 2, skin, FLAT)
		e.box(12, 18, -2, 2, 2, 1, lo(skin, 0.15), FLAT)
		e.box(6, 16, -4, 3, 2, 1, PINK, FLAT)
		e.box(9, 17, -3, 2, 1, 1, PINK, FLAT)
		pen("EarR", 6, 17, -3).box(8, 12, -4, 1, 3, 1, GOLD, STEEL)
		-- tay khẳng khiu, cổ tay quấn vải
		local a = pen("Arm", 7, 12, 0, true)
		a.box(6, 6, -2, 3, 6, 3, skin)
		a.box(6, 4, -4, 3, 3, 5, lo(rgb(226, 208, 176), 0.1), FLAT)
		a.box(6, 3, -6, 3, 3, 3, hi(skin, 0.1), FLAT)
		pen("ArmR", 7, 12, 0).side({
			"wS........",
			"wSS.......",
			"wSSS......",
			".wSSSS.G..",
			"..wwSSSGhh",
			"....wwwG..",
		}, { w = { WHITE, STEEL }, S = { rgb(156, 168, 196), STEEL }, G = { GOLD, STEEL }, h = { belt } }, 7, 3, -15)
	end,
}

-- Người cây: thân xoắn, mặt khắc trong hốc, tổ chim trên tán lá
Forest.treant = {
	Size = 1.15, Height = 7.8,
	Parents = { Canopy = "Body", ArmL = "Body", ArmR = "Body" },
	Draw = function(pen, d)
		local dark, moss = lo(d.A, 0.4), rgb(132, 168, 74)
		local leg = pen("Leg", 4, 7, 0, true)
		leg.box(1, 2, -3, 6, 6, 7, d.A)
		leg.box(0, 0, -5, 8, 2, 10, lo(d.A, 0.18), FLAT)
		leg.box(1, 0, -8, 2, 1, 3, d.A, FLAT)
		leg.box(5, 0, -7, 2, 1, 2, d.A, FLAT)
		leg.box(8, 0, -2, 2, 1, 3, d.A, FLAT)
		-- thân lệch từng khúc cho có dáng xoắn
		local b = pen("Body", 0, 8, 0)
		b.drum(-6, 7, -5, 11, 5, 10, lo(d.A, 0.1), FLAT, 2)
		b.drum(-6, 12, -6, 11, 5, 11, d.A, FLAT, 2)
		b.drum(-6, 17, -6, 12, 6, 11, hi(d.A, 0.07), FLAT, 2)
		for _, s in { { -7, 9, -2, 8 }, { 5, 13, 0, 5 }, { -5, 8, 5, 9 }, { 2, 10, 5, 11 }, { 5, 8, -3, 4 }, { -7, 17, 2, 5 } } do
			b.box(s[1], s[2], s[3], 1, s[4], 2, dark, FLAT)
		end
		b.duo(1, 16, -6, 4, 4, 1, INK, FLAT)
		b.duo(2, 17, -6, 2, 2, 1, d.C, GLOW)
		b.duo(1, 20, -8, 3, 1, 3, hi(d.A, 0.25), FLAT)
		b.duo(4, 21, -8, 3, 2, 3, hi(d.A, 0.25), FLAT)
		b.box(-1, 13, -9, 2, 5, 3, hi(d.A, 0.2))
		b.box(1, 15, -9, 2, 1, 1, moss, FLAT)
		b.box(-4, 10, -6, 8, 3, 1, INK, FLAT)
		b.box(-3, 12, -6, 1, 1, 1, d.A, FLAT)
		b.box(1, 12, -6, 2, 1, 1, d.A, FLAT)
		b.box(-1, 10, -6, 2, 1, 1, d.A, FLAT)
		-- râu rêu
		b.box(-5, 8, -7, 10, 2, 2, moss, FLAT)
		b.box(-4, 5, -7, 3, 3, 2, moss, FLAT)
		b.box(1, 4, -7, 2, 4, 2, hi(moss, 0.2), FLAT)
		-- nấm bậc thang bên hông
		b.box(5, 12, -4, 3, 1, 3, rgb(236, 142, 70), FLAT)
		b.box(-9, 14, -1, 3, 1, 3, rgb(236, 142, 70), FLAT)
		-- tay cành
		local a = pen("Arm", 9, 20, 0, true)
		a.box(6, 17, -3, 6, 4, 6, d.A, FLAT)
		a.box(10, 11, -2, 3, 6, 4, dark, FLAT)
		a.box(10, 5, -4, 5, 7, 6, d.A)
		a.box(15, 8, -2, 2, 2, 2, moss, FLAT)
		a.box(10, 1, -5, 2, 4, 2, dark, FLAT)
		a.box(13, 0, -5, 2, 5, 2, dark, FLAT)
		a.box(11, 2, 0, 2, 3, 2, dark, FLAT)
		a.box(7, 21, -3, 6, 2, 6, d.B, FLAT)
		a.box(8, 23, -2, 4, 1, 4, hi(d.B, 0.2), FLAT)
		-- tán lá ba tầng
		local c = pen("Canopy", 0, 23, 0)
		c.drum(-9, 23, -8, 18, 4, 17, lo(d.B, 0.12), FLAT, 4)
		c.drum(-8, 27, -7, 16, 3, 15, d.B, FLAT, 4)
		c.drum(-6, 30, -5, 11, 3, 11, hi(d.B, 0.16), FLAT, 3)
		c.box(-12, 24, -4, 4, 4, 7, d.B)
		c.box(8, 25, -2, 4, 4, 7, d.B)
		c.box(-6, 21, -9, 3, 3, 2, d.B, FLAT)
		c.box(5, 22, -8, 3, 2, 2, hi(d.B, 0.16), FLAT)
		for _, f in { { -8, 26, -7 }, { 4, 28, -8 }, { 8, 24, 4 }, { -4, 27, 8 } } do
			c.box(f[1], f[2], f[3], 2, 2, 2, rgb(238, 70, 70), FLAT)
		end
		c.drum(-4, 33, -3, 6, 1, 6, rgb(214, 176, 110), FLAT)
		c.box(-2, 34, -2, 2, 2, 3, rgb(88, 176, 255), FLAT)
		c.box(-2, 36, -2, 2, 1, 2, rgb(140, 206, 255), FLAT)
		c.box(-2, 35, -3, 1, 1, 1, GOLD, FLAT)
	end,
}

-- Nhện độc: bụng to có hoa văn đồng hồ cát, tám chân gập, tám mắt
Forest.spider = {
	Size = 1.1, Height = 4.1,
	Parents = { Jaw = "Body", Tail = "Body" },
	Draw = function(pen, d)
		local b = pen("Body", 0, 7, 0)
		b.drum(-5, 5, -6, 10, 5, 9, d.A, nil, 2)
		b.box(-3, 10, -5, 6, 1, 6, hi(d.A, 0.18), FLAT)
		b.pipe(-4, 5, -10, 8, 6, 5, d.B, nil, 1)
		b.duo(1, 6, -11, 3, 3, 2, d.C, GLOW)
		b.duo(1, 6, -11, 1, 2, 1, INK, FLAT)
		b.box(-3, 8, -11, 1, 1, 1, WHITE, FLAT)
		b.box(2, 8, -11, 1, 1, 1, WHITE, FLAT)
		b.duo(1, 10, -10, 1, 1, 1, d.C, GLOW)
		b.duo(3, 10, -9, 1, 1, 1, d.C, GLOW)
		b.duo(4, 7, -8, 1, 1, 1, d.C, GLOW)
		local j = pen("Jaw", 0, 5, -9)
		j.duo(1, 3, -12, 2, 3, 4, hi(d.A, 0.12), FLAT)
		j.duo(1, 1, -12, 1, 2, 1, WHITE, FLAT)
		j.duo(1, 0, -12, 1, 1, 1, d.C, GLOW)
		j.duo(4, 4, -13, 1, 2, 5, d.A, FLAT)
		j.duo(4, 2, -14, 1, 3, 1, d.A, FLAT)
		-- bụng: cuống thắt, sọc ngang, hoa văn độc
		local t = pen("Tail", 0, 8, 3)
		t.box(-2, 7, 2, 4, 3, 2, d.B, FLAT)
		t.pipe(-5, 6, 4, 10, 10, 2, d.A, nil, 2)
		t.pipe(-7, 5, 6, 14, 12, 4, d.B, nil, 3)
		t.pipe(-7, 5, 10, 14, 12, 2, d.A, nil, 3)
		t.pipe(-6, 6, 12, 12, 10, 2, d.B, nil, 2)
		t.box(-4, 7, 14, 8, 7, 1, d.A, FLAT)
		t.box(-1, 6, 15, 2, 2, 1, hi(d.A, 0.3), FLAT)
		t.box(-2, 17, 7, 4, 1, 1, d.C, GLOW)
		t.box(-1, 17, 8, 2, 1, 2, d.C, GLOW)
		t.box(-2, 17, 10, 4, 1, 1, d.C, GLOW)
		t.duo(1, 11, 15, 2, 2, 1, d.C, GLOW)
		t.box(-1, 9, 15, 2, 1, 1, d.C, GLOW)
		-- bốn đôi chân toả ra
		for i, s in { { -5, -8, -11 }, { -3, -4, -5 }, { 0, 2, 4 }, { 2, 6, 10 } } do
			local leg = pen(if i % 2 == 1 then "FrontLeg" else "BackLeg", 4, 7, 0, true)
			leg.box(4, 7, s[1], 3, 2, 2, d.A, FLAT)
			leg.box(6, 9, (s[1] + s[2]) // 2, 3, 3, 2, d.A, FLAT)
			leg.box(8, 12, s[2], 3, 2, 2, d.C:Lerp(d.A, 0.35), FLAT)
			leg.box(11, 6, (s[2] + s[3]) // 2, 2, 7, 2, d.B, FLAT)
			leg.box(12, 0, s[3], 1, 7, 1, hi(d.A, 0.25), FLAT)
		end
	end,
}

-- Trùm: cây cổ thụ sừng gỗ, râu rêu, tim phép trong hốc thân
Forest.elder = {
	Size = 1, Height = 8.9,
	Parents = { Head = "Body", Jaw = "Head", Canopy = "Body", ArmL = "Body", ArmR = "Body" },
	Draw = function(pen, d)
		local bark, dark, pale = d.A, lo(d.A, 0.4), hi(d.A, 0.22)
		local moss, bone = rgb(128, 172, 84), rgb(206, 184, 142)
		local pink = rgb(255, 170, 200)
		local leg = pen("Leg", 6, 10, 0, true)
		leg.drum(2, 3, -5, 9, 8, 11, bark, nil, 2)
		leg.drum(0, 0, -7, 13, 3, 14, lo(bark, 0.15), FLAT, 3)
		for _, s in { { 1, -11, 3, 2, 5 }, { 6, -10, 3, 2, 4 }, { 11, -5, 5, 2, 3 }, { 11, 3, 4, 1, 3 }, { 4, 6, 3, 2, 4 } } do
			leg.box(s[1], 0, s[2], s[3], s[4], s[5], bark, FLAT)
		end
		leg.box(6, 3, -7, 4, 2, 3, moss, FLAT)
		leg.box(4, 4, -6, 1, 7, 1, dark, FLAT)
		leg.box(8, 6, -6, 1, 5, 1, pale, FLAT)
		-- thân
		local b = pen("Body", 0, 10, 0)
		b.drum(-10, 9, -7, 20, 8, 14, bark, nil, 3)
		b.drum(-12, 17, -7, 24, 9, 15, bark, nil, 4)
		b.drum(-9, 26, -5, 18, 3, 13, lo(bark, 0.1), FLAT, 3)
		for i, s in { { -9, 9, -7, 12 }, { 7, 10, -8, 11 }, { -6, 9, 7, 16 }, { -1, 10, 7, 18 }, { 4, 9, 7, 14 }, { 9, 12, 5, 12 }, { -10, 11, 4, 12 } } do
			b.box(s[1], s[2], s[3], 2, s[4], 1, if i % 2 == 1 then dark else pale, FLAT)
		end
		b.duo(12, 18, -2, 1, 6, 2, dark, FLAT)
		-- hốc tim: lõi phép sau nan gỗ
		b.box(-5, 10, -8, 10, 7, 1, pale, FLAT)
		b.box(-4, 11, -8, 8, 5, 1, INK, FLAT)
		b.box(-2, 11, -9, 4, 4, 2, d.C, GLOW)
		b.box(-1, 12, -9, 2, 2, 1, WHITE, GLOW)
		b.box(-3, 10, -10, 1, 7, 2, bark, FLAT)
		b.box(2, 10, -10, 1, 7, 2, bark, FLAT)
		-- đầu nhô ra trước
		local h = pen("Head", 0, 26, -6)
		h.drum(-7, 21, -15, 14, 11, 11, hi(bark, 0.08), nil, 2)
		h.duo(1, 25, -15, 5, 4, 1, INK, FLAT)
		h.duo(2, 25, -15, 3, 2, 1, d.C, GLOW)
		h.duo(3, 27, -15, 1, 1, 1, d.C, GLOW)
		h.duo(3, 25, -15, 1, 1, 1, WHITE, GLOW)
		h.duo(1, 29, -18, 3, 2, 5, dark, FLAT)
		h.duo(3, 30, -18, 5, 2, 6, bark, FLAT)
		h.duo(5, 32, -17, 3, 1, 5, moss, FLAT)
		h.box(-2, 23, -19, 4, 3, 5, pale)
		h.box(-1, 26, -17, 2, 4, 3, pale, FLAT)
		h.duo(5, 22, -16, 2, 3, 3, pale, FLAT)
		h.box(-4, 21, -16, 8, 1, 2, INK, FLAT)
		-- râu rêu nhiều lớp, điểm hoa
		local j = pen("Jaw", 0, 22, -10)
		j.box(-6, 17, -17, 12, 4, 5, moss)
		j.duo(1, 20, -19, 5, 2, 3, hi(moss, 0.25), FLAT)
		j.duo(5, 18, -18, 2, 3, 3, hi(moss, 0.25), FLAT)
		j.box(-5, 12, -17, 10, 5, 4, moss, FLAT)
		j.box(-3, 8, -16, 6, 4, 3, lo(moss, 0.12), FLAT)
		j.box(-1, 5, -16, 2, 3, 2, lo(moss, 0.12), FLAT)
		for i, x in { -5, -2, 1, 4 } do
			j.box(x, 10 + i % 2 * 2, -18, 1, 8, 1, if i % 2 == 0 then hi(moss, 0.4) else lo(moss, 0.25), FLAT)
		end
		j.box(-4, 15, -19, 2, 2, 1, pink, FLAT)
		j.box(2, 12, -19, 2, 2, 1, WHITE, FLAT)
		-- sừng gỗ, đầu nhánh nảy lá, đèn quả sáng
		h.duo(3, 32, -12, 3, 4, 3, bone)
		h.duo(5, 35, -12, 3, 3, 3, bone, FLAT)
		h.duo(7, 37, -12, 6, 2, 3, bone, FLAT)
		h.duo(12, 38, -12, 2, 5, 2, hi(bone, 0.3), FLAT)
		h.duo(8, 39, -12, 2, 4, 2, hi(bone, 0.3), FLAT)
		h.duo(4, 38, -13, 2, 4, 2, hi(bone, 0.3), FLAT)
		h.duo(12, 34, -14, 2, 2, 3, hi(bone, 0.3), FLAT)
		h.duo(11, 43, -13, 4, 2, 4, hi(d.B, 0.2), FLAT)
		h.duo(7, 43, -13, 3, 1, 3, d.B, FLAT)
		h.duo(10, 33, -11, 1, 4, 1, moss, FLAT)
		h.duo(9, 30, -12, 3, 3, 3, d.C, GLOW)
		-- tán lá như áo choàng sau vai
		local c = pen("Canopy", 0, 28, 4)
		c.drum(-15, 26, -2, 30, 5, 17, lo(d.B, 0.16), FLAT, 5)
		c.drum(-13, 31, -2, 26, 4, 16, d.B, FLAT, 5)
		c.drum(-10, 35, 0, 20, 3, 13, hi(d.B, 0.14), FLAT, 4)
		c.drum(-6, 38, 2, 12, 2, 9, hi(d.B, 0.28), FLAT, 3)
		for i, s in { { -14, 22, 6, 5, 4, 6 }, { 9, 21, 7, 5, 5, 6 }, { -5, 22, 13, 9, 5, 3 }, { -17, 28, 2, 4, 4, 7 }, { 13, 29, 3, 4, 4, 7 }, { -2, 18, 14, 4, 4, 2 } } do
			c.box(s[1], s[2], s[3], s[4], s[5], s[6], if i % 2 == 0 then d.B else hi(d.B, 0.14), FLAT)
		end
		for _, s in { { -9, 34, -3 }, { 6, 32, -3 }, { -14, 30, 8 }, { 10, 35, 6 }, { -3, 37, 12 }, { 3, 28, 15 }, { 12, 31, 12 }, { -8, 27, 15 } } do
			c.box(s[1], s[2], s[3], 2, 2, 2, pink, FLAT)
		end
		-- tay: vai rêu, dây leo quấn, ngón rễ
		local a = pen("Arm", 14, 23, 0, true)
		a.drum(11, 18, -6, 8, 7, 11, bark, nil, 2)
		a.box(12, 25, -5, 6, 1, 9, moss, FLAT)
		a.box(13, 26, -3, 4, 1, 5, hi(moss, 0.2), FLAT)
		a.box(13, 12, -4, 5, 7, 7, dark)
		a.drum(12, 3, -8, 8, 10, 11, hi(bark, 0.08), nil, 2)
		a.box(12, 9, -9, 8, 1, 12, moss, FLAT)
		a.box(13, 6, -9, 1, 5, 1, pale, FLAT)
		a.box(17, 4, -9, 1, 5, 1, dark, FLAT)
		a.box(20, 7, -4, 3, 3, 3, d.B, FLAT)
		a.box(12, -0, -11, 2, 5, 3, pale, FLAT)
		a.box(15, 0, -12, 2, 4, 4, pale, FLAT)
		a.box(18, 0, -10, 2, 5, 3, pale, FLAT)
		a.box(12, 0, 1, 3, 4, 2, pale, FLAT)
	end,
}

return Forest
