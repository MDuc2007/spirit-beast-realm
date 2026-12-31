-- Vực pha lê: Shade, Void Knight, Crystal Golem, Void Eye, Void Lord.
local Brush = require(script.Parent.Brush)

local rgb = Color3.fromRGB
local FLAT, GLOW, METAL, STEEL = Brush.FLAT, Brush.GLOW, Brush.METAL, Brush.STEEL
local INK, WHITE = Brush.INK, Brush.WHITE
local hi, lo, clear = Brush.hi, Brush.lo, Brush.clear
local VOID = rgb(16, 8, 34)

local Crystal = {}

-- Bóng ma: áo trùm rách, mặt trống chỉ có mắt và nụ cười, tay móng, đèn hồn
Crystal.shade = {
	Size = 1.1, Height = 7.6,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Tail = "Body", TailB = "Body" },
	Draw = function(pen, d)
		local pale, bone = hi(d.A, 0.18), rgb(206, 190, 240)
		local b = pen("Body", 0, 18, 0)
		b.drum(-7, 18, -5, 14, 5, 11, d.A, nil, 2)
		b.drum(-6, 11, -4, 12, 7, 9, lo(d.A, 0.12), FLAT)
		b.box(-3, 11, -5, 6, 11, 1, VOID, FLAT)
		for i, y in { 14, 16, 18 } do
			b.box(-2, y, -5, 4, 1, 1, if i == 1 then lo(bone, 0.3) else bone, FLAT)
		end
		b.box(-1, 12, -6, 2, 5, 1, d.C, GLOW)
		b.duo(3, 11, -6, 2, 12, 2, pale, FLAT)
		-- vạt áo rách, mảnh ngoài mờ dần
		local t = pen("Tail", 0, 12, 0)
		local u = pen("TailB", 0, 12, 2)
		local smoke = clear(0.35)
		t.box(-7, 5, -5, 3, 7, 3, d.A, FLAT)
		t.box(-4, 7, -5, 2, 5, 2, d.B, FLAT)
		t.box(2, 6, -5, 2, 6, 2, d.B, FLAT)
		t.box(4, 4, -5, 3, 8, 3, d.A, FLAT)
		t.box(-6, 2, -4, 2, 3, 2, d.B, smoke)
		t.box(5, 1, -4, 1, 3, 2, d.B, smoke)
		u.box(-7, 4, -1, 3, 8, 4, d.B, FLAT)
		u.box(4, 6, -1, 3, 6, 4, d.B, FLAT)
		u.box(-5, 5, 3, 4, 7, 3, d.A, FLAT)
		u.box(0, 3, 3, 4, 9, 3, lo(d.A, 0.12), FLAT)
		u.box(-4, 2, 4, 2, 3, 2, d.B, smoke)
		u.box(1, 0, 4, 2, 3, 2, d.B, smoke)
		u.box(-2, 5, -1, 4, 6, 3, VOID, FLAT)
		-- mũ trùm, chóp rũ ra sau
		local h = pen("Head", 0, 22, 0)
		h.drum(-6, 21, -6, 12, 10, 11, d.A, nil, 2)
		h.box(-4, 21, -7, 8, 10, 2, pale, FLAT)
		h.box(-3, 21, -7, 6, 9, 1, VOID, FLAT)
		h.box(-3, 31, -4, 6, 2, 8, pale, FLAT)
		h.box(-2, 32, 2, 4, 2, 5, d.A, FLAT)
		h.box(-1, 30, 6, 2, 3, 3, d.A, FLAT)
		h.box(-1, 28, 8, 2, 2, 1, d.B, FLAT)
		h.duo(1, 25, -8, 2, 2, 1, d.C, GLOW)
		h.duo(3, 26, -8, 1, 2, 1, d.C, GLOW)
		h.box(-2, 22, -8, 4, 1, 1, d.C, GLOW)
		h.duo(2, 23, -8, 1, 1, 1, d.C, GLOW)
		-- tay áo rộng, móng dài
		local a = pen("Arm", 8, 21, 0, true)
		a.box(6, 17, -4, 5, 6, 7, d.A)
		a.box(7, 12, -8, 5, 6, 8, lo(d.A, 0.12), FLAT)
		a.box(7, 10, -5, 5, 2, 4, d.B, FLAT)
		a.box(8, 12, -11, 4, 4, 4, VOID, FLAT)
		local r = pen("ArmR", 8, 21, 0)
		for i, x in { 7, 9, 11 } do
			r.box(x, 11, -14, 1, 2, 4, bone, FLAT)
			r.box(x, 9 - i % 2, -15, 1, 3, 2, d.C, GLOW)
		end
		local l = pen("ArmL", -8, 21, 0)
		l.box(-10, 9, -11, 1, 4, 1, bone, FLAT)
		l.box(-12, 7, -13, 4, 2, 4, d.B, STEEL)
		l.box(-12, 2, -13, 4, 5, 4, d.C, clear(0.45))
		l.box(-11, 3, -12, 2, 3, 2, WHITE, GLOW)
		l.box(-12, 1, -13, 4, 1, 4, d.B, STEEL)
		l.box(-11, 0, -12, 2, 1, 2, d.B, STEEL)
	end,
}

-- Hiệp sĩ hư không: giáp trụ, khiên, đại kiếm, chùm lông mũ và áo choàng
Crystal.voidknight = {
	Size = 1.1, Height = 8.2,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Cape = "Body" },
	Moves = { Staff = true },
	Draw = function(pen, d)
		local plate, trim, cloth = hi(d.A, 0.14), rgb(188, 190, 232), rgb(104, 44, 158)
		local leg = pen("Leg", 3, 10, 0, true)
		leg.box(1, 0, -5, 5, 2, 8, d.B, FLAT)
		leg.box(1, 2, -3, 5, 5, 6, plate, METAL)
		leg.box(2, 6, -4, 3, 3, 2, trim, STEEL)
		leg.box(1, 7, -2, 4, 4, 5, d.B, FLAT)
		local b = pen("Body", 0, 11, 0)
		b.drum(-6, 9, -4, 12, 3, 8, d.A, STEEL)
		b.box(-2, 4, -5, 4, 7, 1, cloth, FLAT)
		b.box(-6, 11, -5, 12, 1, 9, trim, STEEL)
		b.drum(-6, 12, -4, 12, 9, 8, plate, METAL)
		b.duo(1, 15, -5, 4, 4, 1, hi(plate, 0.16), STEEL)
		b.box(-1, 13, -5, 2, 7, 1, trim, STEEL)
		b.box(-1, 16, -6, 2, 2, 1, d.C, GLOW)
		b.drum(-4, 20, -4, 8, 2, 7, trim, STEEL)
		-- mũ trụ khe chữ T
		local h = pen("Head", 0, 22, 0)
		h.drum(-5, 21, -5, 10, 9, 10, plate, METAL)
		h.box(-4, 25, -5, 8, 2, 1, INK, FLAT)
		h.box(-1, 21, -5, 2, 5, 1, INK, FLAT)
		h.duo(1, 25, -5, 3, 2, 1, d.C, GLOW)
		h.box(-4, 27, -6, 8, 1, 2, trim, STEEL)
		h.duo(5, 26, -2, 2, 3, 3, trim, STEEL)
		h.duo(6, 29, -2, 2, 4, 2, trim, STEEL)
		h.duo(5, 33, -2, 2, 2, 1, WHITE, STEEL)
		h.box(-1, 29, -5, 2, 4, 9, cloth, FLAT)
		h.box(-1, 26, 4, 2, 6, 3, hi(cloth, 0.15), FLAT)
		h.box(-1, 22, 5, 2, 4, 2, cloth, FLAT)
		-- áo choàng rách gấu
		local c = pen("Cape", 0, 20, 5)
		c.box(-7, 7, 5, 14, 13, 1, cloth, FLAT)
		c.box(-8, 3, 6, 16, 5, 1, lo(cloth, 0.2), FLAT)
		c.box(-8, 1, 6, 4, 2, 1, lo(cloth, 0.2), FLAT)
		c.box(-2, 0, 6, 5, 3, 1, lo(cloth, 0.2), FLAT)
		c.box(5, 1, 6, 3, 2, 1, lo(cloth, 0.2), FLAT)
		c.duo(3, 5, 6, 1, 13, 1, lo(cloth, 0.35), FLAT)
		c.box(-7, 19, 4, 14, 2, 2, trim, STEEL)
		-- vai giáp gai
		local a = pen("Arm", 9, 20, 0, true)
		a.drum(6, 17, -5, 7, 5, 10, plate, METAL)
		a.box(7, 22, -4, 5, 1, 8, trim, STEEL)
		a.box(6, 16, -5, 7, 1, 10, trim, STEEL)
		a.box(9, 23, -2, 2, 3, 3, trim, STEEL)
		a.box(7, 12, -2, 4, 4, 5, d.B, FLAT)
		a.box(7, 7, -4, 5, 6, 6, plate, METAL)
		a.box(7, 7, -7, 4, 3, 3, d.B, FLAT)
		-- đại kiếm dựng trước người
		local s = pen("ArmR", 9, 20, 0)
		s.box(8, 3, -8, 2, 8, 2, cloth, FLAT)
		s.box(7, 1, -8, 4, 2, 2, trim, STEEL)
		s.box(4, 11, -8, 10, 2, 2, trim, STEEL)
		s.box(7, 13, -8, 4, 19, 2, rgb(66, 58, 110), STEEL)
		s.box(6, 13, -8, 1, 17, 2, trim, STEEL)
		s.box(11, 13, -8, 1, 17, 2, trim, STEEL)
		s.box(8, 32, -8, 2, 3, 2, trim, STEEL)
		for i = 0, 2 do
			s.box(8, 14 + i * 6, -8, 2, 3, 2, d.C, GLOW)
		end
		s.box(8, 11, -9, 2, 2, 1, d.C, GLOW)
		-- khiên diều có mắt
		local k = pen("ArmL", -9, 20, 0)
		k.box(-15, 7, -9, 10, 10, 2, plate, METAL)
		k.box(-14, 4, -9, 8, 3, 2, plate, FLAT)
		k.box(-12, 2, -9, 4, 2, 2, trim, STEEL)
		k.box(-15, 17, -9, 10, 1, 2, trim, STEEL)
		k.box(-16, 8, -9, 1, 10, 2, trim, STEEL)
		k.box(-5, 8, -9, 1, 10, 2, trim, STEEL)
		k.box(-13, 9, -10, 6, 4, 1, INK, FLAT)
		k.box(-12, 8, -10, 4, 6, 1, INK, FLAT)
		k.box(-11, 9, -11, 2, 4, 1, d.C, GLOW)
	end,
}
-- Golem pha lê: lõi sáng lộ giữa sườn, cụm tinh thể mọc sau lưng, tay phải là khối pha lê nhọn
Crystal.crystalgolem = {
	Size = 1.15, Height = 8.4,
	Parents = { Head = "Body", ArmL = "Body", ArmR = "Body", Orbit = "Body" },
	Draw = function(pen, d)
		local rock, rock2 = rgb(70, 58, 104), rgb(96, 80, 138)
		local pale, tip = hi(d.A, 0.35), hi(d.B, 0.55)
		local leg = pen("Leg", 5, 8, 0, true)
		leg.box(2, 0, -5, 7, 3, 9, rock)
		leg.box(3, 3, -4, 5, 5, 7, d.A)
		leg.box(4, 3, -5, 2, 4, 1, pale, FLAT)
		leg.box(8, 2, -2, 2, 5, 3, d.B, FLAT)
		local b = pen("Body", 0, 10, 0)
		b.box(-5, 8, -4, 10, 3, 8, rock, FLAT)
		b.box(-3, 11, -3, 6, 5, 6, d.C, GLOW)
		b.duo(4, 10, -4, 2, 7, 3, d.A, FLAT)
		b.duo(4, 11, 1, 2, 6, 3, lo(d.A), FLAT)
		b.box(-1, 10, 3, 2, 7, 2, rock, FLAT)
		b.drum(-9, 16, -5, 18, 8, 11, d.A, nil, 2)
		b.box(-7, 17, -6, 5, 5, 1, pale, FLAT)
		b.box(3, 19, -6, 4, 4, 1, d.B, FLAT)
		b.box(-1, 16, -7, 2, 7, 2, d.C, GLOW)
		b.box(-2, 18, -7, 4, 3, 2, d.C, GLOW)
		b.box(-7, 24, -3, 14, 1, 8, rock2, FLAT)
		-- cụm tinh thể sau lưng
		for i, s in { { -2, 20, 5, 4, 15, 4 }, { -7, 18, 5, 4, 12, 4 }, { 3, 18, 6, 4, 13, 3 }, { -11, 17, 4, 3, 8, 3 }, { 8, 17, 4, 3, 9, 3 } } do
			local color = if i % 2 == 1 then d.B else d.A
			b.box(s[1], s[2], s[3], s[4], s[5], s[6], color)
			b.box(s[1] + 1, s[2] + s[5], s[3] + 1, s[4] - 2, 2, s[6] - 2, tip, FLAT)
		end
		-- đầu lăng trụ
		local h = pen("Head", 0, 24, -3)
		h.drum(-5, 24, -9, 10, 7, 8, pale)
		h.box(-4, 26, -9, 8, 3, 1, INK, FLAT)
		h.duo(1, 26, -9, 3, 2, 1, d.C, GLOW)
		h.box(-4, 22, -9, 8, 2, 7, rock, FLAT)
		h.box(-1, 25, -10, 2, 4, 1, d.A, FLAT)
		h.box(-1, 31, -8, 2, 5, 3, d.B, FLAT)
		h.box(-1, 36, -7, 1, 2, 1, tip, FLAT)
		h.duo(2, 31, -7, 2, 3, 3, d.A, FLAT)
		h.duo(5, 28, -6, 2, 5, 3, d.B, FLAT)
		-- vai mọc tinh thể
		local a = pen("Arm", 12, 22, 0, true)
		a.box(10, 18, -5, 7, 6, 9, rock)
		a.box(11, 24, -3, 3, 5, 3, d.B, FLAT)
		a.box(14, 23, 0, 3, 4, 3, d.A, FLAT)
		a.box(12, 14, -2, 3, 4, 4, d.C, GLOW)
		local r = pen("ArmR", 12, 22, 0)
		r.drum(10, 5, -7, 9, 9, 11, d.A, nil, 2)
		r.box(12, 7, -8, 4, 5, 1, pale, FLAT)
		r.box(11, 0, -6, 7, 5, 8, d.B)
		r.box(13, 1, -11, 3, 4, 5, tip, FLAT)
		r.box(19, 7, -3, 2, 4, 4, d.B, FLAT)
		local l = pen("ArmL", -12, 22, 0)
		l.box(-17, 7, -5, 7, 7, 9, d.A)
		l.box(-16, 9, -6, 3, 4, 1, pale, FLAT)
		l.box(-17, 3, -6, 7, 5, 9, rock)
		l.box(-17, 1, -8, 2, 4, 3, rock2, FLAT)
		l.box(-14, 1, -8, 2, 4, 3, rock2, FLAT)
		l.box(-11, 1, -8, 1, 4, 3, rock2, FLAT)
	end,
}

-- Mắt hư không: vỏ thịt gai, mi trên cử động, tròng nhiều lớp, sáu xúc tu
Crystal.voideye = {
	Size = 1.05, Height = 6,
	Parents = { Iris = "Body", Lid = "Body", Tail = "Body", TailB = "Body" },
	Draw = function(pen, d)
		local flesh, dark = d.B, lo(d.B, 0.42)
		local b = pen("Body", 0, 17, 0)
		-- cầu mắt
		b.drum(-5, 9, -6, 10, 2, 11, lo(d.A, 0.25), FLAT, 2)
		b.drum(-7, 11, -8, 14, 12, 13, d.A, nil, 3)
		b.drum(-5, 23, -6, 10, 2, 11, d.A, FLAT, 2)
		-- mạch máu
		for _, s in { { -6, 13, 2, 1 }, { -5, 14, 1, 2 }, { 4, 12, 2, 1 }, { 5, 13, 1, 2 }, { -6, 19, 2, 1 } } do
			b.box(s[1], s[2], -8, s[3], s[4], 1, rgb(214, 96, 190), FLAT)
		end
		-- vỏ thịt phía sau, mí dưới
		b.drum(-8, 11, -1, 16, 12, 8, flesh, nil, 3)
		b.drum(-6, 9, 0, 12, 16, 5, lo(flesh, 0.15), FLAT, 2)
		b.box(-5, 9, -8, 10, 2, 5, flesh, FLAT)
		for _, s in { { -1, 25, 1, 3 }, { -1, 23, 5, 3 }, { -1, 20, 7, 3 } } do
			b.box(s[1], s[2], s[3], 2, s[4], 2, dark, FLAT)
		end
		b.duo(4, 24, 2, 2, 2, 2, dark, FLAT)
		b.duo(8, 19, 2, 2, 2, 2, dark, FLAT)
		b.duo(9, 21, 2, 1, 2, 2, d.C, GLOW)
		-- tròng ba lớp, con ngươi khe dọc
		local i = pen("Iris", 0, 17, 0)
		i.box(-4, 14, -9, 8, 6, 1, lo(flesh, 0.2), FLAT)
		i.box(-3, 13, -9, 6, 8, 1, lo(flesh, 0.2), FLAT)
		i.box(-3, 14, -10, 6, 6, 1, d.C, GLOW)
		i.box(-2, 15, -10, 4, 4, 1, rgb(190, 90, 255), GLOW)
		i.box(-1, 14, -11, 2, 6, 1, INK, FLAT)
		i.box(-2, 18, -12, 2, 2, 1, WHITE, GLOW)
		i.box(2, 14, -11, 1, 1, 1, WHITE, GLOW)
		-- mí trên có lông mi gai
		local l = pen("Lid", 0, 19, -1)
		l.box(-6, 22, -9, 12, 2, 8, flesh, FLAT)
		l.box(-4, 24, -7, 8, 2, 7, hi(flesh, 0.14), FLAT)
		l.duo(6, 21, -8, 2, 2, 7, flesh, FLAT)
		for _, x in { -5, -1, 3 } do
			l.box(x, 23, -11, 2, 1, 3, dark, FLAT)
			l.box(x, 24, -11, 2, 2, 1, dark, FLAT)
		end
		l.duo(8, 22, -8, 2, 2, 2, dark, FLAT)
		-- xúc tu
		local t, u = pen("Tail", 0, 10, 0), pen("TailB", 0, 10, 2)
		for k, s in { { -5, -3 }, { 0, -4 }, { 5, -3 }, { -4, 3 }, { 0, 4 }, { 4, 3 } } do
			local q = if k % 2 == 1 then t else u
			local x, z, way = s[1] - 1, s[2] - 1, if s[1] < 0 then -1 elseif s[1] > 0 then 1 else 0
			q.box(x, 5, z, 3, 5, 3, flesh, FLAT)
			q.box(x + way, 2, z, 2, 4, 2, lo(flesh, 0.2), FLAT)
			q.box(x + way * 3, 1 - k % 2, z - 1, 2, 2, 2, if k % 3 == 0 then flesh else d.C, if k % 3 == 0 then FLAT else GLOW)
		end
	end,
}

-- Trùm: Chúa tể hư không. Bốn tay, mặt trống ba mắt, lõi hố đen, cánh là mảnh pha lê vỡ, thân dưới tan thành xúc tu
Crystal.voidlord = {
	Size = 1, Height = 10.2,
	Parents = {
		Head = "Body", ArmL = "Body", ArmR = "Body", Arm2L = "Body", Arm2R = "Body", WingL = "Body", WingR = "Body",
		Tail = "Body", TailB = "Body", Halo = "Body", Orbit = "Body",
	},
	Moves = { Float = true },
	Draw = function(pen, d)
		local robe, deep, plate = d.A, lo(d.A, 0.5), hi(d.A, 0.2)
		local trim, shard, shard2 = rgb(206, 178, 255), rgb(178, 96, 255), rgb(112, 60, 214)
		local gold = rgb(255, 206, 110)
		-- thân dưới: váy giáp rồi xúc tu
		local b = pen("Body", 0, 20, 0)
		b.drum(-9, 13, -7, 18, 5, 15, robe, nil, 3)
		b.drum(-7, 18, -5, 14, 4, 11, deep, FLAT, 2)
		b.drum(-10, 16, -8, 20, 1, 17, trim, STEEL, 4)
		b.box(-3, 8, -9, 6, 11, 2, plate)
		b.duo(2, 8, -10, 1, 10, 1, gold, STEEL)
		b.box(-1, 12, -10, 2, 3, 1, d.C, GLOW)
		local t, u = pen("Tail", 0, 14, -2), pen("TailB", 0, 14, 3)
		for i, s in { { -8, -6 }, { -3, -7 }, { 5, -6 }, { -8, 1 }, { 5, 1 }, { -4, 5 }, { 2, 5 } } do
			local q = if i % 2 == 1 then t else u
			local x, z = s[1], s[2]
			local way = if x < -3 then -1 elseif x > 3 then 1 else 0
			q.box(x, 7, z, 4, 7, 4, if i % 2 == 1 then robe else deep, FLAT)
			q.box(x + way, 3, z - 1, 3, 5, 3, if i % 2 == 1 then deep else robe, FLAT)
			q.box(x + way * 3 + 1, 0, z - 2, 2, 4, 2, shard2, FLAT)
			q.box(x + way * 5 + 1, 0, z - 3, 1, 2, 2, d.B, GLOW)
		end
		-- ngực giáp ôm hố đen
		b.drum(-10, 22, -6, 20, 11, 13, robe, nil, 3)
		b.duo(3, 27, -7, 6, 5, 2, plate, FLAT)
		b.duo(4, 23, -7, 4, 3, 2, plate, FLAT)
		b.duo(3, 32, -7, 7, 1, 3, trim, STEEL)
		b.box(-4, 22, -8, 8, 8, 2, gold, STEEL)
		b.box(-3, 21, -8, 6, 10, 2, gold, STEEL)
		b.box(-3, 22, -9, 6, 8, 2, VOID, FLAT)
		b.box(-4, 23, -9, 8, 6, 2, VOID, FLAT)
		b.box(-2, 23, -10, 4, 1, 1, d.B, GLOW)
		b.box(2, 24, -10, 1, 4, 1, d.B, GLOW)
		b.box(-1, 28, -10, 3, 1, 1, d.B, GLOW)
		b.box(-3, 25, -10, 1, 3, 1, d.B, GLOW)
		b.box(-1, 25, -10, 2, 2, 1, WHITE, GLOW)
		b.box(-1, 24, 7, 2, 9, 1, d.C, GLOW)
		b.duo(1, 28, 7, 3, 1, 1, d.C, GLOW)
		-- cổ áo giáp dựng
		b.duo(5, 33, -3, 4, 4, 8, deep, FLAT)
		b.box(-6, 33, 4, 12, 6, 2, deep, FLAT)
		b.duo(8, 36, -2, 2, 4, 6, trim, STEEL)
		-- đầu: mũ xương, mặt trống, ba mắt
		local h = pen("Head", 0, 34, -2)
		h.drum(-5, 33, -8, 10, 10, 10, deep, nil, 2)
		h.box(-4, 33, -9, 8, 8, 2, trim, FLAT)
		h.box(-3, 32, -9, 6, 8, 1, VOID, FLAT)
		h.duo(1, 36, -10, 2, 1, 1, d.C, GLOW)
		h.duo(2, 37, -10, 2, 1, 1, d.C, GLOW)
		h.box(-1, 38, -10, 2, 2, 1, d.B, GLOW)
		for _, x in { -3, -1, 1 } do
			h.box(x + (if x > 0 then 1 else 0), 32, -10, 1, 2, 1, trim, FLAT)
		end
		h.box(-4, 41, -9, 8, 1, 9, gold, STEEL)
		-- vương miện: năm lưỡi pha lê, sừng bẻ ngang
		h.box(-1, 42, -9, 2, 7, 3, shard, FLAT)
		h.box(-1, 49, -8, 1, 3, 1, d.C, GLOW)
		h.duo(3, 42, -8, 2, 4, 3, shard2, FLAT)
		h.duo(5, 39, -6, 4, 3, 4, deep, FLAT)
		h.duo(8, 40, -6, 3, 5, 4, deep, FLAT)
		h.duo(9, 45, -5, 2, 4, 3, robe, FLAT)
		h.duo(8, 48, -5, 2, 3, 2, trim, FLAT)
		h.duo(5, 34, -7, 2, 5, 5, trim, FLAT)
		-- hào quang vỡ sau đầu
		local s = pen("Halo", 0, 38, 9)
		s.duo(10, 33, 9, 2, 10, 1, d.B, GLOW)
		s.duo(8, 44, 9, 3, 2, 1, d.B, GLOW)
		s.duo(8, 30, 9, 3, 2, 1, d.B, GLOW)
		s.box(-4, 47, 9, 8, 2, 1, d.B, GLOW)
		s.duo(5, 46, 9, 2, 2, 1, gold, STEEL)
		s.duo(12, 37, 9, 3, 2, 1, gold, STEEL)
		s.box(-1, 49, 9, 2, 4, 1, gold, STEEL)
		-- vai pha lê, tay chính vuốt lớn
		local a = pen("Arm", 12, 29, 0, true)
		a.drum(9, 25, -7, 10, 8, 13, robe, nil, 2)
		a.box(9, 24, -7, 11, 1, 13, trim, STEEL)
		a.box(11, 33, -4, 3, 6, 4, shard, FLAT)
		a.box(15, 32, -2, 3, 5, 4, shard2, FLAT)
		a.box(12, 39, -3, 1, 2, 2, d.C, GLOW)
		a.box(12, 18, -4, 5, 6, 6, deep, FLAT)
		a.drum(11, 9, -10, 8, 9, 11, plate, METAL)
		a.box(11, 14, -11, 8, 1, 13, gold, STEEL)
		a.box(14, 10, -11, 2, 3, 1, d.C, GLOW)
		a.box(19, 12, -5, 2, 5, 3, shard, FLAT)
		a.box(12, 7, -13, 6, 4, 6, deep, FLAT)
		for _, x in { 11, 14, 17 } do
			a.box(x, 4, -15, 2, 4, 3, trim, FLAT)
			a.box(x, 2, -16, 1, 3, 2, d.B, GLOW)
		end
		-- đôi tay phụ nâng cầu hư không
		local a2 = pen("Arm2", 9, 21, -2, true)
		a2.box(8, 18, -8, 4, 4, 7, plate, FLAT)
		a2.box(6, 18, -13, 4, 4, 6, deep, FLAT)
		a2.box(5, 19, -15, 1, 3, 2, trim, FLAT)
		a2.box(9, 19, -15, 1, 3, 2, trim, FLAT)
		a2.box(6, 23, -14, 3, 3, 3, d.C, GLOW)
		a2.box(5, 24, -13, 5, 1, 1, WHITE, GLOW)
		-- cánh: năm lưỡi pha lê lơ lửng nối bằng gân sáng
		local w = pen("Wing", 8, 28, 8, true)
		w.box(6, 27, 7, 8, 3, 2, deep, FLAT)
		w.box(13, 29, 7, 7, 3, 2, deep, FLAT)
		w.box(19, 31, 7, 5, 3, 2, deep, FLAT)
		w.box(24, 32, 7, 2, 6, 2, trim, FLAT)
		w.box(25, 38, 7, 1, 3, 1, d.C, GLOW)
		for i, q in { { 9, 14, 13 }, { 13, 10, 18 }, { 17, 13, 17 }, { 21, 18, 14 } } do
			local x, y, tall = q[1], q[2], q[3]
			local tone = if i % 2 == 0 then shard else shard2
			w.box(x, y + 4, 8, 3, tall - 4, 1, tone, clear(0.12))
			w.box(x, y, 8, 2, 4, 1, hi(tone, 0.3), clear(0.12))
			w.box(x + 1, y + 6, 7, 1, tall - 8, 1, if i % 2 == 0 then d.C else d.B, GLOW)
		end
		-- mảnh vỡ và hành tinh nhỏ
		local o = pen("Orbit", 0, 20, 0)
		for i = 0, 4 do
			local g = i / 5 * math.pi * 2 + 0.5
			local x, z, y = math.round(math.cos(g) * 19), math.round(math.sin(g) * 19), 12 + i % 3 * 5
			o.box(x - 1, y, z - 1, 3, 5, 3, if i % 2 == 0 then shard else shard2, FLAT)
			o.box(x, y - 2, z, 1, 9, 1, if i % 2 == 0 then d.C else trim, FLAT)
		end
	end,
}

return Crystal
