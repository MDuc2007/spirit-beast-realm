--[[
	Khu dân cư ngoài đất hoang: làng nhỏ, trạm nghỉ, tháp canh ven đường nối và phế tích; hang của tiểu trùm.
	Chỗ đặt tìm quanh WorldMap.Links nên bản đồ đổi thì tự đổi theo. Cả thảy nên dưới 3.000 khối.
	Mọi hình quay mặt về -Z.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Wilds = require(Shared.Config.Wilds)
local WorldMap = require(Shared.WorldMap)
local Build = require(script.Parent.Build)
local Hub = require(script.Parent.Hub)
local Props = require(script.Parent.Props)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb, pi = Color3.fromRGB, math.pi
local part = Build.part
local TIMBER, DARK, BONE = rgb(150, 106, 68), rgb(98, 68, 48), rgb(236, 228, 206)
local WOOD, SOFTWOOD, STONE = { Material = M.Wood }, { Material = M.Wood, Collide = false }, { Material = M.Cobblestone }
local GLOW = { Material = M.Neon, Collide = false, Shadow = false }

local Settlements = {}

-- Hộp có đáy ở y, tâm ở x, z
local function box(m, cf: CFrame, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, opts: any?, turn: CFrame?): any
	return part(m, V(w, h, d), cf * CF(x, y + h / 2, z) * (turn or CF()), color, opts)
end

local function roof(m, cf: CFrame, y: number, half: number, rise: number, long: number, color: Color3)
	local slope = math.sqrt(half * half + rise * rise)
	for _, s in { -1, 1 } do
		part(m, V(slope + 0.8, 0.8, long), cf * CF(s * half / 2, y + rise / 2, 0) * A(0, 0, -s * math.atan2(rise, half)), color:Lerp(rgb(255, 255, 255), if s > 0 then 0.06 else 0), { Material = M.ClayRoofTiles })
	end
	box(m, cf, 0, y + rise - 0.1, 0, 1.1, 0.8, long + 0.4, color:Lerp(rgb(20, 16, 30), 0.3), SOFTWOOD)
end

local function cottage(m, cf: CFrame, look)
	box(m, cf, 0, -1.4, 0, 13, 2.4, 11, look.Stone, STONE)
	box(m, cf, 0, 1, 0, 11.6, 7.4, 9.6, look.Wall, { Material = M.Plaster })
	for _, x in { -5.7, 5.7 } do
		for _, z in { -4.7, 4.7 } do
			box(m, cf, x, 1, z, 0.9, 7.6, 0.9, DARK, WOOD)
		end
	end
	box(m, cf, 0, 8.2, 0, 8, 1.7, 9.2, look.Wall, { Material = M.Plaster })
	box(m, cf, 0, 9.9, 0, 4, 1.6, 9.2, look.Wall, { Material = M.Plaster })
	roof(m, cf, 7.7, 7.4, 5, 12.4, look.Roof)
	box(m, cf, 0, 1, -4.9, 2.8, 5, 0.5, TIMBER, { Material = M.WoodPlanks })
	box(m, cf, 0.8, 3.2, -5.2, 0.3, 0.3, 0.3, rgb(240, 196, 90), GLOW)
	box(m, cf, 0, -0.4, -6.4, 3.8, 0.9, 2, look.Stone, STONE)
	for _, x in { -3.7, 3.7 } do
		box(m, cf, x, 3.2, -4.8, 2.2, 2.4, 0.4, rgb(255, 222, 146), GLOW)
		box(m, cf, x, 2.8, -5, 2.8, 0.4, 0.8, DARK, SOFTWOOD)
	end
	box(m, cf, 3.8, 9.4, 2.4, 1.8, 5, 1.8, look.Stone, STONE)
end

local function campfire(m, cf: CFrame, look)
	for i = 0, 5 do
		box(m, cf * A(0, i * pi / 3, 0), 0, -0.3, 2, 1.5, 1, 1, look.Stone, STONE)
	end
	for i = 0, 1 do
		box(m, cf, 0, 0.1, 0, 3, 0.6, 0.6, DARK, SOFTWOOD, A(0, i * pi / 2 + 0.4, 0))
	end
	local core = box(m, cf, 0, 0.5, 0, 1.1, 1.7, 1.1, rgb(255, 160, 60), GLOW, A(0, 0.6, 0))
	Build.light(core, rgb(255, 176, 90), 26, 1.6)
	Build.emitter(core, "fire_main.dds", rgb(255, 170, 70), { Rate = 9, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(1.6, 0) })
end

local function logSeat(m, cf: CFrame)
	box(m, cf, 0, -0.1, 0, 5, 1.4, 1.5, TIMBER, WOOD)
end

local function post(m, cf: CFrame, look)
	box(m, cf, 0, -0.6, 0, 0.6, 7, 0.6, DARK, WOOD)
	box(m, cf, 0, 5.6, -0.8, 0.4, 0.4, 2.2, DARK, SOFTWOOD)
	local lamp = box(m, cf, 0, 4.2, -1.6, 1, 1.3, 1, rgb(255, 214, 130), GLOW)
	box(m, cf, 0, 5.4, -1.6, 1.4, 0.3, 1.4, look.Roof, SOFTWOOD)
	Build.light(lamp, rgb(255, 200, 120), 22, 1.2, true)
end

local PLACE = {}

-- Ba căn nhà quanh sân có giếng
function PLACE.village(m, cf: CFrame, look, rng)
	for i, spot in { { -14, 5, -pi / 2 + 0.25 }, { 0, 15, 0 }, { 14, 5, pi / 2 - 0.25 } } do
		cottage(m, cf * CF(spot[1], 0, spot[2]) * A(0, spot[3], 0), look)
		if i ~= 2 then
			-- luống rau cạnh nhà
			local bed = cf * CF(spot[1], 0, -7.5)
			box(m, bed, 0, -0.4, 0, 7, 0.9, 4, rgb(116, 78, 54), { Material = M.Ground, Collide = false })
			for k = -1, 1 do
				box(m, bed, k * 2.2, 0.4, 0, 1.2, 1.2, 3, rgb(96, 176, 80):Lerp(look.Roof, if k == 0 then 0.5 else 0.1), { Material = M.Grass, Collide = false })
			end
		end
	end
	Props.well(m, cf * CF(0, 0, 1), look.Roof)
	Props.crate(m, cf * CF(-7, 0, 9), 1)
	Props.barrel(m, cf * CF(7, 0, 9.5), 1)
	post(m, cf * CF(-5.5, 0, -10), look)
	post(m, cf * CF(5.5, 0, -10), look)
	return { CF(-5, 0, -3), CF(6, 0, -2) }
end

-- Mái che, bếp lửa, ghế khúc gỗ
function PLACE.rest(m, cf: CFrame, look, rng)
	local hut = cf * CF(0, 0, 6)
	box(m, hut, 0, -0.6, 0, 11, 1, 7, TIMBER, { Material = M.WoodPlanks })
	for _, x in { -5, 5 } do
		for _, z in { -3, 3 } do
			box(m, hut, x, 0, z, 0.8, 7.4, 0.8, DARK, WOOD)
		end
	end
	roof(m, hut, 7.2, 6.6, 3.2, 9, look.Roof)
	box(m, hut, 0, 0.4, 2.2, 8, 1.4, 1.8, TIMBER, WOOD)
	campfire(m, cf * CF(0, 0, -4), look)
	logSeat(m, cf * CF(-5.4, 0, -4) * A(0, pi / 2, 0))
	logSeat(m, cf * CF(5.4, 0, -4) * A(0, pi / 2, 0))
	Props.crate(m, cf * CF(8, 0, 4), 1)
	Props.barrel(m, cf * CF(-8, 0, 5), 1)
	return { CF(-2.5, 0, 0.6) }
end

-- Tháp canh gỗ có thang trèo được
function PLACE.tower(m, cf: CFrame, look, rng)
	for _, x in { -3.6, 3.6 } do
		for _, z in { -3.6, 3.6 } do
			box(m, cf, x, -1, z, 1.1, 27, 1.1, DARK, WOOD)
			box(m, cf, x, -0.6, z, 2.2, 1.8, 2.2, look.Stone, STONE)
		end
	end
	for i, y in { 5, 12 } do
		for _, s in { -1, 1 } do
			box(m, cf, 0, y, s * 3.6, 9.4, 0.7, 0.5, TIMBER, SOFTWOOD, A(0, 0, s * (if i == 1 then 0.6 else -0.6)))
			box(m, cf, s * 3.6, y, 0, 0.5, 0.7, 9.4, TIMBER, SOFTWOOD, A(s * (if i == 1 then 0.6 else -0.6), 0, 0))
		end
	end
	box(m, cf, 0, 17, 0.6, 11, 0.8, 9.8, TIMBER, { Material = M.WoodPlanks })
	for _, s in { -1, 1 } do
		box(m, cf, s * 5.2, 17.8, 0.6, 0.5, 2.6, 9.8, TIMBER, WOOD)
	end
	box(m, cf, 0, 17.8, 5.2, 10.6, 2.6, 0.5, TIMBER, WOOD)
	roof(m, cf, 25.6, 6, 3.6, 11, look.Roof)
	local ladder = Instance.new("TrussPart")
	ladder.Name, ladder.Anchored = "Ladder", true
	ladder.Size = V(2, 20, 2)
	ladder.CFrame = cf * CF(0, 9, -5.4)
	ladder.Color, ladder.Material = TIMBER, M.Wood
	ladder.Parent = m
	box(m, cf, 0, 24, 0, 0.3, 1.6, 0.3, DARK, SOFTWOOD)
	local lamp = box(m, cf, 0, 22.8, 0, 1.3, 1.4, 1.3, rgb(255, 214, 130), GLOW)
	Build.light(lamp, rgb(255, 200, 120), 40, 1.6, true)
	box(m, cf, 0, 28.6, 0, 0.4, 6, 0.4, DARK, SOFTWOOD)
	box(m, cf, 2, 31.6, 0, 3.6, 2.4, 0.2, look.Roof, { Material = M.Fabric, Collide = false })
	Props.crate(m, cf * CF(6.5, 0, 4), 1)
	return { CF(-6, 0, -5) }
end

-- Cột gãy, vòm đổ quanh nền đá; rương đặt giữa nền
function PLACE.ruin(m, cf: CFrame, look, rng)
	local stone, moss = look.Stone, look.Stone:Lerp(rgb(86, 140, 78), 0.45)
	box(m, cf, 0, -1.2, 2, 17, 1.8, 15, stone, STONE)
	box(m, cf, 0, 0, 3, 12, 0.7, 10, stone:Lerp(rgb(255, 255, 255), 0.12), STONE)
	for i = 0, 5 do
		local x, z = if i % 2 == 0 then -7 else 7, -4 + (i // 2) * 6
		local h = rng:NextInteger(3, 12)
		box(m, cf, x, 0.4, z, 3, 1, 3, stone, STONE)
		box(m, cf, x, 1.4, z, 2, h, 2, stone:Lerp(rgb(255, 255, 255), 0.08), STONE)
		box(m, cf, x, 1.4 + h - 0.3, z, 2.3, 0.6, 2.3, moss, { Material = M.Grass, Collide = false })
	end
	-- tường sau vỡ và vòm cửa
	for i, h in { 9, 12, 5, 2.4 } do
		box(m, cf, -6 + (i - 1) * 3.4, 0.4, 9.2, 3.5, h, 1.6, stone, STONE)
	end
	for _, x in { -3.4, 3.4 } do
		box(m, cf, x, 0.4, -5, 2, 9, 2, stone, STONE)
	end
	box(m, cf, 0, 9.4, -5, 10, 1.8, 2.4, stone:Lerp(rgb(255, 255, 255), 0.1), STONE, A(0, 0, 0.05))
	for i = 1, 5 do
		local a, d = i * 1.3 + rng:NextNumber(), rng:NextNumber(9, 12.5)
		local s = rng:NextNumber(1.2, 2.6)
		box(m, cf, math.cos(a) * d, -0.5, math.sin(a) * d, s * 1.3, s, s, if i % 2 == 0 then moss else stone, STONE, A(rng:NextNumber() * 0.5, a, 0))
	end
	return { CF(-9.5, 0, -8) }, CF(0, 0.7, 4)
end

-- Vòng xương và đá nhọn đánh dấu hang tiểu trùm
local function den(m, cf: CFrame, look)
	for i = 0, 3 do
		local at = cf * A(0, i * pi / 2 + 0.5, 0) * CF(0, 0, 12)
		box(m, at, 0, -0.8, 0, 1.1, 5.5, 1.1, if i % 2 == 0 then BONE else look.Stone, { Material = M.Slate }, A(-0.35, 0, 0))
	end
	box(m, cf, 9, -0.2, 0, 2.2, 1.8, 2.4, BONE, { Material = M.Slate, Collide = false }, A(0, 0.7, 0))
end

local function says(kind: string, zone, name: string)
	local lines, turn = Wilds.Lines[kind], {} :: { [Player]: number }
	setmetatable(turn :: any, { __mode = "k" })
	local mini = Wilds.ByZone[zone.Id]
	return function(player: Player)
		local n = (turn[player] or 0) % #lines + 1
		turn[player] = n
		local words = { zone = zone.Name, mini = if mini then mini.Name else "Something big", level = if mini then tostring(mini.Level) else "?" }
		Net.notify(player, `{name}: {(lines[n]:gsub("{(%a+)}", words))}`, "info")
	end
end

--[[
	wild(x, z, r, road): vùng gần nhất nếu chỗ đó đặt được vật bán kính r, cách mép đường road; nil nếu không.
	reserve(x, z, r): giữ chỗ. Trả về { { Kind, Zone, Pos, Radius } }, rương phế tích { { Zone, At } }, hang { [mã vùng] = { Vector3 } }
]]
function Settlements.build(root: Instance, wild: (number, number, number, number?) -> any, reserve: (number, number, number) -> ())
	local folder = Instance.new("Folder")
	folder.Name = "Settlements"
	folder.Parent = root
	local rng = Random.new(8080)
	local rules = Wilds.Places
	local places, chests, count = {} :: { any }, {} :: { any }, {} :: { [string]: number }

	local function raise(kind: string, x: number, z: number, toward: Vector2, zone)
		local radius = rules.Radius[kind]
		local y = WorldMap.land(x, z)
		local cf = CFrame.lookAt(V(x, y, z), V(toward.X, y, toward.Y))
		local m = Build.model(folder, `{kind}_{#places + 1}`)
		local folk, chest = PLACE[kind](m, cf, Wilds.Look[zone.Id] or Wilds.Look.meadow, rng)
		for _, at in folk do
			local cast = Wilds.Folk[kind]
			count[kind] = (count[kind] or 0) + 1
			local who = cast[(count[kind] - 1) % #cast + 1]
			local stand = cf * at
			stand = CF(stand.X, WorldMap.land(stand.X, stand.Z), stand.Z) * cf.Rotation
			local anchor = Hub.npc(m, stand, who[1], who[2], who[3], zone.Color:Lerp(rgb(255, 255, 255), 0.4))
			Build.prompt(anchor, "Talk", who[2], says(kind, zone, who[2]))
		end
		if chest then
			table.insert(chests, { Zone = zone, At = cf * chest })
		end
		reserve(x, z, radius)
		table.insert(places, { Kind = kind, Zone = zone, Pos = V(x, y, z), Radius = radius })
	end

	local function apart(x: number, z: number, gap: number): boolean
		for _, p in places do
			if (p.Pos.X - x) ^ 2 + (p.Pos.Z - z) ^ 2 < gap ^ 2 then
				return false
			end
		end
		return true
	end

	-- 1. Dọc đường nối: mỗi đoạn dò từ giữa ra hai đầu, từ sát đường ra xa
	local turn = 0
	for _, link in WorldMap.Links do
		local n = math.clamp(math.floor(link.Length / rules.Every), 1, rules.Most)
		local side = Vector2.new(-link.Dir.Y, link.Dir.X)
		for i = 1, n do
			turn += 1
			local first = (turn - 1) % #rules.Order + 1
			local done = false
			-- kiểu to không vừa thì thử kiểu nhỏ hơn
			for _, kind in { rules.Order[first], "ruin", "rest", "tower" } do
				local radius = rules.Radius[kind]
				for try = 0, 59 do
					local along = link.Length * (i - 0.5) / n + (if try % 2 == 0 then 1 else -1) * (try // 4) * link.Length / n / 30
					local s = if (try // 2 + turn) % 2 == 0 then 1 else -1
					for _, off in { 20, 30, 44, 60 } do
						local on = link.A + link.Dir * along
						local p = on + side * s * (radius + off)
						local zone = wild(p.X, p.Y, radius)
						if zone and apart(p.X, p.Y, 110) then
							raise(kind, p.X, p.Y, on, zone)
							done = true
							break
						end
					end
					if done then
						break
					end
				end
				if done then
					break
				end
			end
		end
		task.wait()
	end

	-- 2. Phế tích xa đường và hang tiểu trùm: rải điểm khắp bản đồ rồi chia theo vùng gần nhất
	local bounds = WorldMap.Bounds
	local dens: { [string]: { Vector3 } } = {}
	local lost: { [string]: number } = {}
	for i = 1, 9000 do
		local x, z = rng:NextNumber(bounds.X0, bounds.X1), rng:NextNumber(bounds.Z0, bounds.Z1)
		if x * x + z * z > Wilds.Packs.Town ^ 2 and apart(x, z, 130) then
			local zone = wild(x, z, 18, 45)
			if zone then
				dens[zone.Id] = dens[zone.Id] or {}
				local mine, near = dens[zone.Id], false
				for _, other in dens do
					for _, d in other do
						near = near or (d.X - x) ^ 2 + (d.Z - z) ^ 2 < 160 ^ 2
					end
				end
				if near then
					continue
				elseif #mine >= 1 and (lost[zone.Id] or 0) < rules.Lost then
					lost[zone.Id] = (lost[zone.Id] or 0) + 1
					raise("ruin", x, z, zone.Center, zone)
				elseif #mine < Wilds.Mini.Dens then
					den(Build.model(folder, "Den_" .. zone.Id), CF(x, WorldMap.land(x, z), z) * A(0, rng:NextNumber() * 6, 0), Wilds.Look[zone.Id] or Wilds.Look.meadow)
					reserve(x, z, 14)
					table.insert(mine, WorldMap.ground(x, z))
				end
			end
		end
		if i % 600 == 0 then
			task.wait()
		end
	end
	return places, chests, dens
end

return Settlements
