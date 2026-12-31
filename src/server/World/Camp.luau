--[[
	Trại của mỗi vùng: đống lửa có nồi nấu, ghế thân cây, chỗ chẻ củi, hàng rào phía sau lều, biển chỉ đường ra chợ và sân boss.
	Đồ trang trí không cản đường. Lửa nằm trong model "Flame" để máy người chơi lay ngọn lửa (Controllers/Ambience).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Checkpoints = require(ReplicatedStorage.Shared.Config.Checkpoints)
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Build = require(script.Parent.Build)
local Goods = require(script.Parent.Goods)
local Nature = require(script.Parent.Nature)
local Pen = require(script.Parent.Pen)
local put, limb, lit, dim = Pen.put, Pen.limb, Pen.lit, Pen.dim
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb, pi = Color3.fromRGB, math.pi
local sin, cos = math.sin, math.cos

local Camp = {}

local SOFT, GLOW = { Collide = false }, { Material = M.Neon, Collide = false, Shadow = false }
local TIMBER, METAL = { Material = M.Wood, Collide = false }, { Material = M.Metal, Collide = false }
local IRON = rgb(62, 58, 74)
-- Đá quanh bếp, củi, thứ phủ trên ghế của từng vùng; Mark: { hàm trong Nature, cỡ } dựng ở các khoảng hở của hàng rào
local LOOK = {
	meadow = { rgb(166, 162, 160), rgb(146, 102, 66), nil },
	forest = { rgb(128, 134, 120), rgb(112, 82, 58), rgb(112, 156, 78) },
	desert = { rgb(216, 170, 112), rgb(172, 124, 80), nil },
	snow = { rgb(142, 156, 180), rgb(120, 92, 78), rgb(250, 253, 255) },
	volcano = { rgb(92, 80, 90), rgb(88, 66, 60), nil },
	crystal = { rgb(126, 106, 178), rgb(98, 80, 128), rgb(178, 142, 236) },
	swamp = { rgb(98, 108, 102), rgb(84, 70, 58), rgb(96, 128, 78), Mark = { "gravestone", 1 } },
	sakura = { rgb(170, 168, 174), rgb(150, 66, 52), rgb(246, 176, 204), Mark = { "torii", 0.9 } },
	thunder = { rgb(104, 114, 142), rgb(118, 90, 74), nil, Mark = { "lightningrod", 0.8 } },
	sky = { rgb(236, 234, 230), rgb(214, 186, 140), rgb(250, 251, 255), Mark = { "marblecolumn", 0.8 } },
} :: { [string]: any }

-- Đống lửa: vòng đá, than hồng, củi xếp chéo, ba lưỡi lửa lồng nhau, nồi treo trên kiềng
local function fire(m: Instance, cf: CFrame, look, turn: number)
	local c: Pen.Pen = { M = Build.model(m, "Campfire"), CF = cf, S = 1 }
	local stone, wood = look[1] :: Color3, look[2] :: Color3
	put(c, 0, 0.1, 0, 5.4, 0.5, 5.4, rgb(66, 58, 62), { Material = M.Slate, Collide = false }, turn)
	put(c, 0, 0.12, 0, 5.2, 0.5, 5.2, rgb(82, 72, 74), { Material = M.Slate, Collide = false }, turn + pi / 4)
	for i = 0, 9 do
		local a = turn + i * pi / 5
		local big = 1.5 + (i * 7 % 5) * 0.14
		put(c, cos(a) * 3.1, 0.5, sin(a) * 3.1, big, 1.1 + (i % 3) * 0.24, 1.15, if i % 2 == 0 then stone else dim(stone, 0.14), { Material = M.Slate, Collide = false }, -a + pi / 2 + (i % 3 - 1) * 0.12, 0.06, (i % 2 - 0.5) * 0.14)
	end
	put(c, 0, 0.42, 0, 3, 0.3, 3, rgb(255, 104, 36), GLOW, turn + 0.4)
	put(c, 0.2, 0.5, 0.2, 1.8, 0.3, 1.8, rgb(255, 178, 70), GLOW, turn + 1)
	for i = 0, 4 do
		local a = turn + i * 2 * pi / 5
		local foot, tip = V(cos(a) * 2.2, 0.3, sin(a) * 2.2), V(-cos(a) * 0.5, 3.1, -sin(a) * 0.5)
		limb(c, foot, tip, 0.7, if i % 2 == 0 then wood else dim(wood, 0.12), TIMBER, nil, a)
		limb(c, foot:Lerp(tip, 0.72), tip * 1.04, 0.76, rgb(58, 46, 48), TIMBER, nil, a)
	end
	-- lưỡi lửa
	local f: Pen.Pen = { M = Build.model(c.M, "Flame"), CF = cf, S = 1 }
	local core = put(f, 0, 2.3, 0, 1.9, 2.8, 1.9, rgb(255, 116, 36), GLOW, turn)
	put(f, 0.1, 2.9, 0.1, 1.3, 3, 1.3, rgb(255, 172, 54), GLOW, turn + 0.7)
	put(f, -0.1, 3.3, 0, 0.7, 2.9, 0.7, rgb(255, 234, 140), GLOW, turn + 0.2)
	put(f, 0.8, 1.7, -0.5, 0.8, 1.8, 0.8, rgb(255, 146, 44), GLOW, turn + 1)
	f.M:AddTag("Flame")
	Build.light(core, rgb(255, 170, 80), 40, 2)
	Build.emitter(core, "fire_main.dds", rgb(255, 170, 70), { Rate = 14, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(3, 6), Size = NumberSequence.new(1.6, 0) })
	Build.emitter(core, "sparkles_main.dds", rgb(255, 176, 80), { Rate = 5, Lifetime = NumberRange.new(1.2, 2.4), Speed = NumberRange.new(4, 7), SpreadAngle = Vector2.new(24, 24), Size = NumberSequence.new(0.35, 0) })
	-- kiềng và nồi treo lệch một bên lửa
	local top = V(cos(turn) * 0.3, 7.4, sin(turn) * 0.3)
	for i = 0, 2 do
		local a = turn + 0.5 + i * 2 * pi / 3
		limb(c, V(cos(a) * 4, -0.2, sin(a) * 4), top + V(-cos(a) * 0.4, 0.5, -sin(a) * 0.4), 0.34, lit(wood, 0.1), TIMBER)
	end
	put(c, top.X, 6.3, top.Z, 0.12, 2, 0.12, IRON, METAL)
	put(c, top.X, 4.7, top.Z, 2, 1.3, 2, IRON, METAL, turn)
	put(c, top.X, 4.7, top.Z, 1.9, 1.24, 1.9, dim(IRON, 0.2), METAL, turn + pi / 4)
	put(c, top.X, 5.36, top.Z, 2.3, 0.24, 2.3, lit(IRON, 0.12), METAL, turn)
	put(c, top.X, 5.5, top.Z, 1.6, 0.12, 1.6, rgb(226, 142, 66), SOFT, turn)
	put(c, top.X + 0.6, 5.9, top.Z + 0.3, 0.18, 1.6, 0.18, wood, TIMBER, 0, 0.2, -0.5)
end

-- Ghế thân cây xẻ đôi
local function seat(m: Instance, cf: CFrame, look)
	local c: Pen.Pen = { M = Build.model(m, "LogSeat"), CF = cf, S = 1 }
	local wood, cover = look[2] :: Color3, look[3]
	put(c, 0, 0.7, 0, 6.6, 1.5, 1.6, wood, { Material = M.Wood }, 0, 0.1)
	put(c, 0, 0.7, 0, 6.3, 1.2, 1.9, dim(wood, 0.12), TIMBER)
	put(c, 0, 1.46, 0, 6.5, 0.2, 1.4, rgb(222, 184, 132), TIMBER)
	for _, s in { -1, 1 } do
		put(c, s * 3.3, 0.7, 0, 0.16, 1.1, 1.2, rgb(214, 174, 122), TIMBER)
		put(c, s * 2, 0.1, 0, 0.8, 0.8, 2.3, dim(wood, 0.24), TIMBER)
	end
	if cover then
		put(c, -1.4, 1.6, 0.2, 2.6, 0.26, 1.4, cover, { Material = M.LeafyGrass, Collide = false }, 0.1)
	end
end

-- Gốc cây chẻ củi cắm rìu và đống củi
local function chopping(m: Instance, cf: CFrame, look)
	local c: Pen.Pen = { M = Build.model(m, "WoodPile"), CF = cf, S = 1 }
	local wood = look[2] :: Color3
	put(c, 0, 0.9, 0, 2, 2.2, 2, wood, TIMBER, 0.2)
	put(c, 0, 0.88, 0, 1.96, 2.1, 1.96, dim(wood, 0.1), TIMBER, 0.2 + pi / 4)
	put(c, 0, 2.04, 0, 1.6, 0.12, 1.6, rgb(226, 190, 138), TIMBER, 0.2)
	limb(c, V(0.2, 2.2, 0), V(1.7, 3.8, 0.5), 0.26, rgb(196, 146, 92), TIMBER)
	put(c, 0.2, 2.3, 0, 1.1, 0.8, 0.3, rgb(196, 206, 226), METAL, -0.3, 0, 0.7)
	for row = 0, 2 do
		for i = 0, 2 - row do
			local x = 3.6 + i * 1.1 + row * 0.55
			put(c, x, 0.45 + row * 0.86, 0.6, 0.94, 0.94, 3.4, if (i + row) % 2 == 0 then wood else dim(wood, 0.14), TIMBER, 0, 0, 0.3)
			put(c, x, 0.45 + row * 0.86, -1.12, 0.7, 0.7, 0.1, rgb(226, 190, 138), TIMBER, 0, 0, 0.3)
		end
	end
end

-- Bày trại. folder: thư mục vùng, đã có model Camp với lều, người giao nhiệm vụ và đèn
function Camp.dress(folder: Instance, zone)
	local m = folder:FindFirstChild("Camp") or Build.model(folder, "Camp")
	local cx, cz = zone.Camp.X, zone.Camp.Y
	local y = WorldMap.land(cx, cz)
	local look = LOOK[zone.Id] or LOOK.meadow
	local side = Vector2.new(-zone.Dir.Y, zone.Dir.X)
	local function at(along: number, across: number): CFrame
		local p = zone.Camp + zone.Dir * along + side * across
		return CFrame.lookAt(V(p.X, WorldMap.land(p.X, p.Y), p.Y), V(cx, WorldMap.land(p.X, p.Y), cz))
	end
	-- dọn đống lửa cũ đặt sẵn ở tâm trại
	for _, child in m:GetChildren() do
		if child:IsA("BasePart") and (child.Position - V(cx, child.Position.Y, cz)).Magnitude < 5 then
			child:Destroy()
		end
	end
	local turn = zone.Index * 1.1
	fire(m, CF(cx, y, cz), look, turn)
	for _, p in { { 7.5, -4.5 }, { -5.5, -7 }, { 3.5, 9 } } do
		seat(m, at(p[1], p[2]), look)
	end
	chopping(m, at(-15.5, -17), look)
	Goods.cargo(m, at(9, -26) * A(0, 0.5, 0), 1, Random.new(zone.Index))

	-- biển chỉ đường ở chỗ đường mòn rời trại
	local function toward(p: Vector2): Vector2
		return (p - zone.Camp).Unit
	end
	Goods.signpost(m, at(-13, 5), {
		{ "Market", toward(zone.Market), rgb(255, 178, 72) },
		{ "Boss Lair", toward(zone.Arena), rgb(226, 70, 70) },
	})

	-- hàng rào vòng sau lưng trại, chừa đường mòn, chợ và cổng dịch chuyển
	local R, step = 36, 5.4
	local count = math.floor(2 * pi * R / step)
	local point = Checkpoints.ById[zone.Id]
	local gate = Vector2.new(point.X, point.Z)
	for i = 0, count - 1 do
		local a = i / count * 2 * pi
		local p = Vector2.new(cx + cos(a) * R, cz + sin(a) * R)
		local clear = WorldMap.offRoad(zone, p.X, p.Y, 14) and (p - gate).Magnitude > 19 and (p - zone.Market).Magnitude > Zones.MarketRadius + 10
		-- phía nhìn ra chợ và ra đường vào vùng cũng để trống
		if clear and toward(p):Dot(toward(zone.Market)) < 0.75 and math.abs(WorldMap.land(p.X, p.Y) - y) <= 3 and not WorldMap.waterAt(p.X, p.Y) then
			local stand = CF(p.X, WorldMap.land(p.X, p.Y), p.Y) * A(0, -a + pi / 2, 0)
			if i % 9 ~= 4 then
				Goods.fence(m, stand, step, zone.Id, i)
			elseif look.Mark then
				Nature[look.Mark[1]](m, stand * CF(0, -0.3, 0), look.Mark[2])
			end
		end
	end
end

return Camp
