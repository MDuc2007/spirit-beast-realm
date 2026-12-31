--[[
	Hầm mỏ: mỗi đảo có một cửa hầm (Caves.mouth) dẫn xuống một hang chung cho mọi người (Caves.build).
	Hang nằm ở góc trời riêng như cõi AFK, Y trên 280 nên mọi chỗ hỏi "đang đứng trên đảo nào" đều bỏ qua. Vị trí: Gather.Cave.
	Tảng đá đào được không dựng ở đây: GatherService đặt vào các chỗ trong Spots.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Gather = require(Shared.Config.Gather)
local Zones = require(Shared.Config.Zones)
local Build = require(script.Parent.Build)
local Pen = require(script.Parent.Pen)

local part = Build.part
local put, limb, lit, dim = Pen.put, Pen.limb, Pen.lit, Pen.dim
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB
local sin, cos, pi = math.sin, math.cos, math.pi

local Caves = {}
local WOOD, DARK_WOOD, STEEL = rgb(138, 92, 56), rgb(96, 62, 42), rgb(150, 156, 176)
local LAMP = rgb(255, 206, 120)
local GLOW = { Material = M.Neon, Collide = false, Shadow = false }
local SOFT = { Collide = false }

-- Đá, nền và màu tinh thể của từng vùng
local LOOK = {
	meadow = { Rock = rgb(146, 140, 136), Floor = rgb(122, 104, 86), Mat = M.Rock, Gem = { rgb(255, 196, 70), rgb(120, 226, 130) } },
	forest = { Rock = rgb(104, 118, 104), Floor = rgb(88, 92, 74), Mat = M.Slate, Gem = { rgb(104, 240, 150), rgb(196, 255, 96) } },
	desert = { Rock = rgb(206, 154, 104), Floor = rgb(196, 152, 102), Mat = M.Sandstone, Gem = { rgb(255, 210, 84), rgb(255, 104, 104) } },
	snow = { Rock = rgb(128, 148, 180), Floor = rgb(150, 172, 204), Mat = M.Slate, Gem = { rgb(120, 214, 255), rgb(96, 140, 255) } },
	volcano = { Rock = rgb(86, 72, 80), Floor = rgb(72, 58, 64), Mat = M.Basalt, Gem = { rgb(255, 128, 48), rgb(255, 64, 72) } },
	crystal = { Rock = rgb(108, 88, 154), Floor = rgb(88, 74, 132), Mat = M.Slate, Gem = { rgb(202, 124, 255), rgb(120, 240, 255) } },
	swamp = { Rock = rgb(86, 98, 92), Floor = rgb(74, 76, 62), Mat = M.Slate, Gem = { rgb(108, 255, 196), rgb(176, 112, 255) } },
	sakura = { Rock = rgb(152, 130, 140), Floor = rgb(136, 112, 112), Mat = M.Rock, Gem = { rgb(255, 146, 196), rgb(255, 112, 96) } },
	thunder = { Rock = rgb(92, 104, 134), Floor = rgb(78, 86, 112), Mat = M.Slate, Gem = { rgb(255, 224, 88), rgb(112, 200, 255) } },
	sky = { Rock = rgb(222, 220, 226), Floor = rgb(206, 200, 194), Mat = M.Limestone, Gem = { rgb(255, 220, 116), rgb(168, 224, 255) } },
}

-- Chùm tinh thể sáng mọc từ một điểm
local function cluster(m, at: CFrame, color: Color3, size: number, lamp: boolean?)
	local pen = { M = m, CF = at, S = size }
	for i, s in { { 0, 0, 5.4, 1.3, 0.06 }, { 1.2, 0.5, 3.6, 1, 0.42 }, { -1, 0.7, 3, 0.9, -0.46 } } do
		put(pen, s[1], s[3] / 2 - 0.5, s[2], s[4], s[3], s[4], if i == 1 then lit(color, 0.25) else color, GLOW, i * 1.1, 0, -s[5])
	end
	if lamp then
		local heart = part(m, V(1, 1, 1), at * CF(0, 4 * size, 0), color, { Transparency = 1, Collide = false, Shadow = false })
		Build.light(heart, color, 34, 1.7)
	end
end

-- Cột gỗ treo đèn; tay đèn quay về -Z
local function lantern(m, at: CFrame)
	local pen = { M = m, CF = at, S = 1 }
	put(pen, 0, 4, 0, 0.9, 9, 0.9, WOOD, { Material = M.Wood })
	put(pen, 0, 8, -1.4, 0.6, 0.6, 3.6, DARK_WOOD, { Material = M.Wood, Collide = false })
	local glass = put(pen, 0, 6.5, -2.7, 1.3, 1.7, 1.3, LAMP, GLOW)
	put(pen, 0, 7.5, -2.7, 1.7, 0.4, 1.7, DARK_WOOD, SOFT)
	Build.light(glass, LAMP, 36, 1.9)
end

-- Khung gỗ chống hầm, rộng w, cao h, nhìn về -Z
local function frame(m, at: CFrame, w: number, h: number)
	local pen = { M = m, CF = at, S = 1 }
	for _, s in { -1, 1 } do
		put(pen, s * w / 2, h / 2, 0, 1.5, h, 1.5, WOOD, { Material = M.Wood }, 0, 0, s * 0.05)
		limb(pen, V(s * w / 2, h * 0.68, 0), V(s * w * 0.24, h, 0), 0.8, DARK_WOOD, { Material = M.Wood, Collide = false })
	end
	put(pen, 0, h + 0.5, 0, w + 4, 1.6, 1.8, lit(WOOD, 0.08), { Material = M.Wood }, 0.02)
end

local function rails(m, at: CFrame, from: number, to: number)
	local long = to - from
	for _, x in { -1.6, 1.6 } do
		part(m, V(0.4, 0.4, long), at * CF(x, 0.45, (from + to) / 2), STEEL, { Material = M.Metal, Collide = false })
	end
	for i = 0, math.floor(long / 4) do
		part(m, V(5, 0.35, 1.1), at * CF(0, 0.15, from + 1 + i * 4) * A(0, (i % 3 - 1) * 0.06, 0), DARK_WOOD, { Material = M.Wood, Collide = false })
	end
end

local function cart(m, at: CFrame, load: Color3)
	local pen = { M = m, CF = at, S = 1 }
	put(pen, 0, 2.3, 0, 4, 2.4, 5, rgb(112, 104, 122), { Material = M.Metal })
	put(pen, 0, 3.6, 0, 4.6, 0.5, 5.6, rgb(148, 142, 160), { Material = M.Metal })
	put(pen, -0.7, 4, -0.9, 2, 1.7, 2, load, SOFT, 0.5, 0.4)
	put(pen, 0.9, 3.9, 0.9, 1.9, 1.6, 1.9, lit(load, 0.2), SOFT, 1.1, 0.3)
	for _, x in { -1.8, 1.8 } do
		for _, z in { -1.5, 1.5 } do
			put(pen, x, 0.9, z, 0.5, 1.4, 1.4, rgb(62, 58, 74), SOFT)
		end
	end
end

-- Cửa hầm: đống đá có khung gỗ, miệng quay về -Z của cf (cf nằm trên mặt đất). Trả về khối gắn nút bấm
function Caves.mouth(parent: Instance, cf: CFrame, zone): BasePart
	local look = LOOK[zone.Id]
	local m = Build.model(parent, "MineMouth")
	local pen = { M = m, CF = cf, S = 1 }
	local stone = { Material = look.Mat }
	-- thân đồi đá
	for i, b in {
		{ 0, 6, 9, 21, 15, 15, 0.12 }, { -8.6, 4, 4.4, 10, 11, 12, 0.5 }, { 8.8, 4.4, 4.8, 10, 12, 12, -0.42 }, { -3, 12.4, 8, 13, 6, 11, -0.35 }, { 4.6, 13.6, 9.6, 10, 5, 9, 0.5 },
		{ -11.6, 1.6, -1.2, 5.6, 5, 6, 0.9 }, { 11.8, 1.8, -0.8, 5.4, 5.6, 5.4, 0.2 }, { 0, 4, 16.6, 15, 10, 7, -0.2 },
	} do
		put(pen, b[1], b[2] - 0.6, b[3], b[4], b[5], b[6], if i % 3 == 0 then lit(look.Rock, 0.1) elseif i % 2 == 0 then dim(look.Rock, 0.1) else look.Rock, stone, b[7], 0, (i % 3 - 1) * 0.05)
	end
	-- miệng hầm tối, có quầng đèn hắt ra
	put(pen, 0, 4.4, 0.4, 9, 10, 3, rgb(18, 12, 26), { Material = M.SmoothPlastic, Collide = false, Shadow = false })
	put(pen, 0, 3.4, -1.05, 6.4, 7, 0.3, rgb(66, 40, 34), { Material = M.SmoothPlastic, Transparency = 0.35, Collide = false, Shadow = false })
	frame(m, cf * CF(0, -0.4, -2.2), 9, 9.4)
	for _, x in { -6.6, 6.6 } do
		local glass = put(pen, x, 7, -3.4, 1.2, 1.6, 1.2, LAMP, GLOW)
		put(pen, x, 8, -3.4, 1.6, 0.4, 1.6, DARK_WOOD, SOFT)
		if x > 0 then
			Build.light(glass, LAMP, 30, 1.6)
		end
	end
	rails(m, cf * CF(0, -0.3, 0), -13, -1)
	cart(m, cf * CF(0, -0.3, -9.5), Color3.fromRGB(110, 104, 120))
	cluster(m, cf * CF(-9.4, 0, -4.6) * A(0, 0.4, 0), look.Gem[1], 0.62)
	cluster(m, cf * CF(9.6, 0, -4.2) * A(0, 1.4, 0), look.Gem[2], 0.5)
	local anchor = part(m, V(7, 6, 2), cf * CF(0, 4, -2.4), zone.Color, { Transparency = 1, Collide = false, Shadow = false, Name = "Door" })
	Build.label(anchor, zone.Name:match("%S+$") .. " Mine", "Rocks, ore and rare gems", LAMP, 9, 150)
	return anchor
end

-- Một hang. Tâm nền ở Gather.caveCenter, cửa ra ở phía +Z. Trả về { Entry = CFrame chỗ đứng khi vào, Exit = khối gắn nút, Spots = các chỗ mọc đá }
local function chamber(parent: Instance, zone)
	local look = LOOK[zone.Id]
	local m = Build.model(parent, "Cave_" .. zone.Id)
	local rng = Random.new(700 + zone.Index)
	local at = CF(Gather.caveCenter(zone.Id))
	local R = Gather.Cave.Radius
	local stone = { Material = look.Mat }
	local rock = look.Rock:Lerp(rgb(40, 32, 60), 0.18)

	part(m, V(R * 2 + 16, 6, R * 2 + 16), at * CF(0, -3, 0), look.Floor, { Material = look.Mat, Name = "Floor" })
	part(m, V(R * 2 + 30, 5, R * 2 + 30), at * CF(0, 41, 0), dim(rock, 0.45), stone)
	-- vách: hai lớp tảng lớn nghiêng vào trong; chừa cửa ở +Z
	local n = 22
	for i = 0, n - 1 do
		local a = i / n * 2 * pi
		local door = i == 0
		local wide = 2 * pi * R / n + 5
		local turn = at * A(0, a, 0)
		if not door then
			part(m, V(wide, 24, 9), turn * CF(0, 10, R + 3 + rng:NextNumber() * 2) * A(-0.1, (rng:NextNumber() - 0.5) * 0.3, 0), if i % 3 == 0 then lit(rock, 0.07) else dim(rock, (i % 2) * 0.1), stone)
			if i % 2 == 0 then
				part(m, V(wide * 0.62, 6 + rng:NextNumber() * 5, 6), turn * CF(rng:NextNumber() * 5 - 2.5, 2, R - 1.5) * A(-0.2, rng:NextNumber() * 1.4 - 0.7, 0.1), lit(rock, 0.12), stone)
			end
		end
		part(m, V(wide + 3, 20, 10), turn * CF(0, 31, R - 1) * A(-0.46, 0, 0), dim(rock, 0.2 + (i % 2) * 0.08), stone)
	end
	-- nhũ đá và cột đá giữa hang
	for i = 1, 12 do
		local a, r, h = i * 2.4, 12 + (i % 4) * 11, 7 + rng:NextNumber() * 9
		part(m, V(3.4, h, 3.4), at * CF(cos(a) * r, 39 - h / 2, sin(a) * r) * A(0, i, 0), dim(rock, 0.24), { Material = look.Mat, Collide = false })
		part(m, V(1.7, h * 0.6, 1.7), at * CF(cos(a) * r, 39 - h * 1.15, sin(a) * r) * A(0, i + 0.6, 0), dim(rock, 0.12), { Material = look.Mat, Collide = false })
	end
	for i, p in { { -20, -13, 1 }, { 19, -19, 0.85 }, { 23, 15, 0.7 } } do
		local base = at * CF(p[1], 0, p[2]) * A(0, i * 1.3, 0)
		part(m, V(9, 14, 8) * p[3], base * CF(0, 6 * p[3], 0) * A(0.05, 0, 0.06), rock, stone)
		part(m, V(7, 32, 6) * V(p[3], 1, p[3]), base * CF(0.6, 24, 0) * A(-0.03, 0.5, 0), dim(rock, 0.1), stone)
		part(m, V(6, 6, 6) * p[3], base * CF(5 * p[3], 1.6, 3 * p[3]) * A(0, 0.7, 0.2), lit(rock, 0.12), stone)
		cluster(m, base * CF(-5.4 * p[3], 0, 4 * p[3]), look.Gem[i % 2 + 1], 0.8, i ~= 3)
	end
	for i = 1, 7 do
		local a = 0.62 + i * 0.7
		cluster(m, at * CF(sin(a) * (R - 5.5), 0, cos(a) * (R - 5.5)) * A(0, a, 0), look.Gem[i % 2 + 1], 1 + (i % 3) * 0.25, i % 2 == 1)
	end
	-- đường ray từ cửa vào giữa hang
	rails(m, at, 2, R - 2)
	cart(m, at * CF(0, 0, 8) * A(0, 0.03, 0), look.Gem[1])
	for i, z in { 48, 28 } do
		frame(m, at * CF(0, 0, z), 14 + i, 13)
	end
	for _, p in { { -10, 40, -0.6 }, { 10, 24, 0.7 }, { -11, 4, -0.9 }, { 5, -10, 0.4 }, { -34, -30, 0.8 }, { 38, -28, -0.8 }, { 40, 22, -1.6 }, { -40, 24, 1.6 } } do
		lantern(m, at * CF(p[1], 0, p[2]) * A(0, p[3], 0))
	end
	-- cửa ra: ánh sáng ban ngày
	local gate = at * CF(0, 0, R + 1)
	part(m, V(26, 26, 6), gate * CF(0, 23, 3), rock, stone)
	for _, x in { -11, 11 } do
		part(m, V(12, 26, 8), gate * CF(x, 9, 2) * A(0, 0, 0), dim(rock, 0.06), stone)
	end
	part(m, V(11, 11, 1), gate * CF(0, 5, 3), rgb(255, 246, 214), { Material = M.Neon, Shadow = false })
	frame(m, gate * CF(0, 0, -2.2), 10.5, 10)
	local exit = part(m, V(8, 7, 2), gate * CF(0, 4, -1), zone.Color, { Transparency = 1, Collide = false, Shadow = false, Name = "Exit" })
	Build.light(exit, rgb(255, 240, 200), 44, 2)
	Build.label(exit, "Exit", zone.Name, rgb(255, 240, 200), 8, 120)

	-- chỗ mọc đá: rải đều, tránh ray, cột đá và cửa
	local spots: { Vector3 } = {}
	for i = 1, 400 do
		local a, r = rng:NextNumber() * 2 * pi, math.sqrt(rng:NextNumber()) * (R - 11)
		local x, z = sin(a) * r, cos(a) * r
		local ok = not (math.abs(x) < 8 and z > -4)
		for _, p in { { -20, -13, 13 }, { 19, -19, 12 }, { 23, 15, 11 }, { -10, 40, 5 }, { 10, 24, 5 }, { -11, 4, 5 }, { 5, -10, 5 }, { -34, -30, 5 }, { 38, -28, 5 }, { 40, 22, 5 }, { -40, 24, 5 } } do
			ok = ok and (x - p[1]) ^ 2 + (z - p[2]) ^ 2 > p[3] ^ 2
		end
		for _, s in spots do
			ok = ok and (s.X - at.X - x) ^ 2 + (s.Z - at.Z - z) ^ 2 > 11 ^ 2
		end
		if ok then
			table.insert(spots, at.Position + V(x, 0, z))
			if #spots == 24 then
				break
			end
		end
	end
	return { Entry = at * CF(0, 1, R - 9), Exit = exit, Spots = spots }
end

function Caves.build(root: Instance): { [string]: any }
	local folder = Instance.new("Folder")
	folder.Name = "Caves"
	folder.Parent = root
	local out = {}
	for _, zone in Zones.List do
		out[zone.Id] = chamber(folder, zone)
		task.wait()
	end
	return out
end

return Caves
