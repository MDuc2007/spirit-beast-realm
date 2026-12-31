-- Bàn thử từng mảnh hiệu ứng: fxshot lab @<tên>
return {
	stroke = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.05, 0.1, 0.16, 0.24 }, Run = function()
		S.stroke(T.of("Neutral"), { CF = g.CF.new(g.At) * g.CF.Angles(0, 0, 0.35), Radius = 7, From = -90, To = 90, Width = 2.2, Life = 0.3, Sweep = 0.09 }) end } end,
	moon = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Run = function()
		S.group(T.of("Wind"), S.crescent(1.3, 0.46, 13), { CF = g.CF.new(g.At + g.V.new(0, 3, -8)) * g.CF.Angles(1.1, 0, 0), Scale = 9, Life = 1 }) end } end,
	boom = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.04, 0.1, 0.2, 0.35, 0.6, 0.9 }, Run = function()
		T.blast(T.of("Fire"), g.At + g.V.new(-7, 1, -10), 6, { Floor = g.Feet.Y }); T.blast(T.of("Ice"), g.At + g.V.new(7, 1, -10), 6, { Floor = g.Feet.Y }) end } end,
	fire = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.06, 0.15, 0.3, 0.45 }, Run = function()
		for i = -2, 2 do S.flame(T.of("Fire"), g.Feet + g.V.new(i * 4, 0, -8), 5 + (i % 2) * 2, 0, 0.6) end end } end,
	spikes = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.12, 0.3, 0.5, 0.75 }, Run = function()
		for i, e in { "Neutral", "Fire", "Ice", "Nature", "Earth", "Wind", "Light", "Dark" } do T.spike(T.of(e), g.Feet + g.V.new((i - 4.5) * 3.6, 0, -8), 6, 0) end; T.spike(T.of("Nature", g.Color3.fromRGB(255, 150, 200)), g.Feet + g.V.new(0, 0, -2), 6, 0) end } end,
	marks = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.3 }, Run = function()
		for i, e in { "Neutral", "Fire", "Ice", "Nature", "Earth", "Wind", "Light", "Dark" } do S.group(T.of(e), S.mark(e), { CF = g.CF.new(g.Feet + g.V.new(((i - 1) % 4 - 1.5) * 9, 0.4, if i > 4 then -12 else -2)), Scale = 4, Life = 2 }) end end } end,
	shock = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.05, 0.12, 0.24, 0.38 }, Run = function() S.shock(T.of("Fire"), g.Feet, 20, g.Feet.Y, { Height = 4 }); S.cracks(T.of("Fire"), g.Feet, 16, g.Feet.Y, { Count = 7 }); S.dust(g.Feet, 8, 12); S.debris(T.of("Fire"), g.Feet, 10) end } end,
	pillar = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.05, 0.15, 0.35, 0.55 }, Run = function() S.pillar(T.of("Light"), g.Feet + g.V.new(-6, 0, -8), 40, 2.6, { Life = 0.7, Twist = 2 }); S.tube(T.of("Fire"), g.CF.new(g.At + g.V.new(5, 1, -2)), 40, 2, { Life = 0.7, Twist = 2 }) end } end,
	tornado = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.2, 0.5, 0.8 }, Run = function() S.tornado(T.of("Wind"), function() return g.Feet + g.V.new(-9, 0, -12) end, 18, 8, { Life = 1.2 }); S.tornado(T.of("Earth"), function() return g.Feet + g.V.new(10, 0, -12) end, 18, 8, { Life = 1.2, Matte = true }) end } end,
	bolt = function(g) local S, T = g.C.Shapes, g.C.Themes; return { Times = { 0.05, 0.15, 0.25 }, Run = function() S.bolt(T.of("Light"), g.At + g.V.new(-8, 6, -2), g.At + g.V.new(-4, -2, -18), { Size = 1.2 }); S.bolt(T.of("Dark"), g.At + g.V.new(8, 16, -10), g.At + g.V.new(4, -2, -14), { Size = 1.2 }) end } end,
	models = function(g) local S, T = g.C.Shapes, g.C.Themes; local cf, v, A = g.CF, g.V, g.CF.Angles; return { Times = { 0.5 }, Run = function()
		local L, D, F, N, R, I = T.of("Light"), T.of("Dark"), T.of("Fire"), T.of("Nature"), T.of("Nature", g.Color3.fromRGB(255, 150, 200)), T.of("Ice"); local function at(x, y, z) return cf.new(g.At + v.new(x, y, z)) end
		S.group(L, S.Sword, { CF = at(-13, 4, -6) * A(1.2, 0, 0), Scale = 8, Life = 2 }); S.group(L, S.SwordLite, { CF = at(-9.5, 4, -6) * A(1.2, 0, 0), Scale = 8, Life = 2 }); S.group(T.of("Wind"), S.Arrow, { CF = at(-5.5, 4, -6) * A(0.7, 0.8, 0), Scale = 9, Life = 2 })
		S.group(L, S.Wings, { CF = at(0, 5, -8), Scale = 6, Life = 2 }); S.group(F, S.Dragon, { CF = at(8, 4, -6) * A(0, 2.4, 0), Scale = 5, Life = 2 }); S.group(F, S.Axe, { CF = at(14, 5, -8) * A(1.2, 0, 0.8), Scale = 5, Life = 2 })
		S.group(R, S.flower(5), { CF = at(-9, -1.5, 0) * A(0.7, 0, 0), Scale = 3.5, Life = 2 }); S.group(N, S.Tree, { CF = at(-19, -3, -16), Scale = 14, Life = 2 }); S.group(I, S.Crystal, { CF = at(9, -2.6, 0), Scale = 6, Life = 2 }); S.group(T.of("Light"), S.star(5, 0.46, 0.05), { CF = at(-2, 13, -8) * A(0, 1.57, 0), Scale = 4, Life = 2 }); S.group(D, S.lens(0.12), { CF = at(5, 12, -8) * A(0, 1.2, 0.8), Scale = 10, Life = 2 }) end } end,
}
