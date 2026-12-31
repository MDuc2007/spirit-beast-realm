--[[
	Hình ghép sẵn cho chiêu thức: vệt chém, lưỡi liềm, vòng sóng, ngọn lửa, khói khối, vết nứt, tinh thể, kiếm, tên, cây, cánh, đầu rồng...
	Màu đi theo thang: 0 trắng nóng -> 1 sáng -> 2 màu chính -> 3 đậm -> 4 gần đen; số lẻ là pha giữa hai nấc.
	Neon chỉ ở lõi và mép sáng; phần thân lớn là khối SmoothPlastic (matte) hoặc Neon có độ trong để không cháy trắng.
	Phần mềm mại (vệt, đuôi, quầng) là dải sáng Pixels.beam.
	Một mảnh = { hình, CFrame lệch, cỡ, tone, lớp phụ?, độ trong?, matte? }. Lớp phụ bị bỏ trên máy yếu.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Pixels = require(script.Parent.Pixels)

local Shapes = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rnd, spawn = Pixels.rnd, Pixels.spawn
local WHITE = Color3.new(1, 1, 1)
local PI, PI2 = math.pi, math.pi * 2
local UPRIGHT = A(0, 0, PI / 2) -- trục của khối trụ (X) dựng đứng
local ALONG = A(0, PI / 2, 0) -- trục của khối trụ nằm dọc Z
local FORWARD = A(-PI / 2, 0, 0) -- mũi tam giác (Y) hướng tới trước (-Z)
local FLAT = A(0, 0, PI / 2) * FORWARD -- tam giác nằm ngang, mũi hướng -Z
Shapes.Upright, Shapes.Along, Shapes.Flat = UPRIGHT, ALONG, FLAT

local function toneOf(t, tone: any): Color3
	if type(tone) ~= "number" then
		return tone
	end
	local ramp = { WHITE, t.Light, t.Color, t.Deep, t.Ink }
	local i = math.clamp(math.floor(tone), 0, 4)
	local color = ramp[i + 1]
	return if tone > i and i < 4 then color:Lerp(ramp[i + 2], tone - i) else color
end
Shapes.tone = toneOf

-- Hai màu khói (sáng, tối) của một bảng màu
local function smokeOf(t): (Color3, Color3)
	if t.Smoke then
		return t.Smoke[1], t.Smoke[2]
	end
	return t.Deep:Lerp(Color3.fromRGB(150, 146, 160), 0.6), t.Ink:Lerp(Color3.fromRGB(70, 64, 80), 0.5)
end

local function backOut(x: number): number
	local y = x - 1
	return 1 + 2.7 * y * y * y + 1.7 * y * y
end
local function out(x: number): number
	return 1 - (1 - x) * (1 - x)
end
local function spinner(): CFrame
	return A(rnd(0, 6), rnd(0, 6), rnd(0, 6))
end

-- ===== Mặt đất =====
-- Độ cao mặt đất dưới (x, z). feet = độ cao bàn chân người tung chiêu, dùng khi ở phòng riêng, trên sàn hoặc trên không
function Shapes.ground(x: number, z: number, feet: number): number
	if x * x + z * z > 1300 * 1300 then
		return feet
	end
	local h = WorldMap.height(x, z)
	if math.abs(h - feet) > 9 then
		return feet
	end
	return if x * x + z * z < Zones.HubRadius ^ 2 then math.max(h, feet) else h
end

-- Mặt phẳng áp theo sườn đất, nâng đủ cao để hình rộng radius không chìm. -Z nhìn theo look
function Shapes.plane(at: Vector3, radius: number, feet: number, lift: number?, look: Vector3?): CFrame
	local s = radius * 0.7
	local function h(dx: number, dz: number)
		return Shapes.ground(at.X + dx, at.Z + dz, feet)
	end
	local c, e, w, n, so = h(0, 0), h(s, 0), h(-s, 0), h(0, -s), h(0, s)
	local up = V(-(e - w) / (2 * s), 1, -(so - n) / (2 * s)).Unit
	local middle = math.max(c, (e + w) / 2, (n + so) / 2)
	local p = V(at.X, middle + (lift or 0.5), at.Z)
	local dir = look or V(0, 0, -1)
	dir -= up * dir:Dot(up)
	return CFrame.lookAt(p, p + dir, up)
end

-- Khung hướng mặt về máy quay: trục X chỉ thẳng vào ống kính
function Shapes.facing(at: Vector3): CFrame
	local camera = Workspace.CurrentCamera
	local to = if camera then camera.CFrame.Position - at else V(0, 0, 1)
	return if to.Magnitude > 0.1 then CFrame.lookAt(at, at + to) * A(0, PI / 2, 0) else CF(at)
end
-- Như trên nhưng đứng thẳng, chỉ xoay quanh trục đứng: cho ngọn lửa, cây, khói
local function standing(at: Vector3): CFrame
	local camera = Workspace.CurrentCamera
	local to = if camera then camera.CFrame.Position - at else V(0, 0, 1)
	to = V(to.X, 0, to.Z)
	return if to.Magnitude > 0.1 then CFrame.lookAt(at, at + to) * A(0, PI / 2, 0) else CF(at)
end
Shapes.standing = standing

-- Bản thường: vòng tròn và lưỡi liềm ghép từ nhiều đoạn hơn cho mượt
local function finer(n: number): number
	return if Pixels.Smooth then math.floor(n * 1.4 + 0.5) else n
end

-- ===== Ghép mảnh =====
local function put(list, shape: string, cf: CFrame, size: Vector3, tone: any, rim: boolean?, alpha: number?, matte: boolean?)
	table.insert(list, { shape, cf, size, tone, rim, alpha or 0, matte })
end
Shapes.put = put
-- Tam giác cân trong mặt phẳng YZ của cf: đáy ở gốc, mũi hướng +Y. tone có thể là { nửa trái, nửa phải } để có mặt sáng mặt tối
local function tri(list, cf: CFrame, w: number, h: number, thick: number, tone: any, rim: boolean?, alpha: number?, matte: boolean?)
	local one, two = tone, tone
	if type(tone) == "table" then
		one, two = tone[1], tone[2]
	end
	put(list, "Wedge", cf * CF(0, h / 2, -w / 4), V(thick, h, w / 2), one, rim, alpha, matte)
	put(list, "Wedge", cf * CF(0, h / 2, w / 4) * A(0, PI, 0), V(thick, h, w / 2), two, rim, alpha, matte)
end
Shapes.tri = tri

local cache = {}
local function made(key: string, build)
	local list = cache[key]
	if not list then
		list = {}
		build(list)
		cache[key] = list
	end
	return list
end
Shapes.made = made

-- Ngôi sao n cánh trong mặt phẳng YZ, bán kính ngoài 1, trong r: mỗi cánh nửa sáng nửa đậm, quầng trong mờ phía sau
function Shapes.star(n: number, r: number, thick: number?)
	local th = thick or 0.1
	return made(`star{n}/{r}/{th}`, function(list)
		for _, layer in { { 1.16, r * 1.25, th * 0.5, 2.6, 0.5 }, { 1, r, th, { 1.4, 2.2 }, 0 }, { 0.62, r * 0.55, th * 1.7, { 0, 1 }, 0 } } do
			local R, q = layer[1], layer[2]
			local base, w = q * math.cos(PI / n), 2 * q * math.sin(PI / n)
			for i = 0, n - 1 do
				tri(list, A(i / n * PI2, 0, 0) * CF(0, base * 0.98, 0), w * 1.02, R - base, layer[3], layer[4], layer[5] > 0, layer[5])
			end
			if layer[5] == 0 then
				put(list, "Cylinder", CF(), V(layer[3], q * 1.9, q * 1.9), if R == 1 then 1.6 else 0)
			end
		end
	end)
end

-- Ngôi sao ít mảnh: mỗi cánh nửa sáng nửa đậm như bị cắt cạnh, giữa trắng
function Shapes.gem(n: number)
	return made("gem" .. n, function(list)
		for i = 0, n - 1 do
			tri(list, A(i / n * PI2, 0, 0) * CF(0, 0.26, 0), 0.5, 0.76, 0.1, { 1.2, 2.3 })
		end
		put(list, "Cylinder", CF(), V(0.14, 0.64, 0.64), 1)
		put(list, "Cylinder", CF(), V(0.2, 0.34, 0.34), 0)
	end)
end

-- Tia loé: bốn gai dài mảnh, bốn gai ngắn chéo, tâm trắng. small: chỉ bốn gai
local function spark(small: boolean)
	return made(`spark{small}`, function(list)
		for i = 0, 3 do
			local turn = A(i / 4 * PI2, 0, 0)
			local long = if i % 2 == 0 then 1.12 else 0.92
			tri(list, turn, 0.24, long, 0.04, 1.5)
			put(list, "Block", turn * CF(0, long * 0.3, 0), V(0.08, long * 0.6, 0.055), 0)
			if not small then
				tri(list, turn * A(PI / 4, 0, 0), 0.2, 0.55, 0.03, 2, true, 0.1)
			end
		end
		put(list, "Ball", CF(), V(0.3, 0.3, 0.3), 0)
	end)
end

--[[
	Lưỡi liềm trong mặt phẳng XZ, mũi giữa hướng -Z đi qua gốc. Bán kính 1, nửa góc span, chỗ dày nhất w.
	Bốn dải màu chung mép ngoài: trắng ở lưỡi, sáng, màu chính, đậm ở lưng.
]]
function Shapes.crescent(span: number, w: number, n: number)
	n = finer(n)
	return made(`moon{span}/{w}/{n}`, function(list)
		for i, layer in { { 1, 0.05, 2.8, 0.92 }, { 0.7, 0.08, 1.9, 1 }, { 0.36, 0.11, 1, 0.97 }, { 0.12, 0.15, 0, 0.93 } } do
			local reach = span * layer[4]
			local m = math.max(3, math.floor(n * (if i == 1 then 0.75 else 1)))
			for j = 1, m do
				local a = ((j - 0.5) / m * 2 - 1) * reach
				local wide = w * layer[1] * math.max(0.06, math.cos(a / reach * PI / 2) ^ 0.9)
				local r = 1 - wide / 2
				put(list, "Block", CF(math.sin(a) * r, 0, 1 - math.cos(a) * r) * A(0, -a, 0), V(reach * 2 / m * 1.04, layer[2], wide), layer[3], i == 1)
			end
		end
	end)
end

-- Vòng tròn đứng yên trong mặt phẳng XZ, bán kính 1
function Shapes.hoop(n: number, w: number, h: number, tone: any, dashed: boolean?)
	n = finer(n)
	return made(`hoop{n}/{w}/{h}/{tostring(tone)}/{dashed}`, function(list)
		for i = 0, n - 1 do
			put(list, "Block", A(0, i / n * PI2, 0) * CF(0, 0, -1), V(PI2 / n * (if dashed then 0.6 else 1.04), h, w), tone)
		end
	end)
end

-- Vòng khí mảnh. rim: thêm quầng trong mờ hai bên
function Shapes.halo(n: number, w: number, rim: boolean?)
	n = finer(n)
	return made(`halo{n}/{w}/{rim}`, function(list)
		for i = 0, n - 1 do
			local cf = A(0, i / n * PI2, 0) * CF(0, 0, -1)
			put(list, "Block", cf, V(PI2 / n * 1.05, w * 0.55, w * 0.55), if i % 4 == 0 then 0 else 1.2)
			if rim then
				put(list, "Block", cf, V(PI2 / n * 1.02, w * 0.4, w * 1.8), 2, true, 0.45)
			end
		end
	end)
end

-- Bông hoa nằm ngang, bán kính 1: cánh chẻ đầu, đậm dần vào giữa, nhuỵ vàng
function Shapes.flower(n: number?)
	local count = n or 5
	return made("flower" .. count, function(list)
		local wide = 0.5 * 5 / count
		for i = 0, count - 1 do
			local cf = A(0, i / count * PI2, 0) * A(0.14, 0, 0)
			for s = -1, 1, 2 do
				put(list, "Cylinder", cf * CF(s * wide * 0.32, 0.01, -0.68) * UPRIGHT, V(0.05, wide * 1.12, wide * 1.12), 1)
			end
			put(list, "Cylinder", cf * CF(0, 0.03, -0.5) * UPRIGHT, V(0.05, wide * 1.24, wide * 1.24), 1.6)
			tri(list, cf * CF(0, 0.07, -0.12) * FLAT, wide * 0.5, 0.62, 0.05, 2.6)
		end
		put(list, "Cylinder", CF(0, 0.06, 0) * UPRIGHT, V(0.1, 0.34, 0.34), 3)
		for i = 0, 4 do
			local a = i / 5 * PI2 + 0.3
			put(list, "Ball", CF(math.cos(a) * 0.13, 0.13, math.sin(a) * 0.13), V(0.09, 0.09, 0.09), Color3.fromRGB(255, 222, 84), true)
		end
		put(list, "Ball", CF(0, 0.13, 0), V(0.14, 0.14, 0.14), Color3.fromRGB(255, 240, 150))
	end)
end

-- Thanh kiếm dài 1, mũi hướng -Z, gốc ở giữa thân: hai mặt vát sáng tối, sống kiếm rực, chắn tay cong
Shapes.Sword = made("sword", function(list)
	for s = -1, 1, 2 do
		put(list, "Block", CF(s * 0.034, 0, -0.1), V(0.068, 0.034, 0.56), if s < 0 then 0.7 else 1.5)
		put(list, "Wedge", CF(s * 0.034, 0, -0.38) * FLAT * CF(0, 0.1, 0) * (if s > 0 then CF() else A(0, PI, 0)), V(0.034, 0.2, 0.068), if s < 0 then 0.7 else 1.5)
		put(list, "Block", CF(s * 0.17, 0, 0.17) * A(0, s * -0.5, 0), V(0.2, 0.06, 0.055), 2)
		put(list, "Block", CF(s * 0.26, 0, 0.11) * A(0, s * -1.1, 0), V(0.1, 0.05, 0.045), 1)
	end
	put(list, "Block", CF(0, 0, -0.12), V(0.022, 0.05, 0.6), 0)
	put(list, "Block", CF(0, 0, -0.1), V(0.2, 0.02, 0.5), 2, true, 0.6)
	put(list, "Block", CF(0, 0, 0.2), V(0.14, 0.09, 0.09), 2.5)
	put(list, "Ball", CF(0, 0, 0.2), V(0.1, 0.1, 0.1), 0)
	put(list, "Cylinder", CF(0, 0, 0.33) * ALONG, V(0.2, 0.05, 0.05), 3)
	put(list, "Ball", CF(0, 0, 0.45), V(0.09, 0.09, 0.09), 2)
end)

-- Thanh kiếm ít mảnh, dùng khi có nhiều thanh cùng lúc
Shapes.SwordLite = made("swordlite", function(list)
	for s = -1, 1, 2 do
		put(list, "Block", CF(s * 0.03, 0, -0.08), V(0.06, 0.035, 0.52), if s < 0 then 0.5 else 1.5)
		put(list, "Wedge", CF(s * 0.03, 0, -0.34) * FLAT * CF(0, 0.09, 0) * (if s > 0 then CF() else A(0, PI, 0)), V(0.035, 0.18, 0.06), if s < 0 then 0.5 else 1.5)
	end
	put(list, "Block", CF(0, 0, 0.2), V(0.32, 0.07, 0.06), 2)
	put(list, "Block", CF(0, 0, 0.33), V(0.055, 0.055, 0.22), 3)
end)

-- Mũi tên dài 1, mũi hướng -Z: đầu nhọn bốn cánh sáng tối, thân mảnh, lông đuôi
Shapes.Arrow = made("arrow", function(list)
	put(list, "Cylinder", CF(0, 0, 0.08) * ALONG, V(0.72, 0.035, 0.035), 0)
	put(list, "Cylinder", CF(0, 0, 0.1) * ALONG, V(0.6, 0.075, 0.075), 2, true, 0.5)
	for i = 0, 1 do
		local roll = A(0, 0, i * PI / 2)
		tri(list, roll * CF(0, 0, -0.2) * FLAT, 0.2, 0.32, 0.03, { 1, 2.2 })
		tri(list, roll * CF(0, 0, -0.2) * A(0, PI, 0) * FLAT, 0.2, 0.09, 0.03, { 2.2, 2.8 })
		for s = -1, 1, 2 do
			put(list, "Block", roll * CF(s * 0.06, 0, 0.4) * A(0, s * 0.5, 0), V(0.05, 0.014, 0.2), if s < 0 then 1.2 else 2.3)
		end
	end
	tri(list, CF(0, 0, -0.24) * FLAT, 0.06, 0.26, 0.06, 0)
end)

-- Mũi tên ít mảnh, dùng khi có nhiều mũi cùng lúc
Shapes.ArrowLite = made("arrowlite", function(list)
	put(list, "Cylinder", CF(0, 0, 0.08) * ALONG, V(0.72, 0.04, 0.04), 0.4)
	tri(list, CF(0, 0, -0.2) * FLAT, 0.2, 0.32, 0.05, { 1, 2.2 })
	put(list, "Block", CF(0, 0, 0.4), V(0.16, 0.02, 0.18), 1.6)
	put(list, "Block", CF(0, 0, 0.4), V(0.02, 0.16, 0.18), 2.2)
end)

-- Tinh thể nhọn cao 1 mọc từ gốc theo +Y: một nhánh lớn, hai nhánh con, mặt sáng mặt tối, lõi rực
local function shard(list, cf: CFrame, w: number, h: number)
	local body = h * 0.62
	for s = -1, 1, 2 do
		put(list, "Block", cf * CF(0, body / 2, s * w * 0.25), V(w * 0.8, body, w * 0.5), if s < 0 then 1 else 1.9, false, 0, true)
		put(list, "Wedge", cf * CF(0, body + (h - body) / 2, s * w * 0.25) * (if s < 0 then CF() else A(0, PI, 0)), V(w * 0.8, h - body, w * 0.5), if s < 0 then 0.6 else 1.5, false, 0, true)
	end
end
Shapes.Crystal = made("crystal", function(list)
	shard(list, A(0, 0.6, 0), 0.24, 1)
	shard(list, CF(0.1, 0, 0.05) * A(0.12, 1.4, -0.42), 0.15, 0.58)
	shard(list, CF(-0.1, 0, 0.02) * A(-0.2, 2.4, 0.5), 0.13, 0.46)
	put(list, "Block", CF(0, 0.42, 0) * A(0, 0.6, 0), V(0.21, 0.74, 0.03), 0)
	put(list, "Block", CF(0, 0.36, 0) * A(0, 0.6, 0), V(0.4, 0.8, 0.36), 1.6, true, 0.72)
end)
-- Một mũi tinh thể gọn, cho lúc có rất nhiều cái
Shapes.Spike = made("spike", function(list)
	shard(list, A(0, 0.6, 0), 0.25, 1)
	put(list, "Block", CF(0, 0.4, 0) * A(0, 0.6, 0), V(0.22, 0.7, 0.03), 0, true)
end)
-- Lưỡi bóng tối: đen ở giữa, mép tím rực
Shapes.Blade = made("blade", function(list)
	tri(list, CF(), 0.34, 1, 0.05, { 1.3, 2 })
	tri(list, CF(0, -0.02, 0), 0.24, 0.92, 0.12, { 3.4, 4 }, false, 0, true)
	tri(list, CF(), 0.52, 0.8, 0.03, 2, true, 0.65)
end)

-- Cây cổ thụ cao 1 đứng trên gốc: rễ choãi, thân vặn, tán lá là các khối sáng dần lên trên
local LEAF, PLUMP = if Pixels.Smooth then "Ball" else "Block", if Pixels.Smooth then 1.35 else 1 -- tán lá tròn ở bản thường
Shapes.Tree = made("tree", function(list)
	local bark, dark = Color3.fromRGB(142, 92, 54), Color3.fromRGB(92, 56, 38)
	put(list, "Block", CF(0, 0.1, 0) * A(0, 0.3, 0), V(0.17, 0.24, 0.17), dark, false, 0, true)
	put(list, "Block", CF(0.01, 0.28, 0) * A(0.05, 0.8, 0.06), V(0.13, 0.24, 0.13), bark, false, 0, true)
	put(list, "Block", CF(-0.01, 0.44, 0) * A(-0.05, 1.3, -0.05), V(0.11, 0.2, 0.11), bark, false, 0, true)
	for i = 0, 4 do
		local a = i / 5 * PI2 + 0.2
		put(list, "Wedge", A(0, a, 0) * CF(0, 0.05, -0.15) * A(0, 0, 0), V(0.07, 0.12, 0.2), if i % 2 == 0 then dark else bark, false, 0, true)
		put(list, "Block", A(0, a + 0.5, 0) * CF(0, 0.46, -0.13) * A(-0.95, 0, 0), V(0.05, 0.28, 0.05), dark, false, 0, true)
	end
	for i = 0, 6 do
		local a = i / 7 * PI2
		put(list, LEAF, CF(math.cos(a) * 0.27, 0.56 + (i % 2) * 0.05, math.sin(a) * 0.27) * A(0.3 * i, a, 0.4), V(0.24, 0.2, 0.24) * PLUMP, 3, false, 0, true)
	end
	for i = 0, 5 do
		local a = i / 6 * PI2 + 0.4
		put(list, LEAF, CF(math.cos(a) * 0.19, 0.7 + (i % 2) * 0.04, math.sin(a) * 0.19) * A(0.4 * i, a, 0.3), V(0.23, 0.19, 0.23) * PLUMP, 2.4, false, 0, true)
	end
	for i = 0, 3 do
		local a = i / 4 * PI2
		put(list, LEAF, CF(math.cos(a) * 0.1, 0.84, math.sin(a) * 0.1) * A(0.5 * i, a, 0.2), V(0.2, 0.17, 0.2) * PLUMP, 1.7, false, 0, true)
	end
	put(list, LEAF, CF(0, 0.94, 0) * A(0.3, 0.5, 0.4), V(0.15, 0.13, 0.15) * PLUMP, 1, false, 0, true)
	for i = 0, 7 do -- quả sáng treo trong tán
		local a = i * 2.4
		put(list, "Ball", CF(math.cos(a) * (0.36 - i * 0.02), 0.5 + i * 0.05, math.sin(a) * (0.36 - i * 0.02)), V(0.045, 0.045, 0.045), if i % 2 == 0 then 0 else 1)
	end
end)

-- Đôi cánh rộng, lưng ở gốc, xoè sang hai bên theo X, sải mỗi bên 1: lông dài, lông phủ, xương cánh; trắng ở gốc, đậm ở đầu lông
Shapes.Wings = made("wings", function(list)
	for s = -1, 1, 2 do
		local side = function(turn: number, x: number, y: number, z: number)
			return CF(s * x, y, z) * A(0, 0, -s * turn) * A(0, PI / 2, 0)
		end
		for i = 0, 6 do -- lông dài: thân dài và đầu nhọn
			local long = 0.98 - i * 0.085
			local cf = side(0.62 + i * 0.27, 0.12 + (6 - i) * 0.022, 0.16 - i * 0.03, i * 0.012)
			put(list, "Block", cf * CF(0, long * 0.42, 0), V(0.024, long * 0.72, 0.1), if i % 2 == 0 then 0.6 else 1.1)
			tri(list, cf * CF(0, long * 0.78, 0), 0.1, long * 0.24, 0.024, if i % 2 == 0 then 1.2 else 1.8)
		end
		for i = 0, 4 do -- lông phủ
			local cf = side(0.5 + i * 0.36, 0.1 + (4 - i) * 0.03, 0.17 - i * 0.03, -0.02)
			put(list, "Block", cf * CF(0, 0.22, 0), V(0.03, 0.4 - i * 0.03, 0.1), if i % 2 == 0 then 0.2 else 0.9)
		end
		put(list, "Block", CF(s * 0.2, 0.2, -0.03) * A(0, 0, s * 0.62), V(0.36, 0.055, 0.05), 1.6)
		put(list, "Block", CF(s * 0.42, 0.36, -0.03) * A(0, 0, s * 0.95), V(0.2, 0.045, 0.045), 1.4)
	end
end)

-- Đầu rồng, miệng mở hướng -Z, rộng khoảng 1: trán vát, mày cau, sừng cong, bờm vây lửa, răng
Shapes.Dragon = made("dragon", function(list)
	local bone, dark = Color3.fromRGB(255, 236, 196), 3.5
	put(list, "Block", CF(0, 0.16, 0.34), V(0.72, 0.58, 0.66), 3, false, 0, true)
	put(list, "Wedge", CF(0, 0.5, 0.2), V(0.6, 0.2, 0.7), 2.6, false, 0, true)
	put(list, "Block", CF(0, 0.24, -0.3) * A(0.12, 0, 0), V(0.5, 0.26, 0.76), 2.8, false, 0, true)
	put(list, "Wedge", CF(0, 0.36, -0.62) * A(0.12, 0, 0), V(0.44, 0.14, 0.4), 2.4, false, 0, true)
	put(list, "Block", CF(0, 0.42, -0.2) * A(0.18, 0, 0), V(0.16, 0.12, 0.8), 1.8)
	put(list, "Block", CF(0, 0.2, -0.76) * A(0.12, 0, 0), V(0.46, 0.22, 0.16), dark, false, 0, true)
	put(list, "Block", CF(0, -0.26, -0.22) * A(-0.34, 0, 0), V(0.46, 0.14, 0.86), 2.8, false, 0, true)
	put(list, "Block", CF(0, -0.18, -0.22) * A(-0.34, 0, 0), V(0.34, 0.06, 0.76), 1.4)
	put(list, "Ball", CF(0, 0, -0.1), V(0.5, 0.5, 0.5), 0.8)
	for s = -1, 1, 2 do
		-- mắt xếch dưới gờ mày
		put(list, "Wedge", CF(s * 0.27, 0.42, -0.06) * A(0.1, s * 0.3, s * -0.3), V(0.16, 0.16, 0.36), dark, false, 0, true)
		put(list, "Block", CF(s * 0.3, 0.33, -0.08) * A(0, s * 0.3, s * -0.3), V(0.1, 0.08, 0.24), Color3.fromRGB(255, 250, 170))
		put(list, "Ball", CF(s * 0.16, 0.42, -0.82), V(0.09, 0.09, 0.09), dark)
		-- sừng ba đốt
		put(list, "Block", CF(s * 0.28, 0.62, 0.42) * A(0.9, 0, s * -0.25), V(0.17, 0.4, 0.17), bone, false, 0, true)
		put(list, "Block", CF(s * 0.36, 0.78, 0.74) * A(1.25, 0, s * -0.2), V(0.13, 0.36, 0.13), bone, false, 0, true)
		tri(list, CF(s * 0.41, 0.84, 0.88) * A(0.9, s * 0.3, 0), 0.12, 0.42, 0.1, bone, false, 0, true)
		-- vây má và bờm lửa
		for i = 0, 2 do
			tri(list, CF(s * (0.36 + i * 0.02), 0.34 - i * 0.24, 0.5) * A(1.25 + i * 0.2, s * -0.5, 0), 0.24, 0.62 - i * 0.1, 0.06, { 1.3, 2.2 })
		end
		tri(list, CF(s * 0.2, 0.16, -0.72) * A(PI + 0.1, 0, 0), 0.1, 0.24, 0.08, WHITE, false, 0, true)
		tri(list, CF(s * 0.19, 0.12, -0.46) * A(PI, 0, 0), 0.08, 0.15, 0.07, WHITE, false, 0, true)
		tri(list, CF(s * 0.17, -0.38, -0.56) * A(-0.2, 0, 0), 0.09, 0.2, 0.07, WHITE, false, 0, true)
	end
	for i = 0, 3 do
		tri(list, CF(0, 0.58 - i * 0.03, 0.06 + i * 0.22) * A(0.55 + i * 0.14, PI / 2, 0) * A(0, PI / 2, 0), 0.2, 0.34 + (i % 2) * 0.08, 0.06, { 1, 2 })
	end
end)

-- Vệt chém thẳng: thoi dẹt hai đầu nhọn nằm dọc Z, dài 1, rộng w; trắng ở lõi, trong dần ra mép
function Shapes.lens(w: number)
	return made("lens" .. w, function(list)
		for _, layer in { { 1.5, 0.3, 2.4, 0.5, 0.5 }, { 0.84, 0.55, 1.5, 0, 0.48 }, { 0.36, 0.8, 0, 0, 0.45 } } do
			for s = 0, 1 do
				tri(list, A(0, s * PI, 0) * FLAT, w * layer[1], layer[5], w * 0.5 * layer[2], layer[3], layer[4] > 0, layer[4])
			end
		end
	end)
end

-- Rìu hai lưỡi, cán dọc theo X, lưỡi ở đầu +X, chiều bay -Z
Shapes.Axe = made("axe", function(list)
	local wood = Color3.fromRGB(104, 62, 44)
	put(list, "Cylinder", CF(-0.12, 0, 0), V(1.1, 0.07, 0.07), wood, false, 0, true)
	put(list, "Block", CF(0.3, 0, 0), V(0.26, 0.13, 0.18), 3, false, 0, true)
	put(list, "Ball", CF(0.3, 0, 0), V(0.17, 0.17, 0.17), 0)
	put(list, "Ball", CF(-0.68, 0, 0), V(0.12, 0.12, 0.12), 2)
	for s = -1, 1, 2 do
		for i = -2, 2 do -- lưỡi rìu cong ghép năm lát, mép rực trắng
			local a = i * 0.32
			local cf = CF(0.3, 0, 0) * A(0, (if s < 0 then 0 else PI) + a, 0)
			put(list, "Block", cf * CF(0, 0, -0.29), V(0.17, 0.07, 0.36), 2.7, false, 0, true)
			put(list, "Block", cf * CF(0, 0, -0.48), V(0.2, 0.05, 0.13), 1.6)
			put(list, "Block", cf * CF(0, 0, -0.55), V(0.2, 0.07, 0.04), 0)
		end
	end
end)

-- Hoa văn vòng phép nằm ngang bán kính 1: vòng ngoài mảnh, vòng trong nét đứt, các mũi nhọn chỉ ra ngoài. open: bỏ quầng nền
function Shapes.sigil(points: number, open: boolean?)
	return made(`sigil{points}{open}`, function(list)
		if not open then
			put(list, "Cylinder", CF(0, -0.02, 0) * UPRIGHT, V(0.02, 1.9, 1.9), 2.4, true, 0.72)
		end
		for i = 0, 23 do
			put(list, "Block", A(0, i / 24 * PI2, 0) * CF(0, 0, -0.96), V(PI2 / 24, 0.03, 0.045), if i % 6 == 0 then 0 else 1.4)
		end
		for i = 0, 11 do
			put(list, "Block", A(0, (i + 0.5) / 12 * PI2, 0) * CF(0, 0, -0.68), V(PI2 / 12 * 0.42, 0.03, 0.03), 1, true)
		end
		for i = 0, points - 1 do
			local cf = A(0, i / points * PI2, 0)
			tri(list, cf * CF(0, 0, -0.7) * FLAT, 0.2, 0.24, 0.03, { 1, 2 })
			tri(list, cf * CF(0, 0, -0.7) * A(0, PI, 0) * FLAT, 0.2, 0.34, 0.03, { 2, 2.6 })
		end
	end)
end

-- ===== Ấn dưới chân của từng hệ, nằm ngang, bán kính 1 =====
local MARK = {}
local function ringOf(list, n: number, r: number, w: number, tone: any, part: number?, from: number?, turn: number?)
	if not part or part > 1 then
		n = finer(n)
	end
	for i = 0, n - 1 do
		put(list, "Block", A(0, (from or 0) + i / n * (turn or PI2), 0) * CF(0, 0, -r), V((turn or PI2) / n * r * (part or 1.03), 0.03, w), tone)
	end
end
function MARK.Neutral(list)
	ringOf(list, 20, 0.95, 0.045, 1.2)
	ringOf(list, 4, 0.78, 0.09, 0, 0.3)
end
-- vòng lưỡi lửa
function MARK.Fire(list)
	ringOf(list, 20, 0.74, 0.05, 1.2)
	for i = 0, 7 do
		tri(list, A(0, i / 8 * PI2, 0) * CF(0, 0, -0.76) * A(0, 0.35, 0) * FLAT, 0.24, if i % 2 == 0 then 0.42 else 0.26, 0.03, { 1.2, 2.3 })
	end
	ringOf(list, 3, 0.44, 0.06, 0, 0.5)
end
-- bông tuyết sáu cành
function MARK.Ice(list)
	for i = 0, 5 do
		local turn = A(0, i / 6 * PI2, 0)
		put(list, "Block", turn * CF(0, 0, -0.5), V(0.045, 0.03, 0.96), 0.9)
		for s = -1, 1, 2 do
			put(list, "Block", turn * CF(s * 0.12, 0, -0.62) * A(0, -s * 0.85, 0), V(0.04, 0.03, 0.32), 1.2)
			put(list, "Block", turn * CF(s * 0.09, 0, -0.86) * A(0, -s * 0.85, 0), V(0.035, 0.03, 0.22), 1.6)
		end
		tri(list, turn * CF(0, 0, -0.98) * FLAT, 0.12, 0.16, 0.03, { 0.6, 1.8 })
	end
end
-- vòng lá
function MARK.Nature(list)
	ringOf(list, 18, 0.62, 0.05, 2.4)
	for i = 0, 7 do
		local cf = A(0, i / 8 * PI2, 0) * CF(0, 0, -0.64) * A(0, if i % 2 == 0 then 0.6 else -0.35, 0)
		tri(list, cf * CF(0, 0, -0.12) * FLAT, 0.18, 0.28, 0.03, { 1.2, 2.2 })
		tri(list, cf * CF(0, 0, -0.12) * A(0, PI, 0) * FLAT, 0.18, 0.12, 0.03, { 2.2, 1.2 })
	end
end
-- phiến đá vuông xoay lệch
function MARK.Earth(list)
	for k = 0, 1 do
		for i = 0, 3 do
			put(list, "Block", A(0, k * PI / 4 + i * PI / 2, 0) * CF(0, k * 0.02, -0.66), V(1.32, 0.04, 0.07), if k == 0 then 1.4 else 2.4)
		end
	end
	for i = 0, 3 do
		put(list, "Block", A(0, i * PI / 2 + PI / 4, 0) * CF(0, 0, -1) * A(0, PI / 4, 0), V(0.13, 0.05, 0.13), 0.6)
	end
end
-- ba cánh gió xoáy
function MARK.Wind(list)
	for arm = 0, 2 do
		for i = 0, 7 do
			local f = i / 7
			local a, r = arm / 3 * PI2 + f * 1.9, 0.98 - f * 0.66
			put(list, "Block", A(0, a, 0) * CF(0, 0, -r) * A(0, 0.36, 0), V(0.3 * r + 0.06, 0.03, 0.085 * math.sin(PI * (0.12 + f * 0.8)) + 0.012), if i < 3 then 0.4 else 1 + f)
		end
	end
end
-- mặt trời: vòng và các tia dài ngắn
function MARK.Light(list)
	ringOf(list, 20, 0.6, 0.06, 1.5)
	for i = 0, 11 do
		tri(list, A(0, i / 12 * PI2, 0) * CF(0, 0, -0.66) * FLAT, 0.1, if i % 3 == 0 then 0.42 elseif i % 3 == 1 then 0.2 else 0.28, 0.03, { 1.1, 2.3 })
	end
	ringOf(list, 4, 0.36, 0.05, 0.7, 0.5)
end
-- trăng khuyết và gai móc
function MARK.Dark(list)
	ringOf(list, 9, 0.62, 0.1, 1.6, 1.02, 0.5, 4.2)
	ringOf(list, 7, 0.56, 0.05, 0.6, 1.02, 0.9, 3.4)
	for i = 0, 5 do
		tri(list, A(0, i / 6 * PI2 + 0.3, 0) * CF(0, 0, -0.72) * A(0, 0.55, 0) * FLAT, 0.16, 0.4, 0.03, { 1.6, 3 })
	end
end
-- fine: nét mảnh, cho ấn trải rộng trên đất
function Shapes.mark(element: string, fine: boolean?)
	local whole = made("mark" .. element, MARK[element] or MARK.Neutral)
	if not fine then
		return whole
	end
	return made("fine" .. element, function(list)
		for _, piece in whole do
			local size, thin = piece[3], piece[1] == "Block"
			local slim = if not thin then size elseif size.X < size.Z then V(size.X * 0.4, size.Y, size.Z) else V(size.X, size.Y, size.Z * 0.4)
			put(list, piece[1], piece[2], slim, piece[4], piece[5], piece[6], piece[7])
		end
	end)
end

--[[
	Thả một hình ghép. o:
	  CF (đứng yên hoặc bay tới To) | Frame(k, giây) -> CFrame
	  Scale, Life, Delay, Grow (phần đời nở ra), Hold, End (cỡ cuối), Spin, Flash (loé trắng lúc hiện), Fade (tan dần thay vì co lại), Alpha
]]
function Shapes.group(t, pieces, o)
	local start = o.CF or o.Frame(0, 0)
	if not start or not Pixels.near(start.Position, 320) then
		return
	end
	local scale, grow, hold, last = o.Scale or 1, o.Grow or 0.16, o.Hold or 0.72, o.End or (if o.Fade then 1.06 else 0)
	local shared = { T = -1, CF = start, S = 0.05 }
	local function update(p, k: number)
		if shared.T == p.T then
			return
		end
		shared.T = p.T
		local cf = start
		if o.Frame then
			cf = o.Frame(k, p.T) or shared.CF
		elseif o.To then
			cf = start:Lerp(o.To, if o.Ease == "Linear" then k elseif o.Ease == "In" then k * k else out(k))
		end
		if o.Spin then
			cf *= A(o.Spin.X * p.T, o.Spin.Y * p.T, o.Spin.Z * p.T)
		end
		shared.CF = cf
		local s = if grow > 0 and k < grow then backOut(k / grow) elseif k > hold then 1 + (last - 1) * (k - hold) / (1 - hold) else 1
		shared.S = scale * math.max(0.04, s)
	end
	local thin = Pixels.Density < 0.5
	for _, piece in pieces do
		if thin and piece[5] then
			continue -- máy yếu: bỏ lớp phụ
		end
		local color, alpha = toneOf(t, piece[4]), 1 - (1 - (o.Alpha or 0)) * (1 - (piece[6] or 0))
		local stages = { { 0, if o.Flash then WHITE else color, alpha } }
		if o.Flash then
			local at = if o.Flash == true then 0.14 else o.Flash
			table.insert(stages, { at * 0.55, WHITE:Lerp(color, 0.5), alpha })
			table.insert(stages, { at, color, alpha })
		end
		if o.Fade then
			for i, a in { 0.25, 0.5, 0.7, 0.88 } do
				table.insert(stages, { hold + (1 - hold) * (i - 0.6) / 4, color, alpha + (1 - alpha) * a })
			end
		end
		local size, rot, at = piece[3], piece[2].Rotation, piece[2].Position
		spawn({
			Shape = piece[1], CF = start, Life = o.Life or 0.6, Delay = o.Delay, Stages = stages, Matte = o.Matte or piece[7],
			SizeFn = function(p, k)
				update(p, k)
				return size * shared.S
			end,
			Fn = function(p, k)
				update(p, k)
				return shared.CF * CF(at * shared.S) * rot
			end,
		})
	end
end

-- ===== Dải sáng =====
-- Khung tại góc a của cung tròn bán kính r trong mặt phẳng XZ của base, trục X theo chiều đi (dir)
local function onArc(base: CFrame, r: number, a: number, dir: number): CFrame
	return if dir > 0 then base * A(0, a + PI, 0) * CF(0, 0, r) else base * A(0, a, 0) * CF(0, 0, -r)
end
local function bend(angle: number, r: number): number
	return 4 / 3 * math.tan(math.min(math.abs(angle), 2.8) / 4) * r
end
Shapes.onArc, Shapes.bend = onArc, bend

--[[
	Vệt chém mềm: nét cọ mảnh ở đuôi, dày gần đầu, đuôi đuổi theo đầu rồi tắt. Bốn lớp từ quầng tới lõi trắng.
	o: CF hoặc Frame(giây) (nhìn -Z), Radius, From, To (độ, dương = bên trái), Width, Life, Sweep (giây quét hết cung), Delay, Lite (ít lớp)
]]
local STROKE = {
	-- rộng, lệch bán kính, màu đuôi, màu đầu, độ trong, cộng sáng, nhô
	{ 1, 0.02, 3, 2, { 1, 0.5, 0.12, 0.02 }, 0.1, 0 },
	{ 0.24, 0.34, 1, 0, { 1, 0.4, 0, 0 }, 1, 0.5 },
	{ 0.56, 0.18, 2, 1, { 1, 0.45, 0.06, 0 }, 0.4, 0.25 },
	{ 2.1, 0, 3, 2, { 1, 0.94, 0.78, 0.86 }, 0.6, -0.2 },
}
local SOFTEN = { { 0.4, 0.04 }, { 0.3, 0 }, { 0.35, 0 }, { 0.9, 0.78 } } -- khúc giữa khi cung quá dài
local STROKEHEAD = { { 0.02, 0.1, 0.55 }, { 0, 0, 0.1 }, { 0, 0, 0.35 }, { 0.78, 0.86, 1 } }
function Shapes.stroke(t, o)
	local first = o.CF or o.Frame(0)
	if not first or not Pixels.near(first.Position, 200) then
		return
	end
	local from, to = math.rad(o.From), math.rad(o.To)
	local dir, span = if to > from then 1 else -1, math.abs(to - from)
	local life, sweep = o.Life or 0.3, o.Sweep or 0.08
	local tails = if span > 3.4 then 2 else 1
	local layers = if o.Lite or Pixels.Density < 0.7 then 2 else 4
	for i = 1, layers do
		local layer = STROKE[i]
		local w, r = o.Width * layer[1], o.Radius + o.Width * layer[2]
		local c1, c2 = toneOf(t, layer[3]), toneOf(t, layer[4])
		local function edges(T: number): (number, number)
			local head = out(math.min(1, T / sweep))
			local late = math.clamp((T - sweep * 0.7) / math.max(0.05, life - sweep * 0.7), 0, 1)
			return from + dir * span * late ^ 1.4 * 0.86, from + dir * span * head
		end
		for j = 1, tails + 1 do
			local top = j == tails + 1
			Pixels.beam({
				Life = life, Delay = o.Delay, Hold = 0.35, End = 0.1, Fade = 0.55, Segments = if top then 6 else 14, Emission = layer[6], Z = layer[7],
				Color = if top then { c2, c2:Lerp(WHITE, 0.3) } elseif tails == 2 and j == 1 then { c1, c1:Lerp(c2, 0.4) } else { if tails == 2 then c1:Lerp(c2, 0.4) else c1, c2 },
				Alpha = if top then STROKEHEAD[i] elseif tails == 2 and j == 2 then SOFTEN[i] else layer[5],
				Fn = function(_, T)
					local base = if o.Frame then o.Frame(T) else first
					if not base then
						return nil :: any
					end
					local q, h = edges(T)
					local m = q + (h - q) * 0.8
					local a, b, w0, w1 = m, h, w, w * 0.08
					if not top then
						a, b = q + (m - q) * (j - 1) / tails, q + (m - q) * j / tails
						w0, w1 = math.max(0.02, w * (j - 1) / tails), w * j / tails
					end
					local c = bend(b - a, r)
					return onArc(base, r, a, dir), onArc(base, r, b, dir), c, c, w0, w1
				end,
			})
		end
	end
	-- tia lửa văng khỏi đầu vệt theo chiều chém
	for i = 1, Pixels.amount(o.Sparks or 4) do
		local f = i / (o.Sparks or 4)
		local a = from + dir * span * (0.45 + 0.5 * f)
		local cf = onArc(first, o.Radius + o.Width * rnd(0, 0.5), a, dir)
		spawn({
			CF = cf, To = cf * CF(rnd(2.5, 5.5), rnd(-0.6, 1.2), rnd(-0.6, 0.6)), Size = V(rnd(0.7, 1.5), 0.17, 0.17) * (0.6 + o.Width * 0.16), Life = life * rnd(0.6, 1), Delay = (o.Delay or 0) + sweep * (0.45 + 0.5 * f),
			Colors = { WHITE, t.Light, t.Color }, Hold = 0.2,
		})
	end
end

--[[
	Vệt sáng thẳng thon hai đầu. from, to: Vector3. o: Width, Life, Delay, Extend (giây vươn hết), Tone (0-4), Lite
	Dùng cho đường kiếm, tia tốc độ, đuôi đạn.
]]
local RAYFADE, RAYSOFT = { 1, 0, 0 }, { 1, 0.7, 0.62 }
function Shapes.ray(t, from: Vector3, to: Vector3, o)
	if not Pixels.near(from, 280) then
		return
	end
	o = o or {}
	local w, extend = o.Width or 1, o.Extend or 0.06
	for i, layer in { { 1, o.Tone or 2, RAYFADE, 0.2, 0.1 }, { 0.38, 0, RAYFADE, 1, 0.4 }, { 2.6, o.Tone or 2, RAYSOFT, 0.6, 0 } } do
		if i == 3 and o.Lite then
			break
		end
		for s = 0, 1 do
			Pixels.beam({
				Life = o.Life or 0.4, Delay = o.Delay, Hold = 0.25, End = 0.05, Fade = 0.6, Segments = 6, Color = toneOf(t, layer[2]), Alpha = layer[3], Emission = layer[4], Z = layer[5],
				Fn = function(_, T)
					local tip = from:Lerp(to, math.min(1, T / extend))
					local middle = from:Lerp(tip, 0.6)
					return CF(if s == 0 then from else tip), CF(middle), 0, 0, 0.02, w * layer[1]
				end,
			})
		end
	end
end

--[[
	Dải xoắn ốc quanh một trục (dọc -Z của cf). o: Length, Radius, Radius2 (cuối), Turns, Count (số dải), Width, Life, Delay, Speed (rad/giây), Extend, Tone, Move (stud/giây dọc trục)
]]
local HELIX = { 1, 0.15, 0.1, 1 }
function Shapes.helix(t, cf: CFrame | () -> CFrame?, o)
	local moving = type(cf) == "function"
	local first = if moving then (cf :: any)() else cf
	if not first or not Pixels.near(first.Position, 280) then
		return
	end
	local count, turns = o.Count or 2, o.Turns or 1
	local pieces = math.max(1, math.ceil(turns * PI2 / 2.2))
	for i = 1, count do
		for j = 1, pieces do
			local fromEnd, toEnd = (j - 1) / pieces, j / pieces
			Pixels.beam({
				Life = o.Life or 0.6, Delay = (o.Delay or 0) + fromEnd * (o.Extend or 0.1), Grow = 0.15, Hold = 0.55, End = 0.2, Fade = 0.6, Segments = 12, Emission = o.Emission or 0.4, Z = o.Z,
				Color = { toneOf(t, if j == 1 then 0 else o.Tone or 1), toneOf(t, o.Tone or 1), toneOf(t, (o.Tone or 1) + 1) }, Alpha = if pieces == 1 then HELIX elseif j == 1 then { 1, 0.2, 0 } elseif j == pieces then { 0, 0.2, 1 } else { 0, 0 },
				Fn = function(_, T)
					local base = if moving then (cf :: any)() else first
					if not base then
						return nil :: any
					end
					local function point(f: number): (CFrame, number)
						local a = i / count * PI2 + f * turns * PI2 + T * (o.Speed or 8)
						local r = o.Radius + ((o.Radius2 or o.Radius) - o.Radius) * f
						local at = base * CF(0, 0, -f * o.Length - T * (o.Move or 0)) * A(0, 0, a) * CF(0, r, 0)
						-- hướng đi: tiếp tuyến vòng xoắn (âm X khi góc tăng) cộng phần tiến dọc trục
						local rise = o.Length / (turns * PI2)
						local travel = at.Rotation * V(-r, 0, -rise)
						return CFrame.lookAt(at.Position, at.Position + travel) * A(0, PI / 2, 0), travel.Magnitude
					end
					local a, speed = point(fromEnd)
					local b = point(toEnd)
					local angle = turns * PI2 / pieces
					local c = 4 / 3 * math.tan(angle / 4) * speed
					local w = o.Width or 1
					return a, b, c, c, if j == 1 then w * 0.1 else w, if j == pieces then w * 0.1 else w
				end,
			})
		end
	end
end

--[[
	Lưỡi liềm mềm: mũi giữa ở gốc khung, mặt liềm trong mặt phẳng XZ, bay theo -Z. Năm lớp chung mép ngoài, từ lưng đậm tới lưỡi trắng.
	o: CF hoặc Frame(giây), Radius, Span (nửa góc), Width (chỗ dày nhất), Life, Delay, Lite (ba lớp), Fade
]]
local MOON = {
	-- rộng, màu, độ trong ở mũi và ở giữa, cộng sáng, nhô
	{ 0.72, 1.9, { 0.5, 0 }, 0.12, 0.1 }, { 0.4, 1, { 0.2, 0 }, 0.3, 0.25 }, { 0.15, 0, { 0, 0 }, 0.9, 0.4 }, { 1, 2.9, { 0.85, 0.3 }, 0.1, 0 }, { 2, 2, { 1, 0.8 }, 0.5, -0.3 },
}
local MOONBACK = {}
for i, layer in MOON do
	MOONBACK[i] = { layer[3][2], layer[3][1] }
end
function Shapes.moon(t, o)
	local first = o.CF or o.Frame(0)
	if not first or not Pixels.near(first.Position, 320) then
		return
	end
	local span, R = o.Span or 1.3, o.Radius
	for i = 1, if o.Lite or Pixels.Density < 0.7 then 3 else 5 do
		local layer = MOON[i]
		local w, reach = o.Width * layer[1], span * (1.02 - 0.03 * (i % 4))
		local r = R - (if i == 5 then o.Width * 0.4 else w / 2)
		local c, color = bend(reach, r), toneOf(t, layer[2])
		for half = 0, 1 do
			Pixels.beam({
				Life = o.Life, Delay = o.Delay, Grow = o.Grow or 0.1, Hold = o.Hold or 0.7, End = 0.15, Fade = o.Fade or 0.72, Segments = 12, Color = color, Emission = layer[4], Z = layer[5], Alpha = if half == 0 then layer[3] else MOONBACK[i],
				Fn = function(_, T)
					local tip = if o.Frame then o.Frame(T) else first
					if not tip then
						return nil :: any
					end
					local base = tip * CF(0, 0, R)
					if half == 0 then
						return onArc(base, r, reach, -1), onArc(base, r, 0, -1), c, c, 0.03, w
					end
					return onArc(base, r, 0, -1), onArc(base, r, -reach, -1), c, c, w, 0.03
				end,
			})
		end
	end
end

--[[
	Đuôi sao chổi: dải sáng nối từ đầu về chỗ nó vừa đi qua. where(giây) -> Vector3. o: Width, Lag (giây trễ của đuôi), Life, Delay, Lite, Tone
]]
local COMET = { { 1, 0.05, { 0.05, 0.3, 1 }, 0.2, 0.1 }, { 0.42, 0, { 0, 0.2, 1 }, 0.9, 0.4 }, { 2.1, 1, { 0.62, 0.8, 1 }, 0.6, -0.2 } }
function Shapes.comet(t, where: (number) -> Vector3?, o)
	local lag, w = o.Lag or 0.14, o.Width or 1
	for i = 1, if o.Lite or Pixels.Density < 0.7 then 2 else 3 do
		local layer = COMET[i]
		local base = o.Tone or 1.6
		Pixels.beam({
			Life = o.Life, Delay = o.Delay, Hold = 0.85, End = 0.2, Fade = 0.85, Segments = 5, Emission = layer[4], Z = layer[5], Alpha = layer[3],
			Color = if i == 2 then { WHITE, toneOf(t, 1) } else { toneOf(t, base - 0.4), toneOf(t, base + 0.4), toneOf(t, base + 1.3) },
			Fn = function(_, T)
				local head, tail = where(T), where(math.max(0, T - lag))
				if not head or not tail then
					return nil :: any
				end
				return CF(head), CF(tail), 0, 0, w * layer[1], w * layer[1] * 0.12
			end,
		})
	end
end

--[[
	Vòng tròn mềm trong mặt phẳng XZ của khung. o: CF hoặc Frame(giây), Radius, From (bán kính đầu, phần), Width, Life, Delay, Tone, Core (thêm lõi trắng), Fade, Even (giữ đều, không mỏng dần), Alpha
]]
local LOOP, LOOPSOFT = { 0, 0 }, { 0.72, 0.72 }
function Shapes.loop(t, o)
	local first = o.CF or o.Frame(0)
	if not first or not Pixels.near(first.Position, 320) then
		return
	end
	local from, life, w = o.From or 0.3, o.Life or 0.4, o.Width or 0.5
	local c = bend(PI2 / 3, 1)
	for i, layer in { { 1, o.Tone or 1.5, if o.Veil then LOOPSOFT else LOOP, 0.35, 0 }, { 0.36, 0, LOOP, 1, 0.3 }, { 3.2, (o.Tone or 1.5) + 0.5, LOOPSOFT, 0.6, -0.2 } } do
		if i == 2 and not o.Core or i == 3 and (o.Lite or Pixels.Density < 0.7) then
			continue
		end
		for j = 0, 2 do
			local a = j / 3 * PI2
			Pixels.beam({
				Life = life, Delay = o.Delay, Grow = 0.1, Hold = if o.Even then 0.8 else 0.15, End = if o.Even then 0.2 else 0.12, Fade = o.Fade or (if o.Even then 0.85 else 0.6), Segments = 12, Color = toneOf(t, layer[2]), Emission = layer[4], Z = layer[5], Alpha = layer[3],
				Fn = function(k, T)
					local base = if o.Frame then o.Frame(T) else first
					if not base then
						return nil :: any
					end
					local r = o.Radius * (if o.Even then math.min(1, from + (1 - from) * k * 8) else from + (1 - from) * out(k))
					return onArc(base, r, a, 1), onArc(base, r, a + PI2 / 3, 1), c * r, c * r, w * layer[1], w * layer[1]
				end,
			})
		end
	end
end

-- Nạp lực: kim sáng mảnh lao từ ngoài vào người. where() -> Vector3
function Shapes.inhale(t, where: () -> Vector3, radius: number, count: number, time: number, o)
	if not Pixels.near(where()) then
		return
	end
	o = o or {}
	for i = 1, Pixels.amount(count) do
		local a, y = i * 2.4 + rnd(-0.3, 0.3), rnd(-0.35, 0.95)
		local offset = V(math.cos(a), y, math.sin(a)) * radius * rnd(0.75, 1.1)
		local long = radius * rnd(0.2, 0.36)
		spawn({
			Pos = where() + offset, Life = time * rnd(0.7, 1), Delay = (o.Delay or 0) + rnd(0, time * 0.4), Colors = { t.Color, t.Light, WHITE }, Rod = true,
			SizeFn = function(_, k)
				return V(0.16, 0.16, math.max(0.2, long * math.sin(PI * (0.1 + 0.85 * k))))
			end,
			Fn = function(_, k)
				local s, q, left = math.sin(k * 1.3), math.cos(k * 1.3), 1 - k * k * 0.92
				local c = where()
				local at = c + V(offset.X * q - offset.Z * s, offset.Y, offset.X * s + offset.Z * q) * left
				return if (c - at).Magnitude > 0.05 then CFrame.lookAt(at, c) else CF(at)
			end,
		})
	end
end

-- Sợi gió rạch lại dọc đường bay. from nhìn theo hướng bay. o: Range, Wide, High, Count, Time, Delay, Long
function Shapes.wake(t, from: CFrame, o)
	if not Pixels.near(from.Position, 280) then
		return
	end
	local n = Pixels.amount(o.Count or 10)
	for i = 1, n do
		local f = (i - 0.5) / n
		local x, y = rnd(-1, 1) * (o.Wide or 4) * 0.5, rnd(-0.3, 1) * (o.High or 3)
		local at = from * CF(x, y, -f * o.Range)
		local long = (o.Long or 5) * rnd(0.6, 1.3)
		spawn({
			CF = at, To = at * CF(0, 0, -long * 0.8), Size = V(0.13, 0.13, long), Life = rnd(0.28, 0.5), Delay = (o.Delay or 0) + (o.Time or 0) * f, Colors = if i % 3 == 0 then { WHITE, t.Light } else { t.Light, t.Color, t.Deep }, Grow = 0.2, Hold = 0.4, Alpha = 0.1, Fade = 0.55,
		})
	end
end

-- Vòng gió cuốn quanh chân. o: Life, Delay, High, Count, Tone, Width
local WISP = { 1, 0.25, 0.1, 1 }
function Shapes.gust(t, where: any, radius: number, o)
	o = o or {}
	local moving = type(where) == "function"
	if not Pixels.near(if moving then where() else where, 200) then
		return
	end
	local n = o.Count or 3
	for i = 1, n do
		local a, r, y = i / n * PI2 + rnd(-0.3, 0.3), radius * rnd(0.75, 1.1), 0.5 + (o.High or 1.6) * (i - 1) / n
		Pixels.beam({
			Life = (o.Life or 0.4) * rnd(0.85, 1.15), Delay = (o.Delay or 0) + i * 0.02, Grow = 0.2, Hold = 0.4, Fade = 0.5, Segments = 12, Emission = 0.4, Alpha = WISP, Color = { toneOf(t, (o.Tone or 1) + 0.8), toneOf(t, o.Tone or 1), WHITE },
			Fn = function(k, T)
				local q, b = r * (0.8 + 0.5 * k), a + T * 9
				local base = CF((if moving then where() else where) + V(0, y + k * 1.2, 0)) * A(0.1 * math.sin(a), 0, 0.1 * math.cos(a))
				local c = bend(1.9, q)
				return onArc(base, q, b, 1), onArc(base, q, b + 1.9, 1), c, c, 0.1, o.Width or 0.55
			end,
		})
	end
end

-- Đất loé sáng một nhịp: đĩa trắng nở nhanh rồi tan thành màu
function Shapes.blaze(t, at: Vector3, radius: number, feet: number, o)
	o = o or {}
	local cf = Shapes.plane(at, radius, feet, o.Lift or 0.42)
	local discs: { { number } } = if o.Soft then { { 1, 2.2, 0.8 }, { 0.7, 1.7, 0.78 } } else { { 1, 1.8, 0.72 }, { 0.72, 1, 0.6 }, { 0.4, 0, 0.5 } }
	for i, disc in discs do
		spawn({
			Shape = "Cylinder", CF = cf * CF(0, i * 0.03, 0) * UPRIGHT, Size = V(0.06, radius * 2 * disc[1], radius * 2 * disc[1]), Life = (o.Life or 0.34) * (1.2 - i * 0.16), Delay = o.Delay, Grow = 0.3, Hold = 1, Colors = { toneOf(t, disc[2]) }, Alpha = disc[3], Fade = 0.35,
		})
	end
end

-- Cánh cung ánh sáng uốn ngược hai đầu, nằm trong mặt phẳng XZ, bụng cung hướng -Z, sải 2 (nửa sải 1); dây cung vẽ riêng
Shapes.Bow = made("bow", function(list)
	local last
	for i = 0, 14 do
		local f = i / 14 * 2 - 1
		local u = math.abs(f)
		-- thân cong ra trước ở giữa, vuốt về sau, đầu cánh hất ngược ra trước
		local z = -0.5 + u ^ 1.5 * 0.92 - (if u > 0.72 then (u - 0.72) ^ 1.6 * 2.4 else 0)
		local at = V(f, 0, z)
		if last then
			local w = 0.15 * (1 - u * 0.72)
			local cf = CFrame.lookAt((last + at) / 2, at)
			local long = (at - last).Magnitude * 1.12
			put(list, "Block", cf, V(w * 0.5, w * 0.5, long), if u < 0.3 then 0 else 0.7)
			put(list, "Block", cf * CF(if f > 0 then w * 0.42 else -w * 0.42, 0, 0), V(w * 0.55, w * 0.4, long), 1.8 + u * 0.7)
		end
		last = at
	end
	put(list, "Block", CF(0, 0, -0.5), V(0.24, 0.16, 0.13), 2.4)
	for s = -1, 1, 2 do
		tri(list, CF(s * 0.34, 0, -0.42) * A(0, s * -0.7, 0) * FLAT, 0.13, 0.36, 0.05, { 1, 2.2 })
		tri(list, CF(s * 0.6, 0, -0.16) * A(0, s * -1, 0) * FLAT, 0.1, 0.28, 0.05, { 1, 2.4 })
	end
end)

-- Quầng sáng tròn mềm quay về máy quay: các đĩa trong mờ chồng nhau. o: Frame(k, giây) -> Vector3, Life, Delay, Grow, Hold, End, Tone, Power (0-1)
function Shapes.glow(t, at: Vector3, radius: number, o)
	o = o or {}
	if not Pixels.near(at, 280) then
		return
	end
	local power = o.Power or 1
	for i, disc in { { 1, 2.2, 0.84 }, { 0.68, 1.6, 0.74 }, { 0.4, 0.8, 0.55 } } do
		if i == 1 and Pixels.Density < 0.7 then
			continue
		end
		spawn({
			Shape = "Cylinder", CF = CF(at), Life = o.Life or 0.3, Delay = o.Delay, Size = V(0.06, radius * 2 * disc[1], radius * 2 * disc[1]), Grow = o.Grow or 0.2, Hold = o.Hold or 0.4, End = o.End or 0.5, Low = o.Low,
			Colors = { toneOf(t, (o.Tone or 0) + disc[2]) }, Alpha = 1 - (1 - disc[3]) * power, Fade = 0.45,
			Fn = function(p, k)
				local where = if o.Frame then o.Frame(k, p.T) else at
				return if where then Shapes.facing(where) * CF(i * 0.12, 0, 0) else nil
			end,
		})
	end
end

-- ===== Mảnh có chuyển động riêng =====
-- Vết trên đất: hai lớp nhạt dần ra mép và các mũi nhọn toả ra, mờ dần tới hết. o: Lift, Color, Delay, Spikes
function Shapes.scorch(t, at: Vector3, radius: number, life: number, feet: number, o)
	o = o or {}
	local color = o.Color or t.Ink
	local cf = Shapes.plane(at, radius, feet, o.Lift or 0.3)
	local turn = rnd(0, PI2)
	for i, disc in { { 1, 0.8 }, { 0.74, 0.76 }, { 0.46, 0.68 } } do
		spawn({
			Shape = "Cylinder", CF = cf * CF(0, i * 0.03, 0) * UPRIGHT, Size = V(0.06, radius * 2 * disc[1], radius * 2 * disc[1]), Life = life, Delay = o.Delay, Grow = 0.08, Hold = 1, Matte = true,
			Colors = { color }, Alpha = disc[2], Fade = 0.5,
		})
	end
	local n = o.Spikes or 7
	for i = 1, if n > 0 then Pixels.amount(n) else 0 do
		local a, long = turn + i / n * PI2 + rnd(-0.2, 0.2), radius * rnd(0.22, 0.42)
		local base = cf * A(0, a, 0) * CF(0, 0.02, -radius * 0.82) * FLAT
		for s = -1, 1, 2 do
			spawn({ Shape = "Wedge", CF = base * CF(0, long / 2, s * radius * 0.05) * (if s < 0 then CF() else A(0, PI, 0)), Size = V(0.06, long, radius * 0.1), Life = life, Delay = o.Delay, Grow = 0.08, Hold = 1, Matte = true, Colors = { color }, Alpha = 0.74, Fade = 0.5, Low = true })
		end
	end
end

--[[
	Đất nứt: các khe zic-zac toả ra từ tâm, lòng khe rực sáng rồi nguội dần. o: Count, Delay, Life, From (bán kính bắt đầu, phần), Dir (chỉ nứt về một hướng), Spread, Width
]]
function Shapes.cracks(t, center: Vector3, radius: number, feet: number, o)
	if not Pixels.near(center) then
		return
	end
	o = o or {}
	local count, life = Pixels.amount(o.Count or 6), o.Life or 1.3
	local turn = if o.Dir then math.atan2(o.Dir.Z, o.Dir.X) else rnd(0, PI2)
	local steps = o.Steps or 3
	for i = 1, count do
		local a = if o.Dir then turn + (if count > 1 then ((i - 1) / (count - 1) - 0.5) * (o.Spread or 1) else 0) else turn + i / count * PI2 + rnd(-0.2, 0.2)
		local long, from = radius * rnd(0.8, 1), radius * (o.From or 0.1)
		local prev = center + V(math.cos(a), 0, math.sin(a)) * from
		prev = V(prev.X, Shapes.ground(prev.X, prev.Z, feet), prev.Z)
		for j = 1, steps do
			local b = a + (if j == steps then 0 else (if (i + j) % 2 == 0 then 1 else -1) * rnd(0.12, 0.3) / j)
			local r = from + (long - from) * (j / steps) ^ 0.9
			local next = center + V(math.cos(b), 0, math.sin(b)) * r
			next = V(next.X, Shapes.ground(next.X, next.Z, feet), next.Z)
			local size, cf = (next - prev).Magnitude, CFrame.lookAt(prev + V(0, 0.16, 0), next + V(0, 0.16, 0))
			local w = (o.Width or 1) * (1.15 - 0.95 * (j - 1) / steps)
			local w2 = (o.Width or 1) * (1.15 - 0.95 * j / steps)
			local delay = (o.Delay or 0) + (j - 1) * 0.025
			local mid = cf * CF(0, 0, -size / 2)
			spawn({ CF = mid, Size = V((w + w2) / 2, 0.1, size * 1.08), Life = life, Delay = delay, Colors = { t.Ink }, Hold = 1, Matte = true, Alpha = 0.1, Fade = 0.6 })
			spawn({ CF = mid * CF(0, 0.07, 0), Size = V((w + w2) * 0.24, 0.1, size * 1.04), Life = life * 0.9, Delay = delay, Stages = { { 0, WHITE, 0 }, { 0.12, t.Light, 0 }, { 0.3, t.Color, 0 }, { 0.55, t.Color:Lerp(t.Deep, 0.6), 0.1 }, { 0.72, t.Deep, 0.35 }, { 0.86, t.Deep, 0.7 } }, Hold = 1 })
			prev = next
		end
	end
end

--[[
	Sóng xung kích lan sát đất: mào mảnh trắng nóng ở đầu, màn năng lượng trong mờ phía sau, mỏng dần. Đi theo độ dốc.
	o: Life, Height, Thick, Count, From, Delay, Light (chỉ mào sáng)
]]
function Shapes.shock(t, center: Vector3, radius: number, feet: number, o)
	if not Pixels.near(center) then
		return
	end
	o = o or {}
	local n = Pixels.amount(math.max(o.Count or 0, math.clamp(math.floor(radius * (if o.Light then 1 else 1.1)), 14, if o.Light then 22 else 24)))
	local from, height, thick = radius * (o.From or 0.12), o.Height or 2.4, o.Thick or 1
	if Pixels.Smooth then
		-- sóng mềm: vành sáng lan sát đất, màn hơi mờ phía sau và bụi mềm cuốn theo
		local life, cf = o.Life or 0.5, Shapes.plane(center, radius * 0.75, feet, 0.7)
		Shapes.loop(t, { CF = cf, Radius = radius, From = o.From or 0.12, Width = 0.55 * thick + height * 0.16, Life = life, Delay = o.Delay, Tone = 1.2, Core = true })
		if not o.Light then
			Shapes.loop(t, { CF = cf * CF(0, height * 0.22, 0), Radius = radius * 0.93, From = o.From or 0.12, Width = height * 0.75, Life = life * 0.9, Delay = o.Delay, Tone = 2, Lite = true, Veil = true })
			for i = 1, Pixels.amount(8) do
				local a = i / 8 * PI2 + rnd(-0.2, 0.2)
				local dir = V(math.cos(a), 0, math.sin(a))
				local b, e = center + dir * from, center + dir * radius * 0.92
				local size = math.clamp(radius * 0.13, 0.8, 2.4) * rnd(0.7, 1.2)
				spawn({ Shape = "Ball", Low = true, CF = CF(b.X, Shapes.ground(b.X, b.Z, feet) + size * 0.4, b.Z), To = CF(e.X, Shapes.ground(e.X, e.Z, feet) + size * 0.7, e.Z), Size = size, Life = life * rnd(0.9, 1.3), Delay = o.Delay, Colors = { t.Light, t.Smoke[1] }, Alpha = 0.45, Fade = 0.25, Matte = true, Grow = 0.3, Hold = 0.6, End = 0.5, Steps = 20 })
			end
		end
		return
	end
	for i = 0, n - 1 do
		local a = i / n * PI2 + (o.Offset or 0)
		local dir = V(math.cos(a), 0, math.sin(a))
		local ys = {}
		for j = 0, 2 do
			local p = center + dir * (from + (radius - from) * j / 2)
			ys[j] = Shapes.ground(p.X, p.Z, feet)
		end
		local jag = 0.75 + 0.5 * ((i * 7) % 5) / 4 -- mào nhấp nhô cho đỡ đều
		for layer = 1, if o.Light then 1 else 2 do
			local crest = layer == 1
			spawn({
				CF = CF(center), Life = o.Life or 0.5, Delay = o.Delay, Shape = if crest then nil else "Wedge",
				Stages = if crest
					then { { 0, WHITE, 0 }, { 0.3, t.Light, 0 }, { 0.5, t.Color, 0 }, { 0.72, t.Color, 0.35 }, { 0.86, t.Deep, 0.65 } }
					else { { 0, t.Light, 0.25 }, { 0.15, t.Color, 0.4 }, { 0.4, t.Color, 0.58 }, { 0.6, t.Deep, 0.74 }, { 0.8, t.Deep, 0.88 } },
				SizeFn = function(_, k)
					local r = from + (radius - from) * out(k)
					local arc = math.max(0.2, PI2 * r / n * 1.03)
					local tall = height * math.min(1, k * 8) * (1 - k) ^ 0.7
					if crest then
						return V(arc, math.max(0.12, tall * 0.16), math.max(0.1, 0.5 * thick * (1 - k * 0.8)))
					end
					return V(arc, math.max(0.12, tall * jag), math.max(0.2, thick * 1.7 * (1 - k * 0.4)))
				end,
				Fn = function(p, k)
					local e = out(k)
					local r = from + (radius - from) * e - (if crest then 0 else p.Slot.Size.Z / 2)
					local y = if e < 0.5 then ys[0] + (ys[1] - ys[0]) * e * 2 else ys[1] + (ys[2] - ys[1]) * (e * 2 - 1)
					local at = V(center.X + dir.X * r, y + 0.25 + p.Slot.Size.Y / 2, center.Z + dir.Z * r)
					-- nêm quay lưng cao vào trong: sóng dốc về phía trước
					return CFrame.lookAt(at, at + dir)
				end,
			})
		end
	end
end

-- Vòng quanh vùng chiêu, nằm yên trên đất theo độ dốc: nét mảnh và các mũi nhọn chỉ vào trong. o: Delay, Turn (rad/giây), Count, Wide
function Shapes.border(t, center: Vector3, radius: number, life: number, feet: number, o)
	if not Pixels.near(center) then
		return
	end
	o = o or {}
	local n = Pixels.amount(math.clamp(math.floor(radius * 1.2), 18, 30))
	local wide, long = (o.Wide or 0.9) * 0.42, PI2 * radius / n
	if Pixels.Smooth then
		local cf = Shapes.plane(center, radius * 0.8, feet, 0.6)
		Shapes.loop(t, { CF = cf, Radius = radius, From = 0.7, Width = wide * 1.5, Life = life, Delay = o.Delay, Even = true, Core = true, Tone = 1.6 })
		Shapes.loop(t, { CF = cf, Radius = radius * 0.94, From = 0.6, Width = wide * 0.5, Life = life, Delay = o.Delay, Even = true, Lite = true, Tone = 1 })
	end
	local function at(b: number, r: number, lift: number): CFrame
		local x, z = center.X + math.cos(b) * r, center.Z + math.sin(b) * r
		local p = V(x, Shapes.ground(x, z, feet) + lift, z)
		return CFrame.lookAt(p, V(center.X, p.Y, center.Z))
	end
	for i = 0, if Pixels.Smooth then -1 else n - 1 do
		local a = i / n * PI2
		spawn({
			CF = CF(center), Life = life, Delay = (o.Delay or 0) + i / n * 0.12, Size = V(long * 1.02, 0.14, wide), Grow = 0.05, Hold = 1,
			Colors = { if i % 5 == 0 then WHITE else t.Color:Lerp(t.Light, 0.35) }, Fade = 0.86,
			Fn = function(p)
				return at(a + p.T * (o.Turn or 0.5), radius, 0.45)
			end,
		})
	end
	local teeth = Pixels.amount(o.Count or 8)
	for i = 0, teeth - 1 do
		local a = i / teeth * PI2
		for s = -1, 1, 2 do
			spawn({
				Shape = "Wedge", CF = CF(center), Life = life, Delay = (o.Delay or 0) + 0.06 + i / teeth * 0.1, Size = V(0.12, wide * 5.4, wide * 1.7), Grow = 0.06, Hold = 1, Colors = { if s < 0 then t.Light else t.Color }, Fade = 0.86,
				Fn = function(p)
					return at(a - p.T * (o.Turn or 0.5) * 1.6, radius - wide * 1.6, 0.42) * FLAT * CF(0, wide * 2.7, s * wide * 0.85) * (if s < 0 then CF() else A(0, PI, 0))
				end,
			})
		end
	end
end

--[[
	Vệt cháy chạy dài trên mặt đất theo đường bay: lòng sáng, hai mép đậm trong dần, thu hẹp rồi tắt.
	o: Delay, Time (giây chạy hết đường), Life, Step
]]
function Shapes.lane(t, from: Vector3, look: Vector3, range: number, width: number, feet: number, o)
	if not Pixels.near(from) then
		return
	end
	if Pixels.Smooth then
		-- vệt sáng mềm bám đất, chia đoạn dài để theo dốc
		local parts = math.max(1, math.floor(range / 26 + 0.5))
		local far = range / parts
		local function at(i: number): Vector3
			local p = from + look * far * i
			return V(p.X, Shapes.ground(p.X, p.Z, feet) + 0.4, p.Z)
		end
		for i = 1, parts do
			local a, b = at(i - 1), at(i)
			local delay = (o.Delay or 0) + (o.Time or 0) * (i - 1) / parts
			local tail, head = if i == 1 then 1 else 0, if i == parts then 1 else 0
			for layer, w in { 1, 0.3 } do
				local clear = if layer == 1 then 0.5 else 0.1
				Pixels.beam({ From = a, To = b, W0 = width * w * 0.9, W1 = width * w * 0.9, Life = (o.Life or 0.8) * (1.1 - layer * 0.16), Delay = delay, Grow = 0.1, Hold = 0.3, End = 0.2, Fade = 0.4, Segments = 4, Emission = if layer == 1 then 0.3 else 0.9, Color = if layer == 1 then { t.Color, t.Deep } else { WHITE, t.Light }, Alpha = { math.max(tail, clear), clear, math.max(head, clear) }, Low = true })
			end
		end
		return
	end
	local step = (o.Step or 6) / math.clamp(Pixels.Density, 0.6, 1)
	local n = math.max(2, math.floor(range / step))
	step = range / n
	for i = 1, n do
		local p = from + look * step * (i - 0.5)
		local a, b = p - look * step / 2, p + look * step / 2
		local ya, yb = Shapes.ground(a.X, a.Z, feet), Shapes.ground(b.X, b.Z, feet)
		local lift = math.max(0, Shapes.ground(p.X, p.Z, feet) - (ya + yb) / 2)
		local cf = CFrame.lookAt(V(a.X, ya + lift, a.Z), V(b.X, yb + lift, b.Z)) * CF(0, 0, -step / 2)
		local taper = math.sin(PI * (0.1 + 0.8 * i / n)) ^ 0.7
		for layer, w in { 1, 0.42, 0.13 } do
			local size = V(width * w * taper, 0.12, step * 1.02)
			local life = (o.Life or 0.8) * (1.12 - layer * 0.14)
			spawn({
				CF = cf * CF(0, 0.22 + layer * 0.08, 0), Life = life, Delay = (o.Delay or 0) + (o.Time or 0) * i / n,
				Stages = if layer == 1 then { { 0, t.Color, 0.55 }, { 0.2, t.Deep, 0.62 }, { 0.5, t.Deep, 0.74 }, { 0.75, t.Deep, 0.86 } }
					elseif layer == 2 then { { 0, t.Light, 0.1 }, { 0.16, t.Color, 0.2 }, { 0.5, t.Color, 0.45 }, { 0.75, t.Deep, 0.7 } }
					else { { 0, WHITE, 0 }, { 0.4, t.Light, 0.1 }, { 0.7, t.Color, 0.5 } },
				SizeFn = function(_, k)
					return V(math.max(0.05, size.X * math.min(1, k * 8) * (1 - k * k * 0.7)), size.Y, size.Z)
				end,
			})
		end
	end
end

--[[
	Đám nổ khối: chớp cầu nóng, thân lửa khối vuông sáng tối theo nắng, khói cuộn ra ngoài rồi bay lên và tan từng nấc.
	o: Delay, Flat (toả ngang), Dark (toàn khói), Life
]]
function Shapes.puffs(t, center: Vector3, radius: number, count: number, o)
	if not Pixels.near(center) then
		return
	end
	o = o or {}
	local soft = Pixels.Smooth
	local n = Pixels.amount(count * (if soft then 1.2 else 1.6))
	if soft then
		local a, b = smokeOf(t)
		Pixels.vapor(center, if o.Dark then a else t.Color, b, count, { Size = math.clamp(radius * 0.7, 1.6, 6), Speed = radius * 2.6, Life = (o.Life or 0.5) * 1.6, Delay = o.Delay, Fire = t.Element == "Fire" and not o.Dark })
	end
	local camera = Workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position
	local pale, dim = smokeOf(t)
	if not o.Dark then
		for i = 1, 2 do
			spawn({ Shape = "Ball", CF = CF(center), Size = radius * (if i == 1 then 1.5 else 0.95), Life = 0.2, Delay = o.Delay, Colors = if i == 1 then { t.Light, t.Color } else { WHITE, t.Light }, Alpha = if i == 1 then 0.5 else 0.15, Grow = 0.35, Hold = 0.5, End = 0.5, Fade = 0.5 })
		end
	end
	for i = 1, n do
		local kind = if o.Dark then 0 else i % 4 -- 0, 1 khói; 2 thân; 3 lõi
		local smoky = kind < 2
		local a, y = i * 2.4 + rnd(-0.4, 0.4), if o.Flat then rnd(0, 0.22) else rnd(-0.1, 0.95)
		local flat = math.sqrt(1 - y * y)
		local dir = V(math.cos(a) * flat, y, math.sin(a) * flat) * (if smoky then rnd(0.75, 1.15) elseif kind == 2 then rnd(0.5, 0.95) else rnd(0.2, 0.6))
		local size = math.min(if o.Dark then 1.9 else 3, radius * (if smoky then rnd(0.17, 0.32) elseif kind == 2 then rnd(0.2, 0.36) else rnd(0.24, 0.4)))
		if eye and (center + dir * radius - eye).Magnitude < size + 8 then
			continue -- sát ống kính: bỏ để không che màn hình
		end
		local spin = spinner()
		local dark = i % 8 < 4
		spawn({
			CF = CF(center + dir * radius * 0.25) * spin, To = CF(center + dir * radius + V(0, radius * (if smoky then 0.45 else 0.15), 0)) * spin * A(1.2, 0.8, 0), Size = size, Matte = if soft then smoky else kind < 3, Steps = if soft then 24 else 10, Alpha = if not soft then nil elseif smoky then 0.45 elseif kind == 2 then 0.3 else 0.1, Fade = soft and 0.3,
			Life = (o.Life or 0.5) * rnd(0.85, 1.2) * (if smoky then 1.5 elseif kind == 2 then 1 else 0.7), Delay = (o.Delay or 0) + (if smoky then 0.05 else 0), Grow = 0.2, Hold = 0.3, End = 0,
			Colors = if smoky then { if o.Dark then pale else t.Color, if dark then dim else pale, if dark then dim else pale:Lerp(dim, 0.4) } elseif kind == 2 then { t.Light, t.Color, t.Deep, dim } else { WHITE, t.Light, t.Color },
		})
	end
end

-- Bụi khối hắt ngang mặt đất (đòn tay chân, kiếm). o: Dir (hướng hắt), Color, Delay, Size, Life
function Shapes.dust(at: Vector3, radius: number, count: number, o)
	if not Pixels.near(at, 200) then
		return
	end
	o = o or {}
	local color = o.Color or Color3.fromRGB(214, 200, 178)
	local soft = Pixels.Smooth
	if soft then
		Pixels.vapor(at, WHITE:Lerp(color, 0.6), color, count * 0.7, { Size = math.clamp((o.Size or radius * 0.2) * 2.6, 1.2, 5), Speed = radius * 2.4, Life = (o.Life or 0.5) * 1.3, Delay = o.Delay, Alpha = 0.4, Up = 2 })
	end
	for i = 1, Pixels.amount(count) do
		local a = i / count * PI2 + rnd(-0.3, 0.3)
		local dir = V(math.cos(a), 0, math.sin(a))
		if o.Dir then
			dir = dir * 0.5 + o.Dir
		end
		local spin = spinner()
		spawn({
			CF = CF(at + dir * radius * 0.2) * spin, To = CF(at + dir * radius * rnd(0.7, 1.1) + V(0, rnd(0.5, 1.6), 0)) * spin * A(1.5, 1, 0), Size = (o.Size or radius * 0.2) * rnd(0.6, 1.2), Life = (o.Life or 0.5) * rnd(0.8, 1.2), Delay = o.Delay,
			Colors = { WHITE:Lerp(color, 0.55), color, color:Lerp(Color3.fromRGB(120, 104, 100), 0.4) }, Matte = true, Grow = 0.15, Hold = 0.25, Steps = if soft then 24 else 10, Alpha = if soft then 0.45 else nil, Fade = soft and 0.2,
		})
	end
end

-- Mảnh đá văng lên rồi nảy trên đất. o: Delay, Power, Color, Glow (tỉ lệ mảnh rực sáng)
function Shapes.debris(t, at: Vector3, count: number, o)
	if not Pixels.near(at) then
		return
	end
	o = o or {}
	local base, power = o.Color or Color3.fromRGB(126, 108, 98), o.Power or 1
	for i = 1, Pixels.amount(count) do
		local a = i / count * PI2 + rnd(-0.3, 0.3)
		local hot = math.random() < (o.Glow or 0.2)
		local shade = base:Lerp(if i % 2 == 0 then WHITE else Color3.fromRGB(50, 40, 60), rnd(0.05, 0.3))
		spawn({
			CF = CF(at + V(math.cos(a), 0.4, math.sin(a)) * rnd(1, 2.4)) * spinner(), Vel = V(math.cos(a) * rnd(8, 22), rnd(20, 40), math.sin(a) * rnd(8, 22)) * power, Gravity = 85, Drag = 0.4, Floor = at.Y + 0.3, Bounce = 0.32,
			Spin = V(rnd(-8, 8), rnd(-8, 8), 0), Size = V(rnd(0.7, 1.7), rnd(0.6, 1.3), rnd(0.7, 1.5)) * (o.Size or 1), Life = rnd(0.8, 1.2), Delay = o.Delay, Colors = if hot then { WHITE, t.Light, t.Color, t.Deep } else { shade }, Matte = not hot, Hold = 0.7, Rock = true,
		})
	end
end

-- Tia lửa kéo vệt: que mảnh bắn ra mọi phía, ngắn dần theo tốc độ. o: Delay, Speed, Life, Up, Dir, Size
function Shapes.sparks(t, at: Vector3, count: number, o)
	if not Pixels.near(at) then
		return
	end
	o = o or {}
	for i = 1, Pixels.amount(count) do
		local a, y = i * 2.4 + rnd(-0.3, 0.3), rnd(-0.2, 1)
		local flat = math.sqrt(math.max(0.05, 1 - y * y))
		local dir = V(math.cos(a) * flat, y + (o.Up or 0.2), math.sin(a) * flat)
		if o.Dir then
			dir = dir * 0.5 + o.Dir
		end
		local vel, size = dir * (o.Speed or 40) * rnd(0.6, 1.2), (o.Size or 1) * rnd(0.7, 1.3)
		spawn({
			Pos = at, Rod = true, Life = (o.Life or 0.4) * rnd(0.7, 1.2), Delay = o.Delay, Colors = { WHITE, t.Light, t.Color, t.Deep },
			SizeFn = function(_, k)
				return V(0.22, 0.22, 3.4 * (1 - k) + 0.3) * size * (1 - k * 0.5)
			end,
			Fn = function(p, k)
				local reach = p.T * (1 - k * 0.4)
				local where = at + vel * reach - V(0, 26 * p.T * p.T, 0)
				local heading = vel - V(0, 52 * p.T, 0)
				return CFrame.lookAt(where, where + heading)
			end,
		})
	end
end

-- Tia loé hướng về máy quay: gai dài mảnh, tâm trắng, quầng mềm
function Shapes.flare(t, at: Vector3, size: number, o)
	o = o or {}
	local where = at + (o.Offset or Vector3.zero)
	Shapes.group(t, spark(size < 7), {
		CF = Shapes.facing(where) * A(o.Turn or 0, 0, 0), Scale = size, Life = o.Life or 0.22, Delay = o.Delay, Grow = 0.25, Hold = 0.4, Spin = V(o.Spin or 1.2, 0, 0),
	})
	Shapes.glow(t, where, size * 0.62, { Life = (o.Life or 0.22) * 1.3, Delay = o.Delay, Power = 0.9, Low = true })
end

-- Quả cầu năng lượng: lõi trắng, thân trong mờ, quầng mềm phía sau. o: Frame(k, giây) -> Vector3 hoặc At, Life, Delay, Grow, Hold, End, Core, Flat (đặc, không lõi trắng), Matte, Rim
function Shapes.orb(t, radius: number, o)
	local first = o.At or o.Frame(0, 0)
	if not first or not Pixels.near(first, 320) then
		return
	end
	local grow, hold, last = o.Grow or 0.15, o.Hold or 0.8, o.End or 0
	local function scale(k: number): number
		return radius * math.max(0.03, if k < grow then backOut(k / grow) elseif k > hold then 1 + (last - 1) * (k - hold) / (1 - hold) else 1)
	end
	local seen = first
	local function place(p, k: number): Vector3
		seen = if o.Frame then (o.Frame(k, p.T) or seen) else first
		return seen
	end
	local body, rim = o.Core or t.Color, if typeof(o.Rim) == "Color3" then o.Rim else t.Color
	for i, disc in { { 2.05, 0.8 }, { 1.4, 0.55 } } do
		spawn({
			Shape = "Cylinder", Pos = first, Life = o.Life, Delay = o.Delay, Colors = { rim }, Alpha = disc[2],
			SizeFn = function(_, k)
				local d = scale(k) * 2 * disc[1]
				return V(0.06, d, d)
			end,
			Fn = function(p, k)
				return Shapes.facing(place(p, k)) * CF(-0.3 + i * 0.1, 0, 0)
			end,
		})
	end
	spawn({
		Shape = "Ball", Pos = first, Life = o.Life, Delay = o.Delay, Colors = if o.Flat then { body } else { WHITE, body, body }, Matte = o.Matte, Alpha = if o.Flat then 0 else 0.2,
		SizeFn = function(_, k)
			return Vector3.one * scale(k) * 2
		end,
		Fn = function(p, k)
			return CF(place(p, k))
		end,
	})
	if not o.Flat then
		spawn({
			Shape = "Ball", Pos = first, Life = o.Life, Delay = o.Delay, Colors = { WHITE },
			SizeFn = function(p, k)
				return Vector3.one * scale(k) * (1.12 + math.sin(p.T * 24) * 0.08)
			end,
			Fn = function(p, k)
				return Shapes.facing(place(p, k)) * CF(scale(k) * 0.3, scale(k) * 0.1, 0)
			end,
		})
	end
end

--[[
	Luồng năng lượng tròn nằm dọc -Z của cf: ruột trắng, vỏ sáng, vỏ màu, quầng ngoài, tất cả trong dần ra mép.
	o: Life, Delay, Extend (giây để vươn hết chiều dài), Pulse, Hold, Twist (số dải xoắn quanh luồng)
]]
local CORE = { { 1.5, 2.3, 0.8 }, { 1, 1.9, 0.5 }, { 0.62, 1.1, 0.25 }, { 0.32, 0, 0 } }
function Shapes.tube(t, cf: CFrame, length: number, radius: number, o)
	if not Pixels.near(cf.Position, 320) then
		return
	end
	local life, extend, hold = o.Life or 0.5, o.Extend or 0.08, o.Hold or 0.6
	local function shape(p, k: number): (number, number)
		local long = length * math.clamp(p.T / extend, 0.05, 1)
		local r = radius * (if k > hold then 1 - (k - hold) / (1 - hold) else 1) * (1 + (if o.Pulse then math.sin(p.T * 40) * 0.08 else 0))
		return long, math.max(0.06, r)
	end
	for i, layer in CORE do
		if i == 1 and Pixels.Density < 0.7 then
			continue
		end
		spawn({
			Shape = "Cylinder", CF = cf, Life = life * (if i < 4 then 1 else 0.86), Delay = o.Delay, Colors = { WHITE, toneOf(t, layer[2]), toneOf(t, layer[2]) }, Alpha = layer[3],
			SizeFn = function(p, k)
				local long, r = shape(p, k)
				local d = r * 2 * layer[1] * (if i < 3 and k < 0.2 then 1.3 - k * 1.5 else 1) -- vỏ phồng ra lúc mới bắn
				return V(long * (1 - i * 0.004), d, d)
			end,
			Fn = function(p, k)
				local long = shape(p, k)
				return cf * CF(0, 0, -long / 2) * ALONG
			end,
		})
	end
	if o.Twist then
		Shapes.helix(t, cf, { Length = length, Radius = radius * 1.7, Turns = o.Turns or math.clamp(length / 26, 0.8, 1.6), Count = o.Twist, Width = radius * 0.42, Life = life, Delay = o.Delay, Speed = o.Spin or 9, Extend = extend })
	end
end

-- Cột sáng đứng giáng từ trên xuống, ngọn tan vào trời, chân loé vòng sáng
local SKY = { 1, 0.6, 0.55 }
function Shapes.pillar(t, at: Vector3, height: number, radius: number, o)
	o = o or {}
	Shapes.tube(t, CFrame.lookAt(at + V(0, height, 0), at, V(1, 0, 0)), height, radius, o)
	local life = o.Life or 0.5
	for i = 1, if radius > 1.4 then 2 else 1 do
		Pixels.beam({ From = at + V(0, height * 1.5, 0), To = at, W0 = radius * 1.2, W1 = radius * (if i == 1 then 4.6 else 7.5), Color = { t.Light, t.Color, t.Color }, Alpha = SKY, Life = life, Delay = o.Delay, Grow = 0.1, Hold = 0.5, End = 0.2, Emission = 0.5, Segments = 8, Z = -0.4 })
	end
end

-- Lưỡi lửa: ba giọt lồng nhau (đỏ trong, cam, vàng trắng) quay về máy quay, vừa liếm lên vừa lắc, đầu ngọn rứt ra thành đốm
local TONGUE = made("tongue", function(list)
	-- mỗi lớp: thân dưới loe, ngọn chính và một ngọn phụ lệch bên
	for _, layer in { { 0.52, 1, 2.9, 0.3, 0 }, { 0.38, 0.76, 1.9, 0, 0.05 }, { 0.22, 0.46, 0.9, 0, 0.1 } } do
		local w, h, rim = layer[1], layer[2], layer[4] > 0.2
		tri(list, CF(layer[5], w * 0.3, 0), w, h - w * 0.3, 0.05, { layer[3], layer[3] - 0.35 }, rim, layer[4])
		if not rim then
			tri(list, CF(layer[5], w * 0.32, 0) * A(PI, 0, 0), w, w * 0.42, 0.05, layer[3], rim, layer[4])
		end
		if layer[5] < 0.1 then
			local s = if rim then 1 else -1
			tri(list, CF(layer[5] - 0.01, w * 0.26, s * w * 0.3) * A(s * 0.26, 0, 0), w * 0.5, h * 0.54, 0.05, layer[3], true, layer[4])
		end
	end
end)
function Shapes.flame(t, at: Vector3, h: number, delay: number?, life: number?)
	if not Pixels.near(at) then
		return
	end
	local time, phase, side = (life or 0.6) * rnd(0.9, 1.15), rnd(0, 6), rnd(-0.1, 0.1)
	Shapes.group(t, TONGUE, {
		Frame = function(k, T)
			return standing(at + V(0, k * k * h * 0.35, 0)) * A(side + math.sin(T * 17 + phase) * 0.13 * (0.4 + k), 0, 0)
		end, Scale = h, Life = time, Delay = delay, Grow = 0.22, Hold = 0.42, End = 0.08,
	})
	for i = 1, 1 do
		spawn({ CF = CF(at + V(rnd(-0.15, 0.15) * h, h * 0.7, rnd(-0.15, 0.15) * h)) * A(0.7, rnd(0, 3), 0.7), To = CF(at + V(rnd(-0.3, 0.3) * h, h * rnd(1.2, 1.7), rnd(-0.3, 0.3) * h)) * A(2, 1, 0.7), Size = h * rnd(0.07, 0.12), Life = time * 0.8, Delay = (delay or 0) + time * 0.3 * i, Colors = { t.Light, t.Color, t.Deep }, Hold = 0.3 })
	end
end

-- Tảng đá trồi lên, nghiêng ra ngoài theo hướng dir: hai phiến lệch nhau, mặt trên sáng
function Shapes.slab(at: Vector3, dir: Vector3, h: number, color: Color3, o)
	o = o or {}
	local base = CFrame.lookAt(at, at + dir) * A(-(o.Lean or 0.45), 0, rnd(-0.2, 0.2))
	local list = {}
	put(list, "Block", CF(0, 0.3, 0), V(0.46, 0.8, 0.34), color)
	put(list, "Wedge", CF(0, 0.84, 0), V(0.46, 0.3, 0.34), color:Lerp(WHITE, 0.2))
	put(list, "Block", CF(0.26, 0.12, 0.08) * A(0.1, 0.3, -0.3), V(0.26, 0.6, 0.28), color:Lerp(Color3.fromRGB(40, 30, 50), 0.25))
	put(list, "Block", CF(0, 0.8, 0.03) * A(0, 0, 0), V(0.5, 0.08, 0.38), color:Lerp(WHITE, 0.36), true)
	Shapes.group({ Light = color, Color = color, Deep = color, Ink = color }, list, { CF = base, Scale = h, Life = o.Life or 1, Delay = o.Delay, Grow = 0.1, Hold = 0.8, Matte = true })
end

--[[
	Lốc xoáy cao h: các vệt gió mảnh cuốn quanh, càng cao càng rộng. where() -> tâm chân lốc.
	o: Life, Delay, Turn, Levels, Per, Close (thu nhỏ dần), Matte (cát: thêm hạt khối đục), Ribbons
]]
local GUST = { 1, 0.3, 0.12, 0.5, 1 }
function Shapes.tornado(t, where: () -> Vector3, h: number, radius: number, o)
	if not Pixels.near(where()) then
		return
	end
	local levels, per = o.Levels or 6, Pixels.amount(o.Per or 7)
	local turn, close = o.Turn or 9, o.Close or 0
	local function sway(T: number, f: number): Vector3
		return V(math.sin(T * 4 + f * 2), 0, math.cos(T * 3 + f * 2)) * f * radius * 0.12
	end
	-- dải gió mềm
	local ribbons = o.Ribbons or math.min(10, levels + 3)
	for i = 1, ribbons do
		local f = (i - 0.5) / ribbons
		local r, a, speed = radius * (0.2 + 0.8 * f ^ 1.25), i * 2.4, turn * (1.2 - f * 0.5)
		Pixels.beam({
			Life = o.Life, Delay = (o.Delay or 0) + f * 0.1, Grow = 0.12, Hold = 0.82, Fade = 0.82, Segments = 14, Emission = 0.35, Alpha = GUST, Color = { toneOf(t, 2), toneOf(t, 0.7), toneOf(t, 1.4), toneOf(t, 2.4) },
			Fn = function(k, T)
				local q, b = r * (1 - close * k), a + T * speed
				local base = CF(where() + sway(T, f) + V(0, 0.6 + f * h, 0)) * A(0.12 * math.sin(a), 0, 0.12 * math.cos(a))
				local c = bend(2.3, q)
				return onArc(base, q, b, 1), onArc(base, q, b + 2.3, 1), c, c, h * 0.05, h * 0.12
			end,
		})
	end
	for y = 0, levels - 1 do
		local f = y / (levels - 1)
		local r = radius * (0.22 + 0.78 * f ^ 1.3)
		for i = 1, per do
			local grain = o.Matte and i % 2 == 0
			local a, lift, wide = i / per * PI2 + y * 0.8, rnd(-0.4, 0.4) * h / levels, rnd(0.5, 1)
			local kind = (i + y) % 3
			local cube = rnd(0.7, 1.5)
			spawn({
				Pos = where(), Life = o.Life, Delay = (o.Delay or 0) + f * 0.12, Colors = { if kind == 0 then t.Deep:Lerp(t.Color, 0.4) elseif kind == 1 then t.Color else t.Light }, Matte = grain, Alpha = if grain then 0 else 0.3,
				Size = if grain then V(cube, cube, cube) else V(PI2 * r / per * wide, 0.22 + r * 0.02, 0.3 + r * 0.03), Grow = 0.1, Hold = 0.86, Steps = 8,
				Fn = function(p, k)
					local b = a + p.T * turn * (1.25 - f * 0.5)
					local q = r * (1 - close * k) * (if grain then 1.08 else 1)
					local at = where() + sway(p.T, f) + V(math.cos(b) * q, 0.8 + f * h + lift, math.sin(b) * q)
					local cf = CFrame.lookAt(at, at + V(math.cos(b), -0.2, math.sin(b))) * A(0, 0, 0.14)
					return if grain then cf * A(p.T * 5 + i, p.T * 4, 0) else cf
				end,
			})
		end
	end
end

--[[
	Tia sét: đường zic-zac lõi trắng bọc màu, vài nhánh con, quầng mềm dọc tia. o: Size, Life, Delay, Forks, Jag (độ lệch)
]]
function Shapes.bolt(t, from: Vector3, to: Vector3, o)
	if not Pixels.near(from, 280) then
		return
	end
	o = o or {}
	local w, life, jag = o.Size or 1, o.Life or 0.3, o.Jag or 2
	local length = (to - from).Magnitude
	if length < 0.2 then
		return
	end
	local n = math.clamp(math.floor(length / 3.4), 3, 9)
	local function rod(a: Vector3, b: Vector3, thick: number, delay: number, last: number)
		local len = (b - a).Magnitude
		if len < 0.05 then
			return
		end
		local cf = CFrame.lookAt((a + b) / 2, b)
		spawn({ CF = cf, Size = V(0.62 * thick, 0.62 * thick, len * 1.02), Life = last, Delay = delay, Stages = { { 0, t.Light, 0.1 }, { 0.2, t.Color, 0.25 }, { 0.55, t.Color, 0.45 }, { 0.75, t.Deep, 0.7 } }, Hold = 0.35, End = 0.2 })
		spawn({ CF = cf, Size = V(0.24 * thick, 0.24 * thick, len * 1.03), Life = last * 0.9, Delay = delay, Colors = { WHITE }, Hold = 0.45, End = 0.2, Fade = 0.7 })
	end
	local prev, forks = from, 0
	for i = 1, n do
		local f = i / n
		local loose = math.sin(f * PI) * jag * (if i % 2 == 0 then 1 else -1)
		local side = V(-(to - from).Z, 0, (to - from).X)
		side = if side.Magnitude > 0.1 then side.Unit else V(1, 0, 0)
		local next = if i == n then to else from:Lerp(to, f + rnd(-0.03, 0.03)) + side * loose * rnd(0.5, 1.2) + V(0, rnd(-0.7, 1) * jag * 0.7, 0)
		local thick = w * (1.15 - 0.5 * math.abs(f - 0.4))
		rod(prev, next, thick, (o.Delay or 0) + f * 0.03, life)
		if i < n and i % 2 == 1 and forks < (o.Forks or 3) then
			forks += 1
			local dir = ((to - from).Unit * 0.8 + side * (if i % 4 == 1 then 1 else -1) * rnd(0.5, 1) + V(0, rnd(-0.5, 0.7), 0)).Unit
			local knee = next + dir * rnd(1.6, 2.8) * w
			rod(next, knee, thick * 0.55, (o.Delay or 0) + f * 0.03 + 0.01, life * 0.7)
			rod(knee, knee + (dir + V(rnd(-0.6, 0.6), rnd(-0.6, 0.6), rnd(-0.6, 0.6))).Unit * rnd(1.4, 2.6) * w, thick * 0.35, (o.Delay or 0) + f * 0.03 + 0.02, life * 0.6)
		end
		prev = next
	end
	Pixels.beam({ From = from, To = to, W0 = 1.4 * w, W1 = 3 * w, Color = { t.Color, t.Color }, Alpha = { 0.85, 0.66, 0.7 }, Life = life, Delay = o.Delay, Hold = 0.2, End = 0.3, Fade = 0.3, Emission = 0.7, Segments = 4, Z = -0.3 })
end

-- Bụi, đá vụn, vết nứt... là lớp phụ: kho khối đầy thì nhường chỗ cho hình chính của chiêu
for _, name in { "dust", "debris", "cracks", "sparks", "scorch", "puffs", "inhale", "blaze" } do
	local draw = (Shapes :: any)[name];
	(Shapes :: any)[name] = function(...)
		Pixels.spare(draw, ...)
	end
end

return Shapes
