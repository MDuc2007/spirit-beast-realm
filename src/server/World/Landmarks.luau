-- Công trình tại các địa danh. Mỗi hàm nhận cf mặt đất, mặt hướng về đường chính.
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)
local part, pillar, box = Build.part, Build.pillar, Props.box
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local M = Enum.Material
local rgb = Color3.fromRGB

local L = {}

function L.windmill(m, cf)
	local wood, wall = rgb(110, 76, 52), rgb(246, 236, 214)
	pillar(m, 8.4, 2, cf * CF(0, 0.6, 0), rgb(150, 154, 166))
	for i = 0, 3 do
		pillar(m, 7 - i * 0.9, 7, cf * CF(0, 3 + i * 6.6, 0), if i % 2 == 0 then wall else rgb(232, 214, 184))
	end
	pillar(m, 6.8, 1, cf * CF(0, 13, 0), wood)
	for i = 0, 3 do
		pillar(m, 6 - i * 1.5, 2, cf * CF(0, 27.2 + i * 2, 0), rgb(212, 82, 68):Lerp(rgb(255, 200, 150), i * 0.08))
	end
	local hub = cf * CF(0, 22, -6.6)
	local blades = Build.model(m, "Blades")
	blades:AddTag("SpinZ")
	local core = part(blades, V(2.4, 2.4, 2.4), hub, wood, { Collide = false })
	blades.PrimaryPart = core
	for i = 0, 3 do
		local rot = hub * A(0, 0, rad(i * 90 + 20))
		part(blades, V(0.8, 17, 0.6), rot * CF(0, 8.5, -0.6), wood, { Collide = false })
		part(blades, V(4, 13, 0.3), rot * CF(2.2, 10, -0.6), rgb(255, 250, 236), { Collide = false })
		part(blades, V(4, 0.8, 0.5), rot * CF(2.2, 10, -0.6), wood, { Collide = false })
	end
	box(m, cf, -2.6, 0.8, -8.2, 5.2, 7.4, 1.6, wood)
	box(m, cf, -1.8, 1, -8.4, 3.6, 6, 0.6, rgb(74, 50, 42))
	for _, x in { -5.4, 4.2 } do
		box(m, cf, x, 1.6, -9, 2.6, 2.6, 2.6, rgb(226, 188, 96))
	end
	for _, y in { 15.5, 9.5 } do
		box(m, cf, -1.4, y, -6.8 + (y - 9.5) * 0.1, 2.8, 2.4, 0.8, rgb(255, 226, 140), { Material = M.Neon, Collide = false })
	end
end

function L.circle(m, cf)
	pillar(m, 17, 0.8, cf * CF(0, 0.2, 0), rgb(150, 156, 168), { Material = M.Slate })
	pillar(m, 7, 1.2, cf * CF(0, 0.4, 0), rgb(120, 126, 142), { Material = M.Slate })
	for i = 0, 11 do
		if i ~= 7 then
			local at = cf * A(0, i / 12 * math.pi * 2, 0) * CF(0, 0, -16)
			part(m, V(3.6, 11 + (i % 3) * 2, 2.4), at * CF(0, 5, 0) * A(0, 0, rad((i % 5) - 2)), rgb(144, 150, 162), { Material = M.Slate })
			part(m, V(0.9, 3, 2.6), at * CF(0, 6.4, 0), rgb(120, 236, 255), { Material = M.Neon, Shadow = false, Collide = false })
			if i % 3 == 0 then
				part(m, V(10, 2, 3), at * A(0, rad(-15), 0) * CF(0, 12, 0.6), rgb(134, 140, 154), { Material = M.Slate })
			end
		end
	end
end

function L.tower(m, cf)
	pillar(m, 9, 2, cf * CF(0, 0, 0), rgb(130, 136, 150), { Material = M.Cobblestone })
	pillar(m, 6, 24, cf * CF(0, 12, 0), rgb(168, 174, 188), { Material = M.Brick })
	pillar(m, 8.4, 1.6, cf * CF(0, 24.5, 0), rgb(110, 76, 52), { Material = M.WoodPlanks })
	for i = 0, 7 do
		local at = cf * A(0, i / 8 * math.pi * 2, 0)
		part(m, V(2.6, 2.6, 1.4), at * CF(0, 26.4, -7.6), rgb(150, 156, 170), { Material = M.Brick })
	end
	-- cầu thang xoắn
	for i = 0, 21 do
		part(m, V(4.6, 0.7, 2.8), cf * A(0, i * 0.36, 0) * CF(8, 1 + i * 1.08, 0), rgb(128, 90, 60), { Material = M.WoodPlanks })
	end
	local beacon = part(m, V(4, 4, 4), cf * CF(0, 31, 0), rgb(255, 214, 110), { Material = M.Neon, Shape = "Ball", Shadow = false })
	Build.light(beacon, rgb(255, 214, 110), 50, 2)
end

function L.bigtree(m, cf)
	local bark = rgb(104, 74, 54)
	for i = 0, 4 do
		pillar(m, 9 - i * 1.3, 13, cf * CF(math.sin(i) * 1.2, 5 + i * 11, math.cos(i) * 1.2), bark, { Material = M.Wood })
	end
	for i = 0, 7 do
		local at = cf * A(0, i / 8 * math.pi * 2, 0)
		part(m, V(4, 5, 17), at * CF(0, 0.4, -13) * A(rad(-14), 0, 0), bark, { Material = M.Wood, Shape = "Ball" })
	end
	for i = 0, 9 do
		local at = cf * A(0, i * 0.94, 0) * CF(0, 52 + (i % 3) * 7, -17 + (i % 2) * 5)
		part(m, V(27, 17, 27), at, rgb(60, 150, 84):Lerp(rgb(150, 230, 110), (i % 4) * 0.14), { Material = M.LeafyGrass, Shape = "Ball", Collide = false })
	end
	part(m, V(34, 22, 34), cf * CF(0, 72, 0), rgb(120, 210, 110), { Material = M.LeafyGrass, Shape = "Ball", Collide = false })
	for i = 0, 9 do
		local at = cf * A(0, i * 0.7, 0) * CF(0, 26 + (i % 5) * 4, -15 - (i % 3) * 4)
		part(m, V(1.3, 1.3, 1.3), at, rgb(190, 255, 140), { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
	end
end

function L.shrine(m, cf)
	local red = rgb(196, 62, 54)
	part(m, V(26, 1.4, 22), cf * CF(0, 0.4, 0), rgb(120, 134, 118), { Material = M.Cobblestone })
	for _, x in { -9, 9 } do
		pillar(m, 1.2, 18, cf * CF(x, 9, -9), red, { Material = M.Wood })
	end
	part(m, V(26, 1.8, 2.6), cf * CF(0, 18, -9), red, { Material = M.Wood })
	part(m, V(30, 1.2, 3.4), cf * CF(0, 19.4, -9), rgb(52, 46, 58), { Material = M.Wood })
	part(m, V(21, 1.2, 1.8), cf * CF(0, 14.4, -9), red, { Material = M.Wood })
	part(m, V(12, 8, 9), cf * CF(0, 5, 5), rgb(230, 218, 190), { Material = M.Plaster })
	for _, s in { -1, 1 } do
		part(m, V(16, 5, 7), cf * CF(0, 11.4, 5 + s * 3.5) * A(0, if s < 0 then 0 else math.pi, 0), rgb(66, 104, 84), { Shape = "Wedge", Material = M.Slate })
	end
	local orb = part(m, V(2, 2, 2), cf * CF(0, 4.6, -0.6), rgb(140, 255, 170), { Material = M.Neon, Shape = "Ball", Shadow = false })
	Build.light(orb, rgb(140, 255, 170), 28, 1.8)
end

function L.ruins(m, cf, rng, zone)
	local stone = rgb(128, 124, 134):Lerp(zone.Color, 0.14)
	part(m, V(30, 1.2, 26), cf * CF(0, 0.2, 0), stone:Lerp(Color3.new(), 0.2), { Material = M.Cobblestone })
	for i = 0, 7 do
		local x, z = -12 + (i % 4) * 8, if i < 4 then -10 else 10
		local h = 4 + rng:NextNumber() * 11
		pillar(m, 1.6, h, cf * CF(x, h / 2, z), stone, { Material = M.Slate })
		if h > 11 then
			part(m, V(4.4, 1, 4.4), cf * CF(x, h + 0.4, z), stone, { Material = M.Slate })
		end
	end
	pillar(m, 1.6, 12, cf * CF(3, 1.8, 2) * A(rad(88), rad(30), 0), stone, { Material = M.Slate })
	part(m, V(7, 3.2, 4), cf * CF(-4, 2.2, 0), rgb(70, 64, 76), { Material = M.Metal })
	local fire = part(m, V(2.4, 2.4, 2.4), cf * CF(-4, 4.6, 0), zone.Color, { Material = M.Neon, Shape = "Ball", Shadow = false })
	Build.light(fire, zone.Color, 30, 1.8)
end

function L.pyramid(m, cf)
	for i = 0, 10 do
		local w = 58 - i * 5
		part(m, V(w, 4, w), cf * CF(0, 1 + i * 4, 0), if i % 2 == 0 then rgb(226, 178, 108) else rgb(240, 198, 128), { Material = M.Sandstone })
	end
	local tip = part(m, V(5, 5, 5), cf * CF(0, 48.5, 0) * A(rad(45), 0, rad(35)), rgb(255, 214, 90), { Material = M.Neon, Shadow = false })
	Build.light(tip, rgb(255, 214, 90), 60, 2)
	part(m, V(12, 14, 6), cf * CF(0, 7, -29), rgb(200, 150, 90), { Material = M.Sandstone })
	part(m, V(7, 10, 6.4), cf * CF(0, 5, -29), rgb(30, 24, 34), {})
	for _, x in { -13, 13 } do
		pillar(m, 1.8, 17, cf * CF(x, 8.5, -34), rgb(236, 192, 122), { Material = M.Sandstone })
		part(m, V(2.4, 2.4, 2.4), cf * CF(x, 18.4, -34), rgb(90, 240, 255), { Material = M.Neon, Shape = "Ball", Shadow = false })
	end
end

function L.oasis(m, cf, rng)
	pillar(m, 21, 1, cf * CF(0, -0.1, 0), rgb(110, 180, 90), { Material = M.Grass })
	pillar(m, 14, 1, cf * CF(0, 0.2, 0), rgb(70, 200, 230), { Material = M.Glass, Transparency = 0.25, Collide = false })
	for i = 0, 6 do
		Props.palm(m, cf * A(0, i * 0.9, 0) * CF(0, 0, -17.5), 0.9 + rng:NextNumber() * 0.6, nil)
	end
	for i = 0, 5 do
		Props.flowers(m, cf * A(0, i * 1.05 + 0.4, 0) * CF(0, 0.3, -17), 1.3, rng)
	end
end

-- Bộ xương rồng nằm dài theo trục Z, đầu ở -Z
function L.bones(m, cf)
	local bone, shade = rgb(248, 240, 220), rgb(214, 202, 178)
	for i = 0, 8 do
		local z, w = -13 + i * 4.4, 8 - math.abs(i - 2.5) * 1.1
		local top = 12 - math.max(0, i - 3) * 1.9
		box(m, cf, -1.3, top - 1.3, z, 2.6, 2.6, 3.6, bone)
		box(m, cf, -0.5, top + 1.3, z + 0.8, 1, if i < 5 then 2.4 else 1.2, 1.8, shade)
		if i < 6 then
			for _, s in { -1, 1 } do
				box(m, cf, if s > 0 then 1.3 else -w, top - 1, z + 1, w - 1.3, 1.2, 1.4, bone)
				box(m, cf, if s > 0 then w - 0.4 else -w - 0.9, 2.2, z + 1, 1.3, top - 2.4, 1.4, bone)
				box(m, cf, if s > 0 then w - 3 else -w + 0.4, 1, z + 1, 2.6, 1.3, 1.4, shade)
			end
		end
	end
	for i = 0, 3 do
		box(m, cf, -1 + i * 0.2, 0, 26.6 + i * 3.2, 2 - i * 0.4, 2 - i * 0.4, 2.8, bone)
	end
	-- cổ và sọ gục xuống đất
	for i = 0, 2 do
		box(m, cf, -1.2, 9 - i * 2.4, -17 - i * 2.6, 2.4, 2.4, 3, bone)
	end
	box(m, cf, -4.4, 1.4, -31, 8.8, 7, 7, bone)
	box(m, cf, -3.2, 1.4, -37.6, 6.4, 4, 6.6, bone)
	box(m, cf, -3, -0.4, -36.6, 6, 1.6, 11, shade)
	box(m, cf, -3.6, 5.4, -33.4, 7.2, 1.4, 2.4, shade)
	for _, s in { -1, 1 } do
		box(m, cf, if s > 0 then 1.6 else -3.6, 4.6, -31.3, 2, 2.2, 1, rgb(44, 32, 46), { Collide = false })
		box(m, cf, if s > 0 then 4 else -4.6, 4.4, -29.6, 0.6, 2, 2, rgb(44, 32, 46), { Collide = false })
		box(m, cf, if s > 0 then 0.8 else -2, 4.6, -37.8, 1.2, 0.9, 0.6, rgb(44, 32, 46), { Collide = false })
		box(m, cf, if s > 0 then 2.6 else -4.4, 7.6, -26, 1.8, 1.8, 4, shade)
		box(m, cf, if s > 0 then 2.8 else -4.2, 8.6, -22.6, 1.4, 1.4, 4, bone)
		for k = 0, 2 do
			box(m, cf, if s > 0 then 2.2 else -3, 0.2, -37.2 + k * 2, 0.8, 1.6, 0.9, bone)
		end
	end
end

function L.ship(m, cf)
	local at = cf * CF(0, 1.6, 2) * A(rad(5), 0, rad(9))
	Props.ship(m, at, { Hull = rgb(128, 96, 84), Sail = rgb(214, 226, 240), Flag = rgb(112, 170, 214), Torn = true })
	-- tuyết phủ mạn tàu và băng giữ thân tàu
	local snow, ice = rgb(250, 253, 255), rgb(170, 226, 255)
	box(m, at, -6.8, 11, 7, 13.6, 0.8, 13, snow)
	box(m, at, -5, 4.2, -18, 5, 0.8, 11, snow, { Collide = false })
	box(m, at, -2.6, 33, -1.8, 5.2, 0.6, 5.2, snow)
	for i, spot in { { -10, -12 }, { -9, 2 }, { -10, 13 }, { 8, -15 }, { 9, -2 }, { 8, 11 }, { -2, -29 }, { 1, 22 } } do
		local h = 4 + (i * 5) % 7
		box(m, cf, spot[1] - 2, -1, spot[2] - 2, 4, h, 4, ice, { Material = M.Glass, Transparency = 0.12 })
		box(m, cf, spot[1] - 3 + i % 2 * 4, -1, spot[2] + 1, 3, h * 0.6, 3, ice:Lerp(rgb(255, 255, 255), 0.4), { Material = M.Glass, Transparency = 0.12 })
	end
	pillar(m, 25, 1, cf * CF(0, -0.35, 0), rgb(186, 228, 250))
end

function L.gate(m, cf, _, zone)
	local c = zone.Color
	pillar(m, 15, 1.2, cf * CF(0, 0.3, 0), rgb(120, 130, 160):Lerp(c, 0.2), { Material = M.Slate })
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		part(m, V(4.6, 7.4, 4.6), cf * CF(math.cos(a) * 12, 14 + math.sin(a) * 12, 0) * A(0, 0, a), rgb(150, 164, 200):Lerp(c, 0.25), { Material = if zone.Id == "snow" then M.Ice else M.Slate })
	end
	local portal = pillar(m, 9.8, 0.6, cf * CF(0, 14, 0) * A(rad(90), 0, 0), c, { Material = M.Neon, Transparency = 0.35, Collide = false, Shadow = false })
	Build.light(portal, c, 44, 2)
end

function L.altar(m, cf)
	for i = 0, 3 do
		pillar(m, 17 - i * 3.6, 2, cf * CF(0, 0.6 + i * 1.9, 0), rgb(72, 58, 66):Lerp(rgb(120, 60, 50), i * 0.14), { Material = M.Basalt })
	end
	for i = 0, 5 do
		local at = cf * A(0, i / 6 * math.pi * 2, 0) * CF(0, 0, -14)
		part(m, V(2.4, 15, 2.4), at * CF(0, 7.4, 0) * A(rad(12), 0, 0), rgb(54, 42, 50), { Material = M.Basalt })
		part(m, V(1.7, 3, 1.7), at * CF(0, 15.6, 1.6), rgb(255, 130, 40), { Material = M.Neon, Shape = "Ball", Shadow = false })
	end
	local fire = part(m, V(6, 8, 6), cf * CF(0, 11.4, 0), rgb(255, 110, 36), { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
	part(m, V(3.4, 6, 3.4), cf * CF(0, 12, 0), rgb(255, 224, 110), { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
	Build.light(fire, rgb(255, 120, 50), 55, 3)
end

function L.nest(m, cf)
	local dark = rgb(98, 70, 58)
	pillar(m, 13, 1.6, cf * CF(0, 0.4, 0), rgb(70, 54, 54))
	-- vành tổ bằng cành khô xếp chồng
	for i = 0, 15 do
		local at = cf * A(0, i / 16 * math.pi * 2, 0) * CF(0, 0, -13.4)
		part(m, V(6.6, 2.4, 3), at * CF(0, 1.4 + (i % 2) * 0.7, 0), if i % 3 == 0 then dark:Lerp(rgb(190, 140, 90), 0.3) else dark)
		part(m, V(7, 2, 2.2), at * CF((i % 3) - 1, 3.4 + (i % 3) * 0.6, 0.5) * A(0, rad((i % 5) * 9 - 18), 0), dark:Lerp(rgb(170, 120, 80), (i % 4) * 0.12))
		if i % 4 == 1 then
			part(m, V(1.2, 5, 1.2), at * CF(1, 5, -1), dark)
		end
	end
	for i, egg in { { -4.6, -3, rgb(196, 54, 58) }, { 4.4, -4, rgb(104, 58, 108) }, { 0.4, 4.6, rgb(222, 120, 60) } } do
		local at = cf * CF(egg[1], 1.2, egg[2])
		local c: Color3 = egg[3]
		box(m, at, -2, 0, -2, 4, 1, 4, c:Lerp(rgb(24, 20, 52), 0.25))
		box(m, at, -3, 1, -2, 6, 3, 4, c)
		box(m, at, -2, 1, -3, 4, 3, 6, c)
		box(m, at, -2, 4, -2, 4, 2, 4, c:Lerp(rgb(255, 255, 255), 0.12))
		box(m, at, -1, 6, -1, 2, 1, 2, c:Lerp(rgb(255, 255, 255), 0.28))
		box(m, at, -1.4 + i % 2, 2, -3.2, 1.4, 1.4, 0.4, rgb(255, 180, 70), { Material = M.Neon, Collide = false })
		box(m, at, 2.9, 1.4 + i % 2, -1, 0.4, 1.4, 1.4, rgb(255, 180, 70), { Material = M.Neon, Collide = false })
		box(m, at, -1, 4.4, -2.2, 1, 1, 0.4, rgb(255, 220, 110), { Material = M.Neon, Collide = false })
	end
	local glow = part(m, V(1, 1, 1), cf * CF(0, 8, 0), rgb(255, 140, 60), { Transparency = 1, Collide = false })
	Build.light(glow, rgb(255, 140, 60), 34, 1.6)
end

function L.spire(m, cf)
	local colors = { rgb(190, 110, 255), rgb(120, 230, 255), rgb(255, 130, 230) }
	pillar(m, 15, 1.4, cf * CF(0, 0.3, 0), rgb(120, 96, 170), { Material = M.Slate })
	for i = 0, 6 do
		local h = if i == 0 then 52 else 16 + (i % 3) * 8
		local at = if i == 0 then cf else cf * A(0, i * 1.05, 0) * CF(0, 0, -7) * A(rad(-15), 0, 0)
		local w = if i == 0 then 7 else 4
		part(m, V(w, h, w), at * CF(0, h / 2 - 1, 0) * A(0, rad(45), 0), colors[i % 3 + 1], { Material = M.Glass, Transparency = 0.2 })
		part(m, V(w * 0.5, h * 0.94, w * 0.5), at * CF(0, h / 2 - 1, 0), colors[(i + 1) % 3 + 1], { Material = M.Neon, Collide = false, Shadow = false })
	end
	local ring = part(m, V(3, 3, 3), cf * CF(0, 57, 0), rgb(255, 255, 255), { Material = M.Neon, Shape = "Ball", Shadow = false })
	Build.light(ring, colors[1], 60, 3)
end

function L.skyisle(m, cf, rng)
	-- bậc đá nổi dẫn lên đảo
	for i = 0, 11 do
		part(m, V(6, 1.4, 6), cf * A(0, i * 0.5, 0) * CF(0, 2 + i * 3, -19 + i * 0.4), rgb(136, 108, 190), { Material = M.Slate })
	end
	local top = cf * CF(0, 38, 0)
	part(m, V(34, 12, 34), top * CF(0, -6, 0), rgb(98, 74, 150), { Shape = "Ball", Material = M.Slate })
	part(m, V(18, 18, 18), top * CF(0, -13, 0), rgb(76, 56, 124), { Shape = "Ball", Material = M.Slate })
	pillar(m, 16.4, 1.6, top * CF(0, -0.8, 0), rgb(130, 200, 150), { Material = M.Grass })
	Props.blossom(m, top * CF(-4, 0, 5), 1.7, nil)
	Props.crystal(m, top * CF(7, 0, -4), 1, rng)
	for i = 0, 3 do
		Props.flowers(m, top * A(0, i * 1.6, 0) * CF(0, 0, -10), 1.4, rng)
	end
end

-- Nghĩa địa: hàng bia nghiêng, hầm mộ và hàng rào sắt
function L.graveyard(m, cf)
	local stone, iron = rgb(122, 130, 120), rgb(52, 50, 58)
	part(m, V(36, 0.8, 32), cf * CF(0, 0, 0), rgb(84, 92, 66), { Material = M.Ground })
	for i = 0, 7 do
		local at = cf * CF(-12 + (i % 4) * 8, 0.3, if i < 4 then -9 else -1) * A(0, 0, rad((i * 7 % 5) * 4 - 8))
		box(m, at, -1.5, -0.4, -0.5, 3, 4 + i % 3, 1, stone)
		box(m, at, -1, 3.6 + i % 3, -0.5, 2, 0.8, 1, stone)
		box(m, at, -1.4, 0, -4.4, 2.8, 0.6, 3.6, rgb(104, 88, 62), { Collide = false })
	end
	box(m, cf, -6, 0, 6, 12, 8, 9, stone)
	box(m, cf, -7, 8, 5, 14, 1.4, 11, stone:Lerp(Color3.new(), 0.25))
	box(m, cf, -4.6, 9.4, 6.4, 9.2, 1.6, 8.2, stone:Lerp(Color3.new(), 0.15))
	box(m, cf, -2, 0.4, 5.6, 4, 6, 0.8, rgb(40, 44, 40))
	local lamp = box(m, cf, -0.7, 6.8, 5.2, 1.4, 1.4, 0.8, rgb(150, 255, 130), { Material = M.Neon, Collide = false })
	Build.light(lamp, rgb(150, 255, 130), 32, 1.8)
	for _, x in { -17, 17 } do
		box(m, cf, x - 0.3, 3, -15, 0.6, 0.6, 30, iron)
		for z = -15, 15, 6 do
			box(m, cf, x - 0.4, 0, z - 0.4, 0.8, 5, 0.8, iron)
		end
	end
end

-- Lều phù thuỷ trên chân gỗ, vạc thuốc sôi trước cửa
function L.witchhut(m, cf)
	local wood, dark, glow = rgb(108, 88, 68), rgb(68, 56, 50), rgb(150, 255, 110)
	for _, x in { -5, 5 } do
		for _, z in { 0, 9 } do
			part(m, V(1.6, 8, 1.6), cf * CF(x, 3, z) * A(0, 0, rad(x)), dark, { Material = M.Wood })
		end
	end
	box(m, cf, -8, 6, -4, 16, 1, 16, wood)
	local body = cf * CF(0, 7, 4.5) * A(0, 0, rad(-3))
	box(m, body, -6, 0, -5, 12, 9, 10, rgb(128, 108, 82))
	for i = 0, 5 do
		box(m, body, -8 + i * 1.3 + i * 0.3, 9 + i * 2.2, -7 + i * 1.2, 16 - i * 2.6, 2.2, 14 - i * 2.4, rgb(88, 74, 104):Lerp(dark, (i % 2) * 0.3))
	end
	box(m, body, -1.6, 0, -5.4, 3.2, 6, 0.6, dark)
	for _, x in { -4.6, 2.8 } do
		box(m, body, x, 3.4, -5.4, 1.9, 2.4, 0.6, rgb(255, 216, 110), { Material = M.Neon, Collide = false })
	end
	for i = 0, 4 do
		box(m, cf, -2, i * 1.3, -10 + i * 1.3, 4, 1, 1.6, wood)
	end
	pillar(m, 2.8, 3, cf * CF(9.5, 1.8, -8), rgb(46, 44, 54), { Material = M.Metal })
	local brew = pillar(m, 2.3, 0.4, cf * CF(9.5, 3.4, -8), glow, { Material = M.Neon, Collide = false })
	Build.light(brew, glow, 34, 2)
	for i = 0, 2 do
		part(m, V(1, 1, 1) * (1.3 - i * 0.3), cf * CF(9 + i % 2, 5 + i * 1.6, -8), glow, { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false, Transparency = 0.25 })
	end
end

-- Chùa năm tầng mái cong
function L.pagoda(m, cf)
	local red, roof, wall, gold = rgb(196, 56, 52), rgb(70, 62, 84), rgb(250, 240, 226), rgb(232, 186, 88)
	box(m, cf, -15, -1, -15, 30, 2.4, 30, rgb(188, 178, 172), { Material = M.Cobblestone })
	box(m, cf, -3.4, -0.6, -18, 6.8, 1.2, 3, rgb(206, 196, 188))
	for i = 0, 4 do
		local y, w = 1.4 + i * 9, 20 - i * 2.8
		box(m, cf, -w / 2 + 1.2, y, -w / 2 + 1.2, w - 2.4, 6.6, w - 2.4, wall)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				box(m, cf, x * (w / 2 - 1) - 0.7, y, z * (w / 2 - 1) - 0.7, 1.4, 6.6, 1.4, red)
			end
		end
		box(m, cf, -w / 2 - 3, y + 6.6, -w / 2 - 3, w + 6, 1.2, w + 6, roof)
		box(m, cf, -w / 2 - 0.6, y + 7.8, -w / 2 - 0.6, w + 1.2, 1.2, w + 1.2, roof)
		box(m, cf, -1.7, y + 0.6, -w / 2 + 0.8, 3.4, 4.6, 0.6, if i == 0 then rgb(110, 40, 40) else rgb(255, 220, 140), if i == 0 then nil else { Material = M.Neon, Collide = false })
	end
	box(m, cf, -0.8, 46.4, -0.8, 1.6, 8, 1.6, gold)
	for i = 0, 2 do
		box(m, cf, -2 + i * 0.4, 48 + i * 2, -2 + i * 0.4, 4 - i * 0.8, 0.7, 4 - i * 0.8, gold)
	end
	for _, x in { -11, 11 } do
		local lamp = box(m, cf, x - 1.3, 3.6, -14, 2.6, 2.6, 2.6, rgb(255, 170, 120), { Material = M.Neon })
		box(m, cf, x - 0.8, 1.4, -13.5, 1.6, 2.2, 1.6, rgb(150, 142, 146))
		box(m, cf, x - 2, 6.2, -14.7, 4, 1, 4, rgb(150, 142, 146))
		Build.light(lamp, rgb(255, 170, 120), 24, 1.4)
	end
end

-- Vòng cột đồng hút sét quanh lõi điện
function L.rods(m, cf)
	local stone, copper, spark = rgb(84, 96, 128), rgb(200, 144, 86), rgb(255, 230, 100)
	pillar(m, 17, 1.2, cf * CF(0, 0.2, 0), stone, { Material = M.Slate })
	pillar(m, 6, 2.4, cf * CF(0, 1.4, 0), stone:Lerp(Color3.new(), 0.2), { Material = M.Slate })
	local core = part(m, V(6, 6, 6), cf * CF(0, 9, 0), rgb(160, 210, 255), { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
	Build.light(core, rgb(160, 210, 255), 50, 2.4)
	for i = 0, 5 do
		local at = cf * A(0, i / 6 * math.pi * 2 + 0.5, 0) * CF(0, 0, -13.5)
		local h = 17 + (i * 5 % 4) * 3
		part(m, V(4, 4, 4), at * CF(0, 1.6, 0), stone, { Material = M.Slate })
		part(m, V(1.4, h, 1.4), at * CF(0, 3 + h / 2, 0), copper, { Material = M.Metal })
		for k = 1, 3 do
			part(m, V(3, 0.7, 3), at * CF(0, 3 + h * k / 3.6, 0), spark, { Material = M.Neon, Collide = false, Shadow = false })
		end
		part(m, V(2, 2, 2), at * CF(0, h + 4, 0), rgb(160, 210, 255), { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
	end
end

-- Đền cẩm thạch mái vàng, mặt trời trên nóc
function L.temple(m, cf)
	local white, gold = rgb(248, 244, 234), rgb(232, 190, 96)
	for i = 0, 2 do
		box(m, cf, -20 + i * 1.6, -1 + i * 1.1, -16 + i * 1.6, 40 - i * 3.2, 1.8, 32 - i * 3.2, white:Lerp(rgb(200, 186, 160), 0.3 - i * 0.1), { Material = M.Marble })
	end
	for _, z in { -11, 11 } do
		for x = -14, 14, 7 do
			pillar(m, 1.4, 15, cf * CF(x, 10, z), white, { Material = M.Marble })
			box(m, cf, x - 2, 16.6, z - 2, 4, 1, 4, gold)
		end
	end
	box(m, cf, -9, 2.6, -1, 18, 14, 11, white, { Material = M.Marble })
	box(m, cf, -2.6, 2.6, -1.4, 5.2, 9, 0.6, gold)
	for i = 0, 3 do
		box(m, cf, -18 + i * 4, 17.6 + i * 2, -14 + i * 0.6, 36 - i * 8, 2, 28 - i * 1.2, if i == 0 then gold else white)
	end
	local sun = part(m, V(6, 6, 2), cf * CF(0, 29, -8), rgb(255, 222, 120), { Material = M.Neon, Collide = false, Shadow = false })
	part(m, V(6, 6, 1.6), cf * CF(0, 29, -8) * A(0, 0, rad(45)), rgb(255, 240, 170), { Material = M.Neon, Collide = false, Shadow = false })
	Build.light(sun, rgb(255, 226, 140), 50, 2)
end

return L
