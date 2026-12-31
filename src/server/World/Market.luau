--[[
	Khu chợ của một vùng (Config/Markets): sân lát đá rộng cạnh trại, mỗi thứ một góc, giữa sân để trống cho nhiều người đứng.
	Trục: -Z quay về trại (lối vào). Bên trái: quầy vũ khí rồi lò rèn. Bên phải: tạp hoá rồi bàn chế đồ. Nửa sau là vườn trứng, mỗi bệ cách nhau ít nhất 18 stud.
	LOOK.Decor ghi theo sân cũ bán kính 26, tự giãn ra mép sân.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Craft = require(ReplicatedStorage.Shared.Config.Craft)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Build = require(script.Parent.Build)
local Camp = require(script.Parent.Camp)
local Goods = require(script.Parent.Goods)
local Hub = require(script.Parent.Hub)
local Pen = require(script.Parent.Pen)
local Props = require(script.Parent.Props)

local Market = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb, rad = Color3.fromRGB, math.rad
local part, pillar = Build.part, Build.pillar
local put, limb, lit, dim = Pen.put, Pen.limb, Pen.lit, Pen.dim
local WHITE = Color3.new(1, 1, 1)
local NEON = { Material = M.Neon, Collide = false, Shadow = false }
local SOFT, TIMBER, METAL = { Collide = false }, { Material = M.Wood, Collide = false }, { Material = M.Metal, Collide = false }
local IRON, STEEL, BRASS = rgb(66, 62, 80), rgb(196, 206, 226), rgb(236, 182, 84)

-- Floor: màu, chất liệu sân. Roof: hai màu mái bạt. Post: màu cột. Decor: vật trang trí { hàm trong Props, x, z, cỡ }
local LOOK = {
	meadow = { Floor = { rgb(206, 200, 184), M.Cobblestone }, Roof = { rgb(96, 190, 96), rgb(255, 248, 226) }, Post = rgb(140, 96, 60), Decor = { { "bush", -23, -17, 0.8 }, { "bush", 23, -17, 0.8 }, { "blossom", 23, 19, 0.8 } } },
	forest = { Floor = { rgb(150, 146, 126), M.Cobblestone }, Roof = { rgb(66, 124, 84), rgb(214, 196, 142) }, Post = rgb(96, 68, 46), Decor = { { "bush", -23, -17, 0.9 }, { "bush", 23, -17, 0.9 }, { "birch", 23, 19, 0.8 } } },
	desert = { Floor = { rgb(226, 190, 132), M.Sandstone }, Roof = { rgb(214, 90, 62), rgb(250, 222, 150) }, Post = rgb(166, 116, 70), Decor = { { "palm", -23, 19, 0.9 }, { "palm", 23, 19, 0.9 } } },
	snow = { Floor = { rgb(176, 196, 220), M.Slate }, Roof = { rgb(76, 136, 214), rgb(244, 250, 255) }, Post = rgb(110, 92, 88), Decor = { { "snowpine", -23, 19, 0.7 }, { "snowpine", 23, 19, 0.7 } } },
	volcano = { Floor = { rgb(84, 74, 88), M.Slate }, Roof = { rgb(196, 58, 44), rgb(70, 56, 70) }, Post = rgb(64, 52, 60), Decor = { { "ashrock", -23, -17, 0.8 }, { "ashrock", 23, 19, 0.8 } } },
	crystal = { Floor = { rgb(150, 132, 196), M.Marble }, Roof = { rgb(120, 74, 214), rgb(214, 200, 255) }, Post = rgb(80, 62, 130), Decor = { { "crystal", -23, 19, 0.6 }, { "crystal", 23, 19, 0.6 } } },
	swamp = { Floor = { rgb(112, 120, 108), M.Cobblestone }, Roof = { rgb(74, 104, 92), rgb(168, 140, 196) }, Post = rgb(78, 66, 58), Decor = { { "deadwillow", -23, 19, 0.8 }, { "deadwillow", 23, 19, 0.8 }, { "gravestone", -23, -17, 1.1 }, { "gravestone", 23, -17, 1.1 } } },
	sakura = { Floor = { rgb(214, 206, 204), M.Limestone }, Roof = { rgb(204, 62, 58), rgb(255, 226, 234) }, Post = rgb(162, 48, 42), Decor = { { "cherrytree", -23, 19, 0.8 }, { "cherrytree", 23, 19, 0.8 }, { "stonelantern", -23, -17, 1.1 }, { "stonelantern", 23, -17, 1.1 } } },
	thunder = { Floor = { rgb(128, 138, 164), M.Slate }, Roof = { rgb(64, 92, 150), rgb(255, 222, 104) }, Post = rgb(110, 84, 72), Decor = { { "windpine", -23, 19, 0.8 }, { "windpine", 23, 19, 0.8 }, { "lightningrod", -23, -17, 1 }, { "lightningrod", 23, -17, 1 } } },
	sky = { Floor = { rgb(244, 242, 236), M.Marble }, Roof = { rgb(250, 208, 104), rgb(255, 255, 255) }, Post = rgb(222, 206, 172), Decor = { { "goldentree", -23, 19, 0.8 }, { "goldentree", 23, 19, 0.8 }, { "marblecolumn", -23, -17, 0.9 }, { "marblecolumn", 23, -17, 0.9 } } },
}

-- Quầy hàng: thân quầy ở Goods, thêm biển tên trên mái. -Z là phía khách đứng
local function stall(m, cf: CFrame, look, title: string, titleColor: Color3, kind: string)
	local model = Build.model(m, "Stall")
	local bulb = Goods.booth({ M = model, CF = cf, S = 1 }, 15.4, look, kind, 5)
	Build.light(bulb, rgb(255, 200, 120), 22, 1.2, true)
	for _, x in { -3.6, 3.6 } do
		part(model, V(0.4, 2.4, 0.4), cf * CF(x, 10.4, -3.9), look.Post, TIMBER)
	end
	local sign = part(model, V(9.4, 2.4, 0.6), cf * CF(0, 12.4, -4), look.Post, { Material = M.WoodPlanks, Collide = false })
	part(model, V(9.9, 0.4, 0.8), cf * CF(0, 13.7, -4), dim(look.Post, 0.25), TIMBER)
	part(model, V(9.9, 0.4, 0.8), cf * CF(0, 11.1, -4), dim(look.Post, 0.25), TIMBER)
	Build.label(sign, title, nil, titleColor, 0, 120)
end

-- Lò rèn thần: đe trên bệ đá, sau lưng là lò nung có ống khói, ống bễ và thùng nước. Quay ra bộ trang bị của vùng
local function forge(m, cf: CFrame, zone, set: string, look): BasePart
	local glow = zone.Color:Lerp(rgb(255, 170, 70), 0.35)
	local c: Pen.Pen = { M = Build.model(m, "Forge"), CF = cf, S = 1 }
	local brick = rgb(104, 94, 112)
	pillar(c.M, 5, 1, cf * CF(0, 0.5, 0), rgb(82, 76, 98), { Material = M.Slate })
	pillar(c.M, 4.2, 1.1, cf * CF(0, 0.55, 0), glow, { Material = M.Neon, Shadow = false })
	pillar(c.M, 3.8, 1.5, cf * CF(0, 0.75, 0), rgb(98, 92, 116), { Material = M.Slate })
	-- đe trên khúc gỗ đai sắt
	put(c, 0, 2.1, 0, 2, 1.4, 1.8, rgb(124, 86, 58), { Material = M.Wood }, 0.4)
	put(c, 0, 2.4, 0, 2.14, 0.3, 1.94, IRON, METAL, 0.4)
	put(c, 0, 3.1, 0, 1.6, 0.8, 1.2, rgb(84, 86, 108), { Material = M.Metal })
	put(c, 0, 3.8, 0, 4, 0.9, 1.8, rgb(112, 116, 140), { Material = M.Metal })
	put(c, 2.4, 3.86, 0, 1.3, 0.6, 1.1, rgb(112, 116, 140), METAL)
	put(c, 0, 4.28, 0, 3.8, 0.1, 1.5, STEEL, METAL)
	-- lò nung: miệng lửa quay về đe, chụp khói thu dần
	put(c, 0, 2.6, 4.3, 5, 3.8, 2.6, brick, { Material = M.Brick })
	put(c, 0, 4.7, 4.3, 5.6, 0.5, 3.1, lit(brick, 0.2), { Material = M.Slate, Collide = false })
	put(c, 0, 2.7, 2.96, 2.8, 2, 0.24, rgb(255, 128, 44), NEON)
	put(c, 0, 2.3, 2.9, 1.7, 1.1, 0.24, rgb(255, 206, 96), NEON)
	put(c, 0, 3.8, 2.9, 3.4, 0.4, 0.5, IRON, METAL)
	put(c, 0, 5.8, 4.6, 3.4, 1.8, 2, dim(brick, 0.12), { Material = M.Brick, Collide = false })
	local flue = put(c, 0, 8, 4.8, 1.9, 3.4, 1.5, dim(brick, 0.2), { Material = M.Brick, Collide = false })
	put(c, 0, 9.8, 4.8, 2.4, 0.5, 2, lit(brick, 0.16), { Material = M.Slate, Collide = false })
	Build.emitter(flue, "smoke_main.dds", rgb(190, 186, 200), {
		Rate = 2.5, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(2, 3.4), SpreadAngle = Vector2.new(9, 9),
		Size = NumberSequence.new(1, 3.6), Transparency = NumberSequence.new(0.6, 1), LightEmission = 0.1,
	})
	-- giá dụng cụ, thùng nước nguội
	put(c, -3.4, 4, 3.4, 0.24, 2.4, 0.24, STEEL, METAL, 0, 0, 0.1)
	put(c, -3.4, 5.2, 3.4, 0.9, 0.6, 0.5, IRON, METAL)
	put(c, 3.4, 3.8, 3.4, 0.24, 2.6, 0.24, rgb(150, 104, 66), TIMBER, 0, 0, -0.1)
	put(c, 3.5, 5.1, 3.4, 1.2, 0.7, 0.7, STEEL, METAL, 0, 0, -0.1)
	Goods.barrelAt(c, -4.1, 0, 1, 1.8, nil, rgb(96, 176, 226))
	local anchor = part(c.M, V(5, 5, 5), cf * CF(0, 4, 0), glow, { Transparency = 1, Collide = false, Shadow = false })
	-- mảnh giáp của vùng lơ lửng trên đe
	Build.figure(anchor, "gear", set, cf * CF(0, 6.6, 0) * A(0, math.pi, 0), 1.1)
	Build.light(anchor, glow, 26, 1.8)
	Build.emitter(anchor, "sparkles_main.dds", glow, { Rate = 9, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(40, 40), Size = NumberSequence.new(0.6, 0) })
	Build.label(anchor, "Divine Forge", zone.Name .. " gear", glow, 5.6, 80, "gear")
	return anchor
end

-- Bàn chế đồ: bàn gỗ dày, giá treo dụng cụ, đe và búa, bản vẽ, thùng quặng và đá quý của vùng. -Z là phía khách đứng
local function bench(m, cf: CFrame, zone, look): BasePart
	local ore, gem = Items.ById[Craft.ore(zone.Id)].Color, Items.ById[Craft.gem(zone.Id)].Color
	local c: Pen.Pen = { M = Build.model(m, "CraftBench"), CF = cf, S = 1 }
	pillar(c.M, 5, 1, cf * CF(0, 0.5, 0), look.Post:Lerp(rgb(82, 76, 98), 0.5), { Material = M.Slate })
	put(c, 0, 3.5, 0.6, 7, 0.6, 3.2, rgb(206, 154, 98), { Material = M.WoodPlanks })
	put(c, 0, 3.1, 0.6, 6.6, 0.3, 2.8, look.Post, TIMBER)
	for _, s in { -1, 1 } do
		put(c, s * 2.9, 2, -0.6, 0.6, 2.4, 0.6, look.Post, { Material = M.Wood })
		put(c, s * 2.9, 2, 1.8, 0.6, 2.4, 0.6, look.Post, { Material = M.Wood })
		put(c, s * 3.1, 5.6, 2.1, 0.4, 4.4, 0.4, look.Post, TIMBER)
	end
	put(c, 0, 1.6, 0.6, 6, 0.3, 2.6, dim(look.Post, 0.12), TIMBER)
	-- giá sau: ván, móc treo cưa, kìm, búa
	put(c, 0, 6.2, 2.1, 6.4, 2.6, 0.24, lit(look.Post, 0.12), { Material = M.WoodPlanks, Collide = false })
	put(c, 0, 7.7, 2.1, 7, 0.4, 0.6, look.Post, TIMBER)
	put(c, -2, 6.2, 1.9, 1.9, 0.6, 0.12, STEEL, METAL, 0, 0, 0.5)
	put(c, -2.7, 5.7, 1.8, 0.6, 0.7, 0.24, rgb(150, 98, 58), TIMBER, 0, 0, 0.5)
	put(c, 0.1, 6.1, 1.9, 0.24, 1.7, 0.2, rgb(150, 98, 58), TIMBER)
	put(c, 0.1, 6.9, 1.8, 1, 0.5, 0.4, STEEL, METAL)
	put(c, 1.6, 6.2, 1.9, 0.2, 1.7, 0.16, IRON, METAL, 0, 0, 0.16)
	put(c, 1.9, 6.2, 1.9, 0.2, 1.7, 0.16, IRON, METAL, 0, 0, -0.16)
	-- đe nhỏ và búa đang rèn
	put(c, -1, 4.1, 0.5, 1, 0.7, 0.9, IRON, METAL)
	put(c, -1, 4.7, 0.5, 2.7, 0.6, 1.2, rgb(118, 122, 146), METAL)
	put(c, -0.7, 5.2, 0.2, 0.3, 0.3, 2.2, rgb(150, 98, 58), TIMBER, 0.5)
	put(c, -0.25, 5.3, -0.65, 1.2, 0.7, 0.7, STEEL, METAL, 0.5)
	-- bản vẽ, quặng, đá quý trên bàn
	put(c, 1.5, 3.86, -0.2, 1.7, 0.08, 1.2, rgb(150, 196, 236), SOFT, 0.2)
	put(c, 1.5, 3.9, -0.2, 1.1, 0.08, 0.16, rgb(240, 250, 255), SOFT, 0.7)
	put(c, 2.6, 4.2, 1, 1.1, 0.9, 1, ore, METAL, 0.5, 0.2, 0.1)
	put(c, 1.6, 4.3, 1.4, 0.7, 1.2, 0.7, gem, NEON, 0.8, 0.3, 0.3)
	-- thùng quặng dưới chân
	Goods.crateAt(c, 3.2, 0.9, -2, 1.9, look.Post:Lerp(rgb(206, 160, 106), 0.5), 0.2)
	put(c, 3.1, 2.8, -2, 1.3, 0.9, 1.3, ore, METAL, 0.6, 0.3, 0.2)
	put(c, 3.7, 2.8, -1.7, 0.6, 1.2, 0.6, gem, NEON, 0.2, 0.3, 0.4)
	Goods.sackAt(c, -3.4, 0.9, -1.8, 1.6)
	local anchor = part(c.M, V(5, 5, 5), cf * CF(0, 4, 0), gem, { Transparency = 1, Collide = false, Shadow = false })
	Build.emitter(anchor, "sparkles_main.dds", ore, { Rate = 6, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(35, 35), Size = NumberSequence.new(0.45, 0) })
	Build.label(anchor, "Crafting Table", "Ores to weapons and gear", ore:Lerp(WHITE, 0.25), 5.6, 80, "craft")
	return anchor
end

-- Cổng chợ: hai cột có chống xiên, xà đôi, mái ván, đèn lồng treo, dây cờ căng vào quầy
local function gateway(m, cf: CFrame, look, zone): BasePart
	local c: Pen.Pen = { M = Build.model(m, "MarketGate"), CF = cf, S = 1 }
	local post, warm = look.Post :: Color3, zone.Color:Lerp(rgb(255, 214, 140), 0.65)
	for _, s in { -1, 1 } do
		put(c, s * 9, 0.6, 0, 2.4, 1.6, 2.4, look.Floor[1]:Lerp(rgb(60, 50, 80), 0.3), { Material = look.Floor[2] }, 0.1)
		put(c, s * 9, 7, 0, 1.2, 13, 1.2, post, { Material = M.Wood })
		put(c, s * 9, 4.4, 0, 1.5, 0.5, 1.5, look.Roof[1], TIMBER)
		limb(c, V(s * 9, 9.4, 0), V(s * 6.4, 12.4, 0), 0.6, dim(post, 0.12), TIMBER)
		local bulb = Goods.lanternAt(c, s * 6.6, 7.9, -0.9, 1.1, warm, IRON)
		put(c, s * 6.6, 9.1, -0.45, 0.3, 0.3, 1.4, IRON, METAL)
		if s > 0 then
			Build.light(bulb, zone.Color:Lerp(rgb(255, 220, 150), 0.5), 30, 1.4, true)
		end
		put(c, 0, 15.1, s * 1.2, 22, 0.34, 2.9, if s < 0 then look.Roof[1] else dim(look.Roof[1], 0.1), { Material = M.WoodPlanks, Collide = false }, 0, s * 0.42)
	end
	put(c, 0, 13.6, 0, 20.6, 0.9, 1, dim(post, 0.1), TIMBER)
	put(c, 0, 15.8, 0, 22.4, 0.5, 0.6, look.Roof[2], TIMBER)
	local board = put(c, 0, 11.4, 0, 12, 3, 0.7, lit(post, 0.16), { Material = M.WoodPlanks, Collide = false })
	put(c, 0, 12.9, 0, 12.5, 0.4, 0.9, BRASS, METAL)
	put(c, 0, 9.9, 0, 12.5, 0.4, 0.9, BRASS, METAL)
	return board
end

-- Trả về { smith, grocer, forge, craft, eggs = { [mã trứng] = khối bệ } }
function Market.build(parent: Instance, zone, market)
	local look = LOOK[zone.Id]
	local m = Build.model(parent, "Market")
	local x, z = zone.Market.X, zone.Market.Y
	local y = WorldMap.land(x, z)
	local at = CFrame.lookAt(V(x, y, z), V(zone.Camp.X, y, zone.Camp.Y))
	local R = Zones.MarketRadius
	pillar(m, R, 1.2, at * CF(0, 0, 0), look.Floor[1]:Lerp(Color3.new(), 0.25), { Material = look.Floor[2] })
	pillar(m, R - 1.6, 1.2, at * CF(0, 0.1, 0), look.Floor[1], { Material = look.Floor[2] })
	pillar(m, 12, 1.2, at * CF(0, 0.2, -2), look.Floor[1]:Lerp(zone.Color, 0.35), { Material = look.Floor[2] })
	-- gạch hoa văn: hình thoi giữa sân, đường dẫn từ cổng vào, dải tới hai quầy
	local tile: Pen.Pen = { M = m, CF = at * CF(0, 0.76, 0), S = 1 }
	local thin = { Material = look.Floor[2], Collide = false, Shadow = false }
	put(tile, 0, 0.16, -2, 11.4, 0.3, 11.4, lit(look.Floor[1], 0.3), thin, math.pi / 4)
	put(tile, 0, 0.2, -2, 7.4, 0.3, 7.4, look.Floor[1]:Lerp(zone.Color, 0.55), thin, math.pi / 4)
	put(tile, 0, 0.24, -2, 3.6, 0.3, 3.6, lit(look.Floor[1], 0.45), thin)
	for _, s in { -1, 1 } do
		put(tile, s * 4.4, 0, -R + 15, 0.9, 0.3, 24, look.Floor[1]:Lerp(zone.Color, 0.45), thin)
	end
	for i = 0, 2 do
		put(tile, 0, 0, -R + 7 + i * 7.4, 4, 0.3, 4, lit(look.Floor[1], 0.35), thin, math.pi / 4)
	end
	for _, s in { -1, 1 } do
		put(tile, s * 19.6, 0, -11, 2.4, 0.3, 13, look.Floor[1]:Lerp(zone.Color, 0.28), thin)
	end
	local floor = at * CF(0, 0.7, 0)

	local board = gateway(m, floor * CF(0, 0, -R + 3), look, zone)
	Build.label(board, market.Name, "Eggs  •  Weapons  •  Items  •  Forge  •  Craft", zone.Color, 0.4, 220)

	local left = floor * CF(-27, 0, -11) * A(0, rad(-98), 0)
	local right = floor * CF(27, 0, -11) * A(0, rad(98), 0)
	stall(m, left, look, "Weapons", rgb(255, 190, 150), "weapon")
	stall(m, right, look, "Items", rgb(190, 255, 190), "item")
	-- dây cờ từ cổng vào hai quầy
	local flags = { look.Roof[1], look.Roof[2], zone.Color }
	for _, s in { -1, 1 } do
		Goods.garland(m, (floor * CF(s * 9, 12.6, -R + 3)).Position, (floor * CF(s * 22.4, 10.8, -19)).Position, 2.2, 6, flags)
	end
	local points = { eggs = {} } :: any
	points.smith = Hub.npc(m, left * CF(0, 0, -0.4), market.Smith[1], market.Smith[2], "Weapons", rgb(255, 170, 130))
	points.grocer = Hub.npc(m, right * CF(0, 0, -0.4), market.Grocer[1], market.Grocer[2], "Items", rgb(160, 240, 170))
	points.forge = forge(m, floor * CF(-30.5, -0.1, 9) * A(0, rad(-106), 0), zone, market.Set, look)
	points.craft = bench(m, floor * CF(30.5, -0.1, 9) * A(0, rad(106), 0), zone, look)

	local count = #market.Eggs
	for i, egg in market.Eggs do
		local a = rad(180 + (i - (count + 1) / 2) * 40)
		local spot = floor * CF(math.sin(a) * 28, -0.3, -math.cos(a) * 28)
		pillar(m, 7.4, 1.2, spot * CF(0, 0, 0), look.Floor[1]:Lerp(egg.A, 0.45), { Material = look.Floor[2] }) -- sân riêng của từng bệ trứng
		points.eggs[egg.Id] = Hub.egg(m, CFrame.new(spot.Position) * at.Rotation, egg)
	end
	for _, d in look.Decor do
		local spot = at * CF(d[2] * R / 26, 0, d[3] * R / 26)
		Props[d[1] :: string](m, CF(spot.X, WorldMap.land(spot.X, spot.Z) - 0.3, spot.Z), d[4], Random.new(zone.Index))
	end
	Camp.dress(parent, zone)
	return points
end

return Market
