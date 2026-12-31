-- Sa mạc: Sand Scorpion, Mummy, Sand Golem, Vulture, Undying Pharaoh.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, METAL, STEEL = Brush.FLAT, Brush.GLOW, Brush.METAL, Brush.STEEL
local INK, WHITE, GOLD = Brush.INK, Brush.WHITE, Brush.GOLD
local hi, lo = Brush.hi, Brush.lo

local Desert = {}

-- Bọ cạp: hai càng lớn, thân đốt, đuôi cong qua đầu
Desert.scorpion = {
	Size = 1.1, Height = 4.9,
	Parents = { ArmL = "Body", ArmR = "Body", Tail = "Body" },
	Moves = { Sting = true, Reach = 1.5 },
	Draw = function(pen, d)
		local dark, pale = lo(d.B, 0.25), hi(d.A, 0.3)
		local b = pen("Body", 0, 4, 0)
		b.drum(-6, 3, -8, 12, 4, 8, d.A, nil, 2)
		b.box(-4, 7, -7, 8, 1, 6, pale, FLAT)
		b.box(-1, 7, -7, 2, 1, 6, d.B, FLAT)
		b.pipe(-6, 2, 0, 12, 6, 2, d.B, FLAT)
		b.pipe(-5, 3, 2, 10, 5, 2, d.A, FLAT)
		b.pipe(-5, 2, 4, 10, 6, 2, d.B, FLAT)
		b.pipe(-4, 3, 6, 8, 5, 3, d.A, FLAT)
		b.duo(1, 4, -9, 3, 3, 2, d.C, GLOW)
		b.duo(1, 4, -9, 1, 2, 1, INK, FLAT)
		b.box(-3, 6, -9, 1, 1, 1, WHITE, FLAT)
		b.box(2, 6, -9, 1, 1, 1, WHITE, FLAT)
		b.duo(1, 7, -9, 4, 1, 3, d.B, FLAT)
		b.duo(1, 2, -11, 2, 2, 4, dark, FLAT)
		-- càng
		local a = pen("Arm", 6, 5, -5, true)
		a.box(6, 4, -8, 4, 2, 3, d.B, FLAT)
		a.box(9, 4, -11, 3, 3, 4, d.A, FLAT)
		a.pipe(7, 3, -16, 7, 6, 6, d.A, nil, 1)
		a.box(8, 9, -15, 5, 1, 4, pale, FLAT)
		a.box(11, 4, -21, 3, 4, 5, d.A, FLAT)
		a.box(10, 5, -22, 2, 2, 2, pale, FLAT)
		a.box(7, 4, -19, 2, 3, 3, pale, FLAT)
		a.box(9, 5, -17, 2, 2, 1, dark, FLAT)
		-- đuôi
		local t = pen("Tail", 0, 5, 9)
		t.box(-2, 4, 9, 4, 4, 3, d.B, FLAT)
		t.box(-3, 6, 11, 6, 5, 4, d.A)
		t.box(-2, 11, 13, 4, 1, 3, dark, FLAT)
		t.box(-3, 12, 12, 6, 4, 4, d.A)
		t.box(-2, 16, 11, 4, 1, 4, dark, FLAT)
		t.box(-3, 16, 7, 6, 4, 4, d.A)
		t.box(-2, 17, 6, 4, 3, 1, dark, FLAT)
		t.pipe(-3, 15, 1, 6, 6, 5, hi(d.C, 0.1), nil, 1)
		t.box(-1, 14, -1, 2, 3, 2, dark, FLAT)
		t.box(-1, 11, -2, 2, 4, 1, d.C, GLOW)
		-- tám chân
		for i, z in { -6, -2, 2, 6 } do
			local leg = pen(if i % 2 == 1 then "FrontLeg" else "BackLeg", 5, 4, 0, true)
			leg.box(5, 4, z, 4, 2, 2, d.B, FLAT)
			leg.box(8, 5, z, 2, 2, 2, d.A, FLAT)
			leg.box(10, 0, z, 1, 6, 2, dark, FLAT)
		end
	end,
}

-- Xác ướp: băng quấn lệch, một mắt sáng, hai tay chìa ra trước
Desert.mummy = {
	Size = 1.1, Height = 6.6,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Cape = "Body" },
	Moves = { Reach = 1.5 },
	Draw = function(pen, d)
		local pale, dark, flesh = hi(d.A, 0.4), lo(d.B, 0.15), rgb(84, 104, 98)
		local wrap = { a = { pale }, b = { d.A }, c = { d.B }, k = { INK }, f = { flesh } }
		local leg = pen("Leg", 3, 9, 0, true)
		leg.box(1, 2, -2, 4, 7, 4, d.A)
		leg.box(1, 0, -4, 4, 2, 7, d.B, FLAT)
		leg.box(0, 3, -3, 5, 1, 6, pale, FLAT)
		leg.box(1, 6, -3, 5, 1, 6, d.B, FLAT)
		local b = pen("Body", 0, 9, 0)
		b.drum(-5, 9, -3, 10, 4, 7, d.A, FLAT)
		b.drum(-6, 9, -4, 12, 2, 9, d.B, FLAT)
		b.drum(-6, 13, -4, 12, 7, 8, d.A, FLAT)
		b.art({
			"aabbbbbbcc",
			"cccaaabbbb",
			"bbbccccaaa",
			"kkfbbbbccc",
			"afkkkaabbb",
			"aaafkkkkbb",
			"cccaaaabbb",
		}, wrap, -5, 13, -4)
		for i, y in { 13, 16, 18 } do
			b.box(-6, y, if i == 2 then -3 else -2, 12, 1, 7, if i == 2 then d.B else pale, FLAT)
		end
		b.box(-5, 14, 4, 8, 1, 1, d.B, FLAT)
		b.box(-3, 17, 4, 8, 1, 1, pale, FLAT)
		-- bùa bọ hung
		b.box(-2, 11, -5, 4, 1, 1, GOLD, STEEL)
		b.box(-3, 9, -5, 6, 2, 1, GOLD, STEEL)
		b.box(-1, 9, -6, 2, 3, 1, d.C, GLOW)
		-- đầu
		local h = pen("Head", 0, 20, 0)
		h.drum(-5, 20, -5, 10, 9, 10, d.A, FLAT)
		h.box(-4, 29, -4, 8, 1, 8, d.B, FLAT)
		h.art({
			"aabbbbbc",
			"cccaaabb",
			"kkkkkcca",
			"kkkkkkkk",
			"bakkkkkk",
			"aaaabbbb",
			"bkkkkcca",
			"ccaaabbb",
		}, wrap, -4, 20, -5)
		h.box(1, 23, -6, 2, 3, 1, d.C, GLOW)
		h.box(3, 23, -6, 1, 2, 1, d.C, GLOW)
		h.box(2, 24, -7, 1, 1, 1, WHITE, GLOW)
		h.box(-3, 24, -5, 1, 1, 1, lo(d.C, 0.5), FLAT)
		h.box(-6, 26, -4, 12, 1, 9, pale, FLAT)
		h.box(-6, 22, -2, 12, 1, 7, d.B, FLAT)
		h.box(3, 29, 0, 2, 3, 1, pale, FLAT)
		h.box(5, 31, 0, 2, 1, 1, pale, FLAT)
		-- dải băng bay sau lưng
		local c = pen("Cape", 0, 19, 5)
		c.box(1, 8, 5, 2, 13, 1, pale, FLAT)
		c.box(0, 3, 6, 2, 6, 1, d.A, FLAT)
		c.box(-4, 11, 5, 2, 9, 1, d.B, FLAT)
		c.box(-5, 8, 6, 2, 4, 1, dark, FLAT)
		-- hai tay chìa ra, tay trái thấp hơn
		for _, s in { { "ArmR", 6, 15 }, { "ArmL", -10, 14 } } do
			local x, y = s[2] :: number, s[3] :: number
			local a = pen(s[1], x + 2, y + 2, 0)
			a.box(x, y, -3, 4, 5, 6, d.A)
			a.box(x, y, -12, 4, 4, 9, d.A, FLAT)
			a.box(x, y - 1, -5, 4, 5, 1, pale, FLAT)
			a.box(x, y, -8, 4, 5, 1, d.B, FLAT)
			a.box(x, y - 1, -11, 4, 6, 1, pale, FLAT)
			a.box(x, y + 1, -15, 4, 2, 3, flesh, FLAT)
			a.box(x, y, -17, 1, 2, 2, flesh, FLAT)
			a.box(x + 3, y, -17, 1, 2, 2, flesh, FLAT)
			a.box(x + 1, y - 6, -10, 2, 6, 1, d.A, FLAT)
			a.box(x + 2, y - 4, -6, 1, 4, 1, d.B, FLAT)
		end
	end,
}

-- Golem cát: đá tảng xếp bậc như kim tự tháp, khe hở lộ lõi sáng
Desert.sandgolem = {
	Size = 1.15, Height = 8.2,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body" },
	Draw = function(pen, d)
		local dark, pale = lo(d.B, 0.3), hi(d.A, 0.35)
		local leg = pen("Leg", 5, 8, 0, true)
		leg.box(2, 0, -5, 7, 3, 9, d.B)
		leg.box(3, 3, -3, 4, 1, 5, d.C, GLOW)
		leg.box(2, 4, -4, 6, 4, 7, d.A)
		local b = pen("Body", 0, 8, 0)
		b.box(-6, 8, -4, 12, 3, 8, d.B, FLAT)
		b.box(-1, 5, -5, 3, 6, 2, pale, FLAT)
		b.box(-4, 11, -3, 8, 1, 6, d.C, GLOW)
		b.drum(-7, 12, -4, 14, 4, 8, d.A)
		b.box(-5, 16, -3, 10, 1, 6, d.C, GLOW)
		b.drum(-9, 17, -5, 18, 8, 11, d.A)
		b.box(-7, 25, -3, 14, 1, 7, pale, FLAT)
		-- ấn mặt trời trên ngực
		b.box(-4, 18, -6, 8, 6, 1, d.B, FLAT)
		b.art({ "c.cc.c", "..cc..", ".cccc.", "c.cc.c" }, { c = { d.C, GLOW } }, -3, 19, -7)
		b.box(-9, 20, -4, 1, 3, 2, dark, FLAT)
		b.box(7, 17, -5, 1, 4, 1, dark, FLAT)
		b.box(5, 13, -4, 1, 3, 1, dark, FLAT)
		-- bia đá sau lưng
		b.box(-3, 15, 6, 6, 12, 2, d.B)
		b.box(-2, 27, 6, 4, 2, 2, pale, FLAT)
		b.box(-1, 17, 8, 2, 8, 1, d.C, GLOW)
		-- đầu bậc thang, khe mắt sáng
		local h = pen("Head", 0, 25, -2)
		h.box(-6, 25, -8, 12, 3, 10, d.B)
		h.box(-5, 28, -7, 10, 5, 9, d.A)
		h.box(-6, 32, -8, 12, 2, 10, pale, FLAT)
		h.box(-4, 34, -6, 8, 2, 7, d.A, FLAT)
		h.box(-2, 36, -4, 4, 1, 3, d.C, GLOW)
		h.box(-5, 29, -7, 10, 3, 1, INK, FLAT)
		h.duo(1, 29, -7, 3, 2, 1, d.C, GLOW)
		h.duo(1, 31, -7, 1, 1, 1, INK, FLAT)
		h.box(-1, 28, -8, 2, 4, 1, d.A, FLAT)
		for _, x in { -4, -1, 2 } do
			h.box(x, 25, -8, 2, 2, 1, dark, FLAT)
		end
		-- vai kim tự tháp, nắm đấm tảng
		local a = pen("Arm", 13, 22, 0, true)
		a.box(10, 19, -5, 8, 4, 10, d.B)
		a.box(11, 23, -4, 6, 2, 8, d.A, FLAT)
		a.box(12, 25, -2, 4, 2, 4, pale, FLAT)
		a.box(12, 18, -2, 4, 1, 4, d.C, GLOW)
		a.box(11, 13, -3, 6, 5, 6, d.A)
		a.box(12, 12, -2, 4, 1, 4, d.C, GLOW)
		a.box(10, 6, -5, 8, 6, 9, d.A)
		a.box(10, 8, -6, 8, 2, 11, d.B, FLAT)
		a.box(10, 1, -6, 8, 5, 9, hi(d.B, 0.12))
		a.box(12, 2, -7, 2, 3, 1, dark, FLAT)
		a.box(15, 2, -7, 2, 3, 1, dark, FLAT)
		-- xương rồng nở hoa trên vai trái
		local k = pen("ArmL", -13, 22, 0)
		k.box(-15, 27, -1, 2, 5, 2, rgb(98, 160, 84), FLAT)
		k.box(-17, 29, -1, 2, 2, 2, rgb(98, 160, 84), FLAT)
		k.box(-15, 32, -1, 2, 1, 2, rgb(255, 120, 170), FLAT)
	end,
}

-- Kền kền: lưng gù, cổ trọc dài, khăn lông cổ, mỏ khoằm, cánh xoè như bàn tay
Desert.vulture = {
	Size = 1.05, Height = 5.4,
	Parents = { Head = "Body", Jaw = "Head", WingL = "Body", WingR = "Body", Tail = "Body", LegL = "Body", LegR = "Body" },
	Draw = function(pen, d)
		local flesh, dark = rgb(226, 146, 128), lo(d.A, 0.4)
		local b = pen("Body", 0, 13, 0)
		b.pipe(-5, 8, -5, 10, 9, 7, d.A, nil, 2)
		b.pipe(-4, 9, 2, 8, 7, 4, d.A, nil, 1)
		b.box(-3, 17, -4, 6, 1, 7, hi(d.A, 0.18), FLAT)
		b.box(-3, 7, -4, 6, 1, 8, hi(d.A, 0.3), FLAT)
		b.pipe(-5, 11, -8, 10, 7, 4, d.B, nil, 2)
		b.duo(3, 9, -8, 2, 3, 2, d.B, FLAT)
		b.box(-1, 9, -9, 2, 3, 2, hi(d.B, 0.5), FLAT)
		b.duo(4, 16, -7, 2, 2, 2, hi(d.B, 0.5), FLAT)
		-- cổ chữ S, đầu trọc
		local h = pen("Head", 0, 15, -7)
		h.box(-2, 13, -11, 4, 4, 4, flesh, FLAT)
		h.box(-2, 16, -13, 4, 4, 4, lo(flesh, 0.12), FLAT)
		h.pipe(-3, 19, -17, 6, 6, 7, flesh, nil, 1)
		h.box(-3, 23, -16, 6, 1, 3, lo(flesh, 0.35), FLAT)
		h.duo(1, 21, -18, 2, 2, 1, rgb(255, 238, 120), GLOW)
		h.duo(1, 21, -18, 1, 1, 1, INK, FLAT)
		h.duo(1, 23, -18, 3, 1, 2, lo(flesh, 0.45), FLAT)
		h.box(-2, 19, -20, 4, 2, 3, d.C, FLAT)
		h.box(-1, 18, -22, 2, 3, 3, hi(d.C, 0.2), FLAT)
		h.box(-1, 16, -22, 2, 2, 1, INK, FLAT)
		h.box(-1, 25, -14, 1, 2, 1, INK, FLAT)
		h.box(1, 25, -12, 1, 1, 1, INK, FLAT)
		pen("Jaw", 0, 19, -17).box(-1, 17, -20, 2, 1, 4, lo(d.C, 0.2), FLAT)
		-- đuôi quạt
		local t = pen("Tail", 0, 11, 6)
		t.box(-3, 10, 6, 6, 2, 3, d.A, FLAT)
		t.box(-5, 10, 9, 3, 1, 4, dark, FLAT)
		t.box(-1, 10, 9, 2, 1, 5, dark, FLAT)
		t.box(2, 10, 9, 3, 1, 4, dark, FLAT)
		-- chân vuốt
		local leg = pen("Leg", 2, 8, 0, true)
		leg.box(1, 6, -1, 3, 3, 3, d.A, FLAT)
		leg.box(2, 3, 0, 1, 3, 1, d.C, FLAT)
		leg.box(1, 2, -3, 1, 1, 4, d.C, FLAT)
		leg.box(3, 2, -3, 1, 1, 4, d.C, FLAT)
		-- cánh: lông phủ sáng, lông bay sẫm, đầu cánh toè ngón
		local w = pen("Wing", 4, 15, -1, true)
		w.box(4, 14, -5, 6, 2, 8, d.A, FLAT)
		w.box(10, 15, -6, 5, 2, 9, d.A, FLAT)
		w.box(4, 16, -5, 6, 1, 3, hi(d.A, 0.25), FLAT)
		w.box(10, 17, -6, 5, 1, 3, hi(d.A, 0.25), FLAT)
		for i, s in { { 4, 14, 5 }, { 7, 14, 7 }, { 10, 15, 6 }, { 13, 15, 5 } } do
			w.box(s[1], s[2], 3, 2, 1, s[3] - 2, dark, FLAT)
			w.box(s[1], s[2], s[3] + 1, 2, 1, 1, d.B, FLAT)
			w.box(15, 16, i * 3 - 9, 5 - i, 1, 2, dark, FLAT)
		end
	end,
}

-- Trùm: Pharaoh bất tử, mặt nạ vàng, khăn nemes, cánh Isis và đĩa mặt trời
Desert.pharaoh = {
	Size = 0.9, Height = 9.3,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", WingL = "Body", WingR = "Body", Halo = "Body" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local gold, deep, linen = d.B, lo(d.B, 0.3), rgb(240, 230, 204)
		local blue, teal, tan = d.A, rgb(44, 176, 190), rgb(176, 124, 84)
		local red = rgb(214, 56, 60)
		-- chân quấn vải, giáp ống vàng
		local leg = pen("Leg", 4, 12, 0, true)
		leg.box(1, 2, -3, 5, 10, 6, linen)
		leg.box(1, 0, -6, 5, 2, 9, deep, FLAT)
		leg.box(1, 2, -4, 5, 5, 7, gold, METAL)
		leg.box(2, 4, -5, 3, 2, 1, d.C, GLOW)
		leg.box(1, 8, -4, 5, 1, 7, lo(linen, 0.2), FLAT)
		-- váy shendyt và tấm trước
		local b = pen("Body", 0, 14, 0)
		b.drum(-8, 8, -6, 16, 4, 12, linen, FLAT, 2)
		b.drum(-7, 12, -5, 14, 3, 10, hi(linen, 0.4), FLAT, 2)
		b.duo(4, 8, -6, 1, 4, 1, gold, FLAT)
		b.duo(8, 8, -2, 1, 4, 1, gold, FLAT)
		b.duo(3, 8, 6, 1, 4, 1, gold, FLAT)
		b.box(-3, 4, -8, 6, 11, 2, blue)
		b.duo(2, 4, -8, 1, 11, 1, gold, FLAT)
		b.box(-3, 3, -8, 6, 1, 2, gold, STEEL)
		b.box(-1, 11, -8, 2, 2, 1, d.C, GLOW)
		b.box(-1, 7, -8, 2, 2, 1, red, FLAT)
		b.drum(-8, 15, -6, 16, 2, 12, gold, STEEL, 2)
		b.box(-2, 14, -9, 4, 4, 2, hi(gold, 0.3), STEEL)
		b.box(-1, 15, -10, 2, 2, 1, red, GLOW)
		-- ngực giáp vàng, bọ hung có cánh
		b.drum(-6, 17, -4, 12, 4, 8, linen, FLAT)
		b.box(-6, 18, -5, 9, 1, 9, lo(linen, 0.22), FLAT)
		b.drum(-9, 21, -5, 18, 7, 11, gold, METAL, 2)
		b.art({
			"b....rr....b",
			"bbt.occo.tbb",
			".bbtoccotbb.",
			"...boccob...",
			".....oo.....",
		}, { b = { blue }, t = { teal }, o = { deep }, c = { d.C, GLOW }, r = { red, GLOW } }, -6, 21, -6)
		-- vòng cổ nhiều tầng
		b.drum(-10, 28, -6, 20, 1, 13, blue, FLAT, 3)
		b.drum(-9, 29, -6, 18, 1, 12, gold, STEEL, 3)
		b.drum(-7, 30, -5, 14, 1, 10, teal, FLAT, 2)
		-- mặt nạ
		local h = pen("Head", 0, 31, 0)
		h.box(-5, 31, -6, 10, 9, 10, hi(gold, 0.18))
		h.box(-4, 30, -6, 8, 1, 8, gold, FLAT)
		h.duo(1, 35, -6, 4, 2, 1, INK, FLAT)
		h.duo(2, 35, -6, 2, 2, 1, d.C, GLOW)
		h.box(-3, 36, -6, 1, 1, 1, WHITE, GLOW)
		h.box(2, 36, -6, 1, 1, 1, WHITE, GLOW)
		h.duo(1, 38, -7, 4, 1, 1, blue, FLAT)
		h.duo(4, 33, -6, 1, 2, 1, blue, FLAT)
		h.box(-1, 34, -7, 2, 3, 1, gold, FLAT)
		h.box(-2, 32, -6, 4, 1, 1, rgb(176, 84, 60), FLAT)
		h.box(-1, 26, -8, 2, 6, 2, blue, FLAT)
		h.box(-1, 28, -8, 2, 1, 2, gold, FLAT)
		h.box(-1, 25, -9, 2, 2, 2, gold, FLAT)
		-- khăn nemes sọc xanh vàng
		h.drum(-7, 40, -7, 14, 3, 14, blue, FLAT, 2)
		h.box(-6, 39, -7, 12, 1, 3, gold, STEEL)
		h.box(-4, 43, -5, 8, 1, 10, blue, FLAT)
		h.duo(3, 41, -7, 1, 3, 13, gold, FLAT)
		h.box(-1, 43, -4, 2, 1, 9, gold, FLAT)
		h.duo(5, 28, -4, 4, 12, 9, blue, FLAT)
		h.duo(9, 29, -3, 1, 8, 7, blue, FLAT)
		h.box(-8, 26, 4, 16, 14, 3, blue, FLAT)
		for _, y in { 29, 32, 35, 38 } do
			h.duo(5, y, -4, 4, 1, 9, gold, FLAT)
			h.box(-8, y, 5, 16, 1, 2, gold, FLAT)
		end
		h.duo(5, 20, -7, 4, 8, 3, blue, FLAT)
		for _, y in { 20, 23, 26 } do
			h.duo(5, y, -7, 4, 1, 3, gold, FLAT)
		end
		h.box(-2, 19, 5, 4, 8, 2, blue, FLAT)
		h.box(-2, 21, 5, 4, 1, 2, gold, FLAT)
		h.box(-2, 18, 5, 4, 1, 2, gold, FLAT)
		-- rắn uraeus
		h.box(-1, 40, -9, 2, 4, 2, gold, STEEL)
		h.box(-2, 42, -9, 4, 3, 1, hi(gold, 0.3), STEEL)
		h.box(-1, 43, -10, 2, 1, 1, red, GLOW)
		h.box(-1, 45, -11, 2, 2, 3, gold, STEEL)
		h.duo(0, 46, -11, 1, 1, 1, d.C, GLOW)
		-- đĩa mặt trời sau đầu
		local s = pen("Halo", 0, 43, 8)
		s.box(-5, 34, 8, 10, 18, 1, gold, STEEL)
		s.box(-9, 38, 8, 18, 10, 1, gold, STEEL)
		s.box(-7, 36, 8, 14, 14, 1, gold, STEEL)
		s.box(-3, 37, 9, 6, 12, 1, hi(gold, 0.4), FLAT)
		s.box(-6, 40, 9, 12, 6, 1, hi(gold, 0.4), FLAT)
		s.box(-2, 46, 7, 4, 4, 1, red, FLAT)
		s.duo(4, 44, 7, 3, 3, 1, hi(gold, 0.45), FLAT)
		s.box(-1, 52, 8, 2, 2, 1, d.C, GLOW)
		s.duo(8, 48, 8, 2, 2, 1, d.C, GLOW)
		-- cánh Isis: ba tầng lông vũ
		local w = pen("Wing", 5, 27, 7, true)
		w.box(5, 26, 7, 8, 3, 2, gold, STEEL)
		w.box(12, 28, 7, 8, 3, 2, gold, STEEL)
		w.box(18, 30, 7, 4, 2, 2, hi(gold, 0.3), STEEL)
		w.box(5, 22, 7, 7, 4, 1, blue, FLAT)
		w.box(12, 24, 7, 7, 4, 1, blue, FLAT)
		w.box(5, 20, 7, 7, 2, 1, gold, FLAT)
		w.box(12, 22, 7, 7, 2, 1, gold, FLAT)
		for i = 0, 5 do
			local x, y = 5 + i * 3, 10 + i * 2
			w.box(x, y + 2, 7, 2, 10 - i // 2, 1, if i % 2 == 0 then teal else blue, FLAT)
			w.box(x, y, 7, 2, 2, 1, if i % 2 == 0 then gold else red, FLAT)
		end
		w.box(20, 25, 7, 2, 5, 1, teal, FLAT)
		-- tay
		local a = pen("Arm", 12, 26, 0, true)
		a.drum(9, 23, -5, 7, 6, 10, gold, METAL)
		a.box(10, 29, -4, 5, 1, 8, blue, FLAT)
		a.box(9, 22, -5, 7, 1, 10, blue, FLAT)
		a.box(10, 17, -3, 5, 5, 6, tan)
		a.box(10, 11, -4, 5, 6, 7, gold, METAL)
		a.box(10, 13, -5, 5, 2, 9, blue, FLAT)
		a.box(10, 8, -5, 5, 3, 6, tan, FLAT)
		-- gậy móc bên phải
		local r = pen("ArmR", 12, 26, 0)
		r.box(12, 1, -8, 2, 27, 2, gold, STEEL)
		for _, y in { 4, 13, 18, 23 } do
			r.box(12, y, -8, 2, 2, 2, blue, FLAT)
		end
		r.box(12, 28, -9, 2, 4, 3, hi(gold, 0.25), STEEL)
		r.box(12, 32, -13, 2, 2, 7, hi(gold, 0.25), STEEL)
		r.box(12, 28, -15, 2, 5, 2, hi(gold, 0.25), STEEL)
		r.box(12, 26, -14, 2, 2, 2, d.C, GLOW)
		-- néo bên trái
		local l = pen("ArmL", -12, 26, 0)
		l.box(-14, 8, -13, 2, 2, 14, gold, STEEL)
		l.box(-14, 8, -9, 2, 2, 2, blue, FLAT)
		for _, x in { -16, -13, -10 } do
			l.box(x, 4, -14, 1, 5, 1, gold, STEEL)
			l.box(x, 1, -14, 1, 3, 1, blue, FLAT)
			l.box(x, 0, -14, 1, 1, 1, d.C, GLOW)
		end
		l.box(-16, 9, -14, 7, 1, 1, gold, STEEL)
	end,
}

return Desert
