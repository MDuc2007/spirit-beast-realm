--[[
	Hình khối của các phòng chơi riêng: đấu trường tròn, sân raid, tầng tháp và dãy phòng dungeon.
	Mỗi phòng nằm ở một ô riêng cách xa bản đồ chính. Cửa và rương chỉ mang tag + attribute Open,
	phần chuyển động do client diễn (client/Controllers/Rooms).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modes = require(ReplicatedStorage.Shared.Config.Modes)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local Rooms = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local part, pillar = Build.part, Build.pillar
local GOLD, IRON, FLAME = rgb(255, 200, 74), rgb(92, 94, 112), rgb(255, 176, 74)

-- Đá xây dungeon theo vùng: màu tường, chất liệu, màu nền
local WALLS = {
	meadow = { rgb(112, 132, 100), M.Cobblestone, rgb(92, 104, 84) },
	forest = { rgb(84, 82, 70), M.Cobblestone, rgb(76, 66, 54) },
	desert = { rgb(206, 170, 112), M.Sandstone, rgb(182, 146, 92) },
	snow = { rgb(150, 186, 220), M.Brick, rgb(178, 206, 230) },
	volcano = { rgb(74, 60, 66), M.Basalt, rgb(58, 48, 54) },
	crystal = { rgb(86, 68, 132), M.Slate, rgb(66, 52, 104) },
	swamp = { rgb(82, 96, 88), M.Cobblestone, rgb(66, 70, 58) },
	sakura = { rgb(158, 62, 54), M.WoodPlanks, rgb(190, 152, 112) },
	thunder = { rgb(88, 100, 132), M.Slate, rgb(70, 78, 104) },
	sky = { rgb(236, 232, 224), M.Marble, rgb(214, 204, 186) },
}

local function origin(room): CFrame
	return CF(3000 + (room.Id % 24) * 420, 300, 3000)
end

-- ===== Đấu trường tròn =====
local function decorate(room, zone, rng: Random)
	if room.Decor then
		room.Decor:Destroy()
	end
	local m = Build.model(room.Model, "Decor")
	local decor, at = Props.Scatter[zone.Id], CF(room.Origin)
	for i = 0, 7 do
		local entry = decor[i % math.min(3, #decor) + 1]
		Props[entry[1]](m, at * A(0, i / 8 * math.pi * 2 + 0.2, 0) * CF(0, -2, -room.Radius - 14), 1.6, rng)
	end
	room.Decor = m
end

function Rooms.arena(room, rng: Random)
	local mode, zone = Modes[room.Mode], room.Zone
	local r = mode.Radius or Modes.RoomRadius
	local tint = if room.Raid then room.Raid.Color else zone.Color
	local at0 = origin(room)
	local m = Build.model(workspace, "Room_" .. room.Id)
	room.Model, room.Origin, room.Radius, room.Accents = m, at0.Position, r, {}
	local stone = rgb(74, 68, 98):Lerp(tint, 0.16)
	if room.Mode == "tower" then
		stone = rgb(196, 206, 232):Lerp(tint, 0.12)
	elseif room.Raid then
		stone = rgb(58, 52, 72):Lerp(tint, 0.12)
	end
	local function accent(p)
		table.insert(room.Accents, p)
		return p
	end
	pillar(m, r + 6, 6, at0 * CF(0, -3, 0), stone:Lerp(BLACK, 0.25), { Material = M.Slate })
	pillar(m, r, 1, at0 * CF(0, -0.35, 0), stone, { Material = M.Slate })
	accent(pillar(m, r * 0.4, 1, at0 * CF(0, -0.25, 0), tint, { Material = M.Neon, Transparency = 0.5, Shadow = false }))
	pillar(m, r * 0.4 - 1.4, 1, at0 * CF(0, -0.2, 0), stone:Lerp(WHITE, 0.1), { Material = M.Slate })
	local wide = (r + 2) * math.pi / 8
	for i = 0, 15 do
		local at = at0 * A(0, i / 16 * math.pi * 2, 0) * CF(0, 0, -r - 2)
		part(m, V(wide, 9, 3), at * CF(0, 4, 0), stone:Lerp(BLACK, 0.15), { Material = M.Brick })
		part(m, V(6, 26, 6), at * CF(wide / 2, 12, 0), stone, { Material = M.Slate })
		local orb = accent(part(m, V(4, 4, 4), at * CF(wide / 2, 27.4, 0), tint, { Material = M.Neon, Shape = "Ball", Shadow = false }))
		if i % 4 == 0 then
			table.insert(room.Accents, Build.light(orb, tint, 60, 2))
		end
		part(m, V(wide + 2, 60, 1), at * CF(0, 30, 1), stone, { Transparency = 1, Shadow = false }) -- rào vô hình
	end
	if room.Mode == "tower" then
		-- thân tháp chui xuống biển mây, vành sáng quanh thân
		for i, ring in { { r - 6, 26, -19 }, { r - 14, 30, -47 }, { r - 24, 34, -79 } } do
			pillar(m, ring[1], ring[2], at0 * CF(0, ring[3], 0), stone:Lerp(BLACK, 0.12 + i * 0.12), { Material = M.Brick })
			accent(pillar(m, ring[1] + 1.4, 1.6, at0 * CF(0, ring[3] + ring[2] / 2 - 2, 0), tint, { Material = M.Neon, Transparency = 0.2, Shadow = false }))
		end
		for i = 0, 13 do
			local a = i / 14 * math.pi * 2 + (i % 2) * 0.2
			local d = r + 44 + (i % 3) * 26
			part(m, V(54 + (i % 4) * 14, 9, 38), at0 * A(0, a, 0) * CF(0, -34 - (i % 3) * 12, -d), WHITE, { Material = M.SmoothPlastic, Transparency = 0.25, Collide = false, Shadow = false })
		end
	elseif room.Raid then
		-- vết nứt phát sáng toả từ tâm, tượng gác quanh sân
		for i = 0, 7 do
			local at = at0 * A(0, i / 8 * math.pi * 2 + 0.2, 0)
			for k = 0, 2 do
				accent(part(m, V(1.6 - k * 0.3, 0.5, 11), at * CF((k % 2) * 3 - 1.5, 0.05, -r * 0.5 - k * 11) * A(0, (k % 2 - 0.5) * 0.7, 0), tint, { Material = M.Neon, Collide = false, Shadow = false }))
			end
			local foot = at0 * A(0, i / 8 * math.pi * 2, 0) * CF(0, 0, -r - 15)
			part(m, V(15, 30, 15), foot * CF(0, 8, 0), stone:Lerp(BLACK, 0.2), { Material = M.Slate })
			part(m, V(12, 22, 10), foot * CF(0, 33, 0), stone, { Material = M.Slate })
			part(m, V(9, 9, 9), foot * CF(0, 48, 1), stone:Lerp(WHITE, 0.08), { Material = M.Slate })
			for _, x in { -2.2, 2.2 } do
				accent(part(m, V(1.6, 1.8, 0.8), foot * CF(x, 49, 5.6), tint, { Material = M.Neon, Collide = false, Shadow = false }))
				part(m, V(4.4, 20, 5), foot * CF(x * 3.8, 32, 2), stone:Lerp(BLACK, 0.12), { Material = M.Slate })
			end
		end
	end
	decorate(room, zone, rng)
end

-- Tháp: sang vùng mới thì đổi màu và cảnh quanh sân
function Rooms.repaint(room, zone, rng: Random)
	for _, thing in room.Accents do
		thing.Color = zone.Color
	end
	decorate(room, zone, rng)
end

-- ===== Dungeon =====
local HALL, LONG, HIGH, THICK = 8, 28, 15, 4 -- nửa bề ngang hành lang, chiều dài hành lang, tường cao, tường dày
local NORTH, EAST, SOUTH, WEST = V(0, 0, 1), V(1, 0, 0), V(0, 0, -1), V(-1, 0, 0)

-- Khung quay mặt về hướng dir, đứng ở tâm phòng
local function towards(at: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(at, at + dir)
end

local function door(m, at: CFrame, tint: Color3)
	local d = Build.model(m, "Door")
	local wall = part(d, V(HALL * 2, HIGH, 2), at * CF(0, HIGH / 2, 0), IRON, { Transparency = 1, Shadow = false, Name = "Wall" })
	for i = -3, 3 do
		part(d, V(1.1, HIGH - 1, 1.1), at * CF(i * 2.2, HIGH / 2 - 0.5, 0), if i % 2 == 0 then IRON else IRON:Lerp(BLACK, 0.2), { Material = M.Metal, Collide = false, Name = "Bar" })
	end
	for _, y in { 3.4, 9.4 } do
		part(d, V(HALL * 2 - 0.6, 1.2, 1.5), at * CF(0, y, 0), IRON:Lerp(BLACK, 0.3), { Material = M.Metal, Collide = false, Name = "Bar" })
	end
	part(d, V(3.4, 3.4, 2), at * CF(0, 6.4, 0) * A(0, 0, math.rad(45)), tint, { Material = M.Neon, Collide = false, Shadow = false, Name = "Bar" })
	d:SetAttribute("Open", false)
	d:SetAttribute("Top", at.Y + HIGH + 1.4) -- giữa xà cửa: song sắt rút vào đây
	d:AddTag("RoomDoor")
	return { Model = d, Wall = wall }
end

function Rooms.open(gate, open: boolean)
	gate.Wall.CanCollide = not open
	gate.Model:SetAttribute("Open", open)
end

local function torch(m, at: CFrame, lit: boolean)
	part(m, V(0.8, 3.2, 0.8), at * CF(0, 7, 1.4) * A(math.rad(18), 0, 0), rgb(98, 62, 40), { Material = M.Wood, Collide = false })
	local fire = part(m, V(1.5, 2, 1.5), at * CF(0, 9.4, 1.8), FLAME, { Material = M.Neon, Collide = false, Shadow = false })
	part(m, V(0.8, 1.2, 0.8), at * CF(0, 10.8, 1.8), rgb(255, 236, 150), { Material = M.Neon, Collide = false, Shadow = false })
	if lit then
		Build.light(fire, FLAME, 34, 1.8)
	end
end

local function chest(m, at: CFrame, tint: Color3)
	local c = Build.model(m, "Chest")
	pillar(m, 7, 1, at * CF(0, 0.3, 0), tint:Lerp(BLACK, 0.5), { Material = M.Slate })
	pillar(m, 5.4, 1, at * CF(0, 0.9, 0), GOLD, { Material = M.Metal })
	local wood = rgb(142, 82, 48)
	local base = at * CF(0, 1.4, 0)
	part(c, V(7, 3.4, 4.6), base * CF(0, 1.7, 0), wood, { Material = M.WoodPlanks, Name = "Base" })
	for _, x in { -3.2, 0, 3.2 } do
		part(c, V(0.9, 3.7, 4.9), base * CF(x, 1.8, 0), GOLD, { Material = M.Metal, Collide = false, Name = "Base" })
		part(c, V(0.9, 1.9, 4.9), base * CF(x, 4.4, 0), GOLD, { Material = M.Metal, Collide = false, Name = "Lid" })
	end
	part(c, V(7, 1.7, 4.6), base * CF(0, 4.3, 0), wood:Lerp(WHITE, 0.08), { Material = M.WoodPlanks, Name = "Lid" })
	part(c, V(1.5, 1.8, 0.6), base * CF(0, 3.4, -2.6), tint, { Material = M.Neon, Collide = false, Shadow = false, Name = "Lid" })
	part(c, V(6, 0.5, 3.6), base * CF(0, 3.3, 0), rgb(255, 236, 150), { Material = M.Neon, Collide = false, Shadow = false, Name = "Base" })
	c:SetAttribute("Open", false)
	c:SetAttribute("Hinge", base * CF(0, 3.5, 2.3))
	c:AddTag("RoomChest")
	return c
end

-- kinds: loại của từng phòng theo thứ tự. Kết quả ở room.Layout = { Cells, Links }
function Rooms.dungeon(room, kinds: { string }, rng: Random)
	local zone = room.Zone
	local at0 = origin(room).Position
	local m = Build.model(workspace, "Room_" .. room.Id)
	local look = WALLS[zone.Id]
	local wallColor, wallMaterial, floorColor = look[1], look[2], look[3]
	local cells, links = {}, {}
	room.Model, room.Origin, room.Layout = m, at0, { Cells = cells, Links = links }

	-- 1. vạch đường: đi tới hoặc rẽ ngang, không quay lại, không ra quá một ô mỗi bên
	local col, last = 0, NORTH
	for i, kind in kinds do
		local half = if kind == "boss" then 42 else 34
		local cell: any = { Kind = kind, Half = half, Index = i }
		if i == 1 then
			cell.Center = at0
		else
			local dir = NORTH
			if i < #kinds and rng:NextNumber() < 0.6 then
				local side = if last == EAST or last == WEST then last elseif rng:NextNumber() < 0.5 then EAST else WEST
				if math.abs(col + side.X) <= 1 then
					dir = side
					col += side.X
				end
			end
			local prev = cells[i - 1]
			cell.Center = prev.Center + dir * (prev.Half + half + THICK * 2 + LONG)
			cell.From, prev.To, last = -dir, dir, dir
			links[i - 1] = { Dir = dir, At = prev.Center + dir * (prev.Half + THICK + LONG / 2) }
		end
		cell.Entry = if cell.From then cell.Center + cell.From * (half - 8) else cell.Center - NORTH * (half - 10)
		cells[i] = cell
	end

	-- 2. dựng phòng
	for _, cell in cells do
		local half, full = cell.Half, (cell.Half + THICK) * 2
		local c = CF(cell.Center)
		part(m, V(full, 6, full), c * CF(0, -3, 0), floorColor, { Material = wallMaterial })
		part(m, V(half * 1.5, 0.4, half * 1.5), c * CF(0, 0.02, 0), floorColor:Lerp(WHITE, 0.14), { Material = M.Slate })
		part(m, V(full - 16, 22, full - 16), c * CF(0, -17, 0), floorColor:Lerp(BLACK, 0.35), { Material = M.Slate })
		if cell.Kind ~= "treasure" then
			local rune = if cell.Kind == "boss" then 16 else 9
			pillar(m, rune, 0.5, c * CF(0, 0.12, 0), if cell.Kind == "trap" then rgb(255, 84, 60) else zone.Color, { Material = M.Neon, Transparency = 0.35, Collide = false, Shadow = false })
			pillar(m, rune - 1.2, 0.5, c * CF(0, 0.2, 0), floorColor:Lerp(WHITE, 0.2), { Material = M.Slate, Collide = false, Shadow = false })
		else
			cell.Chest = chest(m, towards(cell.Center, cell.From), zone.Color)
		end
		for _, dir in { NORTH, EAST, SOUTH, WEST } do
			local face = towards(cell.Center, dir) * CF(0, 0, -(half + THICK / 2))
			local open = dir == cell.From or dir == cell.To
			if open then
				local side = full / 2 - HALL
				for _, s in { -1, 1 } do
					part(m, V(side, HIGH, THICK), face * CF(s * (HALL + side / 2), HIGH / 2, 0), wallColor, { Material = wallMaterial })
					part(m, V(2.4, HIGH + 1.4, THICK + 1.6), face * CF(s * (HALL + 1.2), HIGH / 2, 0), wallColor:Lerp(BLACK, 0.3), { Material = M.Slate })
					torch(m, face * A(0, 0, 0) * CF(s * (HALL + 5), 0, 0), true)
				end
				part(m, V(HALL * 2 + 6, 3, THICK + 1.6), face * CF(0, HIGH + 1.5, 0), wallColor:Lerp(BLACK, 0.3), { Material = M.Slate })
				part(m, V(4, 2, THICK + 2.2), face * CF(0, HIGH + 1.5, 0), zone.Color, { Material = M.Neon, Collide = false, Shadow = false })
			else
				part(m, V(full, HIGH, THICK), face * CF(0, HIGH / 2, 0), wallColor, { Material = wallMaterial })
				for _, s in { -1, 1 } do
					-- cờ treo tường
					part(m, V(6, 9, 0.4), face * CF(s * half * 0.45, HIGH * 0.52, THICK / 2 + 0.2), zone.Color:Lerp(BLACK, 0.35), { Material = M.Fabric, Collide = false })
					part(m, V(2.2, 2.2, 0.5), face * CF(s * half * 0.45, HIGH * 0.56, THICK / 2 + 0.4) * A(0, 0, math.rad(45)), zone.Color:Lerp(WHITE, 0.3), { Material = M.Neon, Collide = false, Shadow = false })
				end
				torch(m, face * CF(0, 0, 0), cell.Kind == "boss")
			end
			part(m, V(full, 1.6, THICK + 1.4), face * CF(0, HIGH + 0.4, 0), wallColor:Lerp(BLACK, 0.3), { Material = M.Slate, Collide = false })
			part(m, V(full, 60, 1), face * CF(0, HIGH + 30, 0), wallColor, { Transparency = 1, Shadow = false }) -- rào vô hình
		end
		local decor = Props.Scatter[zone.Id]
		for i = 0, 3 do
			local corner = c * A(0, i * math.pi / 2, 0) * CF(half + THICK / 2, 0, half + THICK / 2)
			part(m, V(7, HIGH + 5, 7), corner * CF(0, HIGH / 2 + 1, 0), wallColor:Lerp(BLACK, 0.18), { Material = wallMaterial })
			part(m, V(3, 3, 3), corner * CF(0, HIGH + 5.4, 0), zone.Color, { Material = M.Neon, Collide = false, Shadow = false })
			if i % 2 == cell.Index % 2 then
				local entry = decor[(cell.Index + i) % #decor + 1]
				Props[entry[1]](m, corner * CF(-9, 0, -9), 0.75, rng)
			end
		end
	end

	-- 3. hành lang và hai cửa: cửa ra của phòng trước, cửa vào của phòng sau
	for _, link in links do
		local c = towards(link.At, link.Dir)
		part(m, V(HALL * 2 + THICK * 2, 6, LONG), c * CF(0, -3, 0), floorColor:Lerp(BLACK, 0.12), { Material = wallMaterial })
		part(m, V(HALL, 0.4, LONG), c * CF(0, 0.02, 0), zone.Color:Lerp(BLACK, 0.45), { Material = M.Fabric })
		for _, s in { -1, 1 } do
			local side = c * CF(s * (HALL + THICK / 2), 0, 0)
			part(m, V(THICK, HIGH, LONG), side * CF(0, HIGH / 2, 0), wallColor, { Material = wallMaterial })
			part(m, V(1, 60, LONG), side * CF(0, HIGH + 30, 0), wallColor, { Transparency = 1, Shadow = false })
			torch(m, c * CF(s * HALL, 0, 0) * A(0, -s * math.pi / 2, 0), s == 1)
		end
		link.Exit = door(m, c * CF(0, 0, LONG / 2 + THICK / 2), zone.Color)
		link.Enter = door(m, c * CF(0, 0, -LONG / 2 - THICK / 2), zone.Color)
	end
end

return Rooms
