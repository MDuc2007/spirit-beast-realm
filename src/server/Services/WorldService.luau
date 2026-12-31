-- Dựng toàn bộ thế giới lúc server khởi động: địa hình, thị trấn, trại, đấu trường, địa danh, cây cối.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Explore = require(Shared.Config.Explore)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local Markets = require(Shared.Config.Markets)
local Pets = require(Shared.Config.Pets)
local Quests = require(Shared.Config.Quests)
local WorldMap = require(Shared.WorldMap)
local Folk = require(Shared.Config.Folk)
local Zones = require(Shared.Config.Zones)
local World = script.Parent.Parent.World
local AfkRealm = require(World.AfkRealm)
local BossAreas = require(World.BossAreas)
local Build = require(World.Build)
local Caves = require(World.Caves)
local Gates = require(World.Gates)
local Gateways = require(World.Gateways)
local Hub = require(World.Hub)
local Lakes = require(World.Lakes)
local Landmarks = require(World.Landmarks)
local Market = require(World.Market)
local Props = require(World.Props)
local Rivers = require(World.Rivers)
local Settlements = require(World.Settlements)
local TerrainBuilder = require(World.TerrainBuilder)

local WorldService = {
	-- chests: [mã vùng] = chỗ rương ngoài đất hoang; mines: [mã vùng] = { At, Door, Front, Entry, Exit, Spots } (World/Caves)
	-- settlements: { Kind, Zone, Pos, Radius } làng, trạm nghỉ, tháp, phế tích; ruins: { Zone, At } chỗ rương phế tích; dens: [mã vùng] = hang tiểu trùm
	Points = { chests = {}, mines = {}, dungeons = {}, boards = {}, docks = {}, settlements = {}, ruins = {}, dens = {} } :: any,
	Root = nil :: any,
}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB

local MORE = 1.5 -- nhân số cây, đá rải trong vùng (bảng Props.Scatter ghi theo khung gốc)

local function open(window: string, arg)
	return function(player)
		Net.fire(player, "OpenWindow", window, arg)
	end
end

local function face(x: number, z: number, tx: number, tz: number, y: number?): CFrame
	local h = WorldMap.height(x, z) + (y or 0)
	return CFrame.lookAt(V(x, h, z), V(tx, h, tz))
end

local function buildCamp(parent, zone)
	local m = Build.model(parent, "Camp")
	local cx, cz = zone.Camp.X, zone.Camp.Y
	local side = Vector2.new(-zone.Dir.Y, zone.Dir.X)
	local function at(along: number, across: number): CFrame
		local p = zone.Camp + zone.Dir * along + side * across
		return face(p.X, p.Y, cx, cz)
	end
	-- lửa trại
	local fire = at(0.01, 0)
	Build.pillar(m, 4.6, 0.8, fire * CF(0, 0.2, 0), rgb(110, 104, 112), { Material = M.Slate })
	for i = 0, 4 do
		Build.pillar(m, 0.5, 4.4, fire * A(0, i * 1.26, 0) * CF(0, 1.4, -1) * A(math.rad(52), 0, 0), rgb(110, 74, 50), { Material = M.Wood })
	end
	local flame = Build.part(m, V(2.2, 3.4, 2.2), fire * CF(0, 2.6, 0), rgb(255, 150, 50), { Material = M.Neon, Shape = "Ball", Collide = false, Shadow = false })
	Build.light(flame, rgb(255, 170, 80), 40, 2)
	Build.emitter(flame, "fire_main.dds", rgb(255, 170, 70), { Rate = 22, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(3, 6), Size = NumberSequence.new(2.2, 0) })

	-- lều
	-- (lều thứ nhất lùi về phía sân boss, chừa đường sang khu chợ)
	for i = 1, 2 do
		Props.tent(m, if i == 1 then at(17, -21) else at(1, 24), if i == 1 then zone.Color else zone.Color:Lerp(rgb(120, 90, 160), 0.35))
	end
	-- người giao nhiệm vụ
	local giver = Quests.Givers[zone.Id]
	local npc = Hub.npc(m, at(-6, 14), giver.Hero, giver.Name, "Quests", zone.Color)
	Build.prompt(npc, "Talk", giver.Name, open("Npc", zone.Id))
	workspace:SetAttribute("Guide_npc_" .. zone.Id, npc.Position)
	-- đèn; góc phía trước bên phải là cổng dịch chuyển (World/Gates)
	for _, p in { { -18.6, 18.1 }, { -22, -11 }, { 8, -29 } } do
		Props.lamp(m, at(p[1], p[2]), zone.Color:Lerp(rgb(255, 230, 170), 0.5))
	end
	return m
end

local function buildMarket(parent, zone)
	local market = Markets.ById[zone.Id]
	local points = Market.build(parent, zone, market)
	Build.prompt(points.smith, "Buy weapons", market.Name, open("Shop", { Tab = "weapon", Market = zone.Id }))
	Build.prompt(points.grocer, "Buy items", market.Name, open("Shop", { Tab = "item", Market = zone.Id }))
	Build.prompt(points.forge, "Forge gear", "Divine Forge", open("Gacha", "gear"))
	Build.prompt(points.craft, "Craft", "Crafting Table", open("Craft", { Zone = zone.Id }))
	for eggId, anchor in points.eggs do
		Build.prompt(anchor, "Hatch", Pets.EggById[eggId].Name, open("Egg", eggId))
		workspace:SetAttribute("Guide_egg_" .. eggId, anchor.Position)
	end
	workspace:SetAttribute("Guide_market_" .. zone.Id, WorldMap.ground(zone.Market.X, zone.Market.Y))
	-- chỗ đứng của từng NPC, để theo dấu đúng người (Config/Folk)
	for key, npc in { weapon = points.smith, item = points.grocer, forge = points.forge, craft = points.craft } do
		workspace:SetAttribute(`Guide_{key}_{zone.Id}`, npc.Position)
	end
end

local function buildDungeonGate(parent, zone)
	local m = Build.model(parent, "DungeonGate")
	local p = WorldMap.dungeonGate(zone)
	local back = zone.Camp + zone.Dir * 74
	local at = face(p.X, p.Y, back.X, back.Y)
	local dark = rgb(52, 44, 70)
	Build.pillar(m, 11, 1.4, at * CF(0, -0.1, 0), dark:Lerp(zone.Color, 0.2), { Material = M.Slate })
	for i = 0, 8 do
		local a = math.rad(i * 22.5)
		Build.part(m, V(3.4, 4.6, 5), at * CF(math.cos(a) * 9, 4 + math.sin(a) * 9, 3) * A(0, 0, a), dark, { Material = M.Slate })
	end
	for _, x in { -9, 9 } do
		Build.part(m, V(3.4, 5, 5), at * CF(x, 2, 3), dark, { Material = M.Slate })
	end
	local portal = Build.part(m, V(15, 15, 0.8), at * CF(0, 5, 3), zone.Color, { Material = M.Neon, Shape = "Ball", Transparency = 0.25, Collide = false, Shadow = false })
	Build.light(portal, zone.Color, 40, 2.4)
	Build.emitter(portal, "sparkles_main.dds", zone.Color, { Rate = 16, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(1, 0) })
	Build.label(portal, Modes.DungeonNames[zone.Id], `Dungeon • Lv.{zone.Level}+ • up to {Modes.MaxPlayers} players`, zone.Color, 14, 170)
	Build.prompt(portal, "Enter dungeon", Modes.DungeonNames[zone.Id], open("Modes", { Mode = "dungeon", Zone = zone.Id }))
	WorldService.Points.dungeons[zone.Id] = { Part = portal, Position = at.Position }
end

local function dry(x: number, z: number, r: number): boolean
	for _, d in { V(0, 0, 0), V(r, 0, 0), V(-r, 0, 0), V(0, 0, r), V(0, 0, -r) } do
		if WorldMap.waterAt(x + d.X, z + d.Z) then
			return false
		end
	end
	return true
end

local function clearOf(x: number, z: number, zone, margin: number): boolean
	if not dry(x, z, margin) then
		return false
	end
	if not WorldMap.offRoad(zone, x, z, 11 + margin) or WorldMap.dockAt(x, z, 6 + margin) then
		return false
	end
	local function near(cx, cz, r)
		return (x - cx) ^ 2 + (z - cz) ^ 2 < (r + margin) ^ 2
	end
	-- khu boss và công trình lớn ở cuối sân
	local back = zone.Arena - WorldMap.LairFront[zone.Id] * 72
	local fore = zone.Arena + WorldMap.LairFront[zone.Id] * 88 -- đoạn trước cổng, đường mòn có thể rẽ khỏi trục ở đây
	if near(zone.Camp.X, zone.Camp.Y, 36) or near(zone.Market.X, zone.Market.Y, Zones.MarketRadius + 4) or near(zone.Arena.X, zone.Arena.Y, zone.Lair.Radius + 4) or near(back.X, back.Y, 50) or near(fore.X, fore.Y, 14) then
		return false
	end
	local gate = WorldService.Points.dungeons[zone.Id].Position
	if near(gate.X, gate.Z, 18) then
		return false
	end
	local mine = WorldService.Points.mines[zone.Id].At
	if mine and near(mine.X, mine.Z, 19) then
		return false
	end
	for _, mark in Explore.ByZone[zone.Id] do
		if near(mark.X, mark.Z, WorldMap.Foot[mark.Kind] + 2) then
			return false
		end
	end
	return true
end

-- Mặt đất quanh (x, z) trong bán kính r gần như bằng phẳng
local function level(x: number, z: number, r: number): boolean
	local h, limit = WorldMap.land(x, z), if r <= 3 then 0 else 1
	for i = 0, 7 do
		local a = i * math.pi / 4
		if math.abs(WorldMap.land(x + math.cos(a) * r, z + math.sin(a) * r) - h) > limit then
			return false
		end
	end
	return true
end

-- Các ô đi bộ tới được từ tâm vùng (nhảy tối đa 6 stud): quái, rương, cây chỉ đặt ở đây
local reachable: { [number]: boolean } = {}
local function cellKey(ix: number, iz: number): number
	return (ix + 512) * 1024 + iz + 512
end
local function explore(zone)
	local cell = WorldMap.Cell
	local queue = { { zone.Center.X // cell, zone.Center.Y // cell } }
	if reachable[cellKey(queue[1][1], queue[1][2])] then
		return -- cùng khối đất liền với vùng đã dò
	end
	reachable[cellKey(queue[1][1], queue[1][2])] = true
	local head = 1
	while queue[head] do
		local x, z = queue[head][1], queue[head][2]
		head += 1
		local h = WorldMap.cellHeight(x, z)
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, nz = x + d[1], z + d[2]
			local key, n = cellKey(nx, nz), WorldMap.cellHeight(nx, nz)
			if not reachable[key] and n >= WorldMap.WaterLevel and math.abs(n - h) <= 6 then
				reachable[key] = true
				table.insert(queue, { nx, nz })
			end
		end
	end
end

local placed: { Vector3 } = {} -- (x, bán kính, z) của cây, đá, rương đã đặt
local function free(x: number, z: number, r: number): boolean
	for _, p in placed do
		if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < (p.Y + r) ^ 2 then
			return false
		end
	end
	return true
end

-- Điểm ngẫu nhiên trong vùng, tránh công trình. solid: bán kính vật sẽ đặt, khi đó tránh cả vật đã đặt và chỗ dốc
-- Trả về thêm false nếu thử mãi không ra, khi đó điểm là giữa vùng
function WorldService.randomPoint(zone, rng, margin: number, spread: number?, solid: number?): (Vector3, boolean)
	for _ = 1, if solid then 240 else 60 do
		local a, r = rng:NextNumber() * math.pi * 2, math.sqrt(rng:NextNumber()) * (spread or 1)
		local at = zone.Center + zone.Dir * (math.cos(a) * r * (zone.Long - 56 * Zones.Grow)) + zone.Side * (math.sin(a) * r * (zone.Wide - 30 * Zones.Grow))
		local x, z = at.X, at.Y
		if WorldMap.zoneAt(x, z) == zone and clearOf(x, z, zone, margin) and WorldMap.land(x, z) > WorldMap.WaterLevel + 3 and not WorldMap.isRough(x, z) and reachable[cellKey(x // WorldMap.Cell, z // WorldMap.Cell)]
			and (not solid or level(x, z, solid) and free(x, z, solid)) then
			return WorldMap.ground(x, z), true
		end
	end
	return WorldMap.ground(zone.Center.X, zone.Center.Y), false
end

-- Giữ một chỗ trống cho vật hiện ra rồi mất đi (cây chặt được, rương). Trả về nil nếu không tìm được; xong việc thì gọi release
function WorldService.claim(zone, rng, margin: number, spread: number, solid: number): Vector3?
	local pos, ok = WorldService.randomPoint(zone, rng, margin, spread, solid)
	if not ok then
		return nil
	end
	table.insert(placed, V(pos.X, solid, pos.Z))
	return pos
end
function WorldService.release(pos: Vector3)
	for i = #placed, 1, -1 do -- chỗ giữ tạm nằm ở cuối danh sách
		if placed[i].X == pos.X and placed[i].Z == pos.Z then
			table.remove(placed, i)
			return
		end
	end
end

-- Cửa hầm mỏ: chỗ trống gần trại nhất trong các chỗ thử, miệng quay về trại
local function buildMine(parent, zone)
	local rng = Random.new(300 + zone.Index)
	local best, far
	local function even(at: Vector3): boolean -- nền chênh nhiều nhất một bậc
		local low, high = math.huge, -math.huge
		for i = 0, 31 do
			local a, r = i * math.pi / 8, if i < 16 then 7 else 14
			local h = WorldMap.land(at.X + math.cos(a) * r, at.Z + math.sin(a) * r)
			low, high = math.min(low, h), math.max(high, h)
		end
		return high - low <= 1
	end
	for _ = 1, 80 do
		local pos, ok = WorldService.randomPoint(zone, rng, 19, 0.95, 16)
		local d = (Vector2.new(pos.X, pos.Z) - zone.Camp).Magnitude
		if ok and (not far or d < far) and even(pos) then
			best, far = pos, d
		end
	end
	assert(best, zone.Id .. ": không có chỗ đặt hầm mỏ")
	table.insert(placed, V(best.X, 20, best.Z))
	local at = CFrame.lookAt(best, V(zone.Camp.X, best.Y, zone.Camp.Y)) * CF(0, 0, -4)
	local mine = WorldService.Points.mines[zone.Id]
	mine.At = best
	mine.Door = Caves.mouth(parent, at, zone)
	local front = at * CF(4.6, 0, -17)
	mine.Front = CFrame.lookAt(WorldMap.ground(front.X, front.Z, 1), V(best.X, WorldMap.height(front.X, front.Z) + 1, best.Z))
	workspace:SetAttribute("Guide_mine_" .. zone.Id, WorldMap.ground(at.X, at.Z))
end

-- Ốc đảo giữa đất hoang: xác tàu cũ, lều trại, có rương
local ISLE = {
	cove = function(m, at, zone)
		Props.ship(m, at(52, -26, -8) * A(math.rad(8), 1.2, math.rad(13)), { Hull = rgb(120, 84, 60), Sail = rgb(214, 196, 160), Flag = rgb(60, 52, 70) })
		Props.tent(m, at(22, 14), rgb(226, 108, 84))
		Props.palm(m, at(-36, 12), 1.3, nil)
		Props.palm(m, at(30, 30), 1, nil)
		Props.palm(m, at(16, -36), 1.1, nil)
		Props.lamp(m, at(18, -12), rgb(255, 214, 140))
	end,
	frost = function(m, at, zone, rng)
		Props.tent(m, at(27, -6), rgb(96, 168, 222))
		Props.icecrystal(m, at(-24, 27), 1.5, rng)
		Props.icecrystal(m, at(36, -26), 0.9, rng)
		Props.snowpine(m, at(-8, 38), 1.3, rng)
		Props.snowpine(m, at(-22, -40), 1, rng)
		Props.lamp(m, at(-12, -13), rgb(170, 226, 255))
	end,
}
local function buildIsle(isle)
	local m = Build.model(WorldService.Root, "Isle_" .. isle.Id)
	local rng = Random.new(isle.X)
	local function at(x: number, z: number, y: number?): CFrame
		return face(isle.X + x, isle.Z + z, isle.X, isle.Z, y)
	end
	ISLE[isle.Id](m, at, Zones.ById[isle.Zone], rng)
	local p = WorldMap.ground(isle.X + isle.Chest[1], isle.Z + isle.Chest[2])
	local chests = WorldService.Points.chests
	chests[isle.Zone] = chests[isle.Zone] or {}
	table.insert(chests[isle.Zone], CFrame.lookAt(p, V(isle.X, p.Y, isle.Z)))
end

local function buildZone(zone)
	local folder = Instance.new("Folder")
	folder.Name = zone.Id
	folder.Parent = WorldService.Root
	buildCamp(folder, zone)
	buildMarket(folder, zone)
	BossAreas(folder, zone)
	buildDungeonGate(folder, zone)

	local rng = Random.new(1000 + zone.Index)
	for _, mark in Explore.ByZone[zone.Id] do
		local m = Build.model(folder, "Landmark_" .. mark.Id)
		local along = Zones.place(zone, mark.T, 0)
		-- quay mặt về đường chính theo bội số 90 độ cho khớp lưới ô vuông
		local dx, dz = along.X - mark.X, along.Y - mark.Z
		local cf = if math.abs(dx) > math.abs(dz) then face(mark.X, mark.Z, mark.X + dx, mark.Z) else face(mark.X, mark.Z, mark.X, mark.Z + dz)
		Landmarks[mark.Kind](m, cf, rng, zone)
		local p = Build.part(m, V(1, 1, 1), cf * CF(0, 8, 0), zone.Color, { Transparency = 1, Collide = false, Shadow = false })
		Build.label(p, mark.Name, nil, zone.Color:Lerp(rgb(255, 255, 255), 0.4), 14, 110)
	end

	buildMine(folder, zone)
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = folder
	Rivers.build(decor, zone, rng, function(x, z, r)
		return clearOf(x, z, zone, 0) and free(x, z, r)
	end, function(x, z, r)
		table.insert(placed, V(x, r, z))
	end)
	for _, entry in Props.Scatter[zone.Id] do
		for _ = 1, math.round(entry[2] * MORE) do
			local scale = entry[3] + rng:NextNumber() * (entry[4] - entry[3])
			local radius = scale * (Props.Reach[entry[1]] or 3)
			local pos = WorldService.randomPoint(zone, rng, math.max(3, radius), 1.12, radius)
			table.insert(placed, V(pos.X, radius, pos.Z))
			Props[entry[1]](decor, CF(pos - V(0, 0.6, 0)) * A(0, rng:NextInteger(0, 3) * math.pi / 2, 0), scale, rng)
		end
		task.wait()
	end
end

-- Có nằm giữa hai vùng không: đất hoang thật, hoặc dải đất bằng hai bên đường nối (WorldMap tính dải này là đất của vùng)
function WorldService.between(x: number, z: number): boolean
	if WorldMap.edge(x, z) <= -10 then
		return true
	end
	for _, link in WorldMap.Links do
		local d = Vector2.new(x, z) - link.A
		local along = d:Dot(link.Dir)
		if along > 0 and along < link.Length and math.abs(d.X * link.Dir.Y - d.Y * link.Dir.X) < link.Neck then
			return true
		end
	end
	return false
end

-- Chỗ trống ngoài đất hoang, bán kính r: giữa các vùng, xa đường (mép đường thêm road stud), hồ, núi, cảnh lẻ và mọi thứ đã đặt.
-- Trả về vùng gần nhất, nil nếu không dùng được. walk: phải là chỗ đi bộ tới được
function WorldService.wild(x: number, z: number, r: number, road: number?, walk: boolean?): any
	local depth, zone, id = WorldMap.edge(x, z)
	if not WorldService.between(x, z) or WorldMap.openAt(x, z) < 26 + r or not WorldMap.offRoad(zone, x, z, 14 + r + (road or 0)) or WorldMap.isRough(x, z) then
		return nil
	elseif id == "hub" and x * x + z * z < 250 ^ 2 or walk and not reachable[cellKey(x // WorldMap.Cell, z // WorldMap.Cell)] then
		return nil
	elseif not free(x, z, r) or not level(x, z, r) or not dry(x, z, r) or depth > -10 and zone and not clearOf(x, z, zone, r) then
		return nil
	end
	for _, spot in WorldMap.Outcrops do
		if (spot.X - x) ^ 2 + (spot.Z - z) ^ 2 < (26 + r) ^ 2 then
			return nil
		end
	end
	if (WorldMap.Lighthouse - Vector2.new(x, z)).Magnitude < 32 + r then
		return nil
	end
	return zone or Zones.List[1]
end

-- Đất hoang giữa các vùng: cây, đá của vùng gần nhất, mọc thành cụm
local WILDS = 100 -- số cụm
local function buildWilds()
	local folder = Instance.new("Folder")
	folder.Name = "Wilds"
	folder.Parent = WorldService.Root
	local rng, bounds = Random.new(4242), WorldMap.Bounds
	local function open_(x: number, z: number, r: number): any
		local zone = WorldService.wild(x, z, r)
		return zone and Props.Scatter[zone.Id]
	end
	local made = 0
	for _ = 1, 3000 do
		if made >= WILDS then
			break
		end
		local cx, cz = rng:NextNumber(bounds.X0, bounds.X1), rng:NextNumber(bounds.Z0, bounds.Z1)
		if WorldMap.border(cx, cz) < WorldMap.Range + 6 or not open_(cx, cz, 3) then
			continue
		end
		made += 1
		for i = 1, rng:NextInteger(2, 4) do
			local a, d = rng:NextNumber() * math.pi * 2, if i == 1 then 0 else rng:NextNumber(10, 26)
			local x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
			local list = Props.Scatter[(WorldMap.zoneAt(x, z) or Zones.List[1]).Id]
			local entry = list[if i == 1 then rng:NextInteger(1, 2) else rng:NextInteger(1, #list)]
			local scale = entry[3] + rng:NextNumber() * (entry[4] - entry[3])
			local radius = scale * (Props.Reach[entry[1]] or 3)
			if open_(x, z, radius) then
				table.insert(placed, V(x, radius, z))
				Props[entry[1]](folder, CF(x, WorldMap.land(x, z) - 0.6, z) * A(0, rng:NextInteger(0, 3) * math.pi / 2, 0), scale, rng)
			end
		end
		if made % 20 == 0 then
			task.wait()
		end
	end
end

function WorldService.start()
	local began = os.clock()
	local root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = workspace
	WorldService.Root = root

	local points = Hub.build(root)
	WorldService.Points.boards = points.boards
	WorldService.Points.afk = AfkRealm.build(root)
	Build.prompt(points.npcs.weapon, "Upgrade weapons", "Blacksmith", open("Gear", "Weapon"))
	Build.prompt(points.npcs.item, "Buy items", "Item Shop", open("Shop", "item"))
	Build.prompt(points.npcs.gacha, "Summon", "Summon Temple", open("Gacha", "hero"))
	Build.prompt(points.npcs.trade, "Trade", "Trading Market", open("Trade"))
	Build.prompt(points.npcs.pet, "Open pets", "Beast Keeper", open("Pets"))
	Build.prompt(points.npcs.modes, "Choose mode", "Challenge Gate", open("Modes"))
	for key, npc in points.npcs do
		workspace:SetAttribute(`Guide_{key}_hub`, npc.Position)
	end
	for _, anchor in Gates.build(root) do
		Build.prompt(anchor, "Travel", "Checkpoint Portal", open("Portal"))
	end

	TerrainBuilder.build(root)
	Gateways.build(root)
	WorldService.Points.chests, WorldService.Points.docks = Lakes.build(root)
	for _, dock in WorldService.Points.docks do
		Build.prompt(dock.Angler, "Talk", Folk.Anglers[dock.Land][2], open("Angler", dock.Land))
		workspace:SetAttribute("Guide_fish_" .. dock.Land, dock.Angler.Position)
		Build.prompt(dock.Groom, "Talk", Folk.Grooms[dock.Land][2], open("Stable", dock.Land))
		workspace:SetAttribute("Guide_mount_" .. dock.Land, dock.Groom.Position)
		table.insert(placed, V(dock.Groom.Position.X, 14, dock.Groom.Position.Z))
	end
	WorldService.Points.mines = Caves.build(workspace) -- ngoài thư mục World: không nằm trên mặt đất
	for _, isle in WorldMap.Isles do
		buildIsle(isle)
	end
	for _, zone in Zones.List do
		explore(zone)
		buildZone(zone)
	end
	-- làng, phế tích, hang tiểu trùm giữ chỗ trước, cây cối rải sau
	local points_ = WorldService.Points
	points_.settlements, points_.ruins, points_.dens = Settlements.build(root, function(x, z, r, road)
		return WorldMap.border(x, z) > WorldMap.Range + 6 and WorldService.wild(x, z, r, road, true) or nil
	end, function(x, z, r)
		table.insert(placed, V(x, r, z))
	end)
	buildWilds()

	print(string.format("[World] Built in %.1f seconds", os.clock() - began))
end

return WorldService
