-- Xe hàng của Travelling Market: xe gỗ mái bạt, thùng quặng, giá kiếm và khinh khí cầu buộc phía trên để thấy từ xa.
local Build = require(script.Parent.Build)
local Hub = require(script.Parent.Hub)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb, rad = Color3.fromRGB, math.rad
local part, pillar = Build.part, Build.pillar
local RED, CREAM, WOOD, DARK, GOLD = rgb(214, 66, 84), rgb(255, 242, 214), rgb(150, 98, 60), rgb(98, 62, 42), rgb(255, 200, 76)

-- Khinh khí cầu: các tầng khối tròn xếp thành quả bóng sọc, giỏ mây và dây buộc
local function balloon(m, cf: CFrame)
	local rows = { { 3.4, 2.2 }, { 6.4, 2.6 }, { 8.8, 3.2 }, { 10, 4.4 }, { 9.4, 3.4 }, { 7.6, 2.8 }, { 4.6, 2 } }
	local y = 0
	for i, row in rows do
		pillar(m, row[1], row[2], cf * CF(0, y + row[2] / 2, 0), if i % 2 == 0 then CREAM else RED, { Material = M.Fabric, Collide = false })
		y += row[2]
	end
	pillar(m, 1.6, 1, cf * CF(0, y + 0.4, 0), GOLD, { Material = M.Metal, Collide = false })
	local flame = part(m, V(1.4, 2.2, 1.4), cf * CF(0, -2.4, 0), rgb(255, 170, 70), { Material = M.Neon, Collide = false, Shadow = false })
	Build.light(flame, rgb(255, 180, 90), 40, 1.8)
	part(m, V(4.6, 2.6, 4.6), cf * CF(0, -7, 0), WOOD, { Material = M.WoodPlanks, Collide = false })
	for _, x in { -2, 2 } do
		for _, z in { -2, 2 } do
			part(m, V(0.25, 6.4, 0.25), cf * CF(x, -3, z), DARK, { Material = M.Fabric, Collide = false, Shadow = false })
		end
	end
end

return function(parent: Instance, cf: CFrame, keeper: { string }): BasePart
	local m = Build.model(parent, "Caravan")
	-- thảm và xe
	part(m, V(22, 0.3, 15), cf * CF(0, 0.12, -5), RED:Lerp(rgb(0, 0, 0), 0.25), { Material = M.Fabric, Collide = false })
	part(m, V(20, 0.34, 13), cf * CF(0, 0.14, -5), rgb(236, 190, 110), { Material = M.Fabric, Collide = false })
	part(m, V(15, 1, 8), cf * CF(0, 2.6, 4), WOOD, { Material = M.WoodPlanks })
	part(m, V(15, 3.4, 0.6), cf * CF(0, 4.6, 7.7), DARK, { Material = M.WoodPlanks })
	for _, x in { -7.2, 7.2 } do
		part(m, V(0.6, 3, 8), cf * CF(x, 4.4, 4), DARK, { Material = M.WoodPlanks })
		part(m, V(0.7, 8, 0.7), cf * CF(x, 7, 0.4), DARK, { Material = M.Wood })
		part(m, V(0.7, 8, 0.7), cf * CF(x, 7, 7.6), DARK, { Material = M.Wood })
	end
	for _, x in { -5, 5 } do
		for _, z in { 0.2, 7.8 } do
			local wheel = pillar(m, 2.1, 0.8, cf * CF(x, 2.1, z) * A(rad(90), 0, 0), DARK, { Material = M.Wood })
			wheel.Name = "Wheel"
			pillar(m, 0.7, 1, cf * CF(x, 2.1, z) * A(rad(90), 0, 0), GOLD, { Material = M.Metal })
		end
	end
	-- mái vòm bằng các dải bạt đỏ, kem
	for i = 0, 4 do
		local x = -6.4 + i * 3.2
		local color = if i % 2 == 0 then RED else CREAM
		part(m, V(3.2, 0.6, 5.6), cf * CF(x, 11.6, 1.6) * A(rad(-16), 0, 0), color, { Material = M.Fabric })
		part(m, V(3.2, 0.6, 5.6), cf * CF(x, 11.6, 6.6) * A(rad(16), 0, 0), color, { Material = M.Fabric })
		part(m, V(3.2, 1.2, 0.4), cf * CF(x, 10.2, -1.1), color, { Material = M.Fabric, Collide = false })
	end
	-- quầy trước xe, thùng quặng
	part(m, V(12, 3, 1.8), cf * CF(0, 1.5, -2.6), WOOD, { Material = M.WoodPlanks })
	part(m, V(12.8, 0.4, 2.6), cf * CF(0, 3.2, -2.6), CREAM, { Material = M.Wood })
	for i, color in { rgb(190, 170, 160), rgb(120, 150, 255), rgb(255, 196, 80) } do
		local x = -4 + (i - 1) * 2.6
		part(m, V(1.5, 1.2, 1.5), cf * CF(x, 4, -2.6) * A(0, i, 0), rgb(98, 94, 112), { Material = M.Slate, Collide = false })
		part(m, V(0.7, 1.4, 0.7), cf * CF(x, 4.9, -2.6) * A(rad(14), i, rad(18)), color, { Material = M.Neon, Collide = false, Shadow = false })
	end
	for _, d in { { 9.4, -3, 0.3 }, { 10.6, 0.4, 0.8 }, { -10.2, -1, 0.5 } } do
		part(m, V(2.8, 2.8, 2.8), cf * CF(d[1], 1.4, d[2]) * A(0, d[3], 0), WOOD, { Material = M.WoodPlanks })
		part(m, V(3, 0.5, 3), cf * CF(d[1], 2.7, d[2]) * A(0, d[3], 0), DARK, { Material = M.Wood })
	end
	-- giá kiếm
	part(m, V(5, 0.5, 0.6), cf * CF(-10.6, 4.2, -5), DARK, { Material = M.Wood })
	for _, x in { -12.8, -8.4 } do
		part(m, V(0.5, 4.4, 0.5), cf * CF(x, 2.2, -5), DARK, { Material = M.Wood })
	end
	for i, color in { rgb(160, 220, 255), rgb(255, 214, 120), rgb(196, 140, 255) } do
		part(m, V(0.4, 4.4, 0.7), cf * CF(-12.2 + i * 0.8 * 1.0, 2.9, -5.4) * A(rad(10), 0, 0), color, { Material = M.Metal, Collide = false })
	end
	for _, x in { -7.2, 7.2 } do
		local lamp = part(m, V(1, 1.4, 1), cf * CF(x, 9, -1.4), rgb(255, 214, 130), { Material = M.Neon, Collide = false, Shadow = false })
		Build.light(lamp, rgb(255, 200, 120), 24, 1.4)
	end
	-- dây neo và khinh khí cầu
	part(m, V(0.3, 16, 0.3), cf * CF(0, 20, 4), CREAM, { Material = M.Fabric, Collide = false, Shadow = false })
	local air = Build.model(m, "Balloon")
	balloon(air, cf * CF(0, 38, 4))
	local sign = part(m, V(11, 2.4, 0.5), cf * CF(0, 13.6, -1.6), DARK, { Material = M.WoodPlanks })
	Build.label(sign, "Travelling Market", "Rare goods  •  Leaves soon!", GOLD, 1.2, 260, "merchant")
	return Hub.npc(m, cf * CF(0, 0, -0.6), keeper[1], keeper[2], "Rare goods", GOLD)
end
