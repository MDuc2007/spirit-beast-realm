-- Đạn đuổi mục tiêu: cầu phép, gai, bọ hung, phi tiêu, kiếm, tên, mảnh băng, thiên thạch, sao. Mỗi viên có mặt sáng mặt tối, lõi trắng và đuôi sao chổi mềm.
local Pixels = require(script.Parent.Pixels)
local Shapes = require(script.Parent.Shapes)

local Projectiles = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rnd = Pixels.rnd
local PI = math.pi
local WHITE = Color3.new(1, 1, 1)

-- Mỗi mảnh: { hình khối, CFrame lệch, cỡ, tone, lớp phụ?, độ trong?, matte?, xoay riêng?, vỗ cánh? }. Mũi hướng -Z.
local UPRIGHT, FLAT, FORWARD = Shapes.Upright, Shapes.Flat, A(-PI / 2, 0, 0)
local put, tri = Shapes.put, Shapes.tri

-- Lấy hình có sẵn, phóng to, xoay hướng, gán chuyển động xoay
local function from(pieces, scale: number, turn: CFrame?, spin: Vector3?)
	local list = {}
	for _, piece in pieces do
		local cf = (turn or CF()) * (CF(piece[2].Position * scale) * piece[2].Rotation)
		table.insert(list, { piece[1], cf, piece[3] * scale, piece[4], piece[5], piece[6] or 0, piece[7], spin })
	end
	return list
end
local function build(spin: Vector3?, make)
	local list = {}
	make(list)
	for _, piece in list do
		piece[8] = piece[8] or spin
	end
	return list
end

local SHAPES = {
	-- cầu phép: lõi trắng, vỏ màu trong mờ, hai vành khuyên mảnh xoay
	orb = build(nil, function(list)
		put(list, "Ball", CF(), V(1.1, 1.1, 1.1), 0)
		put(list, "Ball", CF(), V(1.7, 1.7, 1.7), 1.7, false, 0.4)
		put(list, "Ball", CF(), V(2.5, 2.5, 2.5), 2, true, 0.78)
		for i = 0, 3 do
			local cf = A(0, 0, i * PI / 2) * CF(0, 1.35, 0)
			tri(list, cf, 0.34, 0.7, 0.1, { 1, 2 })
			list[#list][8], list[#list - 1][8] = V(0, 0, 11), V(0, 0, 11)
		end
	end),
	sword = from(Shapes.SwordLite, 5.4),
	arrow = from(Shapes.ArrowLite, 5),
	-- gai gỗ: thân xanh đậm, mũi sáng, hai lá đuôi
	thorn = build(V(0, 0, 9), function(list)
		tri(list, CF(0, 0, 0.6) * FLAT, 0.8, 2.6, 0.24, { 1.2, 2.4 })
		tri(list, A(0, 0, PI / 2) * CF(0, 0, 0.6) * FLAT, 0.8, 2.6, 0.24, { 1.8, 2.8 })
		put(list, "Block", CF(0, 0, 0.5) * A(0, 0, PI / 4), V(0.62, 0.62, 0.62), 3)
		for i = 0, 2 do
			tri(list, A(0, 0, i / 3 * PI * 2) * CF(0, 0.3, 0.8) * A(0.7, 0, 0), 0.5, 1.1, 0.1, { 1, 2 }, true)
		end
	end),
	-- bọ hung: mai xanh ngọc, viền vàng, hai cánh vỗ
	scarab = build(nil, function(list)
		local shell = Color3.fromRGB(34, 176, 168)
		for s = -1, 1, 2 do
			put(list, "Block", CF(s * 0.3, 0.12, 0.25) * A(0.1, s * 0.12, s * -0.3), V(0.58, 0.46, 1.2), if s < 0 then shell:Lerp(WHITE, 0.25) else shell, false, 0, true)
			put(list, "Block", CF(s * 0.95, 0.42, 0.25), V(1.3, 0.05, 0.8), 1, false, 0.25)
			list[#list][9] = true
			tri(list, CF(s * 0.22, 0.1, -0.86) * A(0, s * -0.3, 0) * FLAT, 0.16, 0.5, 0.12, 2.2)
		end
		put(list, "Block", CF(0, 0.05, -0.55), V(0.72, 0.42, 0.42), 2)
		put(list, "Block", CF(0, 0.32, 0.25) * A(0.1, 0, 0), V(0.1, 0.24, 1.22), 1)
		put(list, "Ball", CF(0, 0.3, -0.5), V(0.26, 0.26, 0.26), 0)
	end),
	-- phi tiêu bốn cánh đen viền sáng
	shuriken = build(V(0, 26, 0), function(list)
		for i = 0, 3 do
			local turn = A(0, i * PI / 2, 0) * CF(0, 0, -0.2) * FLAT
			tri(list, turn * A(0, 0, 0), 0.95, 1.6, 0.1, { 1.2, 2.2 })
			tri(list, turn, 0.6, 1.3, 0.22, { 3.6, 4 }, false, 0, true)
		end
		put(list, "Cylinder", UPRIGHT, V(0.3, 0.62, 0.62), 0)
		put(list, "Cylinder", UPRIGHT, V(0.05, 3.4, 3.4), 2, true, 0.7)
	end),
	-- mũi băng
	shard = from(Shapes.Crystal, 3.4, CF(0, 0, 1.4) * FORWARD, V(0, 0, 5)),
	-- thiên thạch: đá góc cạnh, khe nứt rực, vỏ lửa trong mờ phía trước
	meteor = build(V(5, 3, 0), function(list)
		put(list, "Block", A(0.3, 0.5, 0.2), V(2, 1.8, 1.9), 3.7, false, 0, true)
		put(list, "Block", CF(0.4, 0.3, -0.2) * A(1, 0.2, 0.8), V(1.5, 1.6, 1.5), 4, false, 0, true)
		put(list, "Block", CF(-0.4, -0.3, 0.3) * A(0.4, 1.1, 0.5), V(1.5, 1.4, 1.6), 3.4, false, 0, true)
		put(list, "Block", A(0.3, 0.5, 0.2), V(2.06, 0.26, 1.96), 1)
		put(list, "Block", CF(0.4, 0.3, -0.2) * A(1, 0.2, 0.8), V(0.22, 1.66, 1.56), 1.6)
		put(list, "Ball", CF(0, 0, 0), V(3.6, 3.6, 3.6), 2, false, 0.55)
		put(list, "Ball", CF(0, 0, 0), V(4.8, 4.8, 4.8), 2.4, true, 0.8)
		list[#list][8], list[#list - 1][8] = V(), V()
	end),
	-- cánh hoa
	petal = build(V(3, 14, 2), function(list)
		put(list, "Cylinder", CF(0, 0, 0.35) * UPRIGHT, V(0.1, 1.5, 1.5), 1.8)
		put(list, "Cylinder", CF(0.3, 0.02, -0.3) * UPRIGHT, V(0.1, 1.2, 1.2), 1)
		put(list, "Cylinder", CF(-0.3, 0.02, -0.3) * UPRIGHT, V(0.1, 1.2, 1.2), 1.2)
		tri(list, CF(0, 0.06, 1) * FLAT, 0.4, 1.3, 0.05, 2.6)
	end),
	star = from(Shapes.gem(5), 1.35, UPRIGHT, V(3, 7, 0)),
}
-- cỡ đuôi sao chổi của từng hình (so với Scale)
local TAILS = { orb = 1.25, sword = 0.8, arrow = 0.55, thorn = 0.8, scarab = 0.7, shuriken = 1, shard = 0.9, meteor = 3, petal = 0.7, star = 1.5 }

--[[
	Phóng một viên. from: Vector3 hoặc hàm; to: hàm trả về vị trí đích (nil = giữ đích cuối cùng).
	opts: Shape, Theme (màu), Speed, Time (ghi đè tốc độ), Curve (Vector3 lệch giữa đường), Delay, Scale, Trail (hạt đuôi mỗi giây), Tail (cỡ hạt đuôi), Lag (giây trễ của đuôi), Land(position)
]]
function Projectiles.launch(from: any, to: () -> Vector3?, opts)
	local theme, scale = opts.Theme, opts.Scale or 1
	local start = if type(from) == "function" then from() else from
	local goal = to()
	if not start or not goal or not Pixels.near(start, 320) then
		return
	end
	local shared = { From = nil :: Vector3?, Goal = goal, T = -1, Frame = CF(start) }
	local time = opts.Time or math.max(0.1, (goal - start).Magnitude / (opts.Speed or 120))
	local curve = opts.Curve or Vector3.zero
	local function frame(k: number): CFrame
		if not shared.From then
			shared.From = if type(from) == "function" then (from() or start) else from
		end
		shared.Goal = to() or shared.Goal
		local a, c = shared.From :: Vector3, shared.Goal
		local b = (a + c) / 2 + curve
		local p, q = a:Lerp(b, k), b:Lerp(c, k)
		local dir = q - p
		local at = p:Lerp(q, k)
		return if dir.Magnitude > 0.05 then CFrame.lookAt(at, at + dir) else CF(at)
	end
	local acc, flip = 0, false
	local tail = opts.Tail or 0.6 -- cỡ hạt đuôi
	local shape = opts.Shape or "orb"
	local size = math.min(scale, 2.6)
	Shapes.comet(theme, function(T)
		return frame(math.min(1, T / time)).Position
	end, { Width = (TAILS[shape] or 0.8) * scale, Lag = opts.Lag or math.clamp(time * 0.45, 0.07, 0.16), Life = time * 1.02, Delay = opts.Delay, Lite = opts.Lite })
	local thin = Pixels.Density < 0.5
	for i, piece in SHAPES[shape] do
		if thin and piece[5] then
			continue
		end
		local offset, spin, flap = CF(piece[2].Position * scale) * piece[2].Rotation, piece[8], piece[9]
		local lead = i == 1
		Pixels.spawn({
			Shape = piece[1], Pos = start, Life = time, Size = piece[3] * scale, Delay = opts.Delay, Hold = 1, Grow = 0.12, Colors = { Shapes.tone(theme, piece[4]) }, Alpha = piece[6], Matte = piece[7],
			Fn = function(p, k, dt)
				if shared.T ~= p.T then -- các mảnh của một viên dùng chung vị trí
					shared.T, shared.Frame = p.T, frame(k)
				end
				local at = shared.Frame
				if lead then
					acc += dt * (opts.Trail or 28)
					if acc >= 1 then
						acc = 0
						flip = not flip
						-- vụn sáng nhỏ rơi lại, xoay và co dần
						Pixels.spawn({
							CF = CF(at.Position + V(rnd(-0.6, 0.6), rnd(-0.6, 0.6), rnd(-0.6, 0.6)) * size) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(-3, 3), rnd(-2, 4), rnd(-3, 3)) - at.LookVector * 6, Gravity = 8, Spin = V(5, 4, 0), Size = rnd(0.3, 0.62) * size * tail / 0.6, Life = rnd(0.3, 0.5),
							Colors = if flip then { WHITE, theme.Light, theme.Color } else { theme.Light, theme.Color, theme.Deep }, Hold = 0.15,
						})
					end
				end
				if spin then -- xoay quanh tâm viên đạn
					at *= A(spin.X * p.T, spin.Y * p.T, spin.Z * p.T)
				end
				at *= offset
				return if flap then at * A(0, 0, math.sin(p.T * 40) * 0.7) else at
			end,
			Done = if lead and opts.Land
				then function()
					opts.Land(shared.Goal)
				end
				else nil,
		})
	end
end

return Projectiles
