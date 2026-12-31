-- Thuyền của người chơi: y = 0 là mặt nước, mũi hướng -Z. Dùng chung cho thế giới và thẻ trong cửa hàng.
local Boats = require(script.Parent.Parent.Config.Boats)
local Pen = require(script.Parent.Pen)
local Rig = require(script.Parent.Rig)

local rgb = Color3.fromRGB
local V, CF = Vector3.new, CFrame.new
local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
local GOLD, CREAM, WOOD = rgb(255, 206, 96), rgb(255, 248, 230), rgb(176, 122, 74)
local PIXEL = 0.5
local BoatModels = {}

-- Ghế: { x, y mặt ghế, z }. Ghế đầu là chỗ người lái, luôn ở phía đuôi.
local SEATS: { [string]: { Vector3 } } = {
	raft = { V(0, 1.6, 3.6), V(0, 1.6, -2.6) },
	skiff = { V(0, 1.7, 5.4), V(-1.7, 1.7, -1), V(1.7, 1.7, -1) },
	sloop = { V(0, 3.3, 7.6), V(-2.2, 1.8, 2), V(2.2, 1.8, 2), V(0, 1.8, -5.4) },
	longboat = { V(0, 1.9, 10), V(-2.2, 1.9, 4), V(2.2, 1.9, 4), V(-2.2, 1.9, -4.4), V(2.2, 1.9, -4.4), V(0, 1.9, -8.4) },
	phoenix = { V(0, 4.9, 10.6), V(-2.8, 2.1, 3.4), V(2.8, 2.1, 3.4), V(-2.8, 2.1, -4.6), V(2.8, 2.1, -4.6), V(0, 2.1, -8.6) },
}
BoatModels.Seats = SEATS

local function brush(r)
	-- hộp tính từ góc nhỏ nhất, đơn vị stud, toạ độ là bội của 0.5
	local function box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: Enum.Material?)
		r:add({ Size = V(w, h, d), CF = CF(x + w / 2, y + h / 2, z + d / 2), Color = color, Material = material, Flat = material == NEON })
	end
	local function both(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: Enum.Material?)
		box(x, y, z, w, h, d, color, material)
		box(-x - w, y, z, w, h, d, color, material)
	end
	return box, both
end

-- Thân thuyền dài l, rộng w, sàn cao deck, mũi vuốt nhọn từng nấc
local function hull(box, both, l: number, w: number, deck: number, color: Color3, trim: Color3, floor: Color3)
	local deep, h, z = Pen.dark(color, 0.32), w / 2, -l / 2
	box(-h + 1.5, -2.5, z + 4, w - 3, 1.5, l - 5.5, deep)
	box(-h + 0.5, -1, z + 3, w - 1, 1.5, l - 3.5, deep)
	box(-h + 0.5, 0.5, z + 3.5, w - 1, deck - 0.5, l - 4, floor)
	both(h - 1, 0.5, z + 3.5, 1, deck + 1, l - 3.5, color)
	both(h - 1, deck + 1.5, z + 3.5, 1, 0.5, l - 3.5, trim)
	-- đuôi
	box(-h + 1, 0.5, l / 2 - 1, w - 2, deck + 1, 1, color)
	box(-h + 1, deck + 1.5, l / 2 - 1, w - 2, 0.5, 1, trim)
	-- mũi: ba nấc hẹp và cao dần
	local steps = { { h - 1, 2.5 }, { h - 2, 1.5 }, { math.max(0.5, h - 3.5), 0.5 } }
	for i, s in steps do
		local half, back = s[1], z + s[2]
		box(-half, -1.5 + i * 0.5, back, half * 2, deck + 2 - i * 0.25 // 0.5 * 0.5, 1.5, color)
		box(-half, deck + 1 + i * 0.5, back, half * 2, 0.5, 1.5, trim)
	end
end

-- Cánh buồm vuông căng gió, sọc tuỳ chọn
local function sail(box, z: number, y: number, w: number, h: number, color: Color3, stripe: Color3?)
	local h2 = h / 2
	box(-w / 2, y + h - 0.5, z - 0.5, w, 0.5, 1, WOOD)
	box(-w / 2, y - 0.5, z - 0.5, w, 0.5, 1, WOOD)
	box(-w / 2, y + h - 0.5 - h2 / 2 // 0.5 * 0.5, z - 1, w, h2 / 2 // 0.5 * 0.5, 0.5, color)
	box(-w / 2, y + 1, z - 1.5, w, h - 1.5 - h2 / 2 // 0.5 * 0.5, 0.5, color)
	box(-w / 2, y, z - 1, w, 1, 0.5, color)
	if stripe then
		for x = -w / 2 + 1, w / 2 - 1.5, 3 do
			box(x, y + 1, z - 2, 1, h - 1.5 - h2 / 2 // 0.5 * 0.5, 0.5, stripe)
		end
	end
end

local function bench(box, x: number, y: number, z: number, color: Color3)
	box(x - 1.5, y - 1, z - 1, 3, 0.5, 2, color)
	box(x - 1, y - 1.5, z - 0.5, 2, 0.5, 1, Pen.dark(color, 0.25))
end

-- Bánh lái đứng trước mặt người lái
local function wheel(box, y: number, z: number)
	box(-0.5, y, z, 1, 1.5, 0.5, WOOD)
	box(-1, y + 1.5, z - 0.5, 2, 0.5, 0.5, GOLD)
	box(-1, y + 3, z - 0.5, 2, 0.5, 0.5, GOLD)
	box(-1.5, y + 2, z - 0.5, 0.5, 1, 0.5, GOLD)
	box(1, y + 2, z - 0.5, 0.5, 1, 0.5, GOLD)
	box(-0.5, y + 2, z - 0.5, 1, 1, 0.5, WOOD)
end

local DRAW: { [string]: (any, any) -> () } = {}

function DRAW.raft(box, both)
	local bark, pale, rope = rgb(150, 104, 66), rgb(198, 150, 98), rgb(236, 214, 160)
	for i = 0, 4 do
		local x = -4 + i * 1.6 // 0.5 * 0.5
		local long = if i % 2 == 0 then 11.5 else 10.5
		box(x, -1, -long / 2 // 0.5 * 0.5, 1.5, 1.5, long, if i % 2 == 0 then bark else pale)
		box(x + 0.5, -0.5, -long / 2 // 0.5 * 0.5 - 0.5, 0.5, 0.5, long + 1, Pen.light(pale, 0.3))
	end
	for _, z in { -4, 3.5 } do
		box(-4, 0.5, z, 8, 0.5, 1, Pen.dark(bark, 0.15))
		both(1.5, 0.5, z - 0.5, 0.5, 1, 2, rope)
	end
	box(-0.5, 0.5, -0.5, 1, 11, 1, bark)
	sail(box, -0.5, 4.5, 6, 5.5, CREAM)
	-- miếng vá
	box(-2, 6, -2.5, 1.5, 1.5, 0.5, rgb(236, 110, 96))
	box(0.5, 7.5, -2.5, 1.5, 1, 0.5, rgb(96, 180, 230))
	box(-0.5, 11.5, -0.5, 1, 0.5, 1, GOLD)
	box(0.5, 10, 0, 2.5, 1.5, 0.5, rgb(236, 82, 84))
	-- thùng gỗ và ghế
	box(1.5, 0.5, 1, 2, 2, 1.5, rgb(206, 148, 90))
	box(1.5, 1, 1, 2, 0.5, 1.5, rgb(120, 84, 58))
	box(-1.5, 0.5, 3, 3, 0.5, 1.5, pale)
	box(-1.5, 0.5, -3.5, 3, 0.5, 1.5, pale)
end

function DRAW.skiff(box, both)
	local blue, floor = rgb(64, 150, 220), rgb(214, 170, 116)
	hull(box, both, 17, 8, 1, blue, CREAM, floor)
	box(-0.5, 1, -3.5, 1, 14, 1, WOOD)
	sail(box, -3.5, 4.5, 8, 9, CREAM, rgb(96, 190, 240))
	box(-0.5, 15, -3.5, 1, 0.5, 1, GOLD)
	box(0.5, 13.5, -3, 3, 1.5, 0.5, blue)
	for _, x in { -1.75, 1.75 } do
		bench(box, x // 0.5 * 0.5, 2, -1, WOOD)
	end
	bench(box, 0, 2, 5.5, WOOD)
	-- cần lái và phao cứu sinh
	box(-0.5, 1.5, 7, 1, 2, 0.5, WOOD)
	both(4, 0.5, 2, 0.5, 1.5, 1.5, rgb(255, 98, 92))
	both(4, 1, 2.5, 0.5, 0.5, 0.5, CREAM)
end

function DRAW.sloop(box, both)
	local green, floor = rgb(48, 140, 104), rgb(206, 160, 106)
	hull(box, both, 21, 9, 1, green, GOLD, floor)
	-- khoang lái cao ở đuôi
	box(-3.5, 1, 5.5, 7, 1.5, 4, rgb(150, 100, 62))
	box(-3.5, 2.5, 5.5, 7, 0.5, 4, floor)
	box(-1, 1, 5, 2, 1.5, 0.5, rgb(255, 222, 130), NEON)
	wheel(box, 3, 6)
	-- cột buồm chính và buồm mũi
	box(-0.5, 1, -1.5, 1, 16, 1, WOOD)
	sail(box, -1.5, 5, 10, 10.5, rgb(236, 255, 240), green)
	box(-0.5, 17, -1.5, 1, 0.5, 1, GOLD)
	box(0.5, 15.5, -1, 3.5, 1.5, 0.5, rgb(255, 206, 96))
	box(-0.5, 2.5, -13, 1, 0.5, 4, WOOD)
	for i = 0, 5 do
		box(-0.5, 4 + i * 1.5, -8.5 + i * 0.5, 0.5, 1.5, 5 - i, rgb(210, 246, 224))
	end
	bench(box, -2, 2, 2, WOOD)
	bench(box, 2, 2, 2, WOOD)
	bench(box, 0, 2, -5.5, WOOD)
	-- lá ngọc phát sáng hai bên mạn
	for _, z in { -4, 0, 4 } do
		both(4.5, 1, z, 0.5, 1, 1, rgb(130, 255, 196), NEON)
	end
	both(3.5, 3, 9, 0.5, 2, 0.5, WOOD)
	both(3, 5, 8.5, 1.5, 1.5, 1.5, rgb(255, 226, 150), NEON)
end

function DRAW.longboat(box, both)
	local plum, floor, scale = rgb(104, 66, 168), rgb(190, 146, 104), rgb(158, 112, 236)
	hull(box, both, 27, 9, 1, plum, rgb(230, 206, 255), floor)
	-- cổ và đầu rồng ở mũi
	for i = 0, 4 do
		box(-1, 2 + i, -14 - (if i < 3 then i * 0.5 else 1), 2, 1, 2.5 - i * 0.25 // 0.5 * 0.5, scale)
	end
	box(-1.5, 7, -17, 3, 2.5, 4.5, scale)
	box(-1, 7, -18.5, 2, 1.5, 1.5, Pen.light(scale, 0.2))
	box(-1, 6, -17.5, 2, 0.5, 3, Pen.dark(scale, 0.2))
	both(1.5, 8, -16.5, 0.5, 1, 1, rgb(255, 236, 120), NEON)
	both(1, 9.5, -13.5, 0.5, 2, 1, GOLD)
	both(1, 11, -12.5, 0.5, 0.5, 1.5, GOLD)
	-- đuôi rồng cuộn
	for i = 0, 3 do
		box(-0.5, 2 + i * 1.5, 12.5 + i * 0.5, 1, 1.5, 1.5, scale)
	end
	box(-0.5, 8, 13, 1, 1, 2.5, rgb(230, 206, 255))
	-- buồm sọc
	box(-0.5, 1, -0.5, 1, 16.5, 1, WOOD)
	sail(box, -0.5, 5, 13, 11, CREAM, scale)
	box(-0.5, 17.5, -0.5, 1, 0.5, 1, GOLD)
	-- khiên tròn dọc mạn
	for i, z in { -8, -4.5, -1, 2.5, 6 } do
		local c = if i % 2 == 0 then GOLD else rgb(236, 92, 112)
		both(4.5, 0.5, z, 0.5, 2, 1, c)
		both(4.5, 1, z - 0.5, 0.5, 1, 2, c)
		both(5, 1, z, 0.5, 1, 1, CREAM, METAL)
	end
	for _, p in { V(0, 2, 10), V(-2, 2, 4), V(2, 2, 4), V(-2, 2, -4.5), V(2, 2, -4.5), V(0, 2, -8.5) } do
		bench(box, p.X, p.Y, p.Z, WOOD)
	end
end

function DRAW.phoenix(box, both)
	local red, floor, flame, amber = rgb(150, 40, 52), rgb(196, 138, 92), rgb(255, 118, 48), rgb(255, 196, 70)
	hull(box, both, 30, 11, 1.5, red, GOLD, floor)
	-- đầu phượng ở mũi
	box(-1, 3.5, -16.5, 2, 2, 3, flame)
	box(-1.5, 5.5, -17, 3, 2.5, 3, flame)
	box(-0.5, 6, -18.5, 1, 1, 1.5, GOLD)
	both(1.5, 6.5, -16.5, 0.5, 0.5, 0.5, rgb(255, 255, 220), NEON)
	box(-0.5, 8, -16, 1, 2, 1, amber, NEON)
	box(-0.5, 8, -14.5, 1, 1.5, 1, amber, NEON)
	-- cánh lửa xoè hai mạn
	for i = 0, 3 do
		both(5.5, 1 + i * 0.5, -10 + i * 3, 0.5 + (3 - i) * 0.5, 1, 2.5, if i % 2 == 0 then flame else amber)
	end
	-- lầu lái
	box(-4.5, 1.5, 7.5, 9, 2.5, 6.5, rgb(118, 34, 48))
	box(-5, 4, 7, 10, 0.5, 7, GOLD)
	both(1.5, 2, 7, 1.5, 1.5, 0.5, rgb(255, 226, 140), NEON)
	box(-1, 1.5, 7, 2, 2.5, 0.5, rgb(76, 26, 40))
	wheel(box, 4.5, 8.5)
	both(4.5, 4.5, 7.5, 0.5, 1.5, 6, red)
	box(-4.5, 4.5, 13.5, 9, 1.5, 0.5, red)
	both(4, 6, 13, 1, 1, 1, GOLD)
	both(4, 7, 13, 1, 1.5, 1, amber, NEON)
	-- hai cột buồm, buồm lửa
	box(-0.5, 1.5, 0.5, 1, 16.5, 1, rgb(110, 72, 56))
	sail(box, 0.5, 5.5, 14, 11, rgb(255, 232, 200), flame)
	box(-0.5, 1.5, -7, 1, 12, 1, rgb(110, 72, 56))
	sail(box, -7, 5, 9, 7.5, amber, flame)
	box(-0.5, 18, 0.5, 1, 0.5, 1, GOLD)
	box(0.5, 16.5, 1, 4, 1.5, 0.5, flame, NEON)
	for _, p in { V(-3, 2.5, 3.5), V(3, 2.5, 3.5), V(-3, 2.5, -4.5), V(3, 2.5, -4.5), V(0, 2.5, -8.5) } do
		bench(box, p.X, p.Y, p.Z, rgb(150, 100, 70))
	end
end

function BoatModels.rig(id: string, scale: number?)
	local r = Rig.new(Boats.ById[id].Name, scale)
	DRAW[id](brush(r))
	return r:build(PIXEL, "boat/" .. id)
end

return BoatModels
