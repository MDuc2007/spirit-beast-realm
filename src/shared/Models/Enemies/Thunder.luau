-- Cao nguyên sấm sét: Storm Hawk, Volt Ram, Storm Djinn, Rune Golem, Thunder Roc.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, METAL, STEEL = Brush.FLAT, Brush.GLOW, Brush.METAL, Brush.STEEL
local INK, WHITE, GOLD = Brush.INK, Brush.WHITE, Brush.GOLD
local hi, lo, clear = Brush.hi, Brush.lo, Brush.clear
local COPPER = rgb(206, 128, 78)

local Thunder = {}

-- Ưng bão: ngực trắng, mào dựng, lông cánh viền sét
Thunder.stormhawk = {
	Size = 1.05, Height = 5.6,
	Parents = { Head = "Body", Jaw = "Head", WingL = "Body", WingR = "Body", TipL = "WingL", TipR = "WingR", Tail = "Body", LegL = "Body", LegR = "Body" },
	Draw = function(pen, d)
		local dark = lo(d.A, 0.35)
		local b = pen("Body", 0, 13, 0)
		b.pipe(-5, 8, -6, 10, 9, 8, d.A, nil, 2)
		b.pipe(-4, 9, 2, 8, 7, 5, d.A, nil, 1)
		b.box(-4, 7, -7, 8, 7, 7, d.B, FLAT)
		b.box(-1, 9, -8, 2, 4, 1, d.C, GLOW)
		b.box(-3, 17, -4, 6, 1, 8, dark, FLAT)
		local h = pen("Head", 0, 16, -5)
		h.pipe(-4, 15, -12, 8, 8, 8, d.B, nil, 1)
		h.box(-4, 21, -11, 8, 2, 8, d.A, FLAT)
		h.duo(2, 18, -13, 3, 2, 1, d.C, GLOW)
		h.duo(2, 18, -14, 1, 2, 1, INK, FLAT)
		h.duo(1, 20, -13, 4, 1, 2, dark, FLAT)
		h.box(-2, 17, -15, 4, 3, 4, GOLD, FLAT)
		h.box(-1, 15, -16, 2, 4, 2, lo(GOLD, 0.2), FLAT)
		h.box(-1, 23, -9, 2, 4, 3, d.A, FLAT)
		h.box(-1, 25, -6, 2, 4, 3, d.A, FLAT)
		h.box(-1, 28, -4, 1, 2, 2, d.C, GLOW)
		pen("Jaw", 0, 17, -12).box(-1, 15, -14, 2, 1, 3, lo(GOLD, 0.3), FLAT)
		local t = pen("Tail", 0, 12, 7)
		t.box(-3, 11, 7, 6, 2, 4, d.A, FLAT)
		for _, x in { -5, -1, 3 } do
			t.box(x, 11, 10, 2, 1, 6, dark, FLAT)
			t.box(x, 11, 16, 2, 1, 1, d.C, GLOW)
		end
		local leg = pen("Leg", 2, 8, 0, true)
		leg.box(1, 5, -1, 3, 4, 3, d.B, FLAT)
		leg.box(2, 3, 0, 1, 2, 1, GOLD, FLAT)
		leg.box(1, 2, -3, 1, 1, 4, GOLD, FLAT)
		leg.box(3, 2, -3, 1, 1, 4, GOLD, FLAT)
		-- cánh hai khúc, mép sau gãy như tia chớp
		local w = pen("Wing", 4, 15, -1, true)
		w.box(4, 14, -5, 8, 2, 7, d.A, FLAT)
		w.box(4, 16, -5, 8, 1, 3, hi(d.A, 0.25), FLAT)
		w.box(4, 14, 2, 3, 1, 4, d.B, FLAT)
		w.box(7, 14, 2, 3, 1, 6, dark, FLAT)
		w.box(10, 14, 2, 2, 1, 4, d.B, FLAT)
		w.box(4, 15, -6, 8, 1, 1, d.C, GLOW)
		local x = pen("Tip", 12, 15, -1, true)
		x.box(12, 14, -6, 6, 2, 7, d.A, FLAT)
		x.box(12, 14, 1, 2, 1, 6, dark, FLAT)
		x.box(14, 14, 1, 2, 1, 4, d.B, FLAT)
		x.box(16, 14, 0, 2, 1, 5, dark, FLAT)
		x.box(18, 15, -6, 4, 1, 2, dark, FLAT)
		x.box(18, 15, -3, 3, 1, 2, dark, FLAT)
		x.box(12, 15, -7, 9, 1, 1, d.C, GLOW)
	end,
}

-- Cừu điện: lông bông như mây giông, sừng xoắn đồng, móng sắt
Thunder.voltram = {
	Size = 1.1, Height = 5.2,
	Parents = { Head = "Body", EarL = "Head", EarR = "Head", Tail = "Body" },
	Draw = function(pen, d)
		local wool, face = d.A, d.B
		local b = pen("Body", 0, 10, 0)
		b.pipe(-7, 6, -6, 14, 11, 14, wool, nil, 3)
		for i, s in { { -8, 9, -4, 5 }, { 3, 8, -3, 5 }, { -8, 8, 3, 5 }, { 3, 9, 3, 5 }, { -5, 14, -5, 5 }, { 0, 15, -2, 5 }, { -4, 14, 2, 6 }, { -2, 9, 5, 5 } } do
			b.oval(s[1], s[2], s[3], s[4], s[4], s[4], if i % 2 == 0 then hi(wool, 0.3) else lo(wool, 0.12), FLAT)
		end
		-- tia điện vắt trên lông
		b.duo(7, 11, -4, 1, 1, 4, d.C, GLOW)
		b.duo(7, 9, -1, 1, 3, 1, d.C, GLOW)
		b.duo(7, 9, 0, 1, 1, 4, d.C, GLOW)
		b.box(-1, 20, -3, 1, 1, 6, d.C, GLOW)
		local h = pen("Head", 0, 13, -6)
		h.pipe(-4, 9, -14, 8, 9, 9, face, nil, 1)
		h.box(-3, 8, -17, 6, 6, 4, hi(face, 0.15))
		h.duo(1, 11, -18, 1, 1, 1, INK, FLAT)
		h.duo(3, 14, -15, 2, 2, 1, d.C, GLOW)
		h.duo(2, 16, -15, 3, 1, 1, INK, FLAT)
		h.box(-4, 17, -13, 8, 4, 6, wool, FLAT)
		h.box(-1, 13, -15, 2, 4, 1, d.C, GLOW)
		-- sừng xoắn: lên, ra sau, vòng xuống trước
		h.duo(4, 17, -12, 4, 4, 5, COPPER, STEEL)
		h.duo(7, 16, -8, 3, 5, 5, COPPER, STEEL)
		h.duo(8, 11, -7, 3, 6, 4, lo(COPPER, 0.15), STEEL)
		h.duo(8, 8, -11, 3, 4, 5, COPPER, STEEL)
		h.duo(9, 9, -15, 2, 3, 4, hi(COPPER, 0.4), STEEL)
		h.duo(9, 10, -17, 2, 2, 2, d.C, GLOW)
		pen("Ear", 4, 15, -8, true).box(4, 13, -8, 4, 2, 2, face, FLAT)
		local f = pen("FrontLeg", 4, 8, -4, true)
		f.box(3, 2, -5, 3, 6, 4, face)
		f.box(2, 0, -6, 5, 2, 5, COPPER, STEEL)
		local g = pen("BackLeg", 4, 8, 5, true)
		g.box(3, 2, 4, 3, 6, 4, face)
		g.box(2, 0, 3, 5, 2, 5, COPPER, STEEL)
		pen("Tail", 0, 13, 8).oval(-2, 11, 7, 4, 4, 5, hi(wool, 0.3), FLAT)
	end,
}

-- Thần đèn bão: thân trên lực lưỡng, chân là cơn lốc, khăn đóng, còng đồng, sét trong tay
Thunder.stormdjinn = {
	Size = 1.1, Height = 7.8,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Tail = "Body", TailB = "Tail", Orbit = "Body" },
	Moves = { Float = true },
	Draw = function(pen, d)
		local skin, dark, brass = d.A, lo(d.A, 0.3), d.B
		local b = pen("Body", 0, 16, 0)
		b.drum(-5, 13, -4, 10, 4, 8, dark, FLAT, 2)
		b.drum(-5, 12, -4, 11, 2, 9, brass, STEEL, 2)
		b.box(-2, 11, -6, 4, 4, 2, GOLD, STEEL)
		b.box(-1, 12, -7, 2, 2, 1, d.C, GLOW)
		b.drum(-7, 17, -4, 14, 8, 9, skin, nil, 2)
		b.duo(1, 20, -5, 5, 4, 1, hi(skin, 0.18), FLAT)
		b.box(-1, 15, -5, 2, 9, 1, dark, FLAT)
		b.duo(4, 24, -5, 4, 2, 10, brass, FLAT)
		-- lốc xoáy
		local t = pen("Tail", 0, 12, 0)
		t.drum(-5, 9, -4, 10, 3, 9, dark, clear(0.12), 2)
		t.drum(-4, 7, -2, 8, 2, 7, d.C, clear(0.3), 2)
		local u = pen("TailB", 0, 7, 1)
		u.drum(-4, 4, -1, 7, 3, 6, skin, clear(0.2), 2)
		u.drum(-1, 2, 0, 5, 2, 5, d.C, clear(0.35), 1)
		u.box(0, 0, 1, 3, 2, 3, WHITE, clear(0.35))
		local h = pen("Head", 0, 25, -1)
		h.drum(-4, 25, -6, 8, 8, 8, skin)
		h.duo(1, 29, -7, 2, 1, 1, d.C, GLOW)
		h.duo(1, 30, -7, 3, 1, 1, INK, FLAT)
		h.box(-1, 27, -8, 2, 2, 1, hi(skin, 0.15), FLAT)
		h.box(-3, 25, -7, 6, 1, 1, INK, FLAT)
		h.box(-2, 21, -7, 4, 4, 2, INK, FLAT)
		h.duo(4, 27, -3, 1, 3, 2, skin, FLAT)
		h.duo(4, 25, -3, 1, 2, 1, GOLD, STEEL)
		h.drum(-6, 32, -7, 12, 3, 11, rgb(240, 236, 250), FLAT, 2)
		h.drum(-4, 35, -5, 8, 3, 8, rgb(240, 236, 250), FLAT, 2)
		h.box(-1, 33, -9, 3, 3, 2, GOLD, STEEL)
		h.box(0, 34, -10, 1, 1, 1, d.C, GLOW)
		h.box(0, 36, -8, 1, 5, 2, d.C, FLAT)
		local a = pen("Arm", 9, 23, 0, true)
		a.drum(7, 19, -4, 6, 6, 8, skin)
		a.box(8, 13, -4, 5, 6, 6, skin)
		a.box(7, 10, -6, 7, 4, 8, brass, METAL)
		a.box(8, 8, -8, 5, 4, 5, skin, FLAT)
		a.box(9, 9, -12, 3, 3, 3, d.C, GLOW)
		a.box(10, 12, -12, 1, 3, 1, WHITE, GLOW)
		a.box(8, 6, -11, 1, 3, 1, WHITE, GLOW)
		local o = pen("Orbit", 0, 16, 0)
		for i = 0, 3 do
			local g = i / 4 * math.pi * 2
			local x, z = math.round(math.cos(g) * 13), math.round(math.sin(g) * 13)
			o.oval(x - 3, 6 + i % 2 * 3, z - 2, 6, 3, 5, rgb(206, 216, 240), clear(0.2))
		end
	end,
}

-- Golem cổ tự: phiến đá xếp, vòng rune ngực, cột thu lôi đồng trên vai
Thunder.runegolem = {
	Size = 1.12, Height = 8.6,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Core = "Body" },
	Draw = function(pen, d)
		local rock, dark, pale = d.A, lo(d.A, 0.35), hi(d.A, 0.25)
		local leg = pen("Leg", 5, 9, 0, true)
		leg.box(2, 0, -6, 8, 3, 10, dark)
		leg.box(3, 3, -4, 6, 6, 8, rock)
		leg.box(3, 5, -5, 6, 1, 1, d.C, GLOW)
		local b = pen("Body", 0, 11, 0)
		b.drum(-6, 9, -4, 12, 4, 9, dark, FLAT, 2)
		b.box(-5, 13, -4, 10, 2, 8, d.C, GLOW)
		b.drum(-11, 15, -6, 22, 11, 13, rock, nil, 3)
		b.box(-8, 26, -4, 16, 2, 9, pale, FLAT)
		b.duo(8, 17, -7, 2, 6, 1, d.B, STEEL)
		b.box(-9, 14, -5, 18, 1, 11, d.B, STEEL)
		b.box(-5, 17, 7, 10, 7, 1, dark, FLAT)
		b.box(-1, 18, 8, 2, 5, 1, d.C, GLOW)
		local c = pen("Core", 0, 20, -7)
		c.box(-4, 17, -8, 8, 8, 2, dark, FLAT)
		c.art({
			"..cc..",
			".c..c.",
			"c.cc.c",
			"c.cc.c",
			".c..c.",
			"..cc..",
		}, { c = { d.C, GLOW } }, -3, 18, -9)
		local h = pen("Head", 0, 27, -3)
		h.drum(-5, 27, -10, 10, 8, 9, pale)
		h.box(-4, 30, -11, 8, 2, 1, INK, FLAT)
		h.duo(1, 30, -12, 2, 2, 1, d.C, GLOW)
		h.box(-6, 33, -11, 12, 2, 10, rock, FLAT)
		h.box(-4, 27, -11, 8, 2, 1, dark, FLAT)
		h.box(-1, 32, -12, 2, 5, 2, d.B, STEEL)
		h.duo(5, 28, -7, 2, 4, 4, d.B, STEEL)
		local a = pen("Arm", 14, 24, 0, true)
		a.drum(11, 19, -6, 9, 9, 12, rock, nil, 2)
		a.box(12, 28, -4, 7, 1, 8, d.B, STEEL)
		a.box(14, 29, -1, 2, 7, 2, d.B, STEEL)
		a.box(13, 36, -2, 4, 2, 4, d.C, GLOW)
		a.box(13, 15, -3, 5, 4, 6, d.C, GLOW)
		a.drum(11, 5, -8, 9, 10, 12, rock, nil, 2)
		a.box(12, 12, -9, 7, 1, 1, d.C, GLOW)
		a.box(12, 7, -9, 2, 4, 1, d.C, GLOW)
		a.box(16, 7, -9, 2, 4, 1, d.C, GLOW)
		a.box(12, 3, -7, 7, 2, 9, dark, FLAT)
	end,
}

-- Trùm: Chim sấm. Bốn tầng lông cánh mép sét, mào vương miện vàng, móng đồng, đuôi ba dải, vòng mây sấm
Thunder.thunderroc = {
	Size = 0.9, Height = 8.6,
	Parents = {
		Neck = "Body", Head = "Neck", Jaw = "Head", WingL = "Body", WingR = "Body", TipL = "WingL", TipR = "WingR", Tail = "Body", Tail2 = "Tail", LegL = "Body", LegR = "Body", Orbit = "Body",
	},
	Draw = function(pen, d)
		local blue, dark, pale = d.A, lo(d.A, 0.4), hi(d.A, 0.22)
		local gold, volt, bolt = d.B, d.C, rgb(255, 238, 120)
		local b = pen("Body", 0, 18, 0)
		b.pipe(-8, 11, -9, 16, 14, 11, blue, nil, 3)
		b.pipe(-7, 12, 2, 14, 12, 9, blue, nil, 3)
		b.pipe(-5, 13, 11, 10, 9, 4, dark, FLAT, 2)
		-- ngực giáp lông vàng, lõi sét
		for i = 0, 3 do
			b.box(-6 + i // 2, 11 + i * 3, -11 - i % 2, 12 - i // 2 * 2, 3, 3, if i % 2 == 0 then gold else hi(gold, 0.35), FLAT)
		end
		b.box(-2, 14, -13, 4, 6, 1, volt, GLOW)
		b.box(-1, 13, -14, 2, 8, 1, WHITE, GLOW)
		b.box(-4, 25, -6, 8, 1, 14, pale, FLAT)
		b.duo(8, 16, -5, 1, 1, 6, volt, GLOW)
		b.duo(7, 14, 4, 1, 1, 6, volt, GLOW)
		local n = pen("Neck", 0, 22, -7)
		n.pipe(-5, 20, -14, 10, 9, 8, blue, nil, 2)
		n.pipe(-4, 26, -16, 8, 6, 8, pale, nil, 2)
		n.box(-5, 25, -15, 10, 2, 9, gold, STEEL)
		n.duo(5, 20, -12, 2, 6, 5, dark, FLAT)
		-- đầu ưng, mỏ khoằm lớn
		local h = pen("Head", 0, 31, -12)
		h.pipe(-5, 30, -21, 10, 9, 11, blue, nil, 2)
		h.box(-4, 38, -20, 8, 1, 9, pale, FLAT)
		h.duo(3, 34, -22, 3, 3, 1, bolt, GLOW)
		h.duo(3, 34, -23, 1, 3, 1, INK, FLAT)
		h.duo(2, 37, -23, 4, 1, 4, dark, FLAT)
		h.duo(5, 32, -19, 1, 1, 6, volt, GLOW)
		h.pipe(-3, 32, -27, 6, 5, 7, gold, STEEL, 1)
		h.box(-2, 31, -30, 4, 5, 4, gold, STEEL)
		h.box(-1, 28, -31, 2, 5, 3, lo(gold, 0.25), STEEL)
		h.duo(2, 35, -27, 1, 1, 2, INK, FLAT)
		-- vương miện lông: năm mũi sét
		h.box(-4, 39, -18, 8, 2, 5, gold, STEEL)
		for i = 0, 2 do
			h.box(-1, 40 + i, -17 + i * 4, 2, 6 - i, 3, if i == 1 then blue else gold, FLAT)
			h.box(-1, 46 - i // 2, -16 + i * 4, 2, 3, 2, bolt, GLOW)
		end
		h.duo(3, 40, -15, 2, 5, 3, dark, FLAT)
		h.duo(4, 44, -13, 2, 4, 2, volt, GLOW)
		h.duo(5, 35, -12, 2, 3, 6, pale, FLAT)
		h.duo(6, 37, -8, 2, 3, 4, dark, FLAT)
		local j = pen("Jaw", 0, 32, -19)
		j.box(-2, 29, -27, 4, 2, 8, lo(gold, 0.2), STEEL)
		j.box(-1, 31, -26, 2, 1, 6, rgb(255, 110, 120), FLAT)
		-- cánh: vai giáp, ba lớp lông, mép sét
		local w = pen("Wing", 7, 22, -2, true)
		w.box(6, 20, -7, 9, 4, 9, blue)
		w.box(7, 24, -6, 7, 1, 6, gold, STEEL)
		w.box(15, 21, -7, 7, 3, 8, blue)
		w.box(6, 22, -8, 16, 1, 1, bolt, GLOW)
		for i = 0, 4 do
			local x = 6 + i * 3
			w.box(x, 20, 2, 3, 2, 6 + i, if i % 2 == 0 then pale else blue, FLAT)
			w.box(x, 19, 6 + i, 3, 1, 5, dark, FLAT)
			w.box(x + 1, 19, 11 + i, 1, 1, 3, volt, GLOW)
		end
		local t = pen("Tip", 22, 22, -3, true)
		t.box(22, 21, -8, 7, 2, 7, blue, FLAT)
		t.box(29, 21, -8, 6, 2, 5, pale, FLAT)
		t.box(22, 23, -8, 12, 1, 2, gold, STEEL)
		t.box(22, 22, -9, 15, 1, 1, bolt, GLOW)
		for i = 0, 4 do
			local x, long = 22 + i * 3, 14 - i * 2
			t.box(x, 20, -2 - i // 2, 3, 1, long, if i % 2 == 0 then dark else blue, FLAT)
			t.box(x + 1, 20, long - 2 - i // 2, 1, 1, 3, volt, GLOW)
		end
		t.box(35, 21, -8, 5, 1, 3, dark, FLAT)
		t.box(40, 21, -8, 2, 1, 2, volt, GLOW)
		-- đuôi ba dải dài
		local q = pen("Tail", 0, 17, 13)
		q.box(-5, 15, 13, 10, 3, 6, blue, FLAT)
		q.box(-4, 18, 13, 8, 1, 5, gold, STEEL)
		local r = pen("Tail2", 0, 16, 18)
		for _, x in { -7, -1, 5 } do
			local far = if x == -1 then 5 else 0
			r.box(x, 15, 18, 3, 1, 10 + far, if x == -1 then pale else dark, FLAT)
			r.box(x + 1, 16, 19, 1, 1, 9 + far, volt, GLOW)
			r.box(x - 1, 15, 27 + far, 5, 1, 4, gold, FLAT)
			r.box(x + 1, 15, 31 + far, 1, 1, 2, bolt, GLOW)
		end
		-- chân đồng, vuốt lớn
		local leg = pen("Leg", 4, 12, 0, true)
		leg.box(2, 8, -3, 5, 6, 6, pale)
		leg.box(3, 4, -1, 3, 5, 3, COPPER, STEEL)
		leg.box(2, 2, -3, 5, 2, 5, COPPER, STEEL)
		for _, x in { 1, 4, 7 } do
			leg.box(x, 1, -8, 1, 2, 6, COPPER, STEEL)
			leg.box(x, 0, -9, 1, 2, 2, bolt, GLOW)
		end
		leg.box(4, 1, 2, 1, 2, 3, COPPER, STEEL)
		-- mây sấm lượn quanh
		local o = pen("Orbit", 0, 12, 0)
		for i = 0, 3 do
			local g = i / 4 * math.pi * 2 + 0.4
			local x, z = math.round(math.cos(g) * 20), math.round(math.sin(g) * 20)
			o.oval(x - 3, 6 + i % 2 * 5, z - 3, 7, 4, 6, rgb(150, 164, 206), clear(0.15))
			o.box(x, 3 + i % 2 * 5, z, 1, 3, 1, bolt, GLOW)
		end
	end,
}

return Thunder
