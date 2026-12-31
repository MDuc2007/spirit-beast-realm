--[[
	Đồ gỗ, vải, sắt ở trại, chợ, thị trấn, bến tàu: lều, xe kéo, đèn, thùng, bao, giếng, xe đẩy, ghế, hàng rào, biển chỉ đường.
	Gọi chung qua Props. Món nhỏ không cản đường.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Build = require(script.Parent.Build)
local Pen = require(script.Parent.Pen)
local put, limb, lit, dim = Pen.put, Pen.limb, Pen.lit, Pen.dim
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb, pi = Color3.fromRGB, math.pi
local sin, cos = math.sin, math.cos

local Goods: { [string]: any } = {}
type Pen = Pen.Pen

local WHITE, CREAM = Color3.new(1, 1, 1), rgb(255, 246, 224)
local WOOD, DARKWOOD, ROPE, IRON, BRASS, STONE = rgb(150, 104, 66), rgb(104, 72, 50), rgb(222, 194, 146), rgb(66, 62, 80), rgb(236, 182, 84), rgb(158, 156, 164)
local SOFT = { Collide = false }
local TIMBER, PLANK, BEAM = { Material = M.Wood, Collide = false }, { Material = M.WoodPlanks, Collide = false }, { Material = M.Wood }
local CLOTH, SHEET = { Material = M.Fabric }, { Material = M.Fabric, Collide = false }
local METAL, ROCK = { Material = M.Metal, Collide = false }, { Material = M.Cobblestone, Collide = false }
local GLOW = { Material = M.Neon, Collide = false, Shadow = false }

local function pen(parent, name: string, cf: CFrame, s: number?): Pen
	return { M = Build.model(parent, name), CF = cf, S = s or 1 }
end

-- ===== Đồ nhỏ: hàm vẽ thẳng vào bút, để ghép vào quầy hàng, lều =====
-- Thùng gỗ: nẹp trên dưới và thanh chéo
local function crate(c: Pen, x: number, y: number, z: number, w: number, color: Color3?, yaw: number?)
	local tone, turn = color or rgb(186, 138, 88), yaw or 0
	put(c, x, y + w * 0.45, z, w, w * 0.9, w, tone, PLANK, turn)
	put(c, x, y + w * 0.84, z, w * 1.1, w * 0.16, w * 1.1, dim(tone, 0.32), TIMBER, turn)
	put(c, x, y + w * 0.1, z, w * 1.1, w * 0.16, w * 1.1, dim(tone, 0.36), TIMBER, turn)
	put(c, x, y + w * 0.47, z, w * 1.06, w * 0.16, w * 1.06, dim(tone, 0.22), TIMBER, turn, 0, 0.62)
end
Goods.crateAt = crate

local function barrel(c: Pen, x: number, y: number, z: number, w: number, color: Color3?, top: Color3?)
	local tone = color or rgb(164, 112, 68)
	put(c, x, y + w * 0.65, z, w * 0.94, w * 1.3, w * 0.94, tone, PLANK)
	put(c, x, y + w * 0.65, z, w * 0.9, w * 1.28, w * 0.9, dim(tone, 0.12), PLANK, pi / 4)
	for _, k in { 0.32, 0.98 } do
		put(c, x, y + w * k, z, w * 1.04, w * 0.13, w * 1.04, IRON, METAL)
		put(c, x, y + w * k, z, w * 1.02, w * 0.12, w * 1.02, IRON, METAL, pi / 4)
	end
	put(c, x, y + w * 1.31, z, w * 0.76, w * 0.08, w * 0.76, top or lit(tone, 0.3), SOFT)
end
Goods.barrelAt = barrel

local function sack(c: Pen, x: number, y: number, z: number, w: number, color: Color3?, yaw: number?)
	local tone, turn = color or rgb(214, 184, 134), yaw or 0.4
	put(c, x, y + w * 0.42, z, w, w * 0.84, w * 0.8, tone, SHEET, turn, 0, 0.06)
	put(c, x, y + w * 0.92, z, w * 0.66, w * 0.36, w * 0.56, lit(tone, 0.14), SHEET, turn + 0.3)
	put(c, x, y + w * 1.12, z, w * 0.36, w * 0.24, w * 0.32, dim(tone, 0.2), SHEET, turn)
end
Goods.sackAt = sack

-- Đèn lồng treo: quai, chụp, khung, lõi sáng. Trả về lõi
local function lantern(c: Pen, x: number, y: number, z: number, k: number, glow: Color3, frame: Color3): any
	put(c, x, y + 0.85 * k, z, 0.14 * k, 0.6 * k, 0.14 * k, frame, METAL)
	put(c, x, y + 0.5 * k, z, 1.25 * k, 0.26 * k, 1.25 * k, frame, METAL)
	put(c, x, y + 0.68 * k, z, 0.74 * k, 0.24 * k, 0.74 * k, frame, METAL)
	put(c, x, y - 0.56 * k, z, 1.1 * k, 0.22 * k, 1.1 * k, frame, METAL)
	put(c, x, y, z, 0.98 * k, 0.94 * k, 0.16 * k, frame, METAL)
	return put(c, x, y, z, 0.82 * k, 1 * k, 0.82 * k, glow, GLOW)
end
Goods.lanternAt = lantern

-- Bánh xe tám cạnh có nan hoa, trục dọc X
local function wheel(c: Pen, x: number, y: number, z: number, w: number, plain: boolean?)
	for i = 0, 3 do
		put(c, x, y, z, 0.5, w, w * 0.42, DARKWOOD, TIMBER, 0, i * pi / 4)
	end
	if plain then
		return
	end
	for i = 0, 1 do
		put(c, x, y, z, 0.62, w * 0.78, 0.36, rgb(214, 166, 106), TIMBER, 0, i * pi / 2 + 0.5)
	end
	put(c, x, y, z, 0.8, w * 0.26, w * 0.26, IRON, METAL, 0, 0.4)
end

-- ===== Lều chữ A: khung gỗ, vải căng hai nhịp, cửa vén về phía -Z =====
local function aframe(c: Pen, color: Color3)
	local pale, deep = color:Lerp(CREAM, 0.78), dim(color, 0.3)
	put(c, 0, 0.05, 0.2, 12.6, 0.5, 13.4, rgb(150, 118, 84), { Material = M.Fabric, Collide = false })
	-- mỗi mái hai nhịp: trên dốc, dưới xoè; nền một màu, hai sọc nhạt nổi lên
	for _, s in { -1, 1 } do
		local top, mid, low = V(s * 0.1, 9.6, 0), V(s * 3.3, 4.7, 0), V(s * 6.3, 0.1, 0)
		for i, seg in { { top, mid }, { mid, low } } do
			local way = seg[2] - seg[1]
			local roll = math.atan2(-way.X, way.Y) + (if s > 0 then pi else -pi)
			local p = (seg[1] + seg[2]) / 2
			put(c, p.X, p.Y, 0, 0.36, way.Magnitude + 0.2, 12, if i == 1 then color else dim(color, 0.08), CLOTH, 0, 0, roll)
			for _, z in { -4.7, 0.2, 5 } do
				put(c, p.X + s * 0.06, p.Y + 0.05, z, 0.42, way.Magnitude + 0.24, 1.5, if i == 1 then pale else dim(pale, 0.07), SHEET, 0, 0, roll)
			end
		end
		put(c, s * 6.35, 0.3, 0, 0.7, 0.7, 12.3, deep, SHEET, 0, 0, 0.5)
		-- cửa vén sang bên, buộc dây
		limb(c, V(s * 1, 7.9, -6), V(s * 3.3, 3.4, -6.5), 1.1, pale, SHEET, 0.34)
		limb(c, V(s * 3.3, 3.6, -6.5), V(s * 4.6, 0.2, -6.5), 1.7, lit(pale, 0.2), SHEET, 0.34)
		put(c, s * 3.3, 3.5, -6.5, 1.3, 0.4, 0.6, BRASS, SOFT, 0, 0, s * 0.5)
		-- cọc chống bắt chéo hai đầu, dây néo
		for _, z in { -6.3, 6.3 } do
			limb(c, V(s * 6.1, -0.6, z), V(-s * 1.3, 11.2, z), 0.42, WOOD, TIMBER)
			limb(c, V(s * 4.2, 4.4, z * 0.94), V(s * 8.6, 0, z * 1.3), 0.12, ROPE, SOFT)
			put(c, s * 8.6, 0.2, z * 1.3, 0.3, 1, 0.3, DARKWOOD, TIMBER, 0, 0, s * 0.3)
		end
	end
	put(c, 0, 9.7, 0, 0.9, 0.9, 12.4, deep, SHEET, 0, 0, pi / 4)
	put(c, 0, 10, 0, 0.4, 0.4, 14.6, WOOD, TIMBER)
	-- vách sau
	for i, w in { 9.6, 5.8, 2.6 } do
		put(c, 0, i * 2.7 - 1.4, 5.7, w, 2.8, 0.3, dim(color, 0.42 - i * 0.04), CLOTH)
	end
	-- trong lều: thảm, chăn gối, rương, đèn treo
	put(c, 0, 0.36, -2.2, 4.4, 0.16, 6.6, rgb(206, 84, 74), SHEET)
	put(c, 0, 0.42, -2.2, 3.2, 0.16, 5.4, rgb(240, 200, 120), SHEET)
	put(c, -3.2, 0.7, 1.6, 2.6, 0.7, 5.6, lit(color, 0.4), SHEET)
	put(c, -3.2, 1.1, 0.2, 2.8, 0.4, 2.9, dim(color, 0.12), SHEET)
	put(c, -3.2, 1.3, 3.6, 2, 0.6, 1.2, CREAM, SHEET, 0.1)
	crate(c, 3.1, 0.2, 3, 2, nil, 0.2)
	local bulb = lantern(c, 0, 7.6, -3.4, 0.8, rgb(255, 208, 120), IRON)
	Build.light(bulb, rgb(255, 190, 110), 18, 1.1, true)
	-- cờ đuôi nheo trên chỏm
	put(c, 0, 12.6, -6.3, 0.26, 4.4, 0.26, WOOD, TIMBER)
	put(c, 1.3, 14, -6.3, 2.4, 1.5, 0.16, color, SHEET, 0.12)
	put(c, 2.9, 14, -6.5, 1.1, 0.8, 0.16, lit(color, 0.35), SHEET, 0.3)
end

-- Xe kéo mui vải, sườn quay về -Z
local function wagon(c: Pen, color: Color3)
	local pale = color:Lerp(CREAM, 0.85)
	put(c, 0, 2.9, 0, 13, 0.6, 6.4, DARKWOOD, { Material = M.WoodPlanks })
	for _, s in { -1, 1 } do
		put(c, 0, 4.1, s * 3.2, 13.2, 1.9, 0.4, WOOD, { Material = M.WoodPlanks }, 0, s * 0.12)
		put(c, 0, 5.1, s * 3.35, 13.6, 0.36, 0.6, lit(WOOD, 0.2), TIMBER)
		put(c, s * 6.4, 3.9, 0, 0.4, 1.7, 6, dim(WOOD, 0.12), { Material = M.WoodPlanks })
		for _, x in { -4.2, 4.2 } do
			local w = if x < 0 then 4.4 else 3.8
			wheel({ M = c.M, CF = c.CF * CF(x, w * 0.45, s * 3.9) * A(0, pi / 2, 0), S = c.S }, 0, 0, 0, w, s > 0)
		end
	end
	for _, x in { -4.2, 4.2 } do
		put(c, x, 2, 0, 0.5, 0.5, 8, IRON, METAL)
	end
	-- mui vải: vòm năm nhịp, sọc màu ở hai đầu và giữa
	local last = nil
	for i = 0, 4 do
		local a = -pi * 0.04 + i / 4 * pi * 1.08
		local p = V(0, 5.2 + sin(a) * 4.4, -cos(a) * 3.5)
		if last then
			local way, mid = p - last, (p + last) / 2
			local tilt = math.atan2(way.Z, way.Y)
			put(c, 0, mid.Y, mid.Z, 11.4, way.Magnitude + 0.22, 0.34, if i == 2 or i == 3 then lit(pale, 0.2) else pale, SHEET, 0, tilt)
			for _, x in { -5.2, 5.2 } do
				put(c, x, mid.Y + 0.05, mid.Z * 1.02, 1.3, way.Magnitude + 0.34, 0.46, color, SHEET, 0, tilt)
			end
		end
		last = p
	end
	put(c, 5.2, 6.6, 0, 0.3, 4.6, 5.4, dim(color, 0.5), SHEET)
	-- càng xe, đồ trên xe và dưới đất
	limb(c, V(-6.4, 2.8, 0), V(-11.6, 0.4, 0), 0.5, WOOD, TIMBER)
	put(c, -11.2, 0.7, 0, 0.5, 0.5, 4.4, WOOD, TIMBER)
	crate(c, -4.7, 3.2, 1, 2.2, nil, 0.2)
	sack(c, -4.6, 3.2, -1.6, 1.9)
	barrel(c, 5, 0, -6, 2)
	crate(c, 2.2, 0, -6.4, 2.2, nil, 0.3)
	put(c, 2.2, 2.3, -6.4, 1.5, 0.6, 1.5, rgb(232, 96, 72), SOFT, 0.6)
	put(c, 2.7, 2.5, -6.2, 0.7, 0.7, 0.7, rgb(250, 190, 84), SOFT, 0.2)
	sack(c, 7.4, 0, -5, 2, nil, 0.8)
	local bulb = lantern(c, -6.4, 7.6, -2.4, 0.9, rgb(255, 208, 120), IRON)
	limb(c, V(-5.7, 9.2, -1.2), V(-6.5, 8.6, -2.4), 0.24, IRON, METAL)
	Build.light(bulb, rgb(255, 190, 110), 18, 1.1, true)
end

-- Cùng một trại: chỗ thứ nhất dựng lều, chỗ thứ hai đỗ xe kéo. kind: ép kiểu
function Goods.tent(parent, cf, color: Color3, kind: number?)
	local first = parent:FindFirstChild("Tent") == nil
	local c = pen(parent, "Tent", cf)
	if kind == 2 or not kind and not first then
		wagon(c, color)
	else
		aframe(c, color)
	end
	return c.M
end

-- ===== Đèn đường: mỗi vùng một kiểu, tay đèn vươn về -Z =====
local LAMP: { [string]: (Pen, Color3) -> any } = {}

function LAMP.meadow(c, glow)
	put(c, 0, 0.3, 0, 1.7, 1, 1.7, STONE, ROCK, 0.3)
	put(c, 0, 4.6, 0, 0.56, 9.6, 0.56, WOOD, BEAM, 0, 0, 0.02)
	put(c, 0, 9.3, -1.1, 0.42, 0.42, 3.6, DARKWOOD, TIMBER)
	limb(c, V(0, 7.6, 0), V(0, 9.2, -1.7), 0.32, DARKWOOD, TIMBER)
	-- dây hoa quấn cột
	for i = 0, 3 do
		put(c, 0, 2.2 + i * 1.7, 0, 0.86, 0.36, 0.86, rgb(98, 168, 82), SHEET, i * 0.7, 0.24, 0.24)
	end
	put(c, 0.42, 4, -0.36, 0.5, 0.5, 0.3, rgb(255, 150, 176), SOFT, 0.4)
	put(c, -0.3, 6, -0.44, 0.5, 0.5, 0.3, rgb(255, 222, 110), SOFT, 0.2)
	return lantern(c, 0, 7.7, -2.5, 1.1, glow, IRON)
end

function LAMP.forest(c, glow)
	put(c, 0, 0.2, 0, 1.9, 0.9, 1.8, rgb(104, 146, 78), SHEET, 0.5)
	limb(c, V(0, -0.8, 0), V(0.5, 5, 0.2), 0.78, DARKWOOD, BEAM)
	limb(c, V(0.5, 4.8, 0.2), V(0, 9.4, -0.5), 0.6, lit(DARKWOOD, 0.08), BEAM)
	limb(c, V(0, 9.2, -0.4), V(0, 9.7, -2.7), 0.4, DARKWOOD, TIMBER)
	limb(c, V(0, 9, -0.4), V(0.9, 10.8, 0.9), 0.3, DARKWOOD, TIMBER)
	put(c, 0.3, 5.2, 0.1, 1, 0.7, 1, rgb(116, 160, 80), SHEET, 0.4)
	put(c, 0, 9.9, -1.6, 0.6, 0.3, 1.6, rgb(116, 160, 80), SHEET)
	put(c, 0.3, 8.7, -1.3, 0.16, 1.6, 0.16, rgb(132, 172, 88), SHEET)
	return lantern(c, 0, 8, -2.5, 1.05, glow, rgb(70, 66, 54))
end

function LAMP.desert(c, glow)
	local stone = rgb(224, 184, 122)
	put(c, 0, 0.5, 0, 2.1, 1.4, 2.1, dim(stone, 0.14), { Material = M.Sandstone }, 0.1)
	put(c, 0, 1.6, 0, 1.5, 1, 1.5, stone, { Material = M.Sandstone }, 0.4)
	put(c, 0, 5.2, 0, 0.62, 7, 0.62, rgb(170, 118, 72), BEAM)
	put(c, 0, 6.4, 0, 0.9, 0.4, 0.9, BRASS, METAL)
	limb(c, V(0, 8.4, 0), V(0, 9.8, -1.2), 0.36, BRASS, METAL)
	limb(c, V(0, 9.8, -1.1), V(0, 9.2, -2.5), 0.36, BRASS, METAL)
	-- vải màu buộc trên cột
	put(c, 0.6, 4.7, 0, 1, 2.8, 0.14, rgb(210, 82, 66), SHEET, 0.2, 0, 0.1)
	return lantern(c, 0, 8, -2.5, 1.15, glow, BRASS)
end

function LAMP.snow(c, glow)
	put(c, 0, 0.2, 0, 2.4, 0.9, 2.2, rgb(248, 252, 255), { Material = M.Snow, Collide = false }, 0.4)
	put(c, 0, 4.6, 0, 0.86, 9.6, 0.86, rgb(112, 86, 74), BEAM)
	put(c, 0, 9.3, -1.1, 0.6, 0.6, 3.8, rgb(92, 70, 64), TIMBER)
	limb(c, V(0, 7.4, 0), V(0, 9.1, -1.8), 0.4, rgb(92, 70, 64), TIMBER)
	put(c, 0, 9.8, -1.1, 0.8, 0.46, 4, rgb(250, 253, 255), { Material = M.Snow, Collide = false })
	put(c, 0, 9.9, 0.1, 1.3, 0.7, 1.3, rgb(250, 253, 255), { Material = M.Snow, Collide = false }, 0.5)
	put(c, 0, 3.4, 0, 1.06, 0.4, 1.06, rgb(196, 78, 82), SHEET)
	put(c, 0.24, 8.5, -1, 0.2, 1, 0.2, rgb(190, 232, 255), { Material = M.Ice, Collide = false })
	return lantern(c, 0, 7.6, -2.5, 1.1, glow, rgb(74, 82, 108))
end

function LAMP.volcano(c, glow)
	local iron = rgb(58, 50, 58)
	put(c, 0, 0.3, 0, 2.2, 1.2, 2, rgb(88, 76, 84), { Material = M.Basalt }, 0.4)
	put(c, 0, 4.2, 0, 0.6, 8, 0.6, iron, { Material = M.Metal })
	put(c, 0, 5.2, 0, 1, 0.5, 1, dim(iron, 0.2), METAL, 0.8)
	put(c, 0, 8.2, 0, 2, 0.4, 2, iron, METAL)
	for i = 0, 3 do
		local a = i * pi / 2 + 0.4
		limb(c, V(cos(a) * 0.8, 8, sin(a) * 0.8), V(cos(a) * 1.5, 10.8, sin(a) * 1.5), 0.3, iron, METAL)
	end
	put(c, 0, 8.8, 0, 1.7, 0.9, 1.7, rgb(76, 54, 52), { Material = M.Basalt, Collide = false }, 0.4)
	put(c, 0, 10.1, 0, 0.7, 1.2, 0.7, rgb(255, 214, 110), GLOW, 1.1)
	return put(c, 0, 9.4, 0, 1.3, 1.1, 1.3, glow:Lerp(rgb(255, 120, 40), 0.5), GLOW, 0.7)
end

function LAMP.crystal(c, glow)
	local stone = rgb(104, 86, 158)
	put(c, 0, 0.3, 0, 2.4, 1.2, 2.4, dim(stone, 0.2), { Material = M.Slate }, 0.3)
	put(c, 0, 3.6, 0, 1.2, 6, 1.2, stone, { Material = M.Slate }, 0, 0, 0.03)
	put(c, 0, 3.4, -0.5, 0.24, 4.4, 0.4, rgb(130, 230, 255), GLOW)
	for _, s in { -1, 1 } do
		limb(c, V(s * 0.5, 6.4, 0), V(s * 1.5, 7.8, 0), 0.5, stone, { Material = M.Slate, Collide = false })
		limb(c, V(s * 1.5, 7.6, 0), V(s * 1.3, 9.4, 0), 0.4, lit(stone, 0.12), { Material = M.Slate, Collide = false })
	end
	put(c, 0, 8.8, 0, 0.9, 2.8, 0.9, rgb(196, 236, 255), GLOW, pi / 4)
	return put(c, 0, 8.8, 0, 1.2, 1.8, 1.2, glow:Lerp(rgb(150, 90, 255), 0.6), GLOW)
end

-- Đầm ma: cọc gỗ cong, đèn xương treo xích, lửa xanh
function LAMP.swamp(c, glow)
	local bog = rgb(76, 64, 54)
	put(c, 0, 0.1, 0, 2, 0.9, 1.9, rgb(88, 116, 74), SHEET, 0.4)
	limb(c, V(0, -0.8, 0), V(-0.5, 5.2, 0.4), 0.74, bog, BEAM)
	limb(c, V(-0.5, 5, 0.4), V(0, 9.4, -0.4), 0.58, lit(bog, 0.08), BEAM)
	limb(c, V(0, 9.2, -0.3), V(0, 9, -2.7), 0.4, bog, TIMBER)
	put(c, 0, 8.2, -1.3, 0.3, 1.8, 0.3, rgb(104, 132, 88), SHEET)
	put(c, 0, 4.4, -0.2, 1.1, 1, 1, rgb(232, 224, 200), SOFT, 0.2) -- sọ thú buộc trên cọc
	return lantern(c, 0, 7.5, -2.5, 1.1, glow:Lerp(rgb(96, 255, 190), 0.75), rgb(58, 62, 60))
end

-- Xứ anh đào: cột sơn đỏ, đèn lồng giấy
function LAMP.sakura(c, glow)
	local red, black = rgb(196, 54, 46), rgb(54, 44, 54)
	put(c, 0, 0.4, 0, 1.8, 1.3, 1.8, rgb(168, 166, 172), ROCK)
	put(c, 0, 4.9, 0, 0.62, 9.2, 0.62, red, BEAM)
	put(c, 0, 9, -1, 0.5, 0.5, 4.4, red, TIMBER)
	put(c, 0, 9.7, -0.9, 1.6, 0.36, 5, black, TIMBER)
	put(c, 0, 8.4, -2.5, 0.16, 1, 0.16, black, METAL)
	put(c, 0, 7.9, -2.5, 1, 0.3, 1, black, TIMBER)
	put(c, 0, 5.7, -2.5, 1, 0.3, 1, black, TIMBER)
	put(c, 0, 5, -2.5, 0.3, 1.2, 0.3, rgb(240, 190, 90), SHEET)
	return put(c, 0, 6.8, -2.5, 1.7, 2, 1.7, glow:Lerp(rgb(255, 120, 96), 0.35), GLOW, pi / 4)
end

-- Cao nguyên sấm: cột đồng quấn cuộn dây, cầu điện trên đỉnh
function LAMP.thunder(c, glow)
	local copper = rgb(198, 120, 74)
	put(c, 0, 0.3, 0, 2.2, 1.3, 2.1, rgb(96, 106, 134), { Material = M.Slate }, 0.4)
	put(c, 0, 4.6, 0, 0.6, 8.6, 0.6, rgb(74, 76, 96), { Material = M.Metal })
	for i = 0, 2 do
		put(c, 0, 5.4 + i * 1.1, 0, 1.5 - i * 0.2, 0.44, 1.5 - i * 0.2, lit(copper, i * 0.08), METAL, i * 0.5)
	end
	for i = 0, 1 do
		put(c, 0, 9.6, 0, 1.9, 0.24, 0.24, copper, METAL, i * pi / 2)
	end
	put(c, 0, 11.5, 0, 0.22, 1.8, 0.22, copper, METAL)
	return put(c, 0, 9.8, 0, 1.4, 1.4, 1.4, glow:Lerp(rgb(255, 236, 112), 0.7), GLOW, pi / 4)
end

-- Thánh địa: cột cẩm thạch, chén lửa vàng
function LAMP.sky(c, glow)
	local white, gold = rgb(244, 242, 236), rgb(240, 196, 96)
	local marble = { Material = M.Marble }
	put(c, 0, 0.5, 0, 2.4, 1.4, 2.4, dim(white, 0.08), marble)
	put(c, 0, 4.7, 0, 1.1, 7.4, 1.1, white, marble)
	put(c, 0, 4.7, 0, 1.04, 7.3, 1.04, dim(white, 0.05), { Material = M.Marble, Collide = false }, pi / 4)
	put(c, 0, 1.5, 0, 1.7, 0.4, 1.7, gold, METAL)
	put(c, 0, 8.4, 0, 1.9, 0.5, 1.9, gold, METAL)
	put(c, 0, 9, 0, 2.6, 0.7, 2.6, white, { Material = M.Marble, Collide = false }, pi / 4)
	put(c, 0, 10.7, 0, 0.7, 1.4, 0.7, rgb(255, 250, 220), GLOW, 0.4)
	return put(c, 0, 9.9, 0, 1.4, 1.3, 1.4, glow:Lerp(rgb(255, 224, 130), 0.5), GLOW)
end

-- Thị trấn: cột sắt uốn, đèn trên đỉnh, giỏ hoa treo
function LAMP.town(c, glow)
	put(c, 0, 0.5, 0, 1.9, 1.3, 1.9, rgb(196, 190, 186), { Material = M.Limestone }, 0)
	put(c, 0, 1.3, 0, 1.2, 0.7, 1.2, IRON, METAL, pi / 4)
	put(c, 0, 5.2, 0, 0.5, 7.6, 0.5, IRON, { Material = M.Metal })
	put(c, 0, 8.8, 0, 1, 0.34, 1, BRASS, METAL, pi / 4)
	put(c, 0, 7.4, 0, 0.36, 0.36, 4, IRON, METAL)
	for _, s in { -1, 1 } do
		put(c, 0, 6.7, s * 1.7, 0.12, 1.2, 0.12, IRON, METAL)
		put(c, 0, 5.9, s * 1.7, 1.2, 0.7, 1.2, rgb(150, 96, 62), TIMBER)
		put(c, 0, 6.4, s * 1.7, 1.6, 0.6, 1.6, rgb(104, 172, 88), SHEET, 0.5)
		put(c, 0.2, 6.75, s * 1.6, 1, 0.4, 1, if s > 0 then rgb(255, 132, 160) else rgb(255, 214, 104), SOFT, 0.9)
	end
	put(c, 0, 9.2, 0, 1.3, 0.3, 1.3, IRON, METAL)
	put(c, 0, 11, 0, 1.7, 0.36, 1.7, IRON, METAL)
	put(c, 0, 11.4, 0, 0.9, 0.6, 0.9, IRON, METAL)
	put(c, 0, 10.1, 0, 1.24, 1.5, 0.18, IRON, METAL)
	return put(c, 0, 10.1, 0, 1.04, 1.5, 1.04, glow, GLOW)
end

function Goods.lamp(parent, cf, color: Color3?)
	local p = cf.Position
	local zone = WorldMap.zoneAt(p.X, p.Z)
	local style = if zone then zone.Id elseif p.X * p.X + p.Z * p.Z < 250 * 250 then "town" else "meadow"
	local glow = color or rgb(255, 214, 132)
	-- đèn ở trại quay tay đèn về phía đống lửa
	if zone and (V(zone.Camp.X, p.Y, zone.Camp.Y) - p).Magnitude < 40 and (V(zone.Camp.X, p.Y, zone.Camp.Y) - p).Magnitude > 4 then
		cf = CFrame.lookAt(p, V(zone.Camp.X, p.Y, zone.Camp.Y))
	end
	local c = pen(parent, "Lamp", cf)
	local bulb = (LAMP[style] or LAMP.meadow)(c, glow:Lerp(rgb(255, 210, 130), 0.5))
	Build.light(bulb, glow:Lerp(rgb(255, 200, 120), 0.4), 32, 1.5, true)
	return c.M
end

-- ===== Cờ phướn: cột tròn, xà ngang, vải hai lớp có tua =====
function Goods.banner(parent, cf, color: Color3)
	local c = pen(parent, "Banner", cf)
	put(c, 0, 0.2, 0, 2.2, 1.4, 2.2, STONE, ROCK, 0.2)
	put(c, 0, 1, 0, 1.4, 0.8, 1.4, lit(STONE, 0.2), ROCK, 0.7)
	put(c, 0, 7.6, 0, 0.6, 15.4, 0.6, WOOD, BEAM)
	put(c, 0, 15.5, 0, 1, 1, 1, BRASS, METAL, pi / 4)
	put(c, 2.3, 13.6, 0, 5.2, 0.4, 0.4, DARKWOOD, TIMBER)
	limb(c, V(0, 11.8, 0), V(2, 13.4, 0), 0.3, DARKWOOD, TIMBER)
	put(c, 2.7, 9.6, 0, 3.6, 7.6, 0.2, color, SHEET)
	put(c, 2.7, 13, 0, 3.7, 0.7, 0.34, BRASS, SHEET)
	for i = 0, 2 do
		put(c, 1.5 + i * 1.2, 5.5 - (i % 2) * 0.5, 0, 1.1, 1.5, 0.2, if i == 1 then lit(color, 0.35) else dim(color, 0.12), SHEET)
	end
	put(c, 2.7, 9.6, 0, 2, 2, 0.34, color:Lerp(WHITE, 0.72), SHEET, 0, 0, pi / 4)
	put(c, 2.7, 9.6, 0, 1, 1, 0.46, color, SHEET, 0, 0, pi / 4)
	return c.M
end

-- ===== Món rời =====
function Goods.crate(parent, cf, s: number?)
	local c = pen(parent, "Crate", cf, s)
	crate(c, 0, -0.1, 0, 2.6)
	return c.M
end
function Goods.barrel(parent, cf, s: number?)
	local c = pen(parent, "Barrel", cf, s)
	barrel(c, 0, -0.1, 0, 2.2)
	return c.M
end

-- Đống hàng: thùng, phuy, bao chất cạnh nhau
function Goods.cargo(parent, cf, s: number?, r: any?)
	local c = pen(parent, "Cargo", cf, s)
	local k = if r then r:NextNumber() else 0.3
	crate(c, -1.6, -0.1, 0, 2.7, nil, 0.1)
	if k < 0.6 then
		crate(c, -1.3, 2.4, 0.1, 1.8, rgb(206, 160, 106), 0.6)
	else
		put(c, -1.6, 2.7, 0, 2, 0.8, 2, rgb(236, 142, 62), SOFT, 0.4)
		put(c, -1.2, 3.1, 0.2, 1, 0.8, 1, rgb(250, 186, 82), SOFT, 0.9)
	end
	barrel(c, 1.3, -0.1, 0.5, 2.1, nil, if k < 0.5 then rgb(96, 170, 220) else nil)
	sack(c, 0.4, -0.1, -2, 1.8, nil, k * 3)
	return c.M
end

-- Giếng đá mái ngói, gàu treo
function Goods.well(parent, cf, roof: Color3?)
	local c = pen(parent, "Well", cf)
	local tile = roof or rgb(206, 96, 74)
	for i = 0, 7 do
		local a = i * pi / 4
		put(c, cos(a) * 2.8, 0.9, sin(a) * 2.8, 2.4, 2.4, 1.2, if i % 2 == 0 then STONE else dim(STONE, 0.12), { Material = M.Cobblestone }, -a + pi / 2)
		put(c, cos(a) * 2.8, 2.2, sin(a) * 2.8, 2.6, 0.5, 1.5, lit(STONE, 0.3), { Material = M.Limestone }, -a + pi / 2)
	end
	put(c, 0, 1.4, 0, 4.6, 0.4, 4.6, rgb(84, 176, 224), { Material = M.Glass, Collide = false }, pi / 8)
	for _, s in { -1, 1 } do
		put(c, s * 2.9, 4.8, 0, 0.5, 6.4, 0.5, WOOD, BEAM)
		limb(c, V(s * 2.9, 6, 0), V(s * 2.9, 7.6, -1.6), 0.3, DARKWOOD, TIMBER)
		for i, seg in { { 8.7, 1.1, 0.7 }, { 7.5, 2.9, 0.42 } } do
			put(c, 0, seg[1], s * seg[2], 7.8 + i * 0.3, 0.4, 2.3, if i == 1 then tile else dim(tile, 0.1), { Material = M.ClayRoofTiles, Collide = false }, 0, s * seg[3])
		end
	end
	put(c, 0, 9.4, 0, 8.4, 0.5, 0.8, dim(tile, 0.3), TIMBER)
	put(c, 0, 6.2, 0, 6.6, 0.5, 0.5, DARKWOOD, TIMBER)
	put(c, 0, 6.2, 0, 2, 0.9, 0.9, ROPE, SHEET, 0, 0.6)
	put(c, 0, 4.8, 0, 0.14, 2.4, 0.14, ROPE, SOFT)
	put(c, 0, 3.4, 0, 1.1, 1, 1.1, rgb(170, 120, 74), PLANK, 0.3)
	put(c, 3.6, 6.2, 0.6, 0.3, 0.3, 1.4, IRON, METAL)
	return c.M
end

-- Xe đẩy hàng: hai bánh, thùng xe nghiêng chất rau quả
function Goods.cart(parent, cf, color: Color3?)
	local c = pen(parent, "Cart", cf)
	local fruit = { rgb(232, 88, 70), rgb(250, 178, 70), rgb(132, 190, 84) }
	put(c, 0, 2.4, 0, 4.6, 0.4, 7.4, DARKWOOD, PLANK, 0, 0.05)
	for _, s in { -1, 1 } do
		put(c, s * 2.3, 3.1, 0, 0.3, 1.4, 7.4, WOOD, PLANK, 0, 0.05, -s * 0.16)
		put(c, 0, 3.1 - s * 0.16, s * 3.6, 4.6, 1.3, 0.3, dim(WOOD, 0.1), PLANK)
		limb(c, V(s * 1.8, 2.5, -3.4), V(s * 1.6, 3.4, -7), 0.3, WOOD, TIMBER)
		put(c, s * 1.9, 1.1, -3, 0.35, 2.4, 0.35, DARKWOOD, TIMBER)
		wheel(c, s * 2.9, 1.8, 0.8, 4)
	end
	put(c, 0, 3.4, -6.9, 3.6, 0.3, 0.3, DARKWOOD, TIMBER)
	put(c, 0, 1.8, 0.8, 6, 0.4, 0.4, IRON, METAL)
	for i = 0, 5 do
		put(c, -1 + (i % 2) * 2, 3.3, -2.3 + (i // 2) * 2.3, 1.8, 1, 1.9, dim(fruit[i // 2 + 1], 0.06), SOFT, i * 0.4)
		put(c, -0.7 + (i % 2) * 1.5, 3.9, -2.2 + (i // 2) * 2.3, 0.9, 0.7, 0.9, lit(fruit[i // 2 + 1], 0.16), SOFT, i)
	end
	if color then
		for i = 0, 3 do
			put(c, -1.9 + i * 1.25, 6.8, 0, 1.26, 0.2, 6.6, if i % 2 == 0 then color else CREAM, SHEET, 0, 0.12)
		end
		for _, z in { -3, 3 } do
			put(c, -2, 4.8, z, 0.24, 4, 0.24, WOOD, TIMBER)
			put(c, 2, 4.8, z, 0.24, 4, 0.24, WOOD, TIMBER)
		end
	end
	return c.M
end

-- Ghế dài, lưng quay về +Z
function Goods.bench(parent, cf, wood: Color3?)
	local c = pen(parent, "Bench", cf)
	local tone = wood or rgb(178, 126, 78)
	for _, s in { -1, 1 } do
		put(c, s * 2.6, 0.8, 0, 0.4, 1.8, 1.9, IRON, METAL)
		put(c, s * 2.6, 2.4, 1, 0.4, 2.2, 0.4, IRON, METAL, 0, 0.18)
		put(c, s * 2.6, 2.5, -0.1, 0.4, 0.3, 1.9, IRON, METAL)
	end
	for i = 0, 2 do
		put(c, 0, 1.7, -0.7 + i * 0.68, 6.4, 0.26, 0.56, if i == 1 then lit(tone, 0.1) else tone, { Material = M.Wood })
	end
	for i = 0, 1 do
		put(c, 0, 2.6 + i * 0.75, 1 + i * 0.14, 6.4, 0.56, 0.26, if i == 0 then tone else lit(tone, 0.12), TIMBER, 0, 0.18)
	end
	return c.M
end

-- Luống hoa: viền đá hoặc gỗ, đất, ba hàng hoa. w dọc X, d dọc Z
function Goods.flowerbed(parent, cf, w: number, d: number, r: any)
	local c = pen(parent, "Flowerbed", cf)
	local edge = rgb(206, 196, 184)
	put(c, 0, 0.4, 0, w, 1.2, d, rgb(112, 80, 60), { Material = M.Ground, Collide = false })
	for _, s in { -1, 1 } do
		put(c, 0, 0.5, s * d / 2, w + 0.9, 1.5, 0.7, edge, { Material = M.Limestone, Collide = false })
		put(c, s * w / 2, 0.5, 0, 0.7, 1.46, d + 0.6, dim(edge, 0.08), { Material = M.Limestone, Collide = false })
	end
	local petals = { rgb(255, 116, 146), rgb(255, 208, 84), rgb(196, 142, 250), rgb(255, 250, 250), rgb(255, 150, 84) }
	local n = math.max(2, math.floor(w / 2))
	for i = 1, n do
		local x, color = (i - (n + 1) / 2) * w / n, petals[r:NextInteger(1, #petals)]
		put(c, x, 1.3, 0, w / n * 0.94, 0.9 + (i % 2) * 0.4, d * 0.8, if i % 2 == 0 then rgb(98, 168, 84) else rgb(122, 186, 92), SHEET, r:NextNumber() * 0.4)
		for k = -1, 1, 2 do
			local h = 2 + r:NextNumber() * 0.6
			put(c, x + k * 0.36, h, k * d * 0.2, 1.1, 0.34, 1.1, color, SOFT, r:NextNumber() * 3)
			put(c, x + k * 0.36, h + 0.14, k * d * 0.2, 0.46, 0.3, 0.46, if color == petals[2] then rgb(206, 118, 58) else rgb(255, 226, 120), SOFT, 0.4)
		end
	end
	return c.M
end

-- Cổng vòm hoa, đi xuyên theo trục Z
function Goods.arch(parent, cf, half: number, petal: Color3)
	local c = pen(parent, "FlowerArch", cf)
	local leaf = rgb(94, 164, 82)
	for _, s in { -1, 1 } do
		for _, z in { -0.9, 0.9 } do
			put(c, s * half, 4.4, z, 0.4, 9.4, 0.4, CREAM, { Material = M.Wood, Collide = false })
		end
		for i = 0, 2 do
			put(c, s * half, 1.4 + i * 2.8, 0, 1.4 + (i % 2) * 0.4, 2.9, 2.5, if i % 2 == 0 then leaf else dim(leaf, 0.1), SHEET, i * 0.5)
			put(c, s * (half - 0.7), 2.2 + i * 2.6, (i - 1) * 0.9, 0.7, 0.7, 0.7, if i % 2 == 0 then petal else CREAM, SOFT, i)
		end
	end
	local last = V(-half, 8.8, 0)
	for i = 1, 5 do
		local a = pi - i / 5 * pi
		local p = V(cos(a) * half, 8.8 + sin(a) * half * 0.5, 0)
		limb(c, last, p, 1.4, if i % 2 == 0 then leaf else lit(leaf, 0.12), SHEET, 2.5)
		put(c, (last.X + p.X) / 2, (last.Y + p.Y) / 2 + 0.6, (i % 2 - 0.5) * 1.6, 1.1, 0.9, 1.1, if i % 2 == 0 then petal else lit(petal, 0.5), SOFT, i)
		last = p
	end
	return c.M
end

-- Dây đèn hoặc dây cờ căng võng giữa hai điểm
function Goods.garland(m, a: Vector3, b: Vector3, sag: number, n: number, colors: { Color3 }, glow: boolean?)
	local c: Pen = { M = m, CF = CF(), S = 1 }
	local last = a
	local yaw = math.atan2(-(b - a).Z, (b - a).X)
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - V(0, sag * 4 * t * (1 - t), 0)
		limb(c, last, p, 0.13, rgb(88, 76, 72), SOFT)
		if i < n then
			local color = colors[i % #colors + 1]
			if glow then
				put(c, p.X, p.Y - 0.42, p.Z, 0.56, 0.7, 0.56, color, GLOW, yaw)
			else
				put(c, p.X, p.Y - 0.8, p.Z, 1.2, 1.4, 0.12, color, SHEET, yaw)
			end
		end
		last = p
	end
end

-- ===== Quầy hàng =====
-- Bình thuốc: bụng, cổ, nút
local function potion(c: Pen, x: number, y: number, z: number, k: number, color: Color3)
	put(c, x, y + 0.42 * k, z, 0.9 * k, 0.84 * k, 0.9 * k, color, { Material = M.Glass, Collide = false }, 0.6)
	put(c, x, y + 1 * k, z, 0.4 * k, 0.5 * k, 0.4 * k, lit(color, 0.5), SOFT, 0.6)
	put(c, x, y + 1.3 * k, z, 0.5 * k, 0.24 * k, 0.5 * k, rgb(150, 104, 66), SOFT, 0.6)
end
-- Kiếm treo dọc, mũi xuống
local function sword(c: Pen, x: number, y: number, z: number, long: number, tone: Color3)
	put(c, x, y - long / 2, z, 0.5, long, 0.18, rgb(206, 216, 234), METAL)
	put(c, x, y - long, z, 0.36, 0.36, 0.17, rgb(206, 216, 234), METAL, 0, 0, pi / 4)
	put(c, x, y + 0.1, z, 1.3, 0.28, 0.34, BRASS, METAL)
	put(c, x, y + 0.7, z, 0.3, 1, 0.3, tone, TIMBER)
end
local GOODS: { [string]: (Pen, number, number, Color3) -> () } = {}
-- Mỗi loại quầy bày hàng khác nhau. w: bề ngang quầy, y: mặt quầy
function GOODS.weapon(c, w, y, color)
	for i = 0, 2 do
		sword(c, -w * 0.3 + i * w * 0.13, 7.4 - (i % 2) * 0.5, 3.3, 2.8 + (i % 2) * 0.5, if i == 1 then color else DARKWOOD)
	end
	-- khiên và rìu trên vách
	put(c, w * 0.18, 6.4, 3.4, 2.3, 2.3, 0.3, color, METAL, 0, 0, pi / 4)
	put(c, w * 0.18, 6.4, 3.3, 1.8, 2.8, 0.34, lit(color, 0.14), METAL)
	put(c, w * 0.18, 6.4, 3.1, 0.8, 0.8, 0.4, BRASS, METAL, 0, 0, pi / 4)
	put(c, w * 0.36, 6, 3.3, 0.3, 4, 0.3, WOOD, TIMBER)
	put(c, w * 0.36 + 0.5, 7.3, 3.3, 1.4, 1.3, 0.24, rgb(188, 198, 218), METAL)
	-- dao trên quầy, thùng giáo bên cạnh
	put(c, -w * 0.18, y + 0.12, -3.4, 2.4, 0.16, 0.42, rgb(206, 216, 234), METAL, 0.3)
	put(c, -w * 0.18 + 1.4, y + 0.16, -3.8, 0.9, 0.24, 0.3, DARKWOOD, TIMBER, 0.3)
	put(c, w * 0.2, y + 0.5, -3.3, 1.6, 1, 1.2, rgb(150, 158, 184), METAL, 0.2)
	put(c, w * 0.2, y + 1.1, -3.3, 1, 0.5, 1.3, BRASS, METAL, 0.2)
	barrel(c, w / 2 + 1.2, 0, -2.6, 1.9, nil, rgb(60, 44, 40))
	for i = 0, 2 do
		limb(c, V(w / 2 + 1 + i * 0.3, 1, -2.6), V(w / 2 + 0.2 + i * 1, 6, -2.4 + i * 0.3), 0.22, WOOD, TIMBER)
		put(c, w / 2 + 0.2 + i * 1, 6.3, -2.4 + i * 0.3, 0.44, 1, 0.2, rgb(206, 216, 234), METAL, 0, 0, i * 0.1 - 0.1)
	end
end
function GOODS.item(c, w, y, color)
	local tones = { rgb(238, 82, 96), rgb(82, 170, 246), rgb(120, 212, 110), rgb(250, 190, 80), rgb(188, 120, 246) }
	put(c, 0, 5.7, 3.2, w * 0.8, 0.26, 1.2, lit(WOOD, 0.2), TIMBER)
	for i = 0, 3 do
		potion(c, -w * 0.28 + i * w * 0.18, 5.8, 3.1, 0.9 + (i % 2) * 0.25, tones[i % #tones + 1])
	end
	potion(c, -w * 0.3, y, -3.4, 1.2, tones[5])
	potion(c, -w * 0.18, y, -3.1, 0.9, tones[4])
	-- khay táo, bánh mì, bao bột
	put(c, w * 0.16, y + 0.3, -3.4, 3, 0.6, 1.9, dim(WOOD, 0.1), PLANK)
	for i = 0, 2 do
		put(c, w * 0.16 - 0.9 + i * 0.9, y + 0.72, -3.4 + (i % 2) * 0.4, 0.84, 0.7, 0.84, if i == 1 then rgb(250, 190, 80) else rgb(232, 78, 70), SOFT, i)
	end
	crate(c, w / 2 + 1.4, 0, -2.4, 2.1, nil, 0.2)
	put(c, w / 2 + 1.4, 2.2, -2.4, 1.7, 0.6, 1.7, rgb(250, 160, 70), SOFT, 0.5)
	put(c, w / 2 + 1.7, 2.6, -2.2, 0.8, 0.6, 0.8, rgb(255, 196, 96), SOFT, 0.1)
	sack(c, w / 2 + 1.5, 0, 0.4, 2.1)
end
function GOODS.gacha(c, w, y, color)
	for i, tone in { rgb(130, 220, 255), rgb(255, 190, 90), rgb(214, 130, 255) } do
		put(c, -w * 0.32 + i * w * 0.16, y + 0.3, -3.4, 1.4, 0.5, 1.4, DARKWOOD, TIMBER)
		put(c, -w * 0.32 + i * w * 0.16, y + 1.2, -3.4, 1.1, 1.1, 1.1, tone, GLOW, i, 0.6)
	end
	for i = 0, 2 do
		put(c, -w * 0.25 + i * w * 0.25, 6.4, 3.3, 2.2, 3, 0.2, if i == 1 then color else lit(color, 0.4), SHEET)
		put(c, -w * 0.25 + i * w * 0.25, 6.4, 3.2, 1, 1, 0.24, BRASS, SHEET, 0, 0, pi / 4)
	end
	barrel(c, w / 2 + 1.2, 0, -2.4, 1.9, nil, rgb(130, 220, 255))
end
function GOODS.trade(c, w, y, color)
	-- cân đồng, cuộn vải, rương
	put(c, -w * 0.2, y + 0.9, -3.4, 0.24, 1.8, 0.24, BRASS, METAL)
	put(c, -w * 0.2, y + 1.7, -3.4, 2.8, 0.2, 0.24, BRASS, METAL, 0, 0, 0.12)
	for _, s in { -1, 1 } do
		put(c, -w * 0.2 + s * 1.3, y + 1 + s * 0.16, -3.4, 0.9, 0.16, 0.9, BRASS, METAL)
		put(c, -w * 0.2 + s * 1.3, y + 1.24 + s * 0.16, -3.4, 0.5, 0.36, 0.5, if s > 0 then rgb(255, 214, 90) else rgb(120, 214, 240), SOFT, 0.4)
	end
	for i, tone in { rgb(222, 86, 96), rgb(96, 160, 226), rgb(250, 206, 110) } do
		put(c, w * 0.02 + i * w * 0.08, y + 0.45, -3.4, 0.9, 0.9, 2, tone, SHEET, 0, 0, 0.4)
	end
	crate(c, w / 2 + 1.3, 0, -2.4, 2.3, nil, 0.3)
	barrel(c, w / 2 + 1.2, 0, 0.6, 1.9)
end

--[[ Quầy vẽ quanh bút c, mặt hướng -Z. w: ngang, look: { Post, Roof = { a, b } }, kind: loại hàng trong GOODS, n: số nhịp mái ]]
function Goods.booth(c: Pen, w: number, look, kind: string, n: number)
	local post, a, b = look.Post :: Color3, look.Roof[1] :: Color3, look.Roof[2] :: Color3
	local half = w / 2
	for _, s in { -1, 1 } do
		put(c, s * half, 5, 4, 0.9, 10.2, 0.9, post, BEAM)
		put(c, s * half, 4.4, -4, 0.9, 9, 0.9, post, BEAM)
		put(c, s * half, 0.4, -4, 1.4, 0.9, 1.4, dim(post, 0.25), TIMBER)
		limb(c, V(s * half, 7, -4), V(s * (half - 2), 8.8, -4), 0.4, dim(post, 0.15), TIMBER)
		put(c, s * half, 5, 0, 0.5, 0.5, 8, dim(post, 0.15), TIMBER)
	end
	-- vách sau ghép ván hai tông
	put(c, 0, 4.4, 4, w - 0.6, 8.4, 0.5, a:Lerp(Color3.new(), 0.45), { Material = M.WoodPlanks })
	put(c, 0, 8.4, 3.8, w - 0.4, 0.5, 0.6, post, TIMBER)
	-- quầy: chân, mặt gỗ, khăn phủ có viền
	put(c, 0, 1.5, -3.4, w - 1, 3, 1.9, dim(post, 0.06), { Material = M.WoodPlanks })
	put(c, 0, 0.35, -3.4, w - 0.7, 0.7, 2.2, dim(post, 0.3), TIMBER)
	put(c, 0, 3.2, -3.4, w - 0.2, 0.44, 2.8, rgb(226, 184, 126), { Material = M.Wood })
	put(c, 0, 2.6, -4.66, w * 0.34, 1.7, 0.2, b, SHEET)
	put(c, 0, 1.7, -4.66, w * 0.34, 0.34, 0.26, BRASS, SHEET)
	put(c, 0, 3.44, -3.4, w * 0.34, 0.1, 2.9, b, SHEET)
	-- mái bạt: từng nhịp vải, mép trước rủ vạt lượn
	local step = (w + 1.6) / n
	for i = 1, n do
		local x, tone = (i - (n + 1) / 2) * step, if i % 2 == 1 then a else b
		put(c, x, 10, -0.6, step * 1.01, 0.3, 11.4, tone, { Material = M.Fabric }, 0, -0.2)
		put(c, x, 8.3, -6.16, step * 1.01, 1, 0.22, dim(tone, 0.06), SHEET)
		put(c, x, 7.7, -6.16, step * 0.6, 0.7, 0.2, dim(tone, 0.1), SHEET)
	end
	put(c, 0, 8.86, -6.05, w + 2, 0.3, 0.3, DARKWOOD, TIMBER)
	put(c, 0, 11.3, 4.7, w + 2, 0.4, 0.4, DARKWOOD, TIMBER)
	GOODS[kind](c, w, 3.45, a)
	local bulb = lantern(c, -half + 1.6, 6.9, -4.8, 0.9, rgb(255, 210, 124), IRON)
	put(c, half - 1.6, 6.9, -4.8, 0.8, 1, 0.8, rgb(255, 210, 124), GLOW)
	put(c, half - 1.6, 7.5, -4.8, 1.1, 0.3, 1.1, IRON, METAL)
	return bulb
end

-- Hàng rào của từng vùng: nhịp dọc X, dài long
local FENCE = {
	meadow = { rgb(176, 128, 82), M.Wood }, forest = { rgb(108, 82, 58), M.Wood }, desert = { rgb(186, 136, 84), M.Wood },
	snow = { rgb(122, 96, 82), M.Wood }, volcano = { rgb(70, 58, 64), M.Metal }, crystal = { rgb(104, 86, 158), M.Slate },
	swamp = { rgb(62, 66, 64), M.Metal }, sakura = { rgb(196, 58, 50), M.Wood }, thunder = { rgb(186, 114, 72), M.Metal }, sky = { rgb(242, 240, 234), M.Marble },
}
function Goods.fence(parent, cf, long: number, zoneId: string, k: number)
	local c = pen(parent, "Fence", cf)
	local look = FENCE[zoneId] or FENCE.meadow
	local tone, opts = look[1] :: Color3, { Material = look[2], Collide = false }
	local x = -long / 2
	put(c, x, 1.4, 0, 0.7, 4, 0.7, tone, opts, 0.1, 0, (k % 3 - 1) * 0.05)
	if zoneId == "desert" then
		-- cọc và dây thừng võng
		limb(c, V(x, 2.7, 0), V(0, 2, 0), 0.24, ROPE, SOFT)
		limb(c, V(0, 2, 0), V(-x, 2.7, 0), 0.24, ROPE, SOFT)
		put(c, x, 3.3, 0, 0.9, 0.5, 0.9, dim(tone, 0.2), opts, 0.5)
	elseif zoneId == "crystal" then
		put(c, x, 4, 0, 0.6, 1.3, 0.6, rgb(140, 226, 255), GLOW, 0.7)
		put(c, 0, 1.9, 0, long, 0.3, 0.2, rgb(150, 120, 214), opts)
	elseif zoneId == "thunder" then
		-- hai sợi dây đồng, sứ cách điện sáng trên đầu cọc
		put(c, x, 3.7, 0, 0.9, 0.7, 0.9, if k % 3 == 0 then rgb(255, 232, 110) else rgb(120, 132, 164), if k % 3 == 0 then GLOW else opts, 0.5)
		put(c, 0, 2.8, 0, long, 0.18, 0.18, lit(tone, 0.14), opts)
		put(c, 0, 1.5, 0, long, 0.18, 0.18, dim(tone, 0.1), opts)
	elseif zoneId == "sky" then
		-- lan can cẩm thạch viền vàng
		put(c, x, 3.6, 0, 1, 0.4, 1, rgb(240, 196, 96), opts)
		put(c, 0, 2.7, 0, long, 0.5, 0.8, tone, opts)
		put(c, 0, 1.3, 0, 0.6, 2.4, 0.6, dim(tone, 0.06), opts, pi / 4)
	elseif zoneId == "swamp" then
		-- rào sắt nghĩa trang xiêu vẹo, đầu nhọn
		local tilt = (k % 3 - 1) * 0.07
		put(c, 0, 2.7, 0, long * 1.02, 0.26, 0.26, tone, opts, 0, 0, tilt)
		put(c, 0, 1, 0, long * 1.02, 0.26, 0.26, dim(tone, 0.1), opts, 0, 0, tilt)
		for i = -1, 1 do
			put(c, i * long / 3.4, 1.9, 0, 0.24, 3.4 + (k + i) % 2 * 0.5, 0.24, tone, opts, pi / 4, 0, tilt)
		end
	else
		put(c, 0, 2.6, 0.1, long * 1.04, 0.42, 0.3, lit(tone, 0.12), opts, 0, 0, (k % 2 - 0.5) * 0.06)
		put(c, 0, 1.3, 0.1, long * 1.04, 0.42, 0.3, dim(tone, 0.08), opts, 0, 0, (k % 3 - 1) * 0.05)
		if zoneId == "snow" then
			put(c, x, 3.6, 0, 1, 0.5, 1, rgb(250, 253, 255), { Material = M.Snow, Collide = false }, 0.4)
			put(c, 0, 2.95, 0.1, long * 0.9, 0.3, 0.5, rgb(250, 253, 255), { Material = M.Snow, Collide = false })
		elseif zoneId == "sakura" then
			put(c, x, 3.6, 0, 1, 0.36, 1, rgb(58, 46, 56), opts)
		elseif zoneId == "volcano" then
			put(c, x, 3.8, 0, 0.42, 1.2, 0.42, tone, opts, 0.6)
		elseif k % 4 == 0 then
			put(c, x + 0.2, 0.5, -0.4, 1.7, 1.3, 1.2, if zoneId == "forest" then rgb(96, 146, 76) else rgb(118, 184, 88), SHEET, 0.5)
		end
	end
	return c.M
end

-- Biển chỉ đường: cột và các tấm mũi tên { chữ, hướng nhìn Vector2, màu }
function Goods.signpost(parent, cf, boards: { any })
	local c = pen(parent, "Signpost", cf)
	put(c, 0, 0.2, 0, 1.8, 1, 1.7, STONE, ROCK, 0.4)
	put(c, 0, 4, 0, 0.6, 8.4, 0.6, WOOD, BEAM, 0.1)
	put(c, 0, 8.3, 0, 0.9, 0.4, 0.9, DARKWOOD, TIMBER, 0.5)
	for i, b in boards do
		local yaw = math.atan2(-b[2].Y, b[2].X)
		local here = CFrame.new(cf.Position) * CF(0, 8.4 - i * 1.7, 0) * A(0, yaw, 0)
		local d: Pen = { M = c.M, CF = here, S = 1 }
		local board = put(d, 1, 0, 0, 5.4, 1.35, 0.5, rgb(206, 156, 98), PLANK)
		put(d, 3.9, 0, 0, 0.96, 0.96, 0.48, rgb(206, 156, 98), PLANK, 0, 0, pi / 4)
		put(d, -1.4, 0, 0, 0.44, 1.5, 0.6, b[3], SHEET)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 30
			gui.MaxDistance = 90
			gui.LightInfluence = 1
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency = 1
			text.Size = UDim2.fromScale(0.8, 0.86)
			text.Position = UDim2.fromScale(if face == Enum.NormalId.Front then 0.02 else 0.18, 0.07)
			text.Font = Enum.Font.FredokaOne
			text.TextScaled = true
			text.TextColor3 = rgb(74, 46, 30)
			text.Text = b[1]
			text.Parent = gui
			gui.Parent = board
		end
	end
	return c.M
end

return Goods
