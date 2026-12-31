--[[
	Cây, đá, hoa, tinh thể, tàn tích. Mỗi hàm nhận (cha, cf mặt đất, cỡ, rng) và dựng một Model.
	Dáng ghép từ hộp xoay lệch nhau quanh trục đứng nên ít khối mà không vuông thành hàng; mỗi cây một vẻ theo toạ độ của nó.
	Lá, cỏ, chi tiết nhỏ không cản đường; thân cây và đá thì có.
]]
local Build = require(script.Parent.Build)
local Pen = require(script.Parent.Pen)
local part = Build.part
local Look = require(game:GetService("ReplicatedStorage").Shared.Look)
local lit, dim = Pen.lit, Pen.dim
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local M = Enum.Material
local rgb, hsv = Color3.fromRGB, Color3.fromHSV

local Nature: { [string]: any } = {}

type Pen = Pen.Pen
type Rng = Random

-- Bản thường: lá, tuyết, đá, hoa thành khối bầu dục; thân, cành thành ống. Bản pixel giữ nguyên hộp.
-- Kính (tinh thể), gỗ ván giữ cạnh thẳng
local ROUND = { [M.LeafyGrass] = true, [M.Snow] = true, [M.Rock] = true, [M.Slate] = true, [M.Basalt] = true, [M.Sandstone] = true, [M.Neon] = true, [M.SmoothPlastic] = true }
local TUBE = { [M.Wood] = true, [M.Basalt] = true, [M.LeafyGrass] = true, [M.SmoothPlastic] = true }
local shaped: { [any]: { [string]: any } } = {}
local function with(opts: any, shape: string): any
	local mine = shaped[opts]
	if not mine then
		mine = {}
		shaped[opts] = mine
	end
	local found = mine[shape]
	if not found then
		found = table.clone(opts)
		found.Shape = shape
		mine[shape] = found
	end
	return found
end
local PLAIN = {}
local function put(c: Pen, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, opts: any?, yaw: number?, pitch: number?, roll: number?): any
	local material = (opts and opts.Material) or M.SmoothPlastic
	if not Look.Pixel then
		if TUBE[material] and h > math.max(w, d) * 1.4 then
			-- ống đứng: trục X của khối quay lên
			local at = c.CF * CF(x * c.S, y * c.S, z * c.S) * A(0, yaw or 0, 0) * A(pitch or 0, 0, roll or 0) * A(0, 0, pi / 2)
			return part(c.M, V(h, w, d) * c.S, at, color, with(opts or PLAIN, "Cylinder"))
		elseif ROUND[material] then
			local k = if material == M.Neon then 1 else 1.12 -- bầu dục nhỏ hơn hộp cùng cỡ, nới ra cho tán vẫn dày
			local tall = if material == M.LeafyGrass then math.max(h * k, math.min(w, d) * 0.42) else h * k -- tán dẹt quá trông như đĩa
			return Pen.put(c, x, y, z, w * k, tall, d * k, color, with(opts or PLAIN, "Ball"), yaw, pitch, roll)
		end
	end
	return Pen.put(c, x, y, z, w, h, d, color, opts, yaw, pitch, roll)
end
local function limb(c: Pen, a: Vector3, b: Vector3, w: number, color: Color3, opts: any?, thick: number?, spin: number?): any
	local material = (opts and opts.Material) or M.SmoothPlastic
	if not Look.Pixel and TUBE[material] then
		if thick then
			return Pen.limb(c, a, b, w, color, with(opts or PLAIN, "Ball"), thick, spin)
		end
		local way = b - a
		local mid, up = (a + b) / 2, way.Unit
		local side = if math.abs(up.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)
		local back = up:Cross(side).Unit
		local turn = CFrame.fromMatrix(mid * c.S, up, back:Cross(up), back)
		return part(c.M, V(way.Magnitude + w * 0.35, w, w) * c.S, c.CF * turn, color, with(opts or PLAIN, "Cylinder"))
	end
	return Pen.limb(c, a, b, w, color, opts, thick, spin)
end

local SOFT = { Collide = false }
local LEAF = { Material = M.LeafyGrass, Collide = false }
local BARK = { Material = M.Wood }
local TWIG = { Material = M.Wood, Collide = false }
local GLOW = { Material = M.Neon, Collide = false, Shadow = false }
local SNOW = { Material = M.Snow, Collide = false }

-- Chùm lá: thân chùm, mũ sáng lệch về phía nắng, gầm tối
local function clump(c: Pen, x: number, y: number, z: number, w: number, h: number, leaf: Color3, yaw: number, skirt: boolean?)
	put(c, x, y, z, w, h, w * 0.92, leaf, LEAF, yaw)
	if w > 7.6 and Look.Pixel then -- chùm lớn thêm một hộp chéo cho tròn góc
		put(c, x, y - h * 0.06, z, w * 0.9, h * 0.78, w * 0.9, dim(leaf, 0.09), LEAF, yaw + pi / 4)
	end
	put(c, x + w * 0.06, y + h * 0.55, z + w * 0.05, w * 0.68, h * 0.38, w * 0.62, lit(leaf, 0.24), LEAF, yaw + 0.5)
	if skirt then
		put(c, x, y - h * 0.5, z, w * 0.8, h * 0.4, w * 0.78, dim(leaf, 0.26), LEAF, yaw + 0.7)
	end
end

-- Rễ xoè dưới gốc
local function roots(c: Pen, r: Rng, n: number, w: number, reach: number, color: Color3)
	local a0 = r:NextNumber() * 6
	for i = 1, n do
		local a = a0 + i / n * 2 * pi
		limb(c, V(cos(a) * w * 0.4, w * 0.9, sin(a) * w * 0.4), V(cos(a) * reach, -0.7, sin(a) * reach), w * 0.62, dim(color, 0.14), BARK)
	end
end

local function flat(a: number, k: number, y: number): Vector3
	return V(cos(a) * k, y, sin(a) * k)
end

-- ===== Cây =====
local function mushrooms(c: Pen, r: Rng, x: number, y: number, z: number, cap: Color3, n: number)
	for i = 1, n do
		local dx, dz, h = x + (i - 1) * 0.9 - 0.3, z + (i % 2) * 0.7, 0.9 - i * 0.16
		put(c, dx, y + h / 2, dz, 0.34, h, 0.34, rgb(244, 234, 214), SOFT)
		put(c, dx, y + h + 0.14, dz, 1.1 - i * 0.14, 0.42, 1.1 - i * 0.14, cap, SOFT, r:NextNumber())
	end
end

-- Sồi: ba dáng (tròn, tán dù nghiêng, hai tầng), có cây ra quả
function Nature.oak(c: Pen, r: Rng)
	local kind, a = r:NextInteger(1, 3), r:NextNumber() * 2 * pi
	local bark = hsv(0.07, 0.5 + r:NextNumber() * 0.08, 0.44 + r:NextNumber() * 0.06)
	local leaf = hsv(0.225 + r:NextNumber() * 0.095, 0.5 + r:NextNumber() * 0.12, 0.6 + r:NextNumber() * 0.12)
	local lean, high = if kind == 2 then 2.4 else 0.9, if kind == 3 then 9.6 elseif kind == 2 then 7.4 else 7
	local mid, top = flat(a, lean * 0.3, high * 0.5), flat(a, lean, high)
	limb(c, V(0, -1.2, 0), mid, 2.4, bark, BARK, nil, a)
	limb(c, mid, top, 1.8, lit(bark, 0.06), BARK, nil, a + 0.6)
	roots(c, r, 3, 2, 2.5, bark)
	local b = a + pi * 0.8
	limb(c, mid + V(0, 1, 0), flat(b, 4, high + 0.2), 0.9, bark, TWIG)
	if kind == 3 then
		clump(c, top.X, high + 1.2, top.Z, 9, 4, leaf, a, true)
		clump(c, top.X * 0.4, high + 5, top.Z * 0.4, 6.6, 3.8, lit(leaf, 0.06), a + 0.6)
		clump(c, cos(b) * 4.6, high - 1.4, sin(b) * 4.6, 5, 3, dim(leaf, 0.08), b)
		clump(c, cos(b + 2) * 4.4, high + 0.6, sin(b + 2) * 4.4, 4.6, 3.2, leaf, b + 1)
	else
		local wide = kind == 2
		clump(c, top.X, high + 2.2, top.Z, if wide then 11 else 9.6, if wide then 3.8 else 5, leaf, a, true)
		clump(c, cos(b) * 5, high + 1, sin(b) * 5, 6, 3.6, dim(leaf, 0.07), b)
		clump(c, cos(b + 2.2) * 4.8, high + 1.8, sin(b + 2.2) * 4.8, 5.6, 3.6, lit(leaf, 0.05), b + 1.2)
		clump(c, top.X * 0.6 + 0.8, high + (if wide then 5 else 6), top.Z * 0.6, 5.6, 2.8, lit(leaf, 0.1), a + 1)
	end
	-- nhúm lá chìa ra và quả
	for i = 1, 2 do
		local k = a + i * 2.4
		put(c, cos(k) * 6, high + 2.6 - i, sin(k) * 6, 1.7, 1.5, 1.7, if i == 1 then lit(leaf, 0.12) else dim(leaf, 0.1), LEAF, k)
	end
	if r:NextNumber() < 0.3 then
		for i = 0, 2 do
			local k = a + i * 2.1
			put(c, cos(k) * 5, high - 0.2 + i * 0.7, sin(k) * 5, 0.8, 0.9, 0.8, rgb(232, 72, 62), SOFT, k)
		end
	end
end

-- Cây già trong rừng: thân xoắn, tán rộng, dây leo rủ, nấm bám gốc
function Nature.oldoak(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	local bark, leaf = rgb(98, 76, 60), hsv(0.3 + r:NextNumber() * 0.06, 0.52, 0.46 + r:NextNumber() * 0.08)
	local p1, p2 = flat(a, 1.6, 4), flat(a + 1.4, 1.4, 8)
	limb(c, V(0, -1.2, 0), p1, 3.2, bark, BARK, nil, a)
	limb(c, p1, p2, 2.5, lit(bark, 0.07), BARK, nil, a + 0.7)
	roots(c, r, 4, 2.6, 3.8, bark)
	local b = a + 2.6
	limb(c, p1 + V(0, 1, 0), flat(b, 6, 8.4), 1.3, bark, TWIG)
	put(c, 0.6, 1.2, 0.4, 3.2, 1.4, 3.2, rgb(110, 150, 74), LEAF, a)
	clump(c, p2.X, 10.4, p2.Z, 11, 4.2, leaf, a, true)
	clump(c, cos(b) * 6, 9.4, sin(b) * 6, 7, 3.4, dim(leaf, 0.08), b, true)
	clump(c, cos(b + 2.3) * 5.4, 10.8, sin(b + 2.3) * 5.4, 6.4, 3.4, leaf, b + 1)
	clump(c, p2.X * 0.5, 13.6, p2.Z * 0.5, 7, 3, lit(leaf, 0.08), a + 0.8)
	for i = 0, 4 do
		local k, long = a + i * 1.27, 2.4 + r:NextNumber() * 3
		put(c, cos(k) * 5.4, 8.4 - long / 2, sin(k) * 5.4, 0.35, long, 0.35, if i % 2 == 0 then rgb(120, 164, 78) else dim(leaf, 0.12), LEAF)
	end
	mushrooms(c, r, cos(b) * 2.6, 0.1, sin(b) * 2.6, rgb(226, 108, 74), 2)
end

-- Bạch dương thân trắng đốm đen, có cây mọc đôi, lá xanh vàng hoặc vàng thu
function Nature.birch(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	local bark, mark = rgb(238, 232, 220), rgb(78, 70, 76)
	local gold = r:NextNumber() < 0.3
	local leaf = if gold then hsv(0.125 + r:NextNumber() * 0.02, 0.62, 0.92) else hsv(0.185 + r:NextNumber() * 0.05, 0.52, 0.78)
	local function stem(k: number, reach: number, tall: number, w: number, big: number)
		local top = flat(k, reach, tall)
		limb(c, flat(k, reach * 0.2, -1), top, w, bark, BARK, nil, k)
		for i = 1, 3 do
			local at = top * (0.12 + i * 0.19)
			put(c, at.X, at.Y, at.Z, w * 1.06, 0.4, w * (if i % 2 == 0 then 1.06 else 0.7), mark, TWIG, k + i)
		end
		clump(c, top.X, tall - 0.6, top.Z, 5.4 * big, 3, dim(leaf, 0.1), k, true)
		clump(c, top.X * 0.9 + 0.5, tall + 2.4, top.Z * 0.9, 6 * big, 3.2, leaf, k + 0.7)
		clump(c, top.X * 0.8, tall + 5.4, top.Z * 0.8, 3.8 * big, 2.8, lit(leaf, 0.14), k + 0.2)
	end
	stem(a, 1.2, 8.6, 1.5, 1)
	if r:NextNumber() < 0.45 then
		stem(a + pi, 2.8, 5.6, 1.1, 0.66)
	end
	put(c, cos(a) * 1.4, 0, sin(a) * 1.4, 1.7, 0.9, 1.7, rgb(120, 176, 84), LEAF, a)
end

-- Anh đào: thân cong chữ S, tán mây hai tông hồng, cánh hoa rơi dưới gốc
function Nature.blossom(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	local trunk, pink, pale = rgb(104, 72, 68), rgb(246, 152, 190), rgb(255, 206, 224)
	local p1, p2, p3 = flat(a, 1.5, 2.8), flat(a, 0.5, 5.4), flat(a + 2.6, 2, 7.6)
	limb(c, V(0, -1.2, 0), p1, 1.9, trunk, BARK, nil, a)
	limb(c, p1, p2, 1.6, lit(trunk, 0.07), BARK, nil, a)
	limb(c, p2, p3, 1.2, trunk, TWIG)
	limb(c, p2, flat(a, 4.4, 6.4), 0.9, trunk, TWIG)
	roots(c, r, 3, 1.6, 2.2, trunk)
	clump(c, p3.X, 8.8, p3.Z, 8, 2.8, pink, a, true)
	clump(c, cos(a) * 4.6, 7.4, sin(a) * 4.6, 6, 2.6, pale, a + 0.6, true)
	clump(c, cos(a + 1.5) * 3.6, 7, sin(a + 1.5) * 3.6, 4.4, 2.2, dim(pink, 0.05), a + 1)
	clump(c, p3.X * 0.5, 11.2, p3.Z * 0.5, 5.4, 2.4, pale, a + 0.3)
	put(c, cos(a + 3.4) * 5, 7.6, sin(a + 3.4) * 5, 2, 1.6, 2, pale, LEAF, a)
	for i = 1, 2 do
		local k = a + i * 1.7
		put(c, cos(k) * (2 + i), 0.55, sin(k) * (2 + i), 0.8, 0.14, 0.6, if i % 2 == 0 then pink else pale, SOFT, k)
	end
end

local function conifer(c: Pen, r: Rng, leaf: Color3, white: boolean)
	local slim = r:NextNumber() < 0.4
	local tiers, wide, rise = if slim then 5 else 4, if slim then 8 else 10.4, if slim then 3.1 else 3.2
	local a, lean = r:NextNumber() * pi, (r:NextNumber() - 0.5) * 0.07
	local bark = rgb(96, 68, 52)
	c.CF *= A(lean, 0, lean * 0.6)
	put(c, 0, tiers * rise * 0.42, 0, 1.7, tiers * rise * 0.9 + 2, 1.7, bark, BARK, a)
	roots(c, r, 3, 1.5, 2.1, bark)
	for i = 0, tiers - 1 do
		local w, y, turn = wide * (1 - i / (tiers + 0.6)), 3.4 + i * rise, a + i * 0.62
		-- vạt lá xoè, trên thắt lại và sáng hơn
		put(c, 0, y, 0, w, 1.3, w, dim(leaf, 0.16 - i * 0.03), LEAF, turn)
		if i < 3 then
			put(c, 0, y + 0.1, 0, w * 0.92, 1, w * 0.92, dim(leaf, 0.08), LEAF, turn + pi / 4)
		end
		if white then
			put(c, 0.1, y + 0.8, 0.1, w * 0.94, 0.75, w * 0.84, rgb(246, 250, 255), SNOW, turn + 0.3)
			put(c, 0, y + 1.9, 0, w * 0.5, 1.6, w * 0.5, leaf, LEAF, turn + 0.5)
		else
			put(c, 0, y + 1.4, 0, w * 0.62, 1.8, w * 0.62, lit(leaf, 0.03 + i * 0.035), LEAF, turn + 0.4)
		end
	end
	local y = 3.4 + tiers * rise
	put(c, 0, y - 0.2, 0, 1.7, 1.7, 1.7, if white then rgb(250, 253, 255) else lit(leaf, 0.18), if white then SNOW else LEAF, a)
	put(c, 0, y + 1.1, 0, 0.8, 1.4, 0.8, if white then rgb(250, 253, 255) else lit(leaf, 0.26), if white then SNOW else LEAF, a + 0.6)
end
function Nature.pine(c: Pen, r: Rng)
	conifer(c, r, hsv(0.37 + r:NextNumber() * 0.06, 0.5, 0.42 + r:NextNumber() * 0.1), false)
end
function Nature.snowpine(c: Pen, r: Rng)
	conifer(c, r, hsv(0.44 + r:NextNumber() * 0.05, 0.42, 0.42 + r:NextNumber() * 0.05), true)
end

-- Cây khô phủ tuyết, băng rủ
function Nature.frosttree(c: Pen, r: Rng)
	local a, bark = r:NextNumber() * 2 * pi, rgb(116, 108, 122)
	local p1, p2 = flat(a, 0.8, 4), flat(a + 2, 0.8, 8.4)
	limb(c, V(0, -1.2, 0), p1, 1.6, bark, BARK, nil, a)
	limb(c, p1, p2, 1.1, bark, BARK)
	roots(c, r, 3, 1.4, 2, bark)
	for i = 0, 4 do
		local k, y = a + i * 1.36, 4 + i * 1
		local from, to = p1:Lerp(p2, i / 5), flat(k, 3.4 - i * 0.2, y + 2.4)
		limb(c, from, to, 0.6, bark, TWIG)
		limb(c, from:Lerp(to, 0.35) + V(0, 0.42, 0), to + V(0, 0.42, 0), 0.7, rgb(248, 252, 255), SNOW, 0.8)
		if i % 2 == 0 then
			put(c, to.X * 0.9, to.Y - 1.1, to.Z * 0.9, 0.35, 1.7, 0.35, rgb(178, 228, 255), { Material = M.Ice, Collide = false }, k)
		end
	end
	put(c, 0, 0.2, 0, 3.6, 1, 3.4, rgb(244, 249, 255), SNOW, a)
end

function Nature.deadtree(c: Pen, r: Rng)
	local a, bark = r:NextNumber() * 2 * pi, rgb(74, 60, 62)
	local p1, p2, p3 = flat(a, 1, 3.4), flat(a + 2.4, 0.9, 6.6), flat(a + 1.4, 2, 9.4)
	limb(c, V(0, -1.2, 0), p1, 1.9, bark, BARK, nil, a)
	limb(c, p1, p2, 1.4, lit(bark, 0.05), BARK, nil, a + 0.5)
	limb(c, p2, p3, 0.8, bark, TWIG)
	roots(c, r, 3, 1.6, 2.4, bark)
	for i = 0, 2 do
		local k = a + 1 + i * 2.1
		local from, elbow = p1:Lerp(p2, 0.3 + i * 0.3), flat(k, 2.6, 5.6 + i)
		limb(c, from, elbow, 0.6, bark, TWIG)
		limb(c, elbow, elbow + V(cos(k + 0.7) * 0.9, 2, sin(k + 0.7) * 0.9), 0.4, lit(bark, 0.08), TWIG)
	end
	-- than còn đỏ trong kẽ thân
	limb(c, flat(a, 0.4, 0.8), p1 * V(1.02, 0.84, 1.02), 0.4, rgb(255, 112, 40), GLOW, 2)
end

-- Khúc gỗ đổ phủ rêu, có nấm và cành gãy; đôi khi còn nguyên bộ rễ
function Nature.log(c: Pen, r: Rng)
	local bark, long, tilt = rgb(112, 82, 60), 8 + r:NextNumber() * 3, (r:NextNumber() - 0.5) * 0.12
	c.CF *= A(0, r:NextNumber() * pi, tilt)
	put(c, 0, 1, 0, long, 2.4, 2.4, bark, BARK)
	put(c, 0, 1, 0, long - 0.8, 1.9, 2.9, dim(bark, 0.12), BARK)
	for _, s in { -1, 1 } do
		put(c, s * long / 2, 1, 0, 0.3, 1.8, 1.8, rgb(218, 180, 132), TWIG)
	end
	put(c, long * 0.14, 2.3, 0.1, long * 0.5, 0.5, 2, rgb(116, 164, 80), LEAF, 0.06)
	put(c, -long * 0.3, 1.9, -0.9, 1.8, 0.8, 1.2, rgb(96, 146, 74), LEAF, 0.3)
	limb(c, V(long * 0.2, 1.8, 0.6), V(long * 0.28, 3.8, 1.6), 0.6, bark, TWIG)
	mushrooms(c, r, -long * 0.12, 2, 0.8, if r:NextNumber() < 0.5 then rgb(232, 112, 84) else rgb(240, 190, 110), 2)
	if r:NextNumber() < 0.45 then
		for i = 0, 4 do
			local k = i / 5 * 2 * pi
			limb(c, V(long / 2, 1.2, 0), V(long / 2 + 1, 1.4 + sin(k) * 2.4, cos(k) * 2.4), 0.7, dim(bark, 0.14), TWIG)
		end
	end
end

function Nature.stump(c: Pen, r: Rng)
	local bark, a = rgb(112, 82, 60), r:NextNumber() * pi
	put(c, 0, 0.9, 0, 2.9, 3, 2.9, bark, BARK, a)
	put(c, 0, 0.8, 0, 2.7, 2.9, 2.7, dim(bark, 0.08), BARK, a + pi / 4)
	put(c, 0, 2.42, 0, 2.4, 0.2, 2.4, rgb(222, 186, 138), TWIG, a)
	put(c, 0.1, 2.5, 0, 1.2, 0.2, 1.2, rgb(188, 146, 100), TWIG, a + 0.5)
	roots(c, r, 4, 1.6, 2.9, bark)
	mushrooms(c, r, 1.5, 1, 1, rgb(236, 128, 90), 2)
	put(c, -1.2, 1.7, 0.6, 1.3, 1.4, 1.4, rgb(116, 164, 80), LEAF, a + 0.3)
end

function Nature.deadbush(c: Pen, r: Rng)
	local tone = rgb(168, 130, 86)
	for i = 0, 6 do
		local k, h = i * 0.9 + r:NextNumber(), 1.5 + r:NextNumber() * 1.4
		limb(c, V(0, 0.3, 0), flat(k, 1.2 + (i % 3) * 0.3, h), 0.26, if i % 2 == 0 then tone else lit(tone, 0.2), TWIG)
		if i % 3 == 0 then
			limb(c, flat(k, 0.8, h * 0.6), flat(k + 0.7, 1.7, h * 0.9), 0.2, lit(tone, 0.12), TWIG)
		end
	end
end

function Nature.reeds(c: Pen, r: Rng)
	local tone = rgb(116, 160, 80)
	for i = 0, 4 do
		local x, z, h = (r:NextNumber() - 0.5) * 3.6, (r:NextNumber() - 0.5) * 2.8, 3 + r:NextNumber() * 2.2
		local top = V(x * 1.25, h, z * 1.25)
		limb(c, V(x, -1.8, z), top, 0.3, if i % 2 == 0 then tone else lit(tone, 0.18), LEAF)
		if i < 2 then
			put(c, top.X, h + 0.5, top.Z, 0.46, 1.4, 0.46, rgb(122, 82, 54), TWIG)
		end
	end
end

function Nature.fern(c: Pen, r: Rng)
	local tone, a0 = hsv(0.27 + r:NextNumber() * 0.06, 0.6, 0.64), r:NextNumber() * 6
	for i = 0, 7 do
		local a, up = a0 + i * pi / 4, if i % 2 == 0 then 2.1 else 1.4
		local elbow = flat(a, 1.1 + (i % 2) * 0.4, up)
		limb(c, V(0, -0.2, 0), elbow, 0.2, if i % 2 == 0 then tone else dim(tone, 0.12), LEAF, 0.55, -a)
		limb(c, elbow, flat(a, 2.5 + (i % 2) * 0.4, up - 0.5), 0.18, lit(tone, 0.16), LEAF, 0.85, -a)
	end
end

function Nature.giantmushroom(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	local cap = ({ rgb(226, 84, 88), rgb(92, 150, 232), rgb(232, 152, 74) })[r:NextInteger(1, 3)]
	local cream, spot = rgb(244, 232, 210), rgb(255, 250, 240)
	local function one(x: number, z: number, k: number, lean: number)
		local mid, top = V(x + cos(a) * lean, 3 * k, z + sin(a) * lean), V(x + cos(a) * lean * 0.6, 6 * k, z + sin(a) * lean * 0.6)
		limb(c, V(x, -1, z), mid, 1.9 * k, cream, {}, nil, a)
		limb(c, mid, top, 1.5 * k, lit(cream, 0.2), {}, nil, a)
		put(c, top.X, top.Y - 0.5 * k, top.Z, 5 * k, 0.5 * k, 5 * k, rgb(224, 202, 176), SOFT, a)
		put(c, top.X, top.Y + 0.5 * k, top.Z, 8 * k, 1.7 * k, 8 * k, cap, SOFT, a)
		put(c, top.X, top.Y + 0.6 * k, top.Z, 7.4 * k, 1.5 * k, 7.4 * k, dim(cap, 0.08), SOFT, a + pi / 4)
		put(c, top.X, top.Y + 2 * k, top.Z, 5.2 * k, 1.5 * k, 5.2 * k, lit(cap, 0.12), SOFT, a + 0.4)
		return top
	end
	local top = one(0, 0, 1, 0.8)
	for i = 0, 4 do
		local k = a + i * 1.3
		put(c, top.X + cos(k) * (2.4 + i % 2 * 1.2), top.Y + 2 - (i % 2) * 0.7, top.Z + sin(k) * (2.4 + i % 2 * 1.2), 1.5, 0.9, 1.5, spot, SOFT, k)
	end
	if r:NextNumber() < 0.6 then
		one(cos(a + 2) * 3.4, sin(a + 2) * 3.4, 0.42, 0.4)
	end
	put(c, 0.4, 0, 0.3, 3, 0.8, 2.8, rgb(104, 152, 78), LEAF, a)
end

-- ===== Sa mạc =====
function Nature.cactus(c: Pen, r: Rng)
	local kind, a = r:NextInteger(1, 4), r:NextNumber() * 2 * pi
	local tone = hsv(0.36 + r:NextNumber() * 0.05, 0.46, 0.58 + r:NextNumber() * 0.08)
	local skin, pink = { Material = M.LeafyGrass }, rgb(255, 118, 160)
	if kind == 3 then
		-- cụm xương rồng tròn
		for i = 0, 2 do
			local k, w = a + i * 2.2, 3 - i * 0.6
			local x, z = cos(k) * i * 1.3, sin(k) * i * 1.3
			put(c, x, w * 0.36, z, w, w * 0.9, w, tone, skin, k)
			put(c, x, w * 0.38, z, w * 0.94, w * 0.86, w * 0.94, dim(tone, 0.12), skin, k + pi / 4)
			put(c, x, w * 0.88, z, w * 0.5, 0.36, w * 0.5, pink, SOFT, k)
		end
	elseif kind == 4 then
		-- xương rồng tai thỏ
		for i, pad in { { 0, 1.2, 0, 1 }, { 1.1, 3.4, 0.5, 0.86 }, { -1.1, 3.3, -0.5, 0.8 }, { 1.9, 5.2, 0.9, 0.62 }, { -0.2, 5.2, -0.3, 0.66 } } do
			put(c, pad[1], pad[2], 0.3 * (i % 2), 2.4 * pad[4], 3 * pad[4], 0.8, if i % 2 == 0 then lit(tone, 0.12) else tone, skin, a * 0.12, 0, -pad[3] * 0.4)
		end
		for i, at in { { 1.9, 6.3 }, { -0.2, 6.4 }, { -1.6, 4.8 } } do
			put(c, at[1], at[2], 0.2, 0.7, 0.7, 0.7, if i == 2 then rgb(255, 196, 90) else pink, SOFT, i)
		end
	else
		local tall = 8.4 + r:NextNumber() * 2.6
		put(c, 0, tall / 2 - 1, 0, 2.5, tall + 1, 2.5, tone, skin, a)
		put(c, 0, tall / 2 - 1, 0, 2.3, tall + 1.2, 2.3, dim(tone, 0.13), skin, a + pi / 4)
		put(c, 0, tall - 0.2, 0, 1.5, 0.9, 1.5, lit(tone, 0.2), skin, a)
		put(c, 0.3, tall + 0.5, 0, 1.1, 0.5, 1.1, pink, SOFT, a + 0.6)
		for i = 0, kind - 1 do
			local k = a + i * pi * 0.9
			local out, y = flat(k, 3.2, 0), 3.4 + i * 1.7
			limb(c, V(0, y, 0), out + V(0, y + 0.2, 0), 1.5, dim(tone, 0.06), skin)
			limb(c, out + V(0, y - 0.4, 0), out + V(0, y + 3.4 - i * 0.6, 0), 1.6, lit(tone, 0.05), skin, nil, k)
			put(c, out.X, y + 3.9 - i * 0.6, out.Z, 0.9, 0.5, 0.9, if i == 0 then rgb(255, 178, 90) else pink, SOFT, k)
		end
	end
end

function Nature.palm(c: Pen, r: Rng)
	local a, tall, bend = r:NextNumber() * 2 * pi, 9.6 + r:NextNumber() * 3, 2.4 + r:NextNumber() * 2.4
	local bark, leaf = rgb(172, 128, 84), hsv(0.29 + r:NextNumber() * 0.05, 0.56, 0.66)
	local last = V(0, -1.2, 0)
	for i = 1, 4 do
		local t = i / 4
		local at = flat(a, bend * t * t, tall * t)
		limb(c, last, at, 1.7 - i * 0.18, if i % 2 == 0 then bark else dim(bark, 0.12), BARK, nil, i * 0.5)
		last = at
	end
	put(c, 0, 0.1, 0, 2.6, 1.3, 2.6, dim(bark, 0.16), BARK, a)
	put(c, last.X, last.Y + 0.3, last.Z, 1.8, 1.1, 1.8, dim(leaf, 0.14), LEAF, a)
	for i = 0, 7 do
		local k = a + i * pi / 4 + 0.2
		local up = if i % 2 == 0 then 1.5 else 0.5
		local elbow, tip = last + flat(k, 2.9, up), last + flat(k, 5.6, up - 2.3)
		limb(c, last + V(0, 0.4, 0), elbow, 0.36, if i % 2 == 0 then lit(leaf, 0.14) else leaf, LEAF, 1.5, -k)
		limb(c, elbow, tip, 0.32, if i % 2 == 0 then leaf else dim(leaf, 0.12), LEAF, 1.2, -k)
	end
	for i = 0, 2 do
		local k = a + i * 2.1
		put(c, last.X + cos(k) * 0.9, last.Y - 0.5, last.Z + sin(k) * 0.9, 0.95, 1, 0.95, rgb(116, 78, 52), TWIG, k)
	end
end

-- Cột đá sa mạc bào mòn: các lớp màu lệch nhau; đôi khi là vòm đá
function Nature.sandrock(c: Pen, r: Rng)
	local a, stone = r:NextNumber() * pi, { Material = M.Sandstone }
	local bands = { rgb(206, 138, 88), rgb(236, 186, 126), rgb(190, 118, 78), rgb(224, 166, 106) }
	local function pile(x: number, z: number, widths: { number }, tall: number)
		local y = -1.4
		for i, w in widths do
			local h = tall * (if i % 2 == 0 then 0.62 else 1)
			put(c, x + sin(i * 2.1) * 0.35, y + h / 2, z, w, h, w * 0.88, bands[(i - 1) % 4 + 1], stone, a + i * 0.5)
			y += h
		end
		return y
	end
	if r:NextNumber() < 0.3 then
		local h = pile(-3.4, 0, { 4.4, 3.4, 3.2, 3.6 }, 2.6)
		pile(3.4, 0.4, { 4, 3.2, 2.8, 3.4 }, 2.6)
		put(c, 0, h + 0.7, 0, 11.4, 2, 3.8, bands[2], stone, 0.05)
		put(c, -1, h + 2.2, 0, 7, 1.4, 3, bands[1], stone, -0.08)
	else
		pile(0, 0, { 7.6, 6.2, 5.4, 6.4, 4.2, 4.8, 3 }, 2.5)
	end
	put(c, 3.8, 0.4, 2.6, 2.4, 1.8, 2.2, bands[1], stone, a, 0.15, 0.1)
	put(c, -4, 0.2, -1.6, 1.6, 1.2, 1.8, bands[2], stone, a + 1)
end

-- Tàn tích cổ: cột vỡ, khúc cột đổ, viên gạch khắc
function Nature.relic(c: Pen, r: Rng)
	local a, stone = r:NextNumber() * 2 * pi, { Material = M.Sandstone }
	local pale, dark = rgb(238, 208, 152), rgb(196, 150, 98)
	local n = r:NextInteger(2, 4)
	put(c, 0, 0.3, 0, 4.4, 1.4, 4.4, dark, stone, a)
	for i = 1, n do
		put(c, sin(i) * 0.12, i * 2 - 0.1, 0, 2.7, 1.9, 2.7, if i % 2 == 0 then lit(pale, 0.15) else pale, stone, a + i * 0.2)
		put(c, sin(i) * 0.12, i * 2 - 0.1, 0, 2.6, 1.86, 2.6, dim(pale, 0.08), stone, a + i * 0.2 + pi / 4)
	end
	put(c, 0.3, n * 2 + 1, 0, 2, 0.7, 1.8, pale, stone, a, 0.2, 0.16)
	limb(c, flat(a + 0.6, 3, 0.7), flat(a + 1.4, 5.8, 0.6), 2.2, pale, stone, nil, 0.5)
	put(c, cos(a + 3) * 3.4, 0.5, sin(a + 3) * 3.4, 2.4, 1.6, 1.6, dark, stone, a, 0.1, 0.24)
	put(c, cos(a + 3) * 3.4, 1.1, sin(a + 3) * 3.4, 1.3, 0.9, 1.7, rgb(74, 168, 184), SOFT, a, 0.1, 0.24)
end

-- Hoá thạch nửa vùi trong cát
function Nature.fossil(c: Pen, r: Rng)
	local bone, shade = rgb(246, 236, 212), rgb(214, 198, 168)
	c.CF *= A(0, r:NextNumber() * 2 * pi, 0)
	limb(c, V(0, 1.4, -3.4), V(0, 2, 0.6), 0.9, shade, SOFT)
	limb(c, V(0, 2, 0.6), V(0, 0.2, 4.6), 0.8, bone, SOFT)
	for i = 0, 3 do
		local z, w = -2.8 + i * 1.5, 2.2 - math.abs(i - 1) * 0.35
		for _, s in { -1, 1 } do
			limb(c, V(s * 0.2, 2, z), V(s * w, 1.6, z), 0.46, bone, SOFT)
			limb(c, V(s * w, 1.7, z), V(s * w * 0.8, -0.8, z + 0.2), 0.42, if i % 2 == 0 then shade else bone, SOFT)
		end
	end
	put(c, 0, 1, -5, 2.4, 2, 2.6, bone, { Material = M.Limestone }, 0.1, 0.2)
	put(c, 0, 0.6, -6.6, 1.6, 1.2, 1.6, shade, SOFT, 0.1, 0.26)
	for _, s in { -1, 1 } do
		put(c, s * 0.76, 1.5, -6, 0.7, 0.7, 0.5, rgb(52, 40, 50), SOFT, 0.1)
	end
end

-- ===== Đá =====
-- cover: rêu hoặc tuyết phủ mặt trên. vein: vết nứt phát sáng
local function boulder(c: Pen, r: Rng, color: Color3, material: Enum.Material, cover: Color3?, vein: Color3?)
	local stone = { Material = material }
	local a, kind = r:NextNumber() * 2 * pi, r:NextInteger(1, 5)
	local top = 3
	if kind == 3 then
		-- phiến đá xếp chồng
		for i, w in { 6.6, 5.4, 5.8, 3.4 } do
			put(c, sin(a + i * 2) * 0.5, i * 1.5 - 1.7, cos(a + i) * 0.4, w, 1.7, w * 0.8, if i % 2 == 0 then lit(color, 0.12) else dim(color, 0.1), stone, a + i * 0.45, 0.03, (i % 2 - 0.5) * 0.08)
		end
		top = 5
	else
		local h = if kind == 2 then 6.4 elseif kind == 5 then 5.2 else 4.2
		local w = if kind == 2 then 3.8 else 5.6
		put(c, 0, h / 2 - 1.3, 0, w, h, w * 0.84, color, stone, a, 0.08, 0.1)
		put(c, 0.3, h * 0.42 - 1.3, 0.2, w * 1.05, h * 0.78, w * 0.78, dim(color, 0.12), stone, a + 0.8, -0.05, 0.06)
		put(c, cos(a) * w * 0.52, 0.2, sin(a) * w * 0.52, w * 0.6, h * 0.5, w * 0.56, lit(color, 0.07), stone, a + 1.4, 0.12, -0.1)
		put(c, cos(a + 2.6) * w * 0.5, 0, sin(a + 2.6) * w * 0.5, w * 0.5, h * 0.38, w * 0.5, dim(color, 0.18), stone, a + 0.4, -0.1, 0.14)
		top = h - 1.3
		if vein then
			put(c, 0, h / 2 - 1.2, 0, 0.34, h * 0.86, w * 0.88, vein, GLOW, a, 0.08, 0.36)
			put(c, 0, h * 0.3 - 1.2, 0, w * 1.03, 0.3, w * 0.4, vein, GLOW, a, 0.08, -0.16)
		end
	end
	if cover then
		local opts = if cover.R > 0.9 then SNOW else LEAF
		put(c, 0.1, top + 0.02, 0, if kind == 2 then 3 else 3.4, 0.7, 2.9, cover, opts, a + 0.2, 0.05, 0.06)
		put(c, cos(a) * 2.4, if kind == 3 then 1.2 else 1.5, sin(a) * 2.4, 2, 0.6, 1.7, dim(cover, 0.07), opts, a + 1.2)
	end
	put(c, cos(a + 4) * 3.6, 0.1, sin(a + 4) * 3.6, 1.4, 1.1, 1.2, lit(color, 0.1), stone, a, 0.2, 0.1)
end
function Nature.rock(c: Pen, r: Rng)
	boulder(c, r, rgb(150, 148, 146), M.Rock, if r:NextNumber() < 0.7 then rgb(116, 160, 84) else nil)
end
function Nature.sunrock(c: Pen, r: Rng)
	boulder(c, r, rgb(212, 158, 108), M.Sandstone, nil)
end
function Nature.snowrock(c: Pen, r: Rng)
	boulder(c, r, rgb(130, 146, 172), M.Slate, rgb(248, 252, 255))
end
function Nature.ashrock(c: Pen, r: Rng)
	boulder(c, r, rgb(88, 76, 84), M.Basalt, nil, rgb(255, 104, 40))
end

-- Cột bazan mọc sát nhau, cao thấp như ống đàn
function Nature.basalt(c: Pen, r: Rng)
	local tone, stone = rgb(82, 72, 82), { Material = M.Basalt }
	local a = r:NextNumber() * pi
	c.CF *= A(0, a, 0)
	for i, at in { { 0, 0, 1 }, { 2.5, 0.5, 0.74 }, { -2.4, 0.9, 0.82 }, { 0.8, -2.4, 0.6 }, { -1.6, -2.1, 0.46 }, { 1.4, 2.6, 0.4 }, { -1.4, 3.1, 0.52 }, { 3.6, -1.9, 0.3 }, { -4, -0.9, 0.24 } } do
		local h = (9.6 + r:NextNumber() * 2.4) * at[3]
		local color = if i % 3 == 0 then lit(tone, 0.06) elseif i % 2 == 0 then dim(tone, 0.18) else tone
		put(c, at[1], h / 2 - 1.2, at[2], 2.7, h + 1, 2.4, color, stone, i * 0.52, 0, (at[1] * -0.012))
		if i < 5 then
			put(c, at[1], h - 0.6, at[2], 1.9, 0.5, 1.7, lit(tone, 0.2), stone, i * 0.52)
		end
	end
	for _, at in { { 1.3, 1.4, 1.5 }, { -1.2, -0.8, 2.6 }, { 2.4, -1.2, 1 } } do
		put(c, at[1], at[3], at[2], 0.7, at[3] * 2, 0.7, rgb(255, 112, 40), GLOW, 0.5)
	end
end

-- Mảnh đá vỏ chai nhọn, bóng
function Nature.obsidian(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	for i = 0, 5 do
		local k, h = a + i * 1.1, if i == 0 then 6.4 else 2.6 + r:NextNumber() * 2.4
		local reach = if i == 0 then 0 else 1.7
		local base, tip = flat(k, reach, -0.8), flat(k, reach * 1.9 + (if i == 0 then 0.6 else 0), h)
		limb(c, base, tip, 1.5 - i * 0.12, if i % 2 == 0 then rgb(50, 42, 58) else rgb(74, 58, 82), { Material = M.Glass }, 0.9, k)
		limb(c, base:Lerp(tip, 0.7), tip:Lerp(base, -0.16), 0.8 - i * 0.05, rgb(132, 104, 140), { Material = M.Glass, Collide = false }, 0.5, k)
	end
	put(c, 0, 0.1, 0, 2.6, 0.7, 2.6, rgb(255, 104, 40), GLOW, a)
end

-- Cụm tinh thể mọc nhiều hướng: mỗi tinh thể hai hộp lệch góc thành tám mặt, ngọn sáng
local function shards(c: Pen, r: Rng, tones: { Color3 }, big: number, n: number)
	local a = r:NextNumber() * 2 * pi
	for i = 0, n - 1 do
		local k = a + i * (2 * pi / math.max(1, n - 1))
		local h = if i == 0 then big else big * (0.34 + r:NextNumber() * 0.32)
		local w = if i == 0 then 2.5 else 1.5 + (i % 2) * 0.4
		local out = if i == 0 then 0.1 else 0.36 + r:NextNumber() * 0.26
		local base = flat(k, if i == 0 then 0 else 1.5, -0.9)
		local dir = V(cos(k) * out, 1, sin(k) * out).Unit
		local tip, tone = base + dir * h, tones[i % #tones + 1]
		limb(c, base, tip, w, tone, { Material = M.Glass }, nil, k)
		limb(c, tip - dir * w * 0.3, tip + dir * w * 0.75, w * 0.52, lit(tone, 0.5), GLOW, nil, k + 0.4)
		if i > 2 then
			continue
		end
		limb(c, base, tip + dir * h * 0.05, w * 0.8, lit(tone, 0.24), { Material = M.Glass, Collide = false }, nil, k + pi / 4)
	end
end
function Nature.icecrystal(c: Pen, r: Rng)
	shards(c, r, { rgb(140, 206, 244), rgb(186, 230, 250), rgb(112, 178, 236) }, 7.4, 5)
	put(c, 0, 0, 0, 4.8, 1, 4.4, rgb(244, 250, 255), SNOW, 0.4)
end
function Nature.crystal(c: Pen, r: Rng)
	shards(c, r, { rgb(160, 92, 232), rgb(98, 200, 236), rgb(232, 108, 206) }, 9.6, 5)
	put(c, 0, -0.1, 0, 4.4, 1.2, 4, rgb(96, 76, 150), { Material = M.Slate, Collide = false }, 0.4)
end
function Nature.gemrock(c: Pen, r: Rng)
	boulder(c, r, rgb(112, 92, 158), M.Slate, rgb(150, 122, 206))
	c.CF *= CF(0.6 * c.S, 1.6 * c.S, 0.4 * c.S)
	c.S *= 0.5
	shards(c, r, { rgb(98, 212, 236), rgb(232, 116, 210) }, 6.4, 2)
end

-- Cây lạ ở vực pha lê: cuống cong, bầu phát sáng
function Nature.glowplant(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	local stem = rgb(74, 66, 134)
	for i = 0, 2 do
		local k, h = a + i * 2.1, 3 + r:NextNumber() * 2.6
		local mid, top = flat(k, 0.9, h * 0.62), flat(k, 2.1, h)
		limb(c, flat(k, 0.3, -0.6), mid, 0.42, stem, SOFT)
		limb(c, mid, top, 0.32, lit(stem, 0.14), SOFT)
		local glow = ({ rgb(120, 236, 255), rgb(255, 140, 226), rgb(186, 140, 255) })[i + 1]
		put(c, top.X, top.Y - 0.5, top.Z, 1, 1.2, 1, glow, GLOW, k)
		put(c, top.X, top.Y + 0.2, top.Z, 1.5, 0.5, 1.5, stem, SOFT, k + 0.5)
	end
	for i = 0, 3 do
		local k = a + i * 1.6 + 0.6
		limb(c, V(0, 0.2, 0), flat(k, 1.9, 0.9), 0.24, rgb(106, 92, 180), LEAF, 0.9, -k)
	end
end

function Nature.floatrock(c: Pen, r: Rng)
	local a, tone, stone = r:NextNumber() * 2 * pi, rgb(114, 92, 166), { Material = M.Slate }
	c.CF *= CF(0, (14 + r:NextInteger(0, 18)) * c.S, 0)
	put(c, 0, 0, 0, 8.6, 1.4, 7.8, rgb(146, 120, 204), stone, a)
	put(c, 0, -1.6, 0, 7.6, 2.2, 7, tone, stone, a + 0.5)
	put(c, 0.3, -3.8, 0.2, 5.4, 2.6, 5, dim(tone, 0.14), stone, a + 1)
	put(c, -0.2, -6.2, 0, 3.2, 2.8, 3, dim(tone, 0.26), stone, a + 0.3)
	put(c, 0.1, -8.4, 0.1, 1.5, 2.4, 1.5, dim(tone, 0.36), stone, a + 0.9)
	-- mảnh vỡ trôi quanh
	put(c, cos(a) * 6, -2.6, sin(a) * 6, 1.5, 1.7, 1.4, dim(tone, 0.1), stone, a, 0.3, 0.2)
	put(c, cos(a + 2.4) * 5.6, -4.6, sin(a + 2.4) * 5.6, 1, 1.2, 1, lit(tone, 0.08), stone, a, 0.2, 0.4)
	c.CF *= CF(0.6 * c.S, 0.9 * c.S, 0)
	c.S *= 0.62
	shards(c, r, { rgb(160, 92, 232), rgb(98, 200, 236), rgb(232, 108, 206) }, 7.4, 4)
end

-- ===== Thấp sát đất =====
function Nature.flowers(c: Pen, r: Rng)
	local petals = { rgb(255, 118, 148), rgb(255, 214, 92), rgb(252, 250, 255), rgb(176, 140, 250), rgb(255, 158, 86) }
	local color, a = petals[r:NextInteger(1, #petals)], r:NextNumber() * 6
	for i = 0, 3 do
		local k, h = a + i * 1.7, 1.2 + r:NextNumber()
		local at, top = flat(k, 0.5 + i * 0.36, 0), flat(k, 0.6 + i * 0.44, h)
		limb(c, at, top, 0.2, rgb(88, 158, 76), SOFT)
		put(c, top.X, h, top.Z, 1.25, 0.22, 0.5, color, SOFT, k)
		put(c, top.X, h + 0.02, top.Z, 0.5, 0.22, 1.25, lit(color, 0.16), SOFT, k)
		if i < 3 then
			put(c, top.X, h + 0.16, top.Z, 0.42, 0.24, 0.42, if color == petals[2] then rgb(214, 128, 60) else rgb(255, 224, 110), SOFT, k)
		end
	end
	put(c, 0, 0.3, 0, 1.6, 0.8, 1.4, rgb(104, 176, 82), LEAF, a)
end

function Nature.bush(c: Pen, r: Rng)
	local a, leaf = r:NextNumber() * 2 * pi, hsv(0.27 + r:NextNumber() * 0.07, 0.52, 0.6 + r:NextNumber() * 0.08)
	clump(c, 0, 1.4, 0, 4.4, 3.4, leaf, a)
	clump(c, cos(a) * 2.4, 0.7, sin(a) * 2.4, 3.2, 2.4, dim(leaf, 0.08), a + 0.6)
	clump(c, cos(a + 2.4) * 2.2, 0.8, sin(a + 2.4) * 2.2, 2.8, 1.7, lit(leaf, 0.06), a + 1.1)
	local berry = if r:NextNumber() < 0.5 then rgb(238, 84, 92) else rgb(255, 214, 236)
	for i = 0, 2 do
		local k = a + i * 2 + 0.6
		put(c, cos(k) * 2, 2.1 + (i % 2) * 0.5, sin(k) * 1.9, 0.5, 0.5, 0.5, berry, SOFT, k)
	end
end

-- Hố dung nham: đá viền lởm chởm, vỏ nguội nổi trên mặt
function Nature.lavapool(c: Pen, r: Rng)
	local a, stone = r:NextNumber() * 6, { Material = M.Basalt }
	local tone = rgb(76, 64, 72)
	put(c, 0, -0.2, 0, 9, 1.6, 9, rgb(226, 82, 28), { Material = M.Neon }, a)
	put(c, 0.4, -0.1, 0.2, 5, 1.6, 4.6, rgb(255, 146, 52), { Material = M.Neon, Collide = false }, a + 0.7)
	for i = 0, 8 do
		local k = a + i / 9 * 2 * pi
		local w = 2.6 + r:NextNumber() * 1.8
		put(c, cos(k) * 5.1, 0.1, sin(k) * 5.1, w, 1.5 + r:NextNumber() * 1.1, 1.9, if i % 2 == 0 then tone else dim(tone, 0.2), stone, -k + pi / 2, 0.16, 0.06)
	end
	for i = 0, 3 do
		local k = a + i * 1.7
		put(c, cos(k) * (1.6 + i * 0.5), 0.66, sin(k) * (1.6 + i * 0.5), 1.7, 0.36, 1.3, dim(tone, 0.12), { Material = M.Basalt, Collide = false }, k)
	end
	local lamp = part(c.M, V(1, 1, 1), c.CF * CF(0, 2 * c.S, 0), rgb(255, 120, 50), { Transparency = 1, Collide = false, Shadow = false })
	Build.light(lamp, rgb(255, 120, 50), 22, 1.6)
end

function Nature.snowdrift(c: Pen, r: Rng)
	local a, snow = r:NextNumber() * pi, { Material = M.Snow }
	for i, w in { 9.4, 7.4, 5, 2.8 } do
		put(c, cos(a) * i * 0.35, i * 0.55 - 0.8, sin(a) * i * 0.3, w, 1, w * 0.6, dim(rgb(252, 254, 255), 0.12 - i * 0.03), snow, a + i * 0.3)
	end
	put(c, cos(a) * 4, 0.1, -sin(a) * 4, 3.4, 0.9, 2.6, rgb(232, 240, 252), snow, a + 0.9)
end

-- Người tuyết
function Nature.snowman(c: Pen, r: Rng)
	local a, snow, dark = r:NextNumber() * 2 * pi, rgb(250, 252, 255), rgb(56, 48, 66)
	local scarf = ({ rgb(226, 74, 78), rgb(76, 140, 220), rgb(96, 176, 96) })[r:NextInteger(1, 3)]
	c.CF *= A(0, a, 0)
	for i, w in { 4, 3, 2.2 } do
		local y = ({ 1.2, 3.9, 6 })[i]
		put(c, 0, y, 0, w, w * 0.86, w, snow, SNOW, 0)
		put(c, 0, y, 0, w * 0.94, w * 0.8, w * 0.94, dim(snow, 0.06), SNOW, pi / 4)
	end
	put(c, 0, 5.1, 0, 2.5, 0.6, 2.5, scarf, SOFT, 0.2)
	put(c, 0.8, 4.3, -1.5, 0.7, 1.6, 0.3, scarf, SOFT, 0, 0.1)
	for _, s in { -1, 1 } do
		put(c, s * 0.5, 6.4, -1.12, 0.36, 0.42, 0.2, dark, SOFT)
		limb(c, V(s * 1.3, 4.2, 0), V(s * 3.4, 5.4, -0.4), 0.24, rgb(120, 88, 64), TWIG)
	end
	put(c, 0, 6, -1.6, 0.36, 0.36, 1.2, rgb(246, 142, 60), SOFT)
	put(c, 0, 7.1, 0, 2.8, 0.3, 2.8, dark, SOFT)
	put(c, 0, 7.9, 0, 1.8, 1.5, 1.8, dark, SOFT, 0.1)
	put(c, 0, 7.4, 0, 1.9, 0.4, 1.9, scarf, SOFT, 0.1)
end

-- Cuộn rơm trên đồng
function Nature.hay(c: Pen, r: Rng)
	local gold = { Material = M.Sand }
	c.CF *= A(0, r:NextNumber() * pi, 0)
	if not Look.Pixel then
		part(c.M, V(4.4, 4.7, 4.7) * c.S, c.CF * CF(0, 1.9 * c.S, 0), rgb(236, 200, 112), { Material = M.Sand, Shape = "Cylinder" })
		for _, x in { -1.2, 1.2 } do
			part(c.M, V(0.3, 4.9, 4.9) * c.S, c.CF * CF(x * c.S, 1.9 * c.S, 0), rgb(178, 134, 72), { Material = M.Wood, Shape = "Cylinder", Collide = false })
		end
		return
	end
	for i = 0, 3 do
		local a = i * pi / 4
		part(c.M, V(4.4, 4.6, 2.1) * c.S, c.CF * CF(0, 1.9 * c.S, 0) * A(a, 0, 0), if i % 2 == 0 then rgb(236, 200, 112) else rgb(220, 180, 94), gold)
	end
	for _, x in { -1.2, 1.2 } do
		put(c, x, 1.9, 0, 0.3, 4.9, 2.2, rgb(178, 134, 72), TWIG)
	end
	for i = 0, 2 do
		put(c, 2.6 - i * 2.4, 0.5, 2.6, 1.2, 0.3, 0.8, rgb(232, 200, 118), SOFT, i)
	end
end

-- ===== Đầm ma, xứ anh đào, cao nguyên sấm, thánh địa trên mây =====
-- Trụ tròn dựng đứng hay nằm bằng cẩm thạch, đồng: bản thường là ống, bản pixel là hai hộp lệch góc
local MARBLE, GOLDEN, COPPER = { Material = M.Marble }, { Material = M.Metal, Collide = false }, { Material = M.CorrodedMetal }
local function shaft(c: Pen, a: Vector3, b: Vector3, w: number, color: Color3, opts: any)
	if Look.Pixel then
		Pen.limb(c, a, b, w, color, opts, nil, 0)
		Pen.limb(c, a, b, w * 0.96, dim(color, 0.05), opts, nil, pi / 4)
		return
	end
	local way = b - a
	local up = way.Unit
	local back = up:Cross(if math.abs(up.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)).Unit
	part(c.M, V(way.Magnitude, w, w) * c.S, c.CF * CFrame.fromMatrix((a + b) / 2 * c.S, up, back:Cross(up), back), color, with(opts, "Cylinder"))
end
-- Khối giữ nguyên cạnh ở cả hai bản
local block = Pen.put

-- Liễu chết: thân vặn, tán xẹp tối, rêu rủ dài
function Nature.deadwillow(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	local bark, moss = hsv(0.12, 0.2, 0.27 + r:NextNumber() * 0.06), hsv(0.3 + r:NextNumber() * 0.1, 0.3, 0.38)
	local p1, p2, p3 = flat(a, 1.8, 3.6), flat(a + 2.6, 1.2, 7.4), flat(a + 0.7, 3, 10.4)
	limb(c, V(0, -1.2, 0), p1, 2.3, bark, BARK, nil, a)
	limb(c, p1, p2, 1.7, lit(bark, 0.05), BARK, nil, a + 0.5)
	limb(c, p2, p3, 1, bark, TWIG)
	local q = flat(a + 3.6, 5, 8.8)
	limb(c, p1:Lerp(p2, 0.6), q, 0.8, bark, TWIG)
	roots(c, r, 3, 2, 3.4, bark)
	put(c, p3.X, 10.6, p3.Z, 7.6, 3, 6.8, dim(moss, 0.16), LEAF, a)
	put(c, p3.X * 0.5, 12, p3.Z * 0.5, 4.8, 2.6, 4.4, moss, LEAF, a + 0.5)
	put(c, q.X, 9, q.Z, 5.6, 2.6, 5, moss, LEAF, a + 0.8)
	local drape = if Look.Pixel then LEAF else with(LEAF, "Ball") -- rèm rêu thuôn hai đầu
	for i = 0, 5 do
		local hub, k, long = if i < 3 then p3 else q, a + i * 2.1, 3.4 + r:NextNumber() * 3
		local w = if i < 3 then 2.8 else 2
		Pen.put(c, hub.X + cos(k) * w, hub.Y - long / 2, hub.Z + sin(k) * w, 1.9, long * 1.15, 1.1, if i % 2 == 0 then moss else dim(moss, 0.12), drape, k)
	end
end

-- Mộ cổ: bia tròn đầu, bia chữ thập hoặc bia gãy, nghiêng lún trong ụ đất; có mộ còn ngọn nến ma
function Nature.gravestone(c: Pen, r: Rng)
	local kind, tone = r:NextInteger(1, 3), hsv(0.45, 0.07, 0.46 + r:NextNumber() * 0.12)
	local stone = { Material = M.Concrete }
	c.CF *= A(0, (r:NextNumber() - 0.5) * 0.7, 0)
	put(c, 0, 0.2, -2.1, 3.4, 1.3, 5, rgb(84, 78, 62), { Material = M.LeafyGrass, Collide = false })
	c.CF *= A((r:NextNumber() - 0.5) * 0.24, 0, (r:NextNumber() - 0.5) * 0.3)
	block(c, 0, 0.5, 0.9, 3.8, 1, 1.7, dim(tone, 0.16), stone)
	if kind == 1 then
		block(c, 0, 2.4, 0.9, 2.8, 3.4, 0.8, tone, stone)
		shaft(c, V(0, 4.1, 0.5), V(0, 4.1, 1.3), 2.8, tone, stone)
		block(c, 0, 3.2, 0.46, 1.5, 0.3, 0.1, dim(tone, 0.34), SOFT)
	elseif kind == 2 then
		block(c, 0, 3.3, 0.9, 0.9, 5.4, 0.8, tone, stone)
		block(c, 0, 4.4, 0.9, 3, 0.9, 0.74, lit(tone, 0.06), stone)
	else
		block(c, -0.3, 1.9, 0.9, 2.6, 2.6, 0.9, tone, stone, 0, 0, 0.1)
		block(c, 1.9, 0.5, -0.8, 1.7, 1.4, 0.8, lit(tone, 0.06), stone, 0.7, 1.2, 0.2)
	end
	put(c, -1.1, 1, 0.6, 1.6, 0.9, 1.4, rgb(92, 128, 84), LEAF, 0.5)
	if r:NextNumber() < 0.4 then
		put(c, 1.5, 1.4, -0.2, 0.4, 1, 0.4, rgb(230, 226, 206), SOFT)
		put(c, 1.5, 2.2, -0.2, 0.44, 0.8, 0.44, rgb(122, 255, 206), GLOW)
	end
end

function Nature.cattail(c: Pen, r: Rng)
	local a, green = r:NextNumber() * 6, rgb(98, 124, 72)
	for i = 0, 4 do
		local k, h = a + i * 1.9, 4.4 + r:NextNumber() * 2.6
		local foot, top = flat(k, 0.4 + i * 0.3, -0.6), flat(k, 0.7 + i * 0.42, h)
		limb(c, foot, top, 0.24, if i % 2 == 0 then green else lit(green, 0.12), SOFT)
		if i < 3 then
			put(c, top.X, h + 0.5, top.Z, 0.62, 1.8, 0.62, rgb(112, 72, 46), TWIG)
		end
	end
	put(c, 0, 0, 0, 2.6, 0.7, 2.2, dim(green, 0.2), LEAF, a)
end

function Nature.bogrock(c: Pen, r: Rng)
	boulder(c, r, rgb(92, 104, 98), M.Slate, rgb(98, 134, 78))
end

-- Anh đào cổ thụ: thân lớn chẻ ba, tán mây hồng rộng, thảm cánh hoa dưới gốc
function Nature.cherrytree(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	local trunk = rgb(92, 62, 62)
	local pink = hsv(0.92 + r:NextNumber() * 0.03, 0.34 + r:NextNumber() * 0.12, 0.98)
	local fork = flat(a, 1.2, 4.8)
	limb(c, V(0, -1.2, 0), fork, 2.6, trunk, BARK, nil, a)
	roots(c, r, 3, 2.2, 3.2, trunk)
	for i = 0, 2 do
		local k = a + 0.5 + i * 2.1
		local out, high = 4.6 + (i % 2), 8.4 + i * 0.9
		limb(c, fork, flat(k, out, high), 1.2 - i * 0.12, lit(trunk, 0.05), TWIG)
		put(c, cos(k) * out, high + 1, sin(k) * out, 8.6 - i * 0.6, 3.8, 8, if i == 1 then dim(pink, 0.07) else pink, LEAF, k)
		put(c, cos(k) * out * 0.9, high + 2.8, sin(k) * out * 0.9, 5.4, 2.4, 5, lit(pink, 0.36), LEAF, k + 0.6)
	end
	put(c, fork.X, 11.6, fork.Z, 8, 4, 7.6, lit(pink, 0.18), LEAF, a)
	shaft(c, V(0.6, 0.5, 0.4), V(0.6, 0.66, 0.4), 8.4, lit(pink, 0.2), { Material = M.Fabric, Collide = false, Shadow = false })
end

-- Khóm tre: thân thẳng cao thấp, lá thành chùm trên ngọn
function Nature.bamboo(c: Pen, r: Rng)
	local a = r:NextNumber() * 2 * pi
	for i = 0, 5 do
		local k, h = a + i * 1.1, 11 + r:NextNumber() * 6
		local out = if i == 0 then 0 else 1.1 + (i % 3) * 0.7
		local green = hsv(0.24 + r:NextNumber() * 0.05, 0.5, 0.62 + r:NextNumber() * 0.12)
		local foot, top = flat(k, out, -1), flat(k, out * 1.7 + 0.5, h)
		limb(c, foot, top, 0.74, green, if i % 2 == 0 then BARK else TWIG)
		put(c, top.X, h - 0.8, top.Z, 3, 1.5, 2.2, hsv(0.27, 0.52, 0.6), LEAF, k)
		if i % 2 == 0 then
			local mid = foot:Lerp(top, 0.64)
			put(c, mid.X + cos(k), mid.Y, mid.Z + sin(k), 2, 0.9, 1.5, hsv(0.25, 0.48, 0.7), LEAF, k + 0.6)
		end
	end
end

-- Đèn đá kiểu đền
function Nature.stonelantern(c: Pen, r: Rng)
	local tone, stone = rgb(168, 166, 172), { Material = M.Concrete }
	c.CF *= A(0, r:NextInteger(0, 3) * pi / 2, 0)
	block(c, 0, 0.5, 0, 3, 1.2, 3, dim(tone, 0.14), stone)
	shaft(c, V(0, 1, 0), V(0, 4.2, 0), 1.3, tone, stone)
	block(c, 0, 4.4, 0, 2.7, 0.6, 2.7, lit(tone, 0.08), stone)
	block(c, 0, 5.4, 0, 1.6, 1.5, 1.6, rgb(255, 214, 140), GLOW)
	for _, s in { -1, 1 } do
		block(c, s * 0.86, 5.4, 0, 0.3, 1.5, 1.9, tone, stone)
	end
	block(c, 0, 6.4, 0, 3.6, 0.6, 3.6, dim(tone, 0.1), stone)
	block(c, 0, 6.9, 0, 2.1, 0.6, 2.1, tone, stone)
	put(c, 0, 7.5, 0, 0.8, 0.9, 0.8, tone, SOFT)
	put(c, 0.8, 0.9, 1.1, 1.4, 0.7, 1.2, rgb(116, 156, 88), LEAF, 0.4)
end

-- Cổng đền đỏ, mở theo trục Z
function Nature.torii(c: Pen, r: Rng)
	local red, black = rgb(208, 58, 48), rgb(58, 46, 56)
	local beam = { Material = M.WoodPlanks }
	c.CF *= A(0, (r:NextNumber() - 0.5) * 0.3, 0)
	for _, s in { -1, 1 } do
		limb(c, V(s * 4.9, -1, 0), V(s * 4.3, 10.6, 0), 1.2, red, BARK)
		block(c, s * 4.85, 0.6, 0, 1.9, 1.9, 1.9, black, { Material = M.Concrete })
		block(c, s * 6.3, 11.75, 0, 2.6, 0.9, 1.9, black, beam, 0, 0, s * 0.2)
	end
	block(c, 0, 8.6, 0, 11.4, 0.9, 0.8, red, beam)
	block(c, 0, 10.7, 0, 12.4, 0.9, 1.3, red, beam)
	block(c, 0, 11.5, 0, 11, 0.8, 1.9, black, beam)
	block(c, 0, 9.7, 0, 1.4, 1.6, 0.9, rgb(236, 186, 88), GOLDEN)
	-- dây thừng thiêng và dải giấy trắng
	block(c, 0, 7.7, 0, 8.4, 0.4, 0.4, rgb(232, 206, 150), { Material = M.Fabric, Collide = false })
	for _, x in { -2.4, 0, 2.4 } do
		block(c, x, 6.8, 0, 0.6, 1.4, 0.1, rgb(252, 250, 246), { Material = M.Fabric, Collide = false })
	end
end

function Nature.petalrock(c: Pen, r: Rng)
	boulder(c, r, rgb(148, 146, 156), M.Rock, rgb(226, 152, 186))
end

-- Cột thu lôi đồng: chân đá, thân ba vòng, ngọn cầu phát sáng
function Nature.lightningrod(c: Pen, r: Rng)
	local a, copper = r:NextNumber() * pi, rgb(196, 118, 72)
	put(c, 0, 0.2, 0, 4.6, 2.4, 4.2, rgb(92, 102, 128), { Material = M.Slate }, a)
	shaft(c, V(0, 0, 0), V(0, 13, 0), 0.9, copper, COPPER)
	for i, w in { 3.4, 2.7, 2 } do
		shaft(c, V(0, 4.4 + i * 2.6, 0), V(0, 4.9 + i * 2.6, 0), w, if i == 2 then rgb(104, 160, 146) else lit(copper, 0.1), GOLDEN)
	end
	for i = 0, 2 do
		local k = a + i * 2.1
		limb(c, flat(k, 3.4, -0.6), flat(k, 0.3, 6), 0.34, dim(copper, 0.25), { Material = M.Metal, Collide = false })
	end
	put(c, 0, 13.8, 0, 1.9, 1.9, 1.9, rgb(255, 232, 110), GLOW, a)
	limb(c, V(0, 14.4, 0), V(0, 17, 0), 0.34, copper, { Material = M.Metal, Collide = false })
	limb(c, V(0.7, 14, 0), V(2.2, 12.6, 0.6), 0.2, rgb(196, 236, 255), GLOW)
	limb(c, V(2.2, 12.6, 0.6), V(1.5, 11.6, 0.9), 0.2, rgb(196, 236, 255), GLOW)
end

function Nature.stormrock(c: Pen, r: Rng)
	boulder(c, r, rgb(96, 108, 136), M.Slate, nil, if r:NextNumber() < 0.4 then rgb(255, 224, 96) else nil)
end

-- Vách đá nhọn nghiêng theo gió, sét còn chạy trong khe
function Nature.stormspire(c: Pen, r: Rng)
	local a, tone = r:NextNumber() * 0.8, rgb(84, 96, 124)
	c.CF = CF(c.CF.Position) * A(0, a, 0)
	for i, s in { { 0, 0, 16, 3.8 }, { 2.7, 1.2, 10.6, 3 }, { -2.4, 1.6, 8, 2.8 }, { 0.6, -2.6, 6, 2.6 }, { -2.6, -1.6, 4, 2.2 } } do
		local foot = V(s[1], -1.4, s[2])
		Pen.limb(c, foot, V(s[1] + s[3] * 0.24, s[3], s[2] * 1.2), s[4], if i % 2 == 0 then dim(tone, 0.12) else tone, { Material = M.Slate }, s[4] * 0.8, i * 0.5)
		if i < 4 then
			Pen.limb(c, V(s[1] + s[3] * 0.22, s[3] * 0.94, s[2] * 1.2), V(s[1] + s[3] * 0.33, s[3] * 1.2, s[2] * 1.25), s[4] * 0.6, lit(tone, 0.14), { Material = M.Slate, Collide = false }, s[4] * 0.5, i * 0.5 + 0.6)
		end
	end
	limb(c, V(1.9, 7.6, -1.7), V(3.4, 10.4, -1.7), 0.4, rgb(255, 226, 104), GLOW)
	limb(c, V(3.4, 10.4, -1.7), V(2.9, 13.4, -1.6), 0.34, rgb(255, 226, 104), GLOW)
end

-- Thông gió: mọi cây cùng ngả một phía (trục X của thế giới)
function Nature.windpine(c: Pen, r: Rng)
	c.CF = CF(c.CF.Position) * A(0, (r:NextNumber() - 0.5) * 0.5, 0)
	local bark, leaf = rgb(108, 82, 70), hsv(0.42 + r:NextNumber() * 0.06, 0.42, 0.42 + r:NextNumber() * 0.08)
	local p1, p2, p3 = V(0.6, 4, 0), V(2.6, 7.6, 0.3), V(6.4, 10.2, 0)
	limb(c, V(0, -1.2, 0), p1, 1.8, bark, BARK)
	limb(c, p1, p2, 1.4, lit(bark, 0.05), BARK)
	limb(c, p2, p3, 0.9, bark, TWIG)
	limb(c, p1, V(4.4, 5.6, 1.6), 0.7, bark, TWIG)
	roots(c, r, 3, 1.7, 2.6, bark)
	for i, s in { { 5.8, 10.8, 0, 8.4 }, { 3.2, 8.6, -1.4, 6.4 }, { 5.4, 6.2, 1.8, 5.6 }, { 8.6, 11.8, 0.4, 4.4 } } do
		put(c, s[1], s[2], s[3], s[4], 1.7, s[4] * 0.62, if i % 2 == 0 then dim(leaf, 0.1) else leaf, LEAF)
		if i < 3 then
			put(c, s[1] + 0.7, s[2] + 1, s[3], s[4] * 0.62, 1.1, s[4] * 0.4, lit(leaf, 0.14), LEAF)
		end
	end
end

-- Cột cẩm thạch: đứng nguyên, gãy ngang hoặc đổ nằm
function Nature.marblecolumn(c: Pen, r: Rng)
	local kind, white, gold = r:NextInteger(1, 3), rgb(244, 242, 236), rgb(240, 196, 96)
	c.CF *= A(0, r:NextNumber() * 0.6, 0)
	block(c, 0, 0.5, 0, 4.4, 1.5, 4.4, dim(white, 0.08), MARBLE)
	shaft(c, V(0, 1.2, 0), V(0, 1.9, 0), 3.7, gold, GOLDEN)
	local h = if kind == 1 then 14 else 5 + r:NextNumber() * 3
	shaft(c, V(0, 1, 0), V(0, h, 0), 2.8, white, MARBLE)
	if kind == 1 then
		shaft(c, V(0, h - 0.4, 0), V(0, h + 0.4, 0), 3.5, gold, GOLDEN)
		block(c, 0, h + 1, 0, 4.4, 1.3, 4.4, white, MARBLE)
		put(c, 0, h + 2.6, 0, 2, 2, 2, rgb(255, 232, 160), GLOW)
	else
		block(c, 0.3, h, 0, 2, 1.2, 1.8, dim(white, 0.06), MARBLE, 0.5, 0.2, 0.24)
		if kind == 3 then
			shaft(c, V(3.4, 0.9, -3.6), V(4.6, 1, 4), 2.7, dim(white, 0.04), MARBLE)
			block(c, 4.8, 1.1, 5.2, 3.4, 3.2, 1.3, white, MARBLE, -0.16, 0, 0.3)
		end
	end
	put(c, -1.5, 1.4, 1.3, 2, 1, 1.8, rgb(140, 184, 112), LEAF, 0.4)
end

-- Cụm mây: nằm là là mặt đất hoặc trôi trên đầu
function Nature.cloudpuff(c: Pen, r: Rng)
	local a, white = r:NextNumber() * 2 * pi, rgb(252, 252, 255)
	local soft = { Collide = false, Shadow = false, Transparency = 0.08 }
	if r:NextNumber() < 0.5 then
		c.CF *= CF(0, (16 + r:NextNumber() * 16) * c.S, 0)
	end
	put(c, 0, 1, 0, 9.4, 4, 6.4, white, soft, a)
	put(c, cos(a) * 5, 0.5, -sin(a) * 5, 6, 3, 5, dim(rgb(238, 242, 255), 0.02), soft, a + 0.4)
	put(c, -cos(a) * 5, 0.4, sin(a) * 5, 6.4, 2.8, 4.8, rgb(244, 246, 255), soft, a - 0.3)
	put(c, cos(a) * 1.4, 3, -sin(a) * 1.4, 5.4, 3.4, 4.8, white, soft, a + 0.8)
end

-- Cây vàng: thân trắng, tán lá vàng rực, quả sáng
function Nature.goldentree(c: Pen, r: Rng)
	local a, bark = r:NextNumber() * 2 * pi, rgb(238, 230, 216)
	local leaf = hsv(0.115 + r:NextNumber() * 0.025, 0.55 + r:NextNumber() * 0.12, 0.97)
	local p1, p2 = flat(a, 1, 4.6), flat(a + 2.4, 0.8, 9)
	limb(c, V(0, -1.2, 0), p1, 2, bark, BARK, nil, a)
	limb(c, p1, p2, 1.5, dim(bark, 0.06), BARK, nil, a)
	limb(c, p1, flat(a + 0.8, 4.4, 8), 0.8, bark, TWIG)
	roots(c, r, 3, 1.8, 2.6, bark)
	put(c, p2.X, 10.6, p2.Z, 10, 4.4, 9.2, leaf, LEAF, a)
	put(c, p2.X, 13.4, p2.Z, 6.6, 3.4, 6.2, lit(leaf, 0.3), LEAF, a + 0.6)
	put(c, cos(a + 0.8) * 4.8, 8.6, sin(a + 0.8) * 4.8, 6, 3.2, 5.6, dim(leaf, 0.08), LEAF, a + 1)
	put(c, cos(a + 3.4) * 4.6, 9.4, sin(a + 3.4) * 4.6, 5.4, 3, 5, lit(leaf, 0.12), LEAF, a + 0.3)
	for i = 0, 2 do
		local k = a + i * 2.1 + 0.5
		put(c, cos(k) * 3, 8.5 - i * 0.2, sin(k) * 3, 0.9, 1.1, 0.9, rgb(255, 244, 176), GLOW, k)
	end
end

-- Đảo mây nhỏ: đất trắng viền vàng, cỏ trên mặt
function Nature.skyislet(c: Pen, r: Rng)
	local a, white, stone = r:NextNumber() * 2 * pi, rgb(226, 224, 226), { Material = M.Slate }
	c.CF *= CF(0, (16 + r:NextInteger(0, 16)) * c.S, 0)
	put(c, 0, 0, 0, 9.6, 1.8, 8.8, rgb(152, 206, 118), { Material = M.LeafyGrass }, a)
	put(c, 0, -1.8, 0, 8.6, 3, 7.8, white, stone, a + 0.5)
	put(c, 0.2, -4.4, 0, 5.4, 3.6, 5, dim(white, 0.12), stone, a + 1)
	put(c, 0, -7.2, 0.1, 2.6, 3.4, 2.4, dim(white, 0.22), stone, a + 0.2)
	shaft(c, V(1.4, 0.6, 0.6), V(1.4, 5.4, 0.6), 1.5, rgb(246, 244, 238), MARBLE)
	put(c, -1.6, 1.8, -0.8, 3.4, 2.6, 3.2, rgb(255, 216, 112), LEAF, a)
	put(c, cos(a) * 4, -3.4, sin(a) * 4, 6, 2.4, 4.6, rgb(250, 251, 255), { Collide = false, Shadow = false, Transparency = 0.1 }, a)
end

-- Tượng thiên thần chắp tay trên bệ
function Nature.seraphstatue(c: Pen, r: Rng)
	local white, gold = rgb(240, 238, 232), rgb(240, 196, 96)
	local hard = { Material = M.Marble, Collide = false }
	c.CF *= A(0, r:NextInteger(0, 3) * pi / 2, 0)
	block(c, 0, 0.8, 0, 5, 2.2, 5, dim(white, 0.1), MARBLE)
	block(c, 0, 2.1, 0, 4, 0.5, 4, gold, GOLDEN)
	shaft(c, V(0, 2.2, 0), V(0, 6.6, 0), 2.4, white, MARBLE)
	block(c, 0, 7, 0, 2.6, 2.2, 1.6, lit(white, 0.1), hard)
	put(c, 0, 9, 0, 1.6, 1.7, 1.6, white, SOFT)
	shaft(c, V(0, 10.4, 0), V(0, 10.6, 0), 2.2, rgb(255, 226, 130), GLOW)
	block(c, 0, 7, -1.1, 0.8, 1.6, 0.9, dim(white, 0.05), hard, 0, 0.3)
	for _, s in { -1, 1 } do
		block(c, s * 2.2, 8.4, 0.9, 3.4, 1.5, 0.4, white, hard, 0, 0, s * 0.8)
		block(c, s * 2.4, 6.7, 0.9, 2.8, 1.2, 0.34, dim(white, 0.05), hard, 0, 0, s * 0.35)
	end
end

-- Bọc các hàm vẽ trên thành (cha, cf, cỡ, rng). Cây ngẫu nhiên theo toạ độ, không đụng tới rng dùng chung
local raw = table.clone(Nature)
for name, draw in raw do
	Nature[name] = function(parent: Instance, cf: CFrame, s: number?, _: any?)
		local m = Build.model(parent, name)
		local p = cf.Position
		draw({ M = m, CF = cf, S = s or 1 }, Random.new(math.floor(math.abs(p.X * 13.7 + p.Z * 7.31 + p.Y)) + #name))
		return m
	end
end

-- Bán kính chân đế (stud, ở tỉ lệ 1) để các vật không chồng lên nhau
Nature.Reach = {
	oak = 5, oldoak = 6, birch = 4, blossom = 5, pine = 4, snowpine = 4, frosttree = 3, giantmushroom = 3, cactus = 3, palm = 5, deadtree = 2.5, rock = 4, sandrock = 5, basalt = 4.5, icecrystal = 4, crystal = 4,
	flowers = 1.5, bush = 3, sunrock = 4, snowrock = 4, ashrock = 4, gemrock = 4, lavapool = 6, floatrock = 3, log = 5, stump = 2.5, deadbush = 1.5, snowdrift = 5, reeds = 2, fern = 2,
	relic = 5, fossil = 5, obsidian = 3, glowplant = 2.5, snowman = 2.5, hay = 3,
	deadwillow = 5, gravestone = 3, cattail = 2, bogrock = 4, cherrytree = 6, bamboo = 3.5, stonelantern = 2.5, torii = 7, petalrock = 4,
	lightningrod = 3.5, stormrock = 4, stormspire = 5, windpine = 6, marblecolumn = 4, cloudpuff = 6, goldentree = 5, skyislet = 4, seraphstatue = 3.5,
}

-- Loại cây/đá rải theo vùng: { hàm, số lượng, cỡ nhỏ, cỡ lớn }. Phòng dungeon dùng ba loại đầu.
-- Hoa, dương xỉ, cỏ do máy người chơi vẽ (Controllers/Foliage)
Nature.Scatter = {
	meadow = { { "oak", 20, 0.8, 1.5 }, { "birch", 12, 0.9, 1.4 }, { "blossom", 9, 0.9, 1.4 }, { "bush", 18, 0.8, 1.4 }, { "rock", 12, 0.5, 1.5 }, { "log", 5, 0.8, 1.2 }, { "stump", 5, 0.9, 1.3 }, { "hay", 5, 0.8, 1.1 } },
	forest = { { "pine", 39, 0.8, 1.9 }, { "oldoak", 13, 0.9, 1.5 }, { "giantmushroom", 9, 0.6, 1.5 }, { "bush", 16, 0.9, 1.4 }, { "rock", 12, 0.6, 1.7 }, { "log", 10, 0.9, 1.4 }, { "stump", 7, 0.9, 1.4 } },
	desert = { { "cactus", 26, 0.7, 1.5 }, { "sandrock", 15, 0.7, 1.9 }, { "palm", 10, 0.9, 1.4 }, { "sunrock", 7, 0.6, 1.3 }, { "deadbush", 5, 1, 1.6 }, { "relic", 6, 0.8, 1.3 }, { "fossil", 4, 0.8, 1.3 } },
	snow = { { "snowpine", 28, 0.8, 1.8 }, { "icecrystal", 13, 0.7, 1.6 }, { "snowrock", 12, 0.7, 1.7 }, { "snowdrift", 15, 0.8, 1.4 }, { "frosttree", 8, 0.9, 1.5 }, { "stump", 3, 0.9, 1.3 }, { "snowman", 3, 0.8, 1.1 } },
	volcano = { { "deadtree", 22, 0.8, 1.6 }, { "basalt", 20, 0.7, 1.7 }, { "ashrock", 10, 0.7, 1.6 }, { "lavapool", 9, 0.8, 1.3 }, { "obsidian", 10, 0.7, 1.5 } },
	crystal = { { "crystal", 31, 0.6, 1.9 }, { "floatrock", 14, 0.8, 1.6 }, { "gemrock", 12, 0.7, 1.5 }, { "glowplant", 14, 0.8, 1.5 } },
	swamp = { { "deadwillow", 34, 0.8, 1.6 }, { "gravestone", 23, 0.8, 1.4 }, { "bogrock", 12, 0.6, 1.5 }, { "cattail", 21, 0.8, 1.5 }, { "giantmushroom", 6, 0.6, 1.2 }, { "log", 8, 0.9, 1.4 }, { "stump", 5, 0.9, 1.4 } },
	sakura = { { "cherrytree", 34, 0.8, 1.5 }, { "bamboo", 26, 0.8, 1.5 }, { "stonelantern", 13, 0.8, 1.2 }, { "petalrock", 12, 0.6, 1.5 }, { "torii", 6, 0.9, 1.4 }, { "bush", 10, 0.8, 1.3 } },
	thunder = { { "windpine", 31, 0.8, 1.6 }, { "stormspire", 17, 0.7, 1.7 }, { "stormrock", 18, 0.6, 1.7 }, { "lightningrod", 14, 0.8, 1.5 }, { "deadbush", 10, 1, 1.7 } },
	sky = { { "goldentree", 26, 0.8, 1.5 }, { "marblecolumn", 22, 0.7, 1.5 }, { "seraphstatue", 6, 0.9, 1.4 }, { "cloudpuff", 26, 0.8, 1.7 }, { "skyislet", 12, 0.8, 1.5 }, { "bush", 9, 0.8, 1.3 } },
}

return Nature
