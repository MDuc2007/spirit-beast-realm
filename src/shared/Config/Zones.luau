local rgb = Color3.fromRGB
local M = Enum.Material

local Zones = {}

Zones.HubRadius = 130
Zones.MarketRadius = 42 -- sân chợ lát đá
--[[
	Độ phóng của thế giới bên ngoài thị trấn. Mọi số trong bảng dưới, trong Explore và WorldMap ghi theo khung gốc (Grow = 1);
	toạ độ thật = khung gốc * Grow + Shift. Đổi Grow thì WorldMap.Cell phải bằng 8 * Grow và Shift là bội số của 2 ô.
	Công trình, quái, đường đi giữ nguyên cỡ, chỉ đất rộng ra.
]]
Zones.Grow = 2
Zones.Shift = Vector2.new(192, 64) -- kéo các vùng về phía thị trấn cho đường ra đồng cỏ không quá dài
Zones.ArenaRadius = 46 -- sân đấu bằng phẳng quanh boss

--[[
	Thế giới mở trên một khối đất liền: thị trấn nằm ở góc đông nam (gốc toạ độ), bốn vùng cuối game nằm phía bắc.
	Cách nối các vùng ở WorldMap (LINKS, PIERS).
	Thứ tự = độ khó tăng dần. X, Z: tâm vùng. Angle: trục dọc của vùng (độ, 0 = đông, 90 = nam) đi từ trại vào sâu.
	Long, Wide: nửa chiều dài, nửa chiều rộng. Coast: hệ số kéo rìa vùng theo 12 hướng, mỗi 30 độ từ đông sang nam
	(lớn hơn 1 = lồi ra, nhỏ hơn 1 = lõm vào). Flip: lật hai bên trục.
	Camp, Market (khu chợ của vùng, bán trứng, vũ khí, đồ; xem Markets), Arena, Trail (đường mòn quanh co giữa trại và sân boss) theo toạ độ { T dọc trục, P ngang } tính từ tâm vùng.
	Lair: khu boss quanh Arena. Radius = bán kính cả khu (đất san phẳng, không rải cây, quái). Moat = hào bao quanh sân { từ, tới, loại },
	Ridge = vành đá { từ, tới, cao }; cả hai chừa lối vào phía đường mòn. Công trình ở server/World/BossAreas.
]]
Zones.List = {
	{
		Id = "meadow", Name = "Green Meadow", Icon = "🌿", Level = 1, MaxLevel = 12,
		X = -610, Z = -20, Angle = 160, Stretch = 1.15, Long = 300, Wide = 214,
		Coast = { 1, 1.02, 1.3, 1.05, 0.92, 1.12, 1.02, 0.9, 1.05, 0.92, 1.2, 1.02 },
		Camp = { -150, 0 }, Market = { -172, -62 }, Trail = { { -84, -14 }, { -30, 24 }, { 28, -12 } }, Arena = { 95, 10 },
		Lair = { Name = "Royal Slime Pond", Radius = 84, Moat = { 58, 74, "slime" } },
		Amp = 9, Rim = 0.55, Material = M.Grass, Patch = M.Ground, Path = M.Cobblestone,
		Color = rgb(96, 211, 88), Fog = rgb(190, 225, 255), Density = 0.28, Tint = rgb(255, 252, 240), Weather = "Pollen",
	},
	{
		Id = "forest", Name = "Ancient Forest", Icon = "🌲", Level = 12, MaxLevel = 28,
		X = -400, Z = -720, Angle = 290, Stretch = 1.25, Long = 318, Wide = 212,
		Coast = { 1.04, 1.18, 0.98, 1, 0.98, 1.2, 1, 0.94, 1.12, 1, 1.02, 1.12 },
		Camp = { -150, 0 }, Market = { -160, -66 }, Trail = { { -84, -16 }, { -24, 26 }, { 36, -8 } }, Arena = { 98, 14 },
		Lair = { Name = "Withered Hollow", Radius = 78 },
		Amp = 15, Rim = 0.8, Material = M.LeafyGrass, Patch = M.Mud, Path = M.Mud,
		Color = rgb(46, 158, 92), Fog = rgb(130, 185, 150), Density = 0.38, Tint = rgb(236, 255, 238), Weather = "Leaves",
	},
	{
		Id = "desert", Name = "Golden Desert", Icon = "🏜️", Level = 28, MaxLevel = 48,
		X = -1085, Z = -545, Angle = 172, Stretch = 1.3, Long = 332, Wide = 216,
		Coast = { 1, 1.12, 0.94, 1.24, 1.02, 0.9, 1.06, 1, 1.25, 0.96, 1.06, 0.94 },
		Camp = { -150, 0 }, Market = { -148, -68 }, Trail = { { -88, -18 }, { -26, 20 }, { 34, -16 } }, Arena = { 92, -22 },
		Lair = { Name = "Pharaoh's Court", Radius = 78 },
		Amp = 17, Rim = 0.7, Material = M.Sand, Patch = M.Sandstone, Path = M.Sandstone,
		Color = rgb(245, 183, 66), Fog = rgb(255, 214, 160), Density = 0.36, Tint = rgb(255, 244, 222), Weather = "Dust",
	},
	{
		Id = "snow", Name = "Frozen Tundra", Icon = "❄️", Level = 48, MaxLevel = 75,
		X = -850, Z = -1265, Angle = 322, Stretch = 1.12, Long = 296, Wide = 226,
		Coast = { 1.2, 0.92, 1.04, 0.96, 1.1, 1, 1.06, 1.12, 0.96, 1.28, 0.98, 1.04 },
		Camp = { -150, 0 }, Market = { -184, -56 }, Trail = { { -84, -12 }, { -22, 26 }, { 36, -14 } }, Arena = { 92, -18 },
		Lair = { Name = "Frozen Throne", Radius = 80, Moat = { 58, 74, "ice" } },
		Amp = 14, Rim = 1.5, Material = M.Snow, Patch = M.Glacier, Path = M.Ice,
		Color = rgb(112, 200, 255), Fog = rgb(214, 234, 255), Density = 0.42, Tint = rgb(236, 246, 255), Weather = "Snow",
	},
	{
		Id = "volcano", Name = "Flame Volcano", Icon = "🌋", Level = 75, MaxLevel = 108,
		X = -2070, Z = -900, Angle = 165, Stretch = 1.08, Long = 276, Wide = 218,
		Coast = { 1.02, 1.1, 1, 1.22, 0.98, 1, 1, 1, 1.02, 1.12, 0.92, 1.1 },
		Camp = { -150, 0 }, Market = { -148, -68 }, Trail = { { -86, -14 }, { -28, 24 }, { 34, -10 } }, Arena = { 94, 14 },
		Lair = { Name = "Dragon's Maw", Radius = 66, Moat = { 58, 74, "lava" }, Ridge = { 70, 86, 16 } },
		Amp = 16, Rim = 1.1, Material = M.Basalt, Patch = M.CrackedLava, Path = M.Rock,
		Color = rgb(255, 98, 56), Fog = rgb(255, 150, 110), Density = 0.44, Tint = rgb(255, 232, 220), Weather = "Embers",
	},
	{
		Id = "crystal", Name = "Crystal Abyss", Icon = "🔮", Level = 108, MaxLevel = 155,
		X = -1560, Z = -2080, Angle = 262, Stretch = 1.2, Long = 310, Wide = 208,
		Coast = { 1.12, 0.98, 1.16, 0.98, 1.06, 1, 1.26, 0.96, 1.04, 1.02, 1.03, 1.16 },
		Camp = { -150, 0 }, Market = { -172, -62 }, Trail = { { -84, -16 }, { -24, 22 }, { 36, -12 } }, Arena = { 94, -20 },
		Lair = { Name = "Void Altar", Radius = 78, Moat = { 57, 73, "void" } },
		Amp = 18, Rim = 1.2, Material = M.Slate, Patch = M.Limestone, Path = M.Pavement,
		Color = rgb(178, 108, 255), Fog = rgb(196, 160, 255), Density = 0.42, Tint = rgb(246, 236, 255), Weather = "Stars",
	},
	-- Bốn vùng cuối game. Material, Patch, Path ở đây chỉ là mã loại đất, màu và chất liệu thật ở LOOK trong World/TerrainBuilder
	{
		Id = "swamp", Name = "Haunted Swamp", Icon = "🧟", Level = 155, MaxLevel = 200,
		X = -860, Z = -2190, Angle = 10, Stretch = 1.2, Long = 310, Wide = 208,
		Coast = { 1.02, 1.1, 0.96, 1.08, 0.94, 1.12, 1, 1.04, 0.92, 1.14, 1, 1.06 },
		Camp = { -150, 0 }, Market = { -168, -64 }, Trail = { { -84, -14 }, { -26, 24 }, { 34, -12 } }, Arena = { 94, 12 },
		Lair = { Name = "Witch's Hollow", Radius = 78 },
		Amp = 7, Rim = 0.45, Material = M.Fabric, Patch = M.Leather, Path = M.Cardboard,
		Color = rgb(94, 150, 96), Fog = rgb(134, 168, 142), Density = 0.46, Tint = rgb(232, 250, 232), Weather = "Miasma",
	},
	{
		Id = "sakura", Name = "Sakura Empire", Icon = "🌸", Level = 200, MaxLevel = 240,
		X = -170, Z = -2010, Angle = 20, Stretch = 1.15, Long = 300, Wide = 206,
		Coast = { 1.04, 0.98, 1.06, 1.12, 0.98, 1.04, 1, 1.08, 1, 1.02, 1.12, 0.96 },
		Camp = { -150, 0 }, Market = { -170, 64 }, Trail = { { -84, 14 }, { -28, -22 }, { 34, 12 } }, Arena = { 94, -10 },
		Lair = { Name = "Shogun's Courtyard", Radius = 78 },
		Amp = 11, Rim = 0.5, Material = M.Carpet, Patch = M.Plaster, Path = M.Brick,
		Color = rgb(255, 146, 186), Fog = rgb(255, 214, 228), Density = 0.3, Tint = rgb(255, 242, 246), Weather = "Petals",
	},
	{
		Id = "thunder", Name = "Thunder Highlands", Icon = "⚡", Level = 240, MaxLevel = 285,
		X = -130, Z = -2760, Angle = 262, Stretch = 1.15, Long = 300, Wide = 206,
		Coast = { 1.06, 0.96, 1.04, 1, 1.1, 0.98, 1.04, 0.94, 1.08, 1, 1.06, 1 },
		Camp = { -150, 0 }, Market = { -166, 66 }, Trail = { { -84, 14 }, { -26, -22 }, { 34, 12 } }, Arena = { 94, -12 },
		Lair = { Name = "Roc's Summit", Radius = 66, Ridge = { 70, 86, 14 } },
		Amp = 14, Rim = 0.9, Material = M.Concrete, Patch = M.Granite, Path = M.Pebble,
		Color = rgb(108, 142, 214), Fog = rgb(150, 168, 206), Density = 0.42, Tint = rgb(236, 242, 255), Weather = "Sparks",
	},
	{
		Id = "sky", Name = "Sky Sanctuary", Icon = "👼", Level = 285, MaxLevel = 330,
		X = -890, Z = -2880, Angle = 185, Stretch = 1.18, Long = 306, Wide = 204,
		Coast = { 1, 1.08, 0.98, 1.04, 1.02, 0.96, 1.08, 1, 1.06, 0.98, 1.04, 1.02 },
		Camp = { -150, 0 }, Market = { -168, 64 }, Trail = { { -84, 12 }, { -26, -22 }, { 34, 12 } }, Arena = { 94, -12 },
		Lair = { Name = "Throne of Dawn", Radius = 78 },
		Amp = 10, Rim = 0.5, Material = M.Marble, Patch = M.Salt, Path = M.CeramicTiles,
		Color = rgb(255, 214, 110), Fog = rgb(255, 244, 220), Density = 0.26, Tint = rgb(255, 252, 238), Weather = "Feathers",
	},
}

-- Toạ độ thật của một điểm ghi theo khung gốc
function Zones.at(x: number, z: number): Vector2
	return Vector2.new(x, z) * Zones.Grow + Zones.Shift
end
-- Toạ độ thế giới của điểm (t dọc trục, p ngang) trong vùng
function Zones.place(zone, t: number, p: number): Vector2
	return zone.Center + (zone.Dir * (t * zone.Stretch) + zone.Side * p) * Zones.Grow
end

Zones.ById = {}
for index, zone in Zones.List do
	local a = math.rad(zone.Angle)
	local flip = if zone.Flip then -1 else 1
	zone.Index = index
	zone.Dir = Vector2.new(math.cos(a), math.sin(a))
	zone.Side = Vector2.new(-zone.Dir.Y, zone.Dir.X) * flip
	zone.Center = Zones.at(zone.X, zone.Z)
	zone.X, zone.Z = zone.Center.X, zone.Center.Y
	zone.Long *= Zones.Grow
	zone.Wide *= Zones.Grow
	zone.Camp = Zones.place(zone, zone.Camp[1], zone.Camp[2])
	zone.Market = Zones.place(zone, zone.Market[1], zone.Market[2])
	zone.Arena = Zones.place(zone, zone.Arena[1], zone.Arena[2])
	Zones.ById[zone.Id] = zone
end

return Zones
