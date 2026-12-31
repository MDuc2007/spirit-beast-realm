-- Thị trấn trung tâm. Trả về các điểm tương tác để service khác gắn chức năng.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Format)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Build = require(script.Parent.Build)
local Pen = require(script.Parent.Pen)
local Props = require(script.Parent.Props)

local part, pillar = Build.part, Build.pillar
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local M = Enum.Material
local rgb = Color3.fromRGB

local Hub = {}

-- CFrame tại góc deg, bán kính r, mặt (-Z) hướng về tâm
local function ring(deg: number, r: number, y: number?): CFrame
	local a = rad(deg)
	local pos = V(math.cos(a) * r, WorldMap.Base + (y or 0), math.sin(a) * r)
	return CFrame.lookAt(pos, V(0, pos.Y, 0))
end
Hub.ring = ring

function Hub.npc(parent: Instance, cf: CFrame, heroId: string, name: string, role: string, color: Color3)
	local anchor = part(parent, V(2, 5, 2), cf * CF(0, 2.5, 0), color, { Transparency = 1, Shadow = false, Name = name .. "Prompt" })
	Build.figure(anchor, "hero", heroId, cf)
	Build.label(anchor, name, role, color, 5.4, 70)
	return anchor
end

function Hub.egg(parent: Instance, cf: CFrame, egg)
	local m = Build.model(parent, "Egg_" .. egg.Id)
	pillar(m, 4.4, 1.4, cf * CF(0, 0.7, 0), rgb(92, 84, 128), { Material = M.Slate })
	pillar(m, 3.6, 1.2, cf * CF(0, 1.8, 0), egg.A, { Material = M.Neon, Transparency = 0.2, Shadow = false })
	pillar(m, 3, 1.4, cf * CF(0, 2.2, 0), rgb(120, 110, 160), { Material = M.Slate })
	local anchor = part(m, V(4, 6, 4), cf * CF(0, 5, 0), egg.A, { Transparency = 1, Collide = false, Shadow = false })
	Build.figure(anchor, "egg", egg.Id, cf * CF(0, 3.2, 0), 1.35)
	Build.light(anchor, egg.A, 24, 1.4)
	Build.label(anchor, egg.Name, Format.number(egg.Gems or egg.Cost) .. "  •  Lv." .. egg.Level, egg.A, 5.4, 80, if egg.Gems then "gem" else "coin")
	return anchor
end

-- Phần đất ngoài quảng trường: ruộng, xóm chài bên hồ, vườn và cây cối
function Hub.outskirts(m)
	local rng = Random.new(31)
	local wood, soil = rgb(160, 112, 72), rgb(122, 84, 58)
	-- ruộng rau phía tây nam
	local farm = ring(150, 98)
	for row = -1, 1 do
		part(m, V(26, 0.8, 5), farm * CF(0, 0.1, row * 9), soil, { Material = M.Ground, Shadow = false })
		for k = -2, 2 do
			local crop = farm * CF(k * 5, 0.5, row * 9)
			if row == 0 then
				part(m, V(2.4, 2, 2.4), crop * CF(0, 1, 0), rgb(236, 138, 52), { Material = M.SmoothPlastic, Collide = false })
				part(m, V(0.6, 0.9, 0.6), crop * CF(0, 2.4, 0), rgb(84, 140, 66), { Collide = false, Shadow = false })
			else
				part(m, V(2.6, 1.6, 2.6), crop * CF(0, 0.7, 0), rgb(112, 196, 88), { Material = M.LeafyGrass, Collide = false })
			end
		end
	end
	for _, side in { -1, 1 } do
		for k = -2, 2 do
			part(m, V(0.9, 3.4, 0.9), farm * CF(side * 16, 1.6, k * 7), wood, { Material = M.Wood })
		end
		for _, y in { 1.4, 2.7 } do
			part(m, V(0.5, 0.5, 29), farm * CF(side * 16, y, 0), wood, { Material = M.Wood, Shadow = false })
		end
	end
	-- bù nhìn và đống rơm
	local scare = farm * CF(9, 0, 4.6)
	part(m, V(0.7, 6, 0.7), scare * CF(0, 3, 0), wood, { Material = M.Wood })
	part(m, V(5, 0.7, 0.7), scare * CF(0, 4.4, 0), wood, { Material = M.Wood })
	part(m, V(2.4, 2.8, 1.4), scare * CF(0, 3.8, 0), rgb(196, 84, 74), { Collide = false })
	part(m, V(1.7, 1.7, 1.7), scare * CF(0, 6.2, 0), rgb(240, 208, 130), { Collide = false })
	part(m, V(3.2, 0.5, 3.2), scare * CF(0, 7.2, 0), rgb(206, 160, 84), { Collide = false })
	part(m, V(6, 4, 6), farm * CF(-24, 1.8, 8), rgb(240, 206, 110), { Material = M.Sand })
	part(m, V(4.4, 3, 4.4), farm * CF(-24, 5, 8), rgb(250, 220, 132), { Material = M.Sand })

	-- xóm chài gần hồ; phía 330 độ là đường ra ốc đảo nên chỉ có giàn phơi
	for i, deg in { 30, 330 } do
		local s = if deg == 30 then 1 else -1
		if i == 1 then
			Props.house(m, ring(deg + 2, 96), rgb(240, 232, 214), rgb(74, 128, 180), 1, true)
			Props.house(m, ring(deg + 7, 138), rgb(222, 236, 240), rgb(220, 150, 74), 1, false)
		end
		-- giàn phơi cá
		local rack = ring(deg - s * 10, 100)
		for _, x in { -4, 4 } do
			part(m, V(0.7, 5.4, 0.7), rack * CF(x, 2.6, 0), wood, { Material = M.Wood })
		end
		part(m, V(9.4, 0.5, 0.5), rack * CF(0, 5, 0), wood, { Material = M.Wood })
		for k = -1, 1 do
			part(m, V(1, 2.2, 0.5), rack * CF(k * 2.4, 3.6, 0), rgb(150, 190, 216), { Collide = false, Shadow = false })
		end
	end

	-- vườn phía nam: chòi gỗ, bồn hoa, ghế ngồi
	local garden = ring(90, 104)
	pillar(m, 12, 0.8, garden * CF(0, 0.1, 0), rgb(214, 204, 190), { Material = M.Cobblestone })
	for _, x in { -6.5, 6.5 } do
		for _, z in { -6.5, 6.5 } do
			part(m, V(1.2, 10, 1.2), garden * CF(x, 5.4, z), rgb(250, 244, 232), { Material = M.Wood })
		end
	end
	for i = 0, 3 do
		part(m, V(17 - i * 4, 1.4, 17 - i * 4), garden * CF(0, 11 + i * 1.4, 0), if i % 2 == 0 then rgb(214, 98, 104) else rgb(240, 236, 226), { Material = M.WoodPlanks })
	end
	for k = 0, 3 do
		part(m, V(7, 0.7, 6), ring(90, 62 + k * 9, 0.05), rgb(206, 200, 196), { Material = M.Cobblestone, Shadow = false })
	end
	for _, x in { -1, 1 } do
		part(m, V(7, 0.5, 2), garden * CF(x * 17, 1.7, 4), wood, { Material = M.WoodPlanks })
		part(m, V(7, 1.7, 0.4), garden * CF(x * 17, 3.2, 5), wood, { Material = M.WoodPlanks })
		Props.flowers(m, garden * CF(x * 14, 0, -6), 1.4, rng)
		Props.flowers(m, garden * CF(x * 19, 0, -3), 1.2, rng)
	end

	-- cây mọc tự nhiên quanh thị trấn, không theo hàng lối
	for _, tree in {
		{ "oak", 196, 60, 1.7 }, { "palm", 205, 72, 1.3 }, { "palm", 214, 54, 1.1 }, { "oak", 166, 74, 1.3 }, { "rock", 182, 50, 1.3 }, { "bush", 178, 66, 1.2 },
		{ "palm", 176, 296, 1.2 }, { "oak", 168, 299, 1.5 }, { "blossom", 152, 341, 1.2 }, { "rock", 186, 296, 1.1 }, { "birch", 152, 288, 1.3 },
		{ "oak", 158, 240, 1.4 }, { "birch", 152, 230, 1.2 }, { "blossom", 150, 178, 1.1 }, { "palm", 158, 104, 1.2 }, { "birch", 150, 120, 1.2 }, { "rock", 154, 165, 1 }, { "bush", 150, 252, 1.2 },
	} do
		local a = rad(tree[3] :: number)
		local x, z = math.cos(a) * (tree[2] :: number), math.sin(a) * (tree[2] :: number)
		Props[tree[1] :: string](m, CF(x, WorldMap.land(x, z) - 0.4, z) * A(0, rng:NextInteger(0, 3) * math.pi / 2, 0), tree[4], rng)
	end
end

function Hub.build(parent: Instance)
	local m = Build.model(parent, "Hub")
	local points = { npcs = {}, boards = {} }
	local center = CF(0, WorldMap.Base, 0)

	-- Quảng trường
	pillar(m, 56, 1.4, center * CF(0, -0.1, 0), rgb(166, 170, 186), { Material = M.Cobblestone })
	pillar(m, 53, 1.4, center * CF(0, 0.05, 0), rgb(196, 200, 216), { Material = M.Slate })
	pillar(m, 34, 1.4, center * CF(0, 0.2, 0), rgb(122, 116, 164), { Material = M.Slate })
	pillar(m, 32, 1.4, center * CF(0, 0.3, 0), rgb(226, 218, 208), { Material = M.Limestone })
	-- gạch hoa văn: hai vòng thoi quanh đài nước, cánh sao chỉ ra các cổng, viền gạch ấm ngoài cùng
	local tile: Pen.Pen = { M = m, CF = center * CF(0, 1.02, 0), S = 1 }
	local thin = { Material = M.Marble, Collide = false, Shadow = false }
	for i = 0, 11 do
		local a = i * math.pi / 6
		local x, z = math.cos(a), math.sin(a)
		Pen.put(tile, x * 24, 0.02, z * 24, 1.6, 0.3, 14, if i % 2 == 0 then rgb(150, 128, 214) else rgb(196, 170, 224), thin, -a + math.pi / 2)
		local b = a + math.pi / 12
		Pen.put(tile, math.cos(b) * 19.4, 0.04, math.sin(b) * 19.4, 3.4, 0.3, 3.4, rgb(236, 178, 118), thin, -b + math.pi / 4)
		Pen.put(tile, math.cos(b) * 28, 0.05, math.sin(b) * 28, 4.8, 0.3, 4.8, if i % 2 == 0 then rgb(120, 178, 214) else rgb(246, 236, 220), thin, -b + math.pi / 4)
		Pen.put(tile, math.cos(b) * 42, -0.24, math.sin(b) * 42, 17, 0.3, 1.4, if i % 2 == 0 then rgb(214, 200, 186) else rgb(178, 172, 194), thin, -b + math.pi / 2)
	end

	-- Đài phun nước + pha lê trung tâm: thành đá mười hai cạnh
	pillar(m, 12.6, 3, center * CF(0, 1.9, 0), rgb(88, 206, 240), { Material = M.Glass, Transparency = 0.2, Shadow = false })
	local rim: Pen.Pen = { M = m, CF = center, S = 1 }
	for i = 0, 11 do
		local a = i * math.pi / 6
		local x, z = math.cos(a) * 13.4, math.sin(a) * 13.4
		Pen.put(rim, x, 1.9, z, 7.3, 3.4, 1.8, if i % 2 == 0 then rgb(196, 186, 206) else rgb(178, 168, 196), { Material = M.Limestone }, -a + math.pi / 2)
		Pen.put(rim, x, 3.8, z, 7.6, 0.6, 2.4, rgb(236, 226, 220), { Material = M.Marble }, -a + math.pi / 2)
	end
	pillar(m, 5, 7, center * CF(0, 4, 0), rgb(170, 166, 204), { Material = M.Marble })
	pillar(m, 7, 1.2, center * CF(0, 7.8, 0), rgb(196, 192, 226), { Material = M.Marble })
	-- nước tràn từ bát trên xuống hồ
	for i = 0, 3 do
		local side = center * A(0, i * math.pi / 2, 0)
		part(m, V(4.4, 5.2, 0.6), side * CF(0, 5.6, -7), rgb(150, 220, 246), { Material = M.Glass, Transparency = 0.35, Collide = false, Shadow = false })
		part(m, V(0.9, 5, 0.4), side * CF(0.9, 5.6, -7.3), rgb(240, 251, 255), { Transparency = 0.3, Collide = false, Shadow = false })
		part(m, V(5.2, 0.4, 2.2), side * CF(0, 3.5, -7.8), rgb(244, 252, 255), { Transparency = 0.3, Collide = false, Shadow = false })
	end
	local crystal = Build.model(m, "CoreCrystal")
	local core = part(crystal, V(6, 13, 6), center * CF(0, 19, 0) * A(0, rad(45), 0), rgb(120, 220, 255), { Material = M.Glass, Transparency = 0.15, Collide = false })
	part(crystal, V(3.4, 14.6, 3.4), center * CF(0, 19, 0), rgb(190, 130, 255), { Material = M.Neon, Collide = false, Shadow = false })
	-- mỗi vùng một mảnh pha lê bay quanh lõi
	for i = 0, #Zones.List - 1 do
		local a = i / #Zones.List * math.pi * 2
		part(crystal, V(1.4, 3.6, 1.4), center * CF(math.cos(a) * 8, 18 + (i % 2) * 3, math.sin(a) * 8) * A(rad(14), a, rad(14)), Zones.List[i + 1].Color, { Material = M.Neon, Collide = false, Shadow = false })
	end
	crystal.PrimaryPart = core
	crystal:AddTag("SpinY")
	Build.light(core, rgb(150, 190, 255), 60, 2.4)
	Build.emitter(core, "sparkles_main.dds", rgb(190, 220, 255), { Rate = 14, Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.9, 0) })

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Anchored = true
	spawnPad.Size = V(14, 1, 14)
	spawnPad.CFrame = CFrame.lookAt(V(0, WorldMap.Base + 0.6, 36), V(0, WorldMap.Base + 0.6, 0))
	spawnPad.Transparency = 1
	spawnPad.CanCollide = false
	spawnPad.Neutral = true
	spawnPad.Parent = m

	for i = 0, 11 do
		Props.lamp(m, ring(15 + i * 30, 50, 0.6))
	end
	-- dây đèn màu giăng giữa các cột, dây cờ ở hai cửa đông tây
	local bulbs = { rgb(255, 214, 120), rgb(255, 150, 130), rgb(140, 220, 255), rgb(200, 160, 255) }
	for i = 0, 11 do
		local a, b = ring(15 + i * 30, 50, 11.4).Position, ring(45 + i * 30, 50, 11.4).Position
		if i % 2 == 0 then
			Props.garland(m, a, b, 1.6, 6, bulbs, true)
		else
			Props.garland(m, a, b, 1.4, 6, { rgb(246, 104, 104), rgb(255, 206, 96), rgb(110, 196, 240), rgb(252, 246, 232) })
		end
	end
	-- bồn hoa và ghế quanh quảng trường
	local bed = Random.new(5)
	for i = 0, 5 do
		Props.flowerbed(m, ring(i * 60, 48, 0.5), 8, 3, bed)
		for _, s in { -1, 1 } do
			Props.bench(m, ring(i * 60 + s * 9.5, 48, 0.6), nil)
		end
	end
	-- vòm hoa trên lối vào quảng trường
	for i, exit in WorldMap.HubExits do
		Props.arch(m, ring(exit.Angle, 56, 0), 7.4, if i % 2 == 0 then rgb(255, 214, 120) else rgb(255, 140, 180))
	end
	Props.well(m, ring(98, 72), rgb(206, 96, 74))
	Props.cart(m, ring(30, 64) * A(0, 0.6, 0), rgb(236, 110, 90))

	-- Cổng thành: đường tây ra đồng cỏ, đường bắc ra ốc đảo (đường đông ra hồ)
	for _, exit in WorldMap.HubExits do
		local zone, angle = exit.Zone, exit.Angle
		local gate = Props.gate(m, ring(angle, 116), zone.Color)
		local anchor = part(gate, V(1, 1, 1), ring(angle, 116, 26), zone.Color, { Transparency = 1, Collide = false, Shadow = false })
		Build.label(anchor, if exit.Isle then exit.Isle.Name else zone.Name, if exit.Isle then "Quiet fishing cove" else `Level {zone.Level} - {zone.MaxLevel}`, zone.Color, 3, 260)
		-- lát đường
		for k = 0, 6 do
			part(m, V(13, 0.7, 9.6), ring(angle, 60 + k * 10, 0.1), rgb(196, 194, 200):Lerp(zone.Color, 0.05 * k), { Material = M.Cobblestone, Shadow = false })
		end
		-- hàng rào cây thấp
		for _, side in { -8.4, 8.4 } do
			for _, r in { 77, 96 } do
				part(m, V(1.8, 2.2, 15), ring(angle, r) * CF(side, 0.9, 0), rgb(78, 150, 76), { Material = M.LeafyGrass, Collide = false })
			end
		end
		-- cờ phướn hai bên đường
		for _, r in { 72, 100 } do
			for _, side in { -10, 10 } do
				local pole = ring(angle, r) * CF(side, 0, 0)
				Props.banner(m, if side < 0 then pole * A(0, math.pi, 0) else pole, zone.Color)
			end
		end
	end
	Hub.outskirts(m)

	-- Sáu khu chức năng nằm giữa các cổng
	local shops = {
		{ 0, "Blacksmith", rgb(230, 84, 66), rgb(255, 236, 214), "berserker", "Ember the Smith", "Upgrade weapons & gear", "weapon" },
		{ 60, "Item Shop", rgb(80, 186, 110), rgb(255, 250, 230), "blossom", "Miss Flora", "Potions & supplies", "item" },
		{ 180, "Summon Temple", rgb(140, 92, 235), rgb(255, 224, 130), "saint", "Priestess", "Hero summon", "gacha" },
		{ 240, "Trading Market", rgb(58, 148, 240), rgb(240, 250, 255), "thief", "Trader", "Trade", "trade" },
	}
	for _, shop in shops do
		local at = ring(shop[1], 84)
		Props.stall(m, at, shop[3], shop[4], shop[8])
		local sign = part(m, V(15, 4, 0.8), at * CF(0, 16.4, -7), rgb(84, 56, 44), { Material = M.WoodPlanks })
		Build.label(sign, shop[2], nil, shop[4], 0, 170)
		points.npcs[shop[8]] = Hub.npc(m, at * CF(0, 1, -1), shop[5], shop[6], shop[7], shop[3]:Lerp(Color3.new(1, 1, 1), 0.35))
	end

	-- Đường ra bến câu
	for k = 0, 3 do
		part(m, V(12, 0.7, 9.6), ring(0, 101 + k * 10, 0.1), rgb(206, 200, 196), { Material = M.Cobblestone, Shadow = false })
	end

	-- Đền triệu hồi: vòng tròn phép
	local shrine = ring(180, 66, 0.5)
	pillar(m, 8, 0.7, shrine, rgb(98, 70, 180), { Material = M.Marble })
	local glyph = pillar(m, 6.4, 0.8, shrine * CF(0, 0.1, 0), rgb(190, 140, 255), { Material = M.Neon, Transparency = 0.3, Shadow = false })
	Build.emitter(glyph, "sparkles_main.dds", rgb(210, 160, 255), { Rate = 10, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(3, 5), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(20, 20), Size = NumberSequence.new(0.7, 0) })

	-- Vườn thú: người giữ thú (mang pet, hợp nhất) và vài con pet chạy quanh. Trứng bán ở khu chợ của từng vùng
	local yard = ring(120, 82)
	pillar(m, 20, 0.9, yard, rgb(150, 206, 132), { Material = M.Grass })
	points.npcs.pet = Hub.npc(m, yard * CF(0, 0.5, 3), "druid", "Beast Keeper", "Pets & fusion", rgb(150, 236, 130))
	for i, id in { "fox", "bunny", "polar", "leafdragon" } do
		local a = rad(200 + i * 35)
		local spot = yard * CF(math.cos(a) * 13, 0.5, -math.sin(a) * 13 + 2) * A(0, rad(i * 70), 0)
		Build.figure(part(m, V(1, 1, 1), spot, Color3.new(1, 1, 1), { Transparency = 1, Collide = false, Shadow = false }), "pet", id, spot)
	end
	for i = 0, 6 do
		local a = rad(150 + i * 40)
		part(m, V(12, 2.4, 0.7), yard * CF(math.cos(a) * 18.5, 1.2, -math.sin(a) * 18.5) * A(0, a - math.pi / 2, 0), rgb(236, 226, 206), { Material = M.WoodPlanks })
	end

	-- Bảng xếp hạng
	pillar(m, 20, 0.9, ring(300, 80), rgb(206, 196, 236), { Material = M.Marble })
	for i, info in { { "level", "Top Players", rgb(255, 200, 70) }, { "power", "Power", rgb(255, 104, 110) }, { "tower", "Tower", rgb(90, 200, 255) } } do
		local at = ring(300 + (i - 2) * 13.5, 94)
		part(m, V(18, 24, 1.6), at * CF(0, 12.4, 0.4), rgb(66, 54, 108), { Material = M.Slate })
		local board = part(m, V(16, 21, 0.6), at * CF(0, 12.4, -0.6), rgb(26, 22, 52), { Name = "Board_" .. info[1] })
		for _, x in { -9, 9 } do
			pillar(m, 1.2, 27, at * CF(x, 13, 0), info[3], { Material = M.Metal })
			part(m, V(3, 3, 3), at * CF(x, 27.6, 0), info[3], { Material = M.Neon, Shape = "Ball", Shadow = false })
		end
		points.boards[info[1]] = { Part = board, Title = info[2], Color = info[3] }
	end
	points.npcs.modes = Hub.npc(m, ring(300, 70, 0.5), "voidking", "Void Herald", "Game modes & bosses", rgb(200, 130, 255))

	-- Nhà dân và cây xanh
	local rng = Random.new(77)
	local walls = { rgb(250, 238, 214), rgb(232, 224, 246), rgb(222, 240, 236) }
	local roofs = { rgb(196, 84, 74), rgb(84, 104, 190), rgb(86, 150, 112), rgb(214, 142, 64), rgb(148, 92, 178), rgb(70, 140, 170) }
	for i = 0, 5 do
		for _, side in { -1, 1 } do
			Props.house(m, ring(i * 60 + side * 15.5, 118), walls[i % 3 + 1], roofs[(i + (if side > 0 then 1 else 0)) % 6 + 1], 1 + (i % 2) * 0.35, side > 0)
			Props.blossom(m, ring(i * 60 + side * 11.5, 62), 0.85, nil)
			Props.bush(m, ring(i * 60 + side * 20, 104), 0.9, rng)
		end
		if i > 0 then
			Props.oak(m, ring(i * 60, 126), 1.4, rng) -- góc 0 là đường ra hồ
		end
	end
	return points
end

return Hub
