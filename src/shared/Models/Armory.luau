--[[
	Hình trang bị và phụ kiện: mỗi bộ một kiểu mũ, giáp, ủng, nhẫn, dây chuyền, cánh riêng.
	Vẽ theo ô, mặt trước quay về -Z, x = 0 là trục giữa. A, B, C là ba màu của bộ (Config/Gear).
]]
local Pen = require(script.Parent.Pen)

local Armory = {}
Armory.PX = 0.15

local rgb, V = Color3.fromRGB, Vector3.new
local light, dark = Pen.light, Pen.dark
local NEON, METAL = { Material = Enum.Material.Neon, Flat = true }, { Material = Enum.Material.Metal }
local FLAT = { Flat = true }
local INSIDE, LEATHER, WOOD, BONE, GOLD, WHITE = rgb(30, 24, 44), rgb(128, 84, 54), rgb(166, 124, 78), rgb(244, 230, 200), rgb(255, 204, 84), rgb(250, 250, 255)
local LEAF, STEEL = rgb(104, 186, 84), rgb(188, 194, 212)

-- Hộp bo góc quanh trục giữa
local function soft(p, y: number, w: number, h: number, d: number, color: Color3, opts)
	p.box(-w / 2 + 1, y, -d / 2, w - 2, h, d, color, opts)
	p.box(-w / 2, y, -d / 2 + 1, w, h, d - 2, color, opts)
end
-- Chỏm mũ: thân cao h rồi thu dần
local function dome(p, y: number, w: number, h: number, d: number, color: Color3, opts)
	soft(p, y, w, h, d, color, opts)
	soft(p, y + h, w - 2, 1, d - 2, color, opts)
	soft(p, y + h + 1, w - 4, 1, d - 4, light(color, 0.16), opts)
end
-- Mặt hở phía trước, thấy bên trong tối
local function face(p, y: number, w: number, h: number)
	p.box(-w / 2, y, -7, w, h, 1, INSIDE, FLAT)
end
-- Gai đứng: thân rồi mũi nhạt màu
local function spike(p, x: number, y: number, z: number, w: number, h: number, color: Color3, tip: Color3, both: boolean?)
	local put = if both then p.both else p.box
	local tall = math.ceil(h * 0.6)
	put(x, y, z, w, tall, w, color, FLAT)
	put(x + (w - 1) // 2, y + tall, z + (w - 1) // 2, math.max(1, w - 1), h - tall, math.max(1, w - 1), tip, FLAT)
end
-- Vành tròn đứng trong mặt phẳng XY
local function hoop(p, cx: number, cy: number, r0: number, r1: number, z: number, depth: number, ink: (number, number) -> (Color3, any))
	for j = -math.ceil(r1), math.ceil(r1) do
		local i = -math.ceil(r1)
		while i <= r1 do
			local d = ((i + 0.5) ^ 2 + (j + 0.5) ^ 2) ^ 0.5
			if d >= r0 and d < r1 then
				local color, opts = ink(i, j)
				p.box(cx + i, cy + j, z, 1, 1, depth, color, opts or METAL)
			end
			i += 1
		end
	end
end

-- ===== Mũ =====
local Head = {}

function Head.traveler(p, s)
	-- mũ rộng vành của lữ khách, cài lông vũ
	p.box(-9, 3, -7, 18, 1, 14, dark(s.A, 0.2))
	p.box(-7, 3, -9, 14, 1, 18, dark(s.A, 0.2))
	p.both(8, 4, -6, 1, 1, 12, s.A)
	soft(p, 4, 12, 3, 12, s.B)
	soft(p, 7, 11 + 1, 2, 12, s.A)
	soft(p, 9, 10, 2, 10, light(s.A, 0.1))
	p.box(-1, 10, -4, 2, 1, 8, dark(s.A, 0.25), FLAT)
	p.box(-2, 4, -7, 4, 3, 1, s.C, METAL)
	p.box(-1, 5, -8, 2, 1, 1, INSIDE, FLAT)
	for i = 0, 8 do
		local w = if i < 2 then 1 elseif i < 6 then 3 else 2
		p.box(6, 5 + i, -3 + i // 2, 1, 1, w, if i % 3 == 2 then rgb(255, 150, 70) else s.C, FLAT)
	end
	p.box(-7, 5, 1, 1, 3, 3, LEAF, FLAT)
	p.box(-7, 7, -1, 1, 2, 3, light(LEAF), FLAT)
end

function Head.warden(p, s)
	-- mũ gỗ mọc gạc hươu và lá
	dome(p, 0, 12, 7, 12, s.B)
	face(p, 1, 8, 4)
	p.box(-1, 0, -8, 2, 7, 2, dark(s.B, 0.2), FLAT)
	p.both(1, 3, -8, 3, 1, 1, s.C, NEON)
	p.box(-6, 6, -7, 12, 2, 1, s.A)
	soft(p, 7, 14, 1, 14, s.A)
	for _, l in { { 2, 8, -7, 2 }, { 5, 8, -5, 3 }, { 6, 8, 0, 3 }, { 4, 8, 4, 3 } } do
		p.both(l[1], l[2], l[3], 2, l[4], 2, if l[4] == 3 then LEAF else light(LEAF), FLAT)
	end
	-- gạc
	p.both(5, 9, 0, 2, 3, 2, WOOD)
	p.both(7, 11, 0, 3, 2, 2, WOOD)
	p.both(9, 13, 0, 2, 4, 2, light(WOOD))
	p.both(6, 13, 0, 1, 3, 1, light(WOOD), FLAT)
	p.both(11, 12, 0, 2, 2, 1, light(WOOD), FLAT)
	p.both(9, 17, 0, 1, 2, 1, BONE, FLAT)
	p.both(13, 13, 0, 1, 2, 1, BONE, FLAT)
	p.box(-1, 9, -7, 2, 2, 2, s.C, NEON)
end

function Head.sunking(p, s)
	-- khăn sọc pharaoh với rắn hổ mang vàng
	for i = 0, 9 do
		local c = if i % 2 == 0 then s.B else s.A
		soft(p, i, if i < 4 then 16 else 14, 1, if i < 4 then 12 else 13 - 1, c, FLAT)
	end
	soft(p, 10, 12, 1, 10, s.A)
	soft(p, 11, 8, 1, 8, light(s.A, 0.2))
	p.box(-4, 0, -7, 8, 7, 1, INSIDE, FLAT)
	for i = 0, 7 do
		p.both(4, i - 5, -8, 4, 1, 3, if i % 2 == 0 then s.A else s.B, FLAT)
	end
	p.box(-7, 7, -8, 14, 2, 2, s.A, METAL)
	p.both(3, 7, -9, 2, 2, 1, s.C, NEON)
	p.both(1, 3, -8, 2, 1, 1, s.C, NEON)
	p.box(-1, 7, -9, 2, 4, 1, s.A, METAL)
	p.box(-2, 11, -10, 4, 2, 2, light(s.A, 0.3), METAL)
	p.box(-1, 13, -11, 2, 1, 3, s.A, METAL)
	p.both(0, 12, -11, 1, 1, 1, rgb(255, 70, 80), NEON)
	p.box(-1, -4, -8, 2, 4, 2, s.B)
	p.box(-1, -2, -8, 2, 1, 2, s.A, FLAT)
end

function Head.frostlord(p, s)
	-- vương miện băng nhọn trên mũ thép viền lông
	dome(p, 1, 12, 7, 12, s.B, METAL)
	face(p, 2, 8, 4)
	p.box(-1, 1, -8, 2, 7, 2, s.A, METAL)
	p.both(1, 4, -8, 3, 1, 1, s.C, NEON)
	soft(p, 7, 14, 2, 14, s.A, METAL)
	for _, t in { { 2, -7, 2, 5 }, { 5, -5, 2, 7 }, { 5, -1, 2, 5 }, { 5, 3, 2, 7 }, { 2, 5, 2, 5 } } do
		spike(p, t[1], 9, t[2], t[3], t[4], light(s.A, 0.2), s.C, true)
	end
	p.box(-1, 9, -7, 2, 6, 2, light(s.A, 0.4), FLAT)
	p.box(-1, 15, -6, 1, 3, 1, s.C, NEON)
	p.box(-1, 7, -8, 2, 2, 1, s.C, NEON)
	-- lông trắng ở cổ
	for i = -3, 2 do
		p.box(i * 2, -1 - i % 2, -7, 2, 2 + i % 2, 2, WHITE, FLAT)
		p.box(i * 2, -1 - i % 2, 5, 2, 2 + i % 2, 2, WHITE, FLAT)
		p.both(5, -1 - i % 2, i * 2, 2, 2 + i % 2, 2, WHITE, FLAT)
	end
end

function Head.inferno(p, s)
	-- mũ quỷ: sừng cong, khe mắt cháy, bờm lửa
	dome(p, 1, 12, 7, 12, s.A, METAL)
	p.box(-5, 0, -7, 10, 5, 2, s.B, METAL)
	p.box(-5, 5, -7, 10, 1, 1, INSIDE, FLAT)
	p.both(1, 5, -8, 3, 1, 1, s.C, NEON)
	p.both(4, 6, -8, 2, 1, 1, s.C, NEON)
	p.box(-1, 1, -8, 2, 3, 1, s.C, NEON)
	for x = 0, 4, 2 do
		p.both(x, -1, -7, 1, 2, 1, BONE, FLAT)
	end
	p.box(-6, 7, -7, 12, 1, 1, s.B, METAL)
	p.both(5, 6, -2, 3, 4, 4, s.B)
	p.both(8, 7, -2, 3, 3, 3, light(s.B, 0.12))
	p.both(10, 9, -2, 2, 4, 3, light(s.B, 0.2))
	p.both(10, 13, -3, 2, 2, 2, s.C, FLAT)
	p.both(9, 15, -3, 1, 2, 1, rgb(255, 232, 130), NEON)
	for i, h in { 3, 5, 4, 6, 4, 3 } do
		p.box(-1, 9, -8 + i * 2, 2, h, 2, if i % 2 == 0 then rgb(255, 210, 90) else s.C, NEON)
	end
end

function Head.galaxy(p, s)
	-- mũ phi hành: kính sao, vành tinh vân
	dome(p, 1, 14, 8, 14, s.A)
	soft(p, 0, 12, 1, 12, s.B)
	p.box(-6, 3, -8, 12, 5, 2, s.B, FLAT)
	p.box(-5, 4, -9, 10, 3, 1, rgb(24, 18, 66), FLAT)
	p.box(-4, 6, -10, 4, 1, 1, s.C, NEON)
	p.box(-5, 5, -10, 2, 1, 1, s.C, NEON)
	for _, q in { { 1, 4 }, { 3, 6 }, { -2, 4 }, { 4, 5 } } do
		p.box(q[1], q[2], -10, 1, 1, 1, WHITE, NEON)
	end
	-- vành sáng lơ lửng trên đầu
	p.both(0, 14, -6, 4, 1, 1, s.C, NEON)
	p.both(0, 14, 5, 4, 1, 1, s.C, NEON)
	p.both(5, 14, -4, 1, 1, 8, s.C, NEON)
	p.both(4, 14, -5, 1, 1, 1, rgb(255, 150, 236), NEON)
	p.both(4, 14, 4, 1, 1, 1, rgb(255, 150, 236), NEON)
	p.box(-1, 11, -1, 2, 2, 2, s.B)
	p.box(-1, 11, -8, 2, 4, 1, s.C, NEON)
	p.box(-2, 12, -8, 4, 2, 1, s.C, NEON)
	p.both(6, 3, -2, 2, 4, 4, s.B, METAL)
	p.both(8, 4, -1, 1, 2, 2, s.C, NEON)
end

function Head.plague(p, s)
	-- mặt nạ mỏ quạ của thầy lang và mũ phù thuỷ rách
	dome(p, 2, 12, 6, 12, s.B)
	soft(p, 6, 18, 1, 18, dark(s.A, 0.3))
	soft(p, 7, 14, 1, 14, s.A)
	soft(p, 8, 11, 3, 11, s.A)
	p.box(-4, 11, -3, 8, 3, 8, s.A)
	p.box(-2, 14, -1, 6, 3, 5, dark(s.A, 0.12))
	p.box(1, 17, 1, 4, 2, 3, dark(s.A, 0.2))
	soft(p, 8, 12, 1, 12, s.C, NEON)
	p.box(-3, 1, -9, 6, 4, 3, BONE)
	p.box(-2, 0, -12, 4, 4, 3, BONE)
	p.box(-1, -1, -14, 2, 3, 2, dark(BONE, 0.2))
	p.both(2, 3, -8, 3, 3, 2, s.B, METAL)
	p.both(3, 4, -9, 1, 1, 1, s.C, NEON)
	p.both(5, 9, -6, 1, 2, 1, LEAF, FLAT)
end

function Head.samurai(p, s)
	-- mũ kabuto: sừng trăng vàng, giáp che gáy, mặt nạ quỷ
	dome(p, 4, 14, 5, 14, s.A, METAL)
	p.box(-1, 6, -7, 2, 6, 14, light(s.A, 0.24), METAL)
	soft(p, 3, 16, 1, 16, s.B, METAL)
	for i = 0, 2 do
		p.both(6 + i, 2 - i * 2, -4, 3, 2, 11, if i % 2 == 0 then s.A else s.B, METAL)
		p.box(-6, 2 - i * 2, 6 + i, 12, 2, 2, if i % 2 == 0 then s.A else s.B, METAL)
	end
	p.box(-2, 5, -9, 4, 4, 2, GOLD, METAL)
	p.box(-1, 6, -10, 2, 2, 1, s.C, NEON)
	p.both(2, 7, -9, 3, 2, 1, GOLD, METAL)
	p.both(4, 9, -9, 3, 3, 1, GOLD, METAL)
	p.both(6, 12, -9, 2, 4, 1, GOLD, METAL)
	p.both(5, 16, -9, 2, 2, 1, light(GOLD, 0.4), NEON)
	p.box(-5, -1, -8, 10, 4, 2, s.B)
	p.both(1, 1, -9, 2, 1, 1, BONE, FLAT)
	p.both(3, 0, -9, 1, 2, 1, BONE, FLAT)
	p.box(-1, 11, 2, 2, 5, 2, s.C, FLAT)
end

function Head.tempest(p, s)
	-- mũ cánh chim sấm: mào chớp, má đồng
	dome(p, 2, 13, 6, 13, s.A, METAL)
	face(p, 0, 8, 4)
	p.both(2, 2, -8, 2, 1, 1, s.C, NEON)
	p.box(-6, 5, -8, 12, 2, 3, s.B, METAL)
	p.box(-1, 1, -9, 2, 6, 2, s.B, METAL)
	p.both(5, 0, -6, 2, 5, 6, s.B, METAL)
	for i, q in { { 7, 6, 4 }, { 8, 8, 5 }, { 9, 10, 6 }, { 10, 12, 5 } } do
		p.both(q[1], q[2], -2 + i, 2, 2, q[3], if i % 2 == 0 then WHITE else light(s.A, 0.45), FLAT)
	end
	p.box(-1, 10, -6, 2, 3, 3, s.C, NEON)
	p.box(-1, 12, -4, 2, 3, 3, s.C, NEON)
	p.box(-1, 10, -1, 2, 4, 3, s.C, NEON)
	p.box(-1, 9, 2, 2, 3, 4, s.C, NEON)
	p.box(-1, 8, -9, 2, 2, 1, WHITE, NEON)
end

function Head.seraph(p, s)
	-- vương miện thiên thần: tấm che mắt vàng, vầng hào quang tia nắng
	dome(p, 2, 13, 6, 13, s.A)
	face(p, -1, 8, 4)
	p.box(-6, 3, -8, 12, 3, 2, s.B, METAL)
	p.box(-5, 4, -9, 10, 1, 1, s.C, NEON)
	p.box(-1, 6, -8, 2, 5, 2, s.B, METAL)
	p.box(-1, 11, -8, 2, 2, 1, s.C, NEON)
	p.both(2, 6, -7, 2, 3, 1, s.B, METAL)
	p.both(5, 6, -6, 1, 2, 2, s.B, METAL)
	-- hào quang đứng sau đầu
	hoop(p, 0, 9, 8, 9.4, 6, 1, function()
		return GOLD, NEON
	end)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		p.box(math.floor(math.cos(a) * 11.5), math.floor(9 + math.sin(a) * 11.5), 6, 1, 1, 1, WHITE, NEON)
	end
	p.both(6, 4, -1, 2, 3, 4, s.B, METAL)
	p.both(8, 5, 0, 4, 2, 1, WHITE, FLAT)
	p.both(9, 7, 0, 4, 2, 1, WHITE, FLAT)
end

function Head.delver(p, s)
	-- mũ thợ mỏ: đèn trán, kính bảo hộ
	dome(p, 4, 12, 4, 12, s.A)
	soft(p, 3, 14, 1, 15 - 1, dark(s.A, 0.3))
	p.box(-6, 3, -9, 12, 1, 3, dark(s.A, 0.3))
	p.box(-1, 5, -6, 2, 6, 12, light(s.A, 0.3))
	p.box(-6, 5, -1, 12, 4, 2, s.B, METAL)
	p.box(-3, 5, -8, 6, 5, 2, GOLD, METAL)
	p.box(-2, 6, -9, 4, 3, 1, s.C, NEON)
	p.box(-1, 7, -10, 2, 1, 1, WHITE, NEON)
	-- kính
	p.box(-6, 0, -6, 12, 2, 12, LEATHER)
	p.both(1, -1, -8, 4, 4, 2, GOLD, METAL)
	p.both(2, 0, -9, 2, 2, 1, rgb(120, 236, 255), NEON)
	p.box(-1, 0, -7, 2, 1, 1, GOLD, METAL)
	p.both(5, -3, -4, 1, 3, 2, LEATHER, FLAT)
	p.box(4, 9, -4, 2, 2, 2, s.C, FLAT)
end

function Head.titan(p, s)
	-- mũ đấu sĩ với mào lông đỏ
	soft(p, 0, 12, 10, 12, s.A, METAL)
	soft(p, 10, 10, 1, 10, light(s.A, 0.2), METAL)
	p.box(-6, 5, -8, 12, 2, 2, dark(s.A, 0.3), METAL)
	p.box(-5, 4, -7, 10, 1, 1, INSIDE, FLAT)
	p.both(1, 4, -8, 4, 1, 1, s.C, NEON)
	p.box(-1, 0, -7, 2, 4, 1, INSIDE, FLAT)
	p.both(1, 0, -7, 4, 4, 1, light(s.A, 0.14), METAL)
	p.both(3, 1, -8, 1, 1, 1, s.C, NEON)
	p.both(3, 3, -8, 1, 1, 1, dark(s.A, 0.5), FLAT)
	p.both(6, 3, -3, 1, 5, 6, s.B, METAL)
	p.both(7, 4, -1, 1, 3, 2, GOLD, METAL)
	for i = 0, 8 do -- mào
		local h = ({ 3, 5, 6, 7, 7, 7, 6, 5, 4 })[i + 1]
		p.box(-1, 11, -9 + i * 2, 2, h, 2, if i % 2 == 0 then s.B else light(s.B, 0.2), FLAT)
	end
	p.box(-1, 3, 7, 2, 8, 2, s.B, FLAT)
	p.box(-2, 10, -7, 4, 1, 14, GOLD, METAL)
end

function Head.skybound(p, s)
	-- mũ trắng cánh thiên nga
	dome(p, 1, 12, 7, 12, s.A)
	face(p, 1, 8, 4)
	p.both(4, 0, -7, 2, 5, 2, s.A)
	p.both(1, 5, -8, 5, 2, 2, GOLD, METAL)
	p.box(-1, 3, -8, 2, 6, 2, GOLD, METAL)
	p.box(-1, 7, -9, 2, 2, 1, s.B, NEON)
	p.both(1, 3, -8, 2, 1, 1, rgb(130, 220, 255), NEON)
	p.box(-1, 9, -5, 2, 2, 11, GOLD, METAL)
	-- cánh hai bên, xoè ra sau
	for i, f in { { 4, 7, 4 }, { 6, 7, 7 }, { 8, 8, 8 }, { 10, 9, 8 }, { 12, 11, 7 }, { 14, 14, 4 } } do
		local tone = if i % 2 == 0 then rgb(206, 226, 250) else WHITE
		p.both(f[2], f[1], 0, f[3], 2, 1, tone, FLAT)
		p.both(f[2] + f[3], f[1] + 1, 1, 1, 2, 1, s.B, FLAT)
		p.both(f[2] - 1, f[1], -1, 3, 1, 1, GOLD, METAL)
	end
	p.both(6, 3, -3, 2, 3, 3, GOLD, METAL)
end

-- ===== Giáp thân =====
local Body = {}

local function torso(p, color, waist, opts)
	p.box(-6, 5, -3, 12, 8, 6, color, opts)
	p.box(-5, 0, -3, 10, 5, 6, waist or color, opts)
	p.box(-2, 13, -2, 4, 1, 4, INSIDE, FLAT)
	p.both(2, 13, -3, 3, 1, 6, color, opts)
end
local function belt(p, y: number, color, buckle)
	p.box(-6, y, -4, 12, 2, 8, color)
	p.box(-2, y - 1, -5, 4, 4, 1, buckle, METAL)
	p.box(-1, y, -6, 2, 2, 1, dark(buckle, 0.45), METAL)
end

function Body.traveler(p, s)
	torso(p, light(s.A, 0.06), s.A)
	p.box(-1, 5, -4, 2, 8, 1, BONE, FLAT)
	p.both(1, 4, -4, 4, 9, 1, s.B)
	p.both(1, 6, -5, 1, 1, 1, s.C, METAL)
	p.both(1, 9, -5, 1, 1, 1, s.C, METAL)
	belt(p, 3, dark(s.B, 0.3), s.C)
	p.box(3, 0, -5, 3, 4, 2, light(s.B, 0.1))
	p.box(3, 3, -6, 3, 1, 1, dark(s.B, 0.2), FLAT)
	p.both(6, 9, -3, 3, 4, 6, s.B)
	p.both(6, 9, -4, 3, 1, 8, s.C, FLAT)
	p.both(5, -2, -3, 1, 2, 6, s.A, FLAT)
	p.box(-5, -2, -3, 10, 2, 6, dark(s.A, 0.2))
	-- khăn quàng
	local red = rgb(232, 84, 76)
	soft(p, 13, 10, 2, 10, red)
	p.box(-4, 8, -5, 2, 5, 1, red, FLAT)
	p.box(-6, 7, -5, 2, 5, 1, dark(red, 0.2), FLAT)
end

function Body.warden(p, s)
	torso(p, s.B, dark(s.B, 0.15))
	p.both(1, 6, -4, 5, 6, 1, light(s.B, 0.14), FLAT)
	p.both(2, 7, -5, 1, 4, 1, dark(s.B, 0.3), FLAT)
	-- cây phát sáng giữa ngực
	p.box(-1, 4, -5, 2, 5, 1, s.C, NEON)
	p.box(-3, 8, -5, 6, 2, 1, s.C, NEON)
	p.box(-2, 10, -5, 4, 1, 1, s.C, NEON)
	-- vai lá xếp lớp
	p.both(5, 10, -4, 6, 3, 8, s.A)
	p.both(6, 13, -3, 4, 1, 6, light(s.A, 0.2))
	p.both(9, 8, -3, 3, 2, 6, LEAF)
	p.both(11, 11, -2, 2, 1, 4, light(LEAF), FLAT)
	p.both(7, 14, -1, 2, 2, 2, LEAF, FLAT)
	belt(p, 2, dark(s.A, 0.2), s.C)
	for i = 0, 2 do
		p.both(i * 2, -2 - i % 2, -4, 2, 4 + i % 2, 1, if i % 2 == 0 then s.A else LEAF, FLAT)
	end
	p.box(-6, 12, -4, 12, 2, 2, LEAF, FLAT)
end

function Body.sunking(p, s)
	torso(p, rgb(214, 160, 116), rgb(196, 142, 100))
	-- vòng cổ nhiều tầng
	for i, c in { s.A, s.B, s.A, s.C, s.A } do
		local w = 6 + i * 2
		p.box(-w / 2, 14 - i, -4 - (if i > 3 then 1 else 0), w, 1, 8, c, if i == 4 then NEON else METAL)
	end
	p.both(6, 9, -4, 3, 4, 8, s.A, METAL)
	p.both(6, 10, -5, 3, 1, 10, s.B, FLAT)
	-- bọ hung
	p.box(-2, 5, -5, 4, 3, 1, s.C, NEON)
	p.box(-1, 8, -5, 2, 1, 1, s.A, METAL)
	p.both(2, 6, -5, 3, 2, 1, s.A, METAL)
	p.both(5, 7, -5, 1, 2, 1, s.A, METAL)
	belt(p, 2, s.A, s.B)
	p.box(-2, -4, -5, 4, 5, 1, s.B, FLAT)
	p.box(-2, -5, -5, 4, 1, 1, s.A, METAL)
	p.box(-1, -3, -6, 2, 2, 1, s.C, NEON)
	p.box(-6, -2, -3, 12, 4, 6, WHITE)
	p.both(3, -2, -4, 1, 4, 1, s.A, FLAT)
end

function Body.frostlord(p, s)
	torso(p, s.B, dark(s.B, 0.15), METAL)
	p.both(1, 6, -4, 5, 6, 1, s.A, METAL)
	p.both(1, 1, -4, 3, 1, 1, s.A, METAL)
	-- lõi băng hình thoi
	p.box(-1, 5, -6, 2, 7, 2, s.C, NEON)
	p.box(-2, 6, -5, 4, 5, 1, light(s.A, 0.3), FLAT)
	-- cổ lông
	for i = -3, 2 do
		p.box(i * 2, 12 + i % 2, -5, 2, 3, 2, WHITE, FLAT)
		p.box(i * 2, 12 + i % 2, 3, 2, 3, 2, WHITE, FLAT)
	end
	p.both(5, 13, -3, 2, 2, 6, WHITE, FLAT)
	p.both(6, 9, -4, 5, 4, 8, s.A, METAL)
	p.both(6, 8, -4, 5, 1, 8, s.B, METAL)
	spike(p, 7, 13, -3, 2, 5, light(s.A, 0.3), s.C, true)
	spike(p, 9, 13, 0, 2, 7, light(s.A, 0.3), s.C, true)
	spike(p, 11, 10, -1, 2, 4, light(s.A, 0.3), s.C, true)
	belt(p, 2, WHITE, s.C)
	p.both(1, -3, -4, 4, 5, 1, s.B, METAL)
end

function Body.inferno(p, s)
	torso(p, s.B, s.B, METAL)
	p.both(1, 7, -4, 5, 5, 1, s.A, METAL)
	p.both(1, 4, -4, 4, 2, 1, s.A, METAL)
	-- khe dung nham
	p.box(-1, 0, -4, 2, 7, 1, s.C, NEON)
	p.both(1, 6, -4, 5, 1, 1, s.C, NEON)
	p.both(1, 3, -4, 4, 1, 1, s.C, NEON)
	p.box(-2, 7, -5, 4, 4, 1, s.C, NEON)
	p.box(-1, 8, -6, 2, 2, 1, rgb(255, 236, 150), NEON)
	-- vai gai
	p.both(6, 9, -4, 5, 5, 8, s.A, METAL)
	p.both(6, 8, -5, 5, 1, 10, s.B, METAL)
	p.both(11, 11, -1, 3, 2, 2, s.B)
	p.both(14, 12, -1, 2, 1, 1, s.C, NEON)
	p.both(8, 14, -1, 2, 3, 2, s.B)
	p.both(8, 17, -1, 1, 2, 1, s.C, NEON)
	-- thắt lưng đầu lâu
	p.box(-6, 1, -4, 12, 2, 8, dark(s.A, 0.3))
	p.box(-2, 0, -6, 4, 3, 2, BONE)
	p.both(0, 1, -7, 1, 1, 1, INSIDE, FLAT)
	p.both(2, -4, -4, 3, 5, 1, s.A, FLAT)
	p.box(-1, -5, -4, 2, 5, 1, s.B, FLAT)
end

function Body.galaxy(p, s)
	torso(p, s.A, s.B)
	p.box(-6, -3, -3, 12, 3, 6, s.B)
	p.box(-6, -4, -4, 12, 1, 8, s.C, NEON)
	-- ngôi sao lớn giữa ngực
	p.box(-1, 3, -5, 2, 10, 1, s.C, NEON)
	p.box(-5, 7, -5, 10, 2, 1, s.C, NEON)
	p.box(-2, 6, -6, 4, 4, 1, WHITE, NEON)
	for _, q in { { 3, 11 }, { -5, 5 }, { 4, 2 }, { -4, 11 }, { -3, 1 }, { 3, -1 }, { -5, -2 }, { 4, 5 } } do
		p.box(q[1], q[2], -4, 1, 1, 1, WHITE, NEON)
	end
	-- vai lơ lửng
	p.both(8, 10, -4, 5, 3, 8, s.B, METAL)
	p.both(9, 13, -3, 5, 2, 6, s.A, METAL)
	p.both(13, 14, -2, 2, 3, 4, s.A, METAL)
	p.both(8, 9, -4, 4, 1, 8, s.C, NEON)
	p.both(15, 17, -1, 1, 2, 2, s.C, NEON)
	p.box(-6, 2, -4, 12, 1, 8, rgb(255, 150, 236), NEON)
	soft(p, 13, 10, 2, 8, s.B)
end

function Body.plague(p, s)
	torso(p, s.A, s.B)
	-- áo choàng rách, lọ thuốc đeo chéo
	for i = -3, 2 do
		p.box(i * 2, -5 - (i * i) % 3, -4, 2, 6 + (i * i) % 3, 1, if i % 2 == 0 then s.B else dark(s.A, 0.2), FLAT)
		p.box(i * 2, -5 - (i * i + 1) % 3, 3, 2, 6 + (i * i + 1) % 3, 1, if i % 2 == 0 then dark(s.A, 0.2) else s.B, FLAT)
	end
	for i = 0, 11 do
		p.box(-6 + i, 12 - i, -5, 2, 2, 1, LEATHER, FLAT)
	end
	for _, q in { { -4, 7 }, { 0, 3 } } do
		p.box(q[1], q[2], -6, 2, 3, 1, s.C, NEON)
		p.box(q[1], q[2] + 3, -6, 2, 1, 1, WOOD, FLAT)
	end
	p.both(5, 10, -5, 6, 3, 10, s.B)
	p.both(6, 13, -4, 4, 1, 8, light(s.B, 0.14))
	p.both(9, 8, -4, 2, 2, 3, s.B, FLAT)
	p.both(7, 14, -1, 2, 3, 2, BONE, FLAT)
	belt(p, 1, LEATHER, s.C)
	soft(p, 13, 11, 2, 9, dark(s.A, 0.3))
end

function Body.samurai(p, s)
	torso(p, s.B, s.B)
	-- giáp ghép lá buộc dây
	for i = 0, 4 do
		p.box(-6, 2 + i * 2, -5, 12, 1, 2, if i % 2 == 0 then s.A else light(s.A, 0.14), METAL)
		p.both(2, 3 + i * 2, -5, 1, 1, 1, s.C, FLAT)
	end
	p.box(-2, 7, -6, 4, 4, 1, GOLD, METAL)
	p.box(-1, 8, -7, 2, 2, 1, s.C, NEON)
	-- tấm vai vuông nhiều lớp
	for i = 0, 3 do
		p.both(6 + i // 2, 12 - i * 2, -5, 6, 2, 10, if i % 2 == 0 then s.A else s.B, METAL)
	end
	p.both(6, 14, -5, 6, 1, 10, GOLD, METAL)
	-- tà giáp
	for i = 0, 2 do
		p.both(0, -1 - i * 2, -5, 6, 2, 2, if i % 2 == 0 then s.A else s.B, METAL)
	end
	p.box(-6, 1, -5, 12, 1, 9, GOLD, METAL)
	p.box(-2, 0, -6, 4, 3, 1, s.C, FLAT)
	p.box(-6, 13, -4, 12, 1, 8, s.B)
end

function Body.tempest(p, s)
	torso(p, s.A, dark(s.A, 0.2), METAL)
	p.both(1, 7, -5, 5, 5, 1, light(s.A, 0.16), METAL)
	-- tia chớp giữa ngực
	p.box(0, 9, -6, 3, 4, 1, s.C, NEON)
	p.box(-2, 7, -6, 4, 2, 1, s.C, NEON)
	p.box(-2, 4, -6, 2, 3, 1, s.C, NEON)
	p.box(-3, 2, -6, 2, 2, 1, s.C, NEON)
	-- vai lông chim, viền đồng
	p.both(6, 10, -4, 6, 4, 8, s.B, METAL)
	p.both(6, 9, -5, 6, 1, 10, light(s.B, 0.3), METAL)
	for i = 0, 2 do
		p.both(8 + i * 2, 13 + i, -3 + i, 2, 3, 6 - i, if i % 2 == 0 then WHITE else light(s.A, 0.45), FLAT)
	end
	p.both(8, 14, -5, 2, 2, 1, s.C, NEON)
	belt(p, 1, s.B, s.C)
	p.both(2, -4, -4, 3, 5, 1, s.A, METAL)
	p.box(-2, -4, -4, 4, 4, 1, s.B, METAL)
	soft(p, 13, 10, 1, 8, s.B, METAL)
end

function Body.seraph(p, s)
	torso(p, s.A, s.A)
	p.both(1, 6, -5, 5, 6, 1, s.B, METAL)
	p.both(2, 7, -6, 3, 4, 1, s.A, METAL)
	-- mặt trời giữa ngực
	p.box(-1, 5, -7, 2, 8, 1, GOLD, METAL)
	p.box(-4, 8, -7, 8, 2, 1, GOLD, METAL)
	p.box(-2, 7, -8, 4, 4, 1, s.C, NEON)
	p.box(-1, 8, -9, 2, 2, 1, WHITE, NEON)
	-- vai cánh nhỏ
	p.both(6, 11, -4, 5, 3, 8, s.B, METAL)
	p.both(6, 10, -4, 5, 1, 8, s.C, NEON)
	for i = 0, 3 do
		p.both(9 + i, 12 + i, -1 + i, 3, 2, 3, WHITE, FLAT)
	end
	-- dải áo dài viền vàng
	belt(p, 1, s.B, s.C)
	p.box(-3, -6, -4, 6, 7, 1, s.A, FLAT)
	p.both(2, -6, -5, 1, 7, 1, GOLD, METAL)
	p.box(-3, -7, -4, 6, 1, 1, GOLD, METAL)
	p.box(-1, -4, -5, 2, 3, 1, s.C, NEON)
	soft(p, 13, 10, 2, 8, s.B, METAL)
end

function Body.delver(p, s)
	torso(p, s.A, dark(s.A, 0.15))
	for y = 1, 11, 3 do
		p.box(-6, y, -4, 12, 1, 1, dark(s.A, 0.3), FLAT)
	end
	for i = 0, 11 do -- dây đeo chéo
		p.box(-6 + i, 12 - i, -5, 2, 2, 1, LEATHER, FLAT)
		p.box(4 - i, 12 - i, -5, 2, 2, 1, LEATHER, FLAT)
	end
	p.box(-2, 6, -6, 4, 4, 1, GOLD, METAL)
	p.box(-1, 7, -7, 2, 2, 1, s.C, NEON)
	p.box(-6, 1, -4, 12, 2, 8, LEATHER)
	p.both(3, -1, -6, 3, 4, 2, light(LEATHER, 0.14))
	p.both(3, 2, -7, 3, 1, 1, LEATHER, FLAT)
	-- đèn lồng bên hông
	p.box(-9, -3, -4, 3, 1, 3, GOLD, METAL)
	p.box(-9, -2, -4, 3, 3, 3, s.C, NEON)
	p.box(-9, 1, -4, 3, 1, 3, GOLD, METAL)
	p.both(6, 9, -4, 4, 4, 8, s.B, METAL)
	p.both(6, 12, -4, 4, 1, 8, GOLD, METAL)
	-- cuộn dây thừng trên vai
	p.box(6, 13, -4, 4, 2, 8, WOOD)
	p.box(7, 13, -5, 1, 2, 10, light(WOOD, 0.2), FLAT)
	soft(p, 13, 10, 1, 8, s.B)
end

function Body.titan(p, s)
	p.box(-7, 5, -4, 14, 8, 8, s.A, METAL)
	p.box(-5, 0, -3, 10, 5, 6, dark(s.A, 0.3), METAL)
	p.both(1, 6, -5, 6, 6, 1, light(s.A, 0.16), METAL)
	p.both(1, 3, -4, 4, 2, 1, s.A, METAL)
	p.both(1, 0, -4, 4, 2, 1, s.A, METAL)
	p.box(-2, 7, -6, 4, 4, 1, s.B, METAL)
	p.box(-1, 8, -7, 2, 2, 1, s.C, NEON)
	for _, y in { 6, 11 } do
		p.both(5, y, -6, 1, 1, 1, GOLD, METAL)
	end
	-- vai khổng lồ
	p.both(6, 8, -5, 7, 6, 10, s.A, METAL)
	p.both(7, 14, -4, 5, 1, 8, light(s.A, 0.2), METAL)
	p.both(6, 7, -6, 7, 1, 12, s.B, METAL)
	p.both(13, 9, -3, 1, 4, 6, s.B, METAL)
	p.both(9, 10, -6, 2, 2, 1, s.C, NEON)
	p.both(9, 15, -1, 2, 3, 2, BONE, FLAT)
	p.box(-6, -1, -4, 12, 2, 8, s.B)
	p.box(-2, -2, -5, 4, 4, 1, GOLD, METAL)
	p.both(2, -5, -4, 3, 4, 1, s.A, METAL)
	p.box(-1, -6, -4, 2, 5, 1, s.B, FLAT)
	p.box(-5, 13, -4, 10, 2, 8, dark(s.A, 0.3), METAL)
end

function Body.skybound(p, s)
	torso(p, s.A, light(s.B, 0.1))
	-- đôi cánh vàng trên ngực
	p.box(-1, 5, -5, 2, 6, 1, GOLD, METAL)
	p.both(1, 9, -5, 5, 1, 1, GOLD, METAL)
	p.both(1, 8, -5, 4, 1, 1, light(GOLD, 0.3), METAL)
	p.both(1, 7, -5, 2, 1, 1, GOLD, METAL)
	p.both(5, 10, -5, 1, 2, 1, GOLD, METAL)
	p.box(-1, 7, -6, 2, 2, 1, s.B, NEON)
	-- vai lông vũ
	p.both(6, 11, -4, 4, 2, 8, WHITE)
	p.both(7, 9, -4, 4, 2, 8, rgb(206, 226, 250))
	p.both(8, 7, -3, 4, 2, 6, WHITE)
	p.both(9, 5, -2, 3, 2, 4, rgb(206, 226, 250))
	p.both(6, 13, -3, 4, 1, 6, GOLD, METAL)
	belt(p, 2, GOLD, s.B)
	p.box(-5, -4, -3, 10, 5, 6, s.A)
	p.box(-2, -6, -4, 4, 8, 1, s.B, FLAT)
	p.box(-2, -7, -4, 4, 1, 1, GOLD, METAL)
	p.box(-5, 0, 3, 10, 13, 1, s.B)
	p.box(-6, -7, 4, 12, 9, 1, s.B)
	p.box(-6, -8, 4, 12, 1, 1, GOLD, FLAT)
	soft(p, 13, 10, 1, 8, GOLD, METAL)
end

-- ===== Ủng (vẽ một bên, đối xứng) =====
local Boots = {}

local function boot(p, leg, foot, sole, tall: number, opts)
	p.both(1, 0, -7, 6, 1, 11, sole)
	p.both(1, 1, -7, 6, 2, 11, foot, opts)
	p.both(2, 3, -5, 4, 1, 3, light(foot, 0.14), opts)
	p.both(1, 3, -2, 6, tall, 6, leg, opts)
end

function Boots.traveler(p, s)
	boot(p, s.B, s.B, dark(s.B, 0.5), 5)
	p.both(0, 7, -3, 8, 2, 8, s.A)
	p.both(0, 9, -3, 8, 1, 8, light(s.A, 0.2))
	for y = 3, 6 do
		p.both(3, y, -3, 2, 1, 1, if y % 2 == 0 then BONE else dark(s.B, 0.3), FLAT)
	end
	p.both(6, 3, -2, 1, 1, 6, s.C, METAL)
end

function Boots.warden(p, s)
	boot(p, s.B, light(s.B, 0.06), dark(s.B, 0.4), 6)
	p.both(1, 3, -6, 6, 1, 4, s.A)
	p.both(2, 4, -5, 2, 1, 2, LEAF, FLAT)
	p.both(0, 8, -3, 2, 3, 2, LEAF, FLAT)
	p.both(3, 8, -3, 2, 4, 2, s.A, FLAT)
	p.both(6, 8, -3, 2, 3, 2, LEAF, FLAT)
	p.both(6, 8, 0, 2, 4, 2, s.A, FLAT)
	p.both(1, 8, 2, 6, 3, 2, LEAF, FLAT)
	p.both(3, 5, -3, 2, 2, 1, s.C, NEON)
end

function Boots.sunking(p, s)
	p.both(1, 0, -7, 6, 1, 11, s.A, METAL)
	p.both(2, 1, -6, 4, 2, 10, rgb(214, 160, 116))
	p.both(1, 1, -5, 6, 2, 1, s.A, METAL)
	p.both(1, 1, -2, 6, 2, 1, s.B, FLAT)
	p.both(1, 3, -2, 6, 8, 6, s.A, METAL)
	for y = 4, 8, 2 do
		p.both(1, y, -3, 6, 1, 1, s.B, FLAT)
	end
	p.both(2, 9, -4, 4, 4, 2, s.A, METAL)
	p.both(3, 10, -5, 2, 2, 1, s.C, NEON)
	p.both(3, 13, -4, 2, 1, 1, light(s.A, 0.3), METAL)
	p.both(2, 3, -7, 4, 1, 1, s.A, METAL)
end

function Boots.frostlord(p, s)
	boot(p, s.B, s.A, dark(s.B, 0.3), 5, METAL)
	for i = 0, 3 do
		p.both(i * 2, 7 + i % 2, -4, 2, 3, 2, WHITE, FLAT)
		p.both(i * 2, 7 + i % 2, 3, 2, 3, 2, WHITE, FLAT)
	end
	p.both(0, 8, -2, 2, 3, 5, WHITE, FLAT)
	p.both(6, 8, -2, 2, 3, 5, WHITE, FLAT)
	p.both(3, 3, -8, 2, 2, 2, light(s.A, 0.3), FLAT)
	p.both(3, 1, -9, 2, 2, 2, s.C, NEON)
	spike(p, 7, 3, 0, 2, 5, light(s.A, 0.3), s.C, true)
	p.both(3, 4, -3, 2, 3, 1, s.C, NEON)
end

function Boots.inferno(p, s)
	boot(p, s.B, s.A, s.C, 7, METAL)
	for x = 1, 5, 2 do -- móng
		p.both(x, 1, -9, 1, 1, 2, BONE, FLAT)
	end
	p.both(1, 1, -3, 6, 1, 1, s.C, NEON)
	p.both(3, 3, -3, 2, 6, 1, s.A, METAL)
	p.both(1, 6, -3, 6, 1, 1, s.C, NEON)
	p.both(0, 9, -3, 8, 2, 8, s.A, METAL)
	p.both(7, 9, -1, 3, 2, 2, s.B)
	p.both(9, 11, -1, 1, 2, 2, s.C, NEON)
	p.both(3, 11, -3, 2, 3, 2, s.B, METAL)
end

function Boots.galaxy(p, s)
	boot(p, s.A, s.B, rgb(255, 150, 236), 6)
	p.both(1, -1, -6, 6, 1, 9, s.C, NEON)
	p.both(2, 2, -8, 4, 1, 1, s.C, NEON)
	p.both(0, 8, -3, 8, 1, 8, s.C, NEON)
	p.both(1, 9, -3, 6, 2, 8, s.B)
	p.both(3, 3, -3, 2, 4, 1, s.C, NEON)
	p.both(2, 4, -3, 4, 2, 1, s.C, NEON)
	-- cánh sao sau gót
	p.both(7, 5, 1, 1, 3, 5, s.B, METAL)
	p.both(7, 7, 4, 1, 3, 4, s.C, NEON)
	p.both(2, 5, 4, 1, 1, 1, WHITE, NEON)
end

function Boots.plague(p, s)
	boot(p, s.B, LEATHER, dark(s.B, 0.4), 6)
	p.both(2, 1, -9, 4, 2, 2, LEATHER)
	p.both(3, 3, -9, 2, 1, 1, s.C, NEON)
	for y = 4, 8, 2 do
		p.both(1, y, -3, 6, 1, 1, BONE, FLAT)
	end
	p.both(0, 9, -3, 8, 2, 8, s.A)
	p.both(1, 7, -3, 2, 2, 1, s.A, FLAT)
	p.both(5, 6, -3, 2, 3, 1, s.A, FLAT)
	p.both(7, 6, 0, 1, 3, 2, s.C, NEON)
end

function Boots.samurai(p, s)
	p.both(0, 0, -7, 8, 1, 11, WOOD)
	p.both(1, 1, -7, 6, 2, 11, s.B)
	p.both(1, 3, -2, 6, 7, 6, s.B)
	-- ống chân ghép thanh
	for x = 1, 5, 2 do
		p.both(x, 3, -3, 1, 7, 1, s.A, METAL)
	end
	p.both(1, 4, -4, 6, 1, 1, GOLD, METAL)
	p.both(1, 8, -4, 6, 1, 1, GOLD, METAL)
	p.both(1, 10, -3, 6, 3, 7, s.A, METAL)
	p.both(3, 11, -4, 2, 1, 1, s.C, NEON)
	p.both(2, 3, -6, 4, 1, 1, s.C, FLAT)
end

function Boots.tempest(p, s)
	boot(p, s.A, s.B, s.C, 6, METAL)
	p.both(1, 3, -8, 6, 1, 3, light(s.B, 0.3), METAL)
	for x = 1, 5, 2 do -- vuốt chim
		p.both(x, 1, -9, 1, 1, 2, WHITE, FLAT)
	end
	p.both(4, 6, -3, 2, 3, 1, s.C, NEON)
	p.both(2, 4, -3, 3, 2, 1, s.C, NEON)
	p.both(0, 9, -3, 8, 2, 8, s.B, METAL)
	for i, q in { { 5, 3 }, { 7, 4 }, { 9, 5 } } do
		p.both(7 + i // 2, q[1], 1, q[2], 2, 1, if i % 2 == 0 then WHITE else light(s.A, 0.45), FLAT)
	end
end

function Boots.seraph(p, s)
	boot(p, s.A, s.B, s.C, 7, METAL)
	p.both(3, 3, -3, 2, 7, 1, s.B, METAL)
	p.both(1, 5, -3, 6, 1, 1, GOLD, METAL)
	p.both(0, 10, -3, 8, 2, 8, s.B, METAL)
	p.both(2, 11, -4, 4, 3, 1, s.B, METAL)
	p.both(3, 12, -5, 2, 2, 1, s.C, NEON)
	for i, q in { { 3, 4 }, { 5, 6 }, { 7, 7 }, { 9, 4 } } do
		p.both(7 + i // 2, q[1], 1, q[2], 2, 1, if i % 2 == 0 then light(s.C, 0.6) else WHITE, FLAT)
	end
end

function Boots.delver(p, s)
	boot(p, LEATHER, LEATHER, INSIDE, 6)
	p.both(1, 1, -8, 6, 3, 4, s.B, METAL)
	p.both(2, 2, -9, 1, 1, 1, GOLD, METAL)
	p.both(5, 2, -9, 1, 1, 1, GOLD, METAL)
	p.both(0, 8, -3, 8, 2, 8, s.A)
	p.both(1, 5, -3, 6, 1, 1, GOLD, METAL)
	p.both(1, 7, -3, 6, 1, 1, GOLD, METAL)
	p.both(2, 10, -4, 4, 2, 2, s.B, METAL)
	p.both(3, 9, -5, 2, 2, 1, s.C, NEON)
	p.both(1, 0, -7, 1, 1, 11, s.B, FLAT)
end

function Boots.titan(p, s)
	p.both(0, 0, -7, 8, 2, 12, dark(s.A, 0.4), METAL)
	p.both(0, 2, -8, 8, 2, 7, s.A, METAL)
	p.both(1, 4, -6, 6, 1, 4, light(s.A, 0.2), METAL)
	p.both(1, 4, -2, 6, 7, 7, s.A, METAL)
	p.both(0, 6, -3, 8, 1, 9, s.B, METAL)
	p.both(0, 11, -3, 8, 2, 9, s.B, METAL)
	p.both(2, 8, -4, 4, 6, 2, light(s.A, 0.2), METAL)
	p.both(3, 10, -5, 2, 2, 1, s.C, NEON)
	p.both(3, 14, -4, 2, 2, 1, GOLD, METAL)
	p.both(3, 2, -9, 2, 1, 1, GOLD, METAL)
end

function Boots.skybound(p, s)
	boot(p, s.A, s.A, GOLD, 6)
	p.both(1, 2, -8, 6, 1, 4, GOLD, METAL)
	p.both(1, 8, -3, 6, 2, 8, GOLD, METAL)
	p.both(3, 4, -3, 2, 3, 1, s.B, NEON)
	-- cánh nhỏ ở mắt cá
	for i, f in { { 4, 2 }, { 6, 4 }, { 8, 5 }, { 10, 5 }, { 12, 3 } } do
		p.both(7 + i // 2, f[1], 1, f[2], 2, 1, if i % 2 == 0 then rgb(206, 226, 250) else WHITE, FLAT)
	end
end

-- ===== Mặt nhẫn và mặt dây chuyền: tranh pixel phồng =====
-- a, b, c: ba màu bộ; l: sáng; d: tối; w: trắng; n: phát sáng; g: vàng
local CREST = {
	traveler = { "...cc...", "..cnnc..", ".annnna.", "aalnnlaa", "aaallaaa", ".aaaaaa.", "..daad..", "...dd..." },
	warden = { "....a....", "...ala...", "..alaaa..", ".alaaada.", "alaanaada", "aaannnaad", ".aaanaad.", "..daaad..", "....b....", "....b...." },
	sunking = { "....g....", "g...g...g", ".g.ggg.g.", "..gnnng..", "ggnnwnngg", "..gnnng..", ".g.ggg.g.", "g...g...g", "....g...." },
	frostlord = { "....w....", ".w..n..w.", "..n.n.n..", "...nln...", "wnnlwlnnw", "...nln...", "..n.n.n..", ".w..n..w.", "....w...." },
	inferno = { "....n....", "...nn....", "...nnn.n.", ".n.nnnnn.", "nnnnwnnnn", "nnnwwwnnn", "annwwwnna", ".aannnaa.", "..aaaaa.." },
	galaxy = { "....n....", "....n....", "...nnn...", "..anwna..", "nnnwwwnnn", "..anwna..", "...nnn...", "....n....", "....n...." },
	plague = { "..nnnnn..", ".nlllllnn", ".llllllln", ".lbblbbll", ".lbnlnbll", ".llllllll", "..llblll.", "..l.l.l..", "....n...." }, -- đầu lâu khói độc
	samurai = { "...c.c...", "..cccccc.", ".cclnlcc.", "cclnnnlcc", ".cnnwnnc.", "cclnnnlcc", ".cclnlcc.", "..cc.cc..", "...c.c..." }, -- hoa anh đào
	tempest = { "....nnnn.", "...nnnn..", "..nnnn...", ".nnnnnnn.", "...nnnn..", "...nnn...", "..nnn....", "..nn.....", "..n......" }, -- tia chớp
	seraph = { "g...g...g", ".g.ggg.g.", "..gwwwg..", ".gwnnnwg.", "ggwnwnwgg", ".gwnnnwg.", "..gwwwg..", ".g.ggg.g.", "g...g...g" }, -- mặt trời có mắt
	delver = { ".ggggggg.", "gg.....gg", "g.ccccc.g", ".cnnnnnc.", ".cnnwnnc.", ".cnnnnnc.", "g.ccccc.g", "gg.....gg", ".ggggggg." },
	titan = { "b.......b", "bb.aaa.bb", ".baaaaab.", ".alnalna.", ".aaaaaaa.", ".bdanadb.", "..addda..", "...aaa...", "....b...." },
	skybound = { "w.......w", "ww.....ww", "wlw.g.wlw", ".wlwgwlw.", "..wngnw..", "...gng...", "....g....", "....g...." },
}

local function inkOf(s)
	return {
		a = { s.A, Enum.Material.Metal }, b = { s.B, Enum.Material.Metal }, c = { s.C, Enum.Material.Metal }, l = { light(s.A, 0.45), Enum.Material.Metal }, d = { dark(s.A, 0.4), Enum.Material.Metal },
		w = { WHITE, Enum.Material.Neon }, n = { s.C, Enum.Material.Neon }, g = { GOLD, Enum.Material.Metal },
	}
end

local BAND = { -- màu đai nhẫn / dây: chính, phụ
	traveler = { LEATHER, GOLD }, warden = { WOOD, LEAF }, sunking = { GOLD, rgb(60, 84, 170) }, frostlord = { STEEL, rgb(130, 240, 255) }, inferno = { rgb(74, 48, 58), rgb(255, 150, 40) },
	galaxy = { rgb(104, 66, 210), rgb(120, 244, 255) }, delver = { rgb(150, 116, 66), GOLD }, titan = { STEEL, rgb(150, 44, 72) }, skybound = { WHITE, GOLD },
	plague = { rgb(84, 62, 104), rgb(176, 255, 96) }, samurai = { rgb(190, 44, 64), GOLD }, tempest = { rgb(200, 140, 82), rgb(255, 234, 96) }, seraph = { GOLD, rgb(130, 220, 255) },
}

local function drawRing(p, s, id: string)
	local main, trim = BAND[id][1], BAND[id][2]
	hoop(p, 0, 6, 4.6, 6.6, -2, 4, function(i, j)
		return if i + j > 4 then light(main, 0.28) elseif i + j < -6 then dark(main, 0.28) else main
	end)
	hoop(p, 0, 6, 5.6, 6.6, -3, 6, function(i, j)
		return if (i + j) % 4 == 0 then trim else dark(main, 0.18)
	end)
	local rows = CREST[id]
	local w = #rows[1]
	p.box(-3, 11, -3, 6, 2, 6, trim, METAL)
	p.relief(rows, inkOf(s), -(w // 2), 12, -1, 2)
end

local function drawNeck(p, s, id: string)
	local main, trim = BAND[id][1], BAND[id][2]
	local rows = CREST[id]
	local w, h = #rows[1], #rows
	local n = 26
	for i = 0, n - 1 do -- mắt xích, hở ở đáy cho mặt dây
		local a = (i + 0.5) / n * math.pi * 2 - math.pi / 2
		local x, y = math.cos(a) * 7.6, math.sin(a) * 8.6
		p.box(math.floor(x), math.floor(y) + h + 9, -1, 2, 2, if i % 2 == 0 then 2 else 1, if i % 2 == 0 then main else trim, METAL)
	end
	-- hạt hai bên mặt dây
	p.both(5, h + 2, -2, 2, 2, 3, s.C, NEON)
	p.box(-1, h - 1, -1, 2, 2, 2, trim, METAL)
	p.relief(rows, inkOf(s), -(w // 2), 0, -1, 2)
end

-- ===== Cánh =====
-- hàng trên cùng trước; cột đầu sát lưng. a: lông, l: sáng, d: tối, g: phát sáng, b: khung, h: viền
local WING = {
	feather = { -- lông vũ nhiều tầng
		"..........llll..", "......llllllllll", "...lllllllaaaalg", ".lllllaaaaaaaalg", "llaaaaaaaaaaaag.", "laaaaaaaaaaadag.", "aaaaaaaaadaadg..", "aaaaaadaadaag...", ".aaadaadaadg....", "..aadaadaag.....", "...adaadag......", "....daaag.......", ".....aag........", "......g.........",
	},
	leaf = {
		"...........lll..", ".........llaaa..", "...lll.llaaaaad.", ".llaaallaaaaad..", "llaaaaabbaaadd..", "aaaaabbbaaadgg..", "bbbbbbbbaaaaal..", "bbbbbaaabbaaaal.", ".aaaaaaaabbaaad.", "..aaaadbbbaadd..", "...aadd.bbaal...", "....d..aabbal...", ".......aaaabd...", "........addd....",
	},
	scarab = {
		"....hhhhhhhh....", "..hhaaaaaaaahh..", ".haaaaaaaaaaahh.", "hhhhhhhhhhhhhhhh", "bbbbbbbbbbbbbbbg", "hhhhhhhhhhhhhhg.", "aaaaaaaaaaaaaag.", "hhhhhhhhhhhhhg..", ".bbbbbbbbbbbbg..", ".hhhhhhhhhhhg...", "..aaaaaaaaag....", "...hhhhhhhg.....", ".....gggg.......",
	},
	ice = {
		"............l...", "...........ll...", ".l........lla...", ".ll..l...laaa..l", ".laa.ll..laaa.ll", "laaa.laalaaadlaa", "aaaaaaaaaaaadlaa", "aaaaaaaaaaaadlaa", ".aaaaaaaaaadaad.", "..daaagaaaadaa..", "...daggaaaadd...", "....dggaaaad....", ".....dg.ddd.....", ".......g........",
	},
	demon = {
		"...b.........b..", "...bb.......bb..", "..bbbbbbbbbbbb..", ".bbaaabaaabaabb.", "bbaaaabaaabaaab.", "baaaabaaaabaaab.", "baaaabgaaabgaabb", "baaaabgaaabgaaab", ".aaaabgaaa.bgaab", ".aaa.bbaaa..bgab", "..a...baa....bab", ".......b.....bb.", "..............b.",
	},
	star = {
		"..........ggg...", ".......gggaaag..", ".....ggaaaaaag..", "...ggaaaalaaag..", ".ggaawaaaaaag...", "gaaaaaaaaaag....", "gaaaaaaadgg.....", ".gaaaaddgg......", "..gaaaaagg......", ".gaaaaawaaag....", ".gaaaaaaaag.....", "..gaaaaaag......", "...gaaagg.......", "....ggg.........",
	},
	rag = { -- cánh quạ xơ xác
		"b.........bb....", "bbb.....bbaab...", "babbbbbbaaaaab..", "baaaabaaaaabaab.", "baaaabaaaaabaaab", "gaadaabaaaabaaab", ".aadaabaaaaabaag", ".aa.aabgaaaabaa.", "..a.aa.ggaa.baa.", "..g.a...ga..bag.", "....g...g...ba..", "............g...",
	},
	banner = { -- hai lá cờ hiệu có hoa
		"bbbbbbbbbbbbbbb.", "b.hhhhhhhhhhhh..", "b.aaaaaaaaaaah..", "b.aaaagggaaaah..", "bbaaagglggaaah..", "bbaaaglwlgaaah..", "b.aaagglggaaah..", "b.aaaagggaaaah..", "b.aaaaaaaaaaah..", "b.adaaaaaaadah..", "..aadaaaaadaah..", "...aadaaadaah...", "....aadadaah....", ".....aaadah.....",
	},
	bolt = { -- lông vũ sấm sét gãy khúc
		"............ggg.", ".........gggllg.", "......ggglllag..", "...bbblllaaag...", "bbbaaaaaaagggggg", "bbaaaaaaaalllag.", ".baaaaaaaaaag...", ".bbaaaaaggggg...", "..baaaaalllag...", "..bbaaaaaag.....", "...baagggg......", "...bbaalag......", "....baag........", "....bgg.........",
	},
	seraph = { -- ba đôi cánh xếp tầng
		"........llllllll", "....lllllllllla.", "..lllllaaaaaag..", "hhllaaaaaaag....", "hhhaaagg........", "hhllllllllllll..", "hhlllaaaaaaaag..", "hhlaaaaaaaag....", "hhhaaaagg.......", "hhlllllllll.....", ".hhlaaaaaag.....", "..hhaaaag.......", "...hhag.........", "....hg..........",
	},
	gear = { -- cánh máy của thợ mỏ
		"..bb........hh..", ".bhhb.....hhaah.", ".bhhbbhhhhaaaah.", "..bbhaaaaaaaahh.", "..hhaaaaahhhhbb.", "bbhhhhhhhhbbbb..", "bgbbaaaaabbb....", "bbbhaaahbb......", "..bbhaaahhh.....", "...bbhhaaah.....", ".....bbhhaah....", ".......bbhaah...", ".........bbhh...", "...........bb...",
	},
	blade = {
		"..............l.", "............lla.", "..........llaa..", "bb......llaaa..l", "bbb...llaaaa.lla", "bgbbllaaaa.llaa.", "bgbbaaaa.llaaa..", "bbbbbb.llaaa....", ".bgbbllaaa.ll...", ".bbbbaaa.llaa...", "..bbb..llaaa....", "......baaa......", ".......aa.......",
	},
	angel = {
		"..........llll..", ".......lllllllll", ".....lllllllllll", "...llllllllaallg", "..llllllaaaaalg.", ".lllllaaaallldg.", "hlllaaaalllllg..", "hhlaaalllllldg..", "hhhaalllllllg...", ".hhalllllaadg...", "..hhlllaaag.....", "...hhllaag......", "....hhlag.......", ".....hhg........", "......g.........",
	},
}
local KIND = { traveler = "feather", warden = "leaf", sunking = "scarab", frostlord = "ice", inferno = "demon", galaxy = "star", delver = "gear", titan = "blade", skybound = "angel", plague = "rag", samurai = "banner", tempest = "bolt", seraph = "seraph" }

--[[
	Đôi cánh sau lưng. y, z: chân cánh (ô). kind: mã bộ trang bị hoặc tên trong WING; bỏ trống là cánh lông vũ.
	Khớp WingL, WingR để Motion vỗ cánh.
]]
function Armory.wings(pen, y: number, z: number, a: Color3, glow: Color3, kind: string?, b: Color3?)
	local rows = WING[KIND[kind or ""] or kind or "feather"] or WING.feather
	local frame = b or dark(a, 0.45)
	local ink = {
		a = { a }, l = { light(a, 0.4) }, d = { dark(a, 0.24) }, w = { WHITE, Enum.Material.Neon }, g = { glow, Enum.Material.Neon },
		b = { frame, nil, 2 }, h = { if kind == "delver" or kind == "skybound" or kind == "samurai" or kind == "seraph" then GOLD else light(a, 0.24), Enum.Material.Metal },
	}
	for _, side in { -1, 1 } do
		pen.sprite(rows, ink, 1, y, z, {
			Flip = side < 0, Shift = function(c)
				return c // 4
			end, Joint = if side < 0 then "WingL" else "WingR", Pivot = V(side, y + #rows // 2, z),
		})
	end
end

local function drawBack(p, s, id: string)
	-- khoá giữa lưng gắn ngọc
	p.box(-2, 4, 0, 4, 9, 2, s.B, METAL)
	p.both(1, 11, 0, 3, 2, 1, s.B, METAL)
	p.box(-2, 6, -1, 4, 5, 1, BAND[id][2], METAL)
	p.box(-1, 7, -2, 2, 3, 1, s.C, NEON)
	Armory.wings(p, 1, 1, s.A, s.C, id, s.B)
end

local SLOT = { Head = Head, Body = Body, Boots = Boots }
function Armory.draw(r, set, slot: string)
	local id = set.Id
	local lift = if slot == "Head" then 6 elseif slot == "Body" then 8 else 1
	local p = Pen.new(r, V(0, lift, 0), nil, Armory.PX)
	if slot == "Ring" then
		drawRing(p, set, id)
	elseif slot == "Neck" then
		drawNeck(p, set, id)
	elseif slot == "Back" then
		drawBack(p, set, id)
	else
		SLOT[slot][id](p, set)
	end
end

return Armory
