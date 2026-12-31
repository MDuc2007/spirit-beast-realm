-- Hồ và đất hoang: bến câu của từng vùng, chuồng thú cưỡi, tháp đèn, cảnh lẻ giữa các vùng.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Folk = require(ReplicatedStorage.Shared.Config.Folk)
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local box, part = Props.box, Build.part
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local rgb = Color3.fromRGB
local M = Enum.Material

local WATER, FLOOR = WorldMap.WaterLevel, WorldMap.LakeBed
local SOFT = { Collide = false }
local GLOW = { Material = M.Neon, Collide = false }

local Lakes = {}

local function crate(m, cf: CFrame, s: number)
	box(m, cf, -s / 2, 0, -s / 2, s, s, s, rgb(186, 134, 82))
	box(m, cf, -s / 2 - 0.15, s * 0.4, -s / 2 - 0.15, s + 0.3, s * 0.2, s + 0.3, rgb(130, 90, 58))
end
local function barrel(m, cf: CFrame)
	box(m, cf, -1.1, 0, -1.5, 2.2, 3.4, 3, rgb(150, 98, 60))
	box(m, cf, -1.5, 0, -1.1, 3, 3.4, 2.2, rgb(150, 98, 60))
	box(m, cf, -1.6, 1.3, -1.6, 3.2, 0.7, 3.2, rgb(84, 80, 98))
end

-- Màu ván của bến theo vùng: { ván, cọc, ánh đèn }
local PIER = {
	hub = { rgb(206, 156, 98), rgb(112, 78, 54), rgb(255, 226, 150) },
	meadow = { rgb(206, 156, 98), rgb(120, 82, 54), rgb(200, 255, 170) },
	forest = { rgb(148, 108, 72), rgb(78, 58, 46), rgb(160, 255, 200) },
	desert = { rgb(238, 196, 126), rgb(168, 116, 68), rgb(255, 220, 130) },
	snow = { rgb(206, 226, 244), rgb(96, 124, 164), rgb(170, 226, 255) },
	volcano = { rgb(110, 96, 104), rgb(56, 46, 56), rgb(255, 160, 90) },
	crystal = { rgb(178, 152, 226), rgb(92, 70, 148), rgb(220, 170, 255) },
	swamp = { rgb(120, 104, 80), rgb(64, 56, 48), rgb(150, 255, 140) },
	sakura = { rgb(210, 150, 104), rgb(176, 56, 52), rgb(255, 190, 210) },
	thunder = { rgb(134, 142, 164), rgb(66, 74, 98), rgb(255, 232, 110) },
	sky = { rgb(248, 242, 228), rgb(214, 172, 84), rgb(255, 238, 170) },
	cove = { rgb(150, 112, 78), rgb(80, 58, 46), rgb(255, 214, 140) },
	frost = { rgb(196, 218, 238), rgb(90, 116, 156), rgb(170, 226, 255) },
}

-- Người câu cá ngồi ở mép ngoài bến, chân thả xuống nước: ghế gỗ, cần câu, xô cá, dù che. at: mặt ván sát mép, -Z hướng ra biển.
-- Trả về khối để gắn nút tương tác
local function angler(m, at: CFrame, land: string, tint: Color3, post: Color3)
	local who = Folk.Anglers[land]
	box(m, at, -1.7, 0, 0.1, 3.4, 1.5, 2.2, post)
	box(m, at, -1.9, 1.5, -0.1, 3.8, 0.35, 2.6, rgb(214, 168, 108))
	-- cần câu chếch lên, dây rủ xuống phao
	local hand = at * CF(1.5, 3.1, -1.3)
	local rod = hand * A(rad(38), 0, 0)
	part(m, V(0.3, 0.3, 2.4), rod * CF(0, 0, 0.1), rgb(92, 60, 40), { Material = M.Wood, Collide = false })
	part(m, V(0.16, 0.16, 7.4), rod * CF(0, 0, -4.6), rgb(222, 178, 104), { Material = M.Wood, Collide = false })
	part(m, V(0.5, 0.7, 0.7), rod * CF(0, -0.35, -0.6), rgb(96, 104, 124), { Material = M.Metal, Collide = false })
	local tip = (rod * CF(0, 0, -8.3)).Position
	local float = V(tip.X, WATER, tip.Z) + at.LookVector * 1.4
	part(m, V(0.07, 0.07, (tip - float).Magnitude), CFrame.lookAt(tip:Lerp(float, 0.5), float), rgb(250, 250, 255), { Collide = false, Shadow = false })
	part(m, V(0.9, 0.9, 0.9), CF(float), rgb(236, 70, 70), { Shape = "Ball", Collide = false, Shadow = false })
	part(m, V(0.5, 0.7, 0.5), CF(float + V(0, 0.5, 0)), rgb(255, 252, 244), { Collide = false, Shadow = false })
	-- xô cá
	local pail = at * CF(3.6, 0, 1.2)
	Build.pillar(m, 1.7, 1.5, pail * CF(0, 0.75, 0), rgb(118, 160, 196), { Material = M.Metal })
	Build.pillar(m, 1.4, 0.2, pail * CF(0, 1.45, 0), rgb(86, 190, 236), { Material = M.SmoothPlastic, Collide = false })
	for i, color in { rgb(255, 150, 70), rgb(120, 214, 255), rgb(255, 214, 92) } do
		part(m, V(0.35, 1.3, 0.6), pail * CF(-0.5 + i * 0.34 - 0.2, 1.7, (i % 2) * 0.4 - 0.2) * A(0, i, rad(18 * (i - 2))), color, SOFT)
	end
	-- dù che nắng cắm sau lưng
	local pole = at * CF(-2.6, 0, 2.6)
	Build.pillar(m, 0.35, 10, pole * CF(0, 5, 0), rgb(246, 238, 220), { Material = M.Wood })
	for i = 0, 7 do
		part(m, V(3.5, 0.3, 4.4), pole * CF(0, 9.9, 0) * A(0, i * math.pi / 4, 0) * CF(0, -0.7, -2.1) * A(rad(-19), 0, 0), if i % 2 == 0 then tint else rgb(255, 250, 240), { Material = M.Fabric, Collide = false })
	end
	-- biển hình con cá
	local sign = at * CF(5.4, 0, 3.4)
	box(m, sign, -0.25, 0, -0.25, 0.5, 5.4, 0.5, post)
	box(m, sign, -1.9, 3.4, -0.5, 3.8, 2.2, 0.35, rgb(92, 178, 214), SOFT)
	for _, side in { -0.7, -0.05 } do -- hai mặt biển
		box(m, sign, -1.1, 4.1, side, 1.9, 0.9, 0.2, rgb(255, 176, 84), SOFT)
		box(m, sign, 0.7, 3.9, side, 0.6, 1.3, 0.2, rgb(255, 140, 66), SOFT)
	end
	local anchor = part(m, V(2, 5, 2), at * CF(0, 3, 1), tint, { Transparency = 1, Collide = false, Shadow = false, Name = "Angler" })
	Build.figure(anchor, "sitter", who[1], at * CF(0, 1.85, 0.4))
	Build.label(anchor, who[2], "Buys fish  •  Sells rods", rgb(150, 226, 255), 4.8, 110)
	return anchor
end

-- Chuồng thú cưỡi bên đường ra bến: mái che, rơm, máng nước, một con thú đứng mẫu và người bán. at: mặt trước (-Z) nhìn ra đường.
-- Trả về khối để gắn nút tương tác
local SHOW = { hub = "raft", meadow = "raft", forest = "skiff", desert = "skiff", snow = "sloop", volcano = "longboat", crystal = "phoenix", swamp = "longboat", sakura = "phoenix", thunder = "phoenix", sky = "phoenix", cove = "raft", frost = "sloop" }
local function stable(root, at: CFrame, land: string, tint: Color3, post: Color3)
	local m = Build.model(root, "Stable_" .. land)
	local who = Folk.Grooms[land]
	local wood, dark, straw = rgb(214, 168, 108), post, rgb(240, 206, 110)
	box(m, at, -8, -1.4, -1, 16, 1.6, 9, rgb(164, 124, 84), { Material = M.Ground })
	for _, x in { -7.4, 6.6 } do
		box(m, at, x, 0, -0.6, 0.8, 8, 0.8, dark)
		box(m, at, x, 0, 6.8, 0.8, 6.6, 0.8, dark)
		box(m, at, x + 0.15, 2.2, 0, 0.5, 0.6, 7, wood)
	end
	box(m, at, -7, 0, 6.9, 14, 4.6, 0.5, wood, { Material = M.WoodPlanks })
	-- mái dốc ra sau, sọc màu của vùng
	for i = 0, 3 do
		part(m, V(4.5, 0.6, 10.4), at * CF(-6.7 + i * 4.47, 7.7, 3) * A(rad(9), 0, 0), if i % 2 == 0 then tint else rgb(255, 248, 232), { Material = M.WoodPlanks })
	end
	-- rơm, máng nước
	box(m, at, 3, 0.2, 3.4, 3.4, 2, 2.8, straw, { Material = M.Sand })
	box(m, at, 3.4, 2.2, 3.7, 2.4, 1.6, 2.2, straw:Lerp(rgb(255, 255, 255), 0.15), { Material = M.Sand })
	box(m, at, -6.4, 0.2, 5, 4, 1.4, 1.5, dark)
	box(m, at, -6.1, 1.3, 5.2, 3.4, 0.4, 1.1, rgb(98, 196, 236), SOFT)
	-- biển móng ngựa
	box(m, at, -2.2, 8.6, -1.4, 4.4, 3.6, 0.5, dark, { Material = M.WoodPlanks })
	for _, p in { { -1.4, 9.2, 0.7, 2.4 }, { 0.7, 9.2, 0.7, 2.4 }, { -1.4, 11, 2.8, 0.7 } } do
		box(m, at, p[1], p[2], -1.7, p[3], p[4], 0.4, rgb(255, 210, 96), SOFT)
	end
	local model = at * CF(-3.6, 0.2, 2.2)
	local ghost = part(m, V(3, 4, 5), model * CF(0, 2.4, 0), tint, { Transparency = 1, Shadow = false, Name = "ShowMount" })
	Build.figure(ghost, "mount", SHOW[land], model)
	local stand = at * CF(4.2, 0, -2.6)
	local anchor = part(m, V(2, 5, 2), stand * CF(0, 3, 0), tint, { Transparency = 1, Collide = false, Shadow = false, Name = "Groom" })
	Build.figure(anchor, "hero", who[1], stand)
	Build.label(anchor, who[2], "Stable  •  Mounts for sale", rgb(255, 214, 120), 4.8, 110)
	return anchor
end

-- Chỗ dựng chuồng: cạnh gốc bến, bên nào bằng phẳng và thoáng hơn. Thị trấn: ngoài cổng ra đồng cỏ
local function stall(dock): CFrame
	local best, score = nil, math.huge
	local exit = WorldMap.HubExits[1]
	local hub = dock.Land == "hub"
	local out = if hub then Vector2.new(math.cos(rad(exit.Angle)), math.sin(rad(exit.Angle))) else -dock.Dir
	local side = Vector2.new(-out.Y, out.X)
	local from = if hub then out * 146 else dock.A + out * 12
	for _, s in { -1, 1 } do
		local p = from + side * s * 17
		local low, high = math.huge, -math.huge
		for _, x in { -9, 0, 9 } do
			for _, z in { -9, 0, 9 } do
				local h = WorldMap.land(p.X + x, p.Y + z)
				low, high = math.min(low, h), math.max(high, h)
			end
		end
		local bad = (high - low) * 10 + math.abs(high - WorldMap.Base) + (if WorldMap.offRoad(Zones.ById[dock.Land], p.X, p.Y, 14) then 0 else 60)
		if bad < score then
			local face = from + side * s * 4
			best, score = CFrame.lookAt(V(p.X, high, p.Y), V(face.X, high, face.Y)), bad
		end
	end
	return best :: CFrame
end

-- Bến gỗ của một vùng. Trong khung toạ độ này trục X đi ra hồ, gốc ở mép bờ.
-- Trả về { Groom, Angler } để WorldService gắn nút tương tác
local function pier(root, dock)
	local m = Build.model(root, "Dock_" .. dock.Land)
	local colors = PIER[dock.Land]
	local light, post, glow = colors[1], colors[2], colors[3]
	local top, half, head = dock.Level, dock.Width / 2, dock.Head
	local deck = CF(dock.A.X, top, dock.A.Y) * A(0, -math.atan2(dock.Dir.Y, dock.Dir.X), 0)
	local neck = dock.Length - head.Length
	local stone = { Material = if dock.Land == "volcano" or dock.Land == "crystal" or dock.Land == "thunder" or dock.Land == "sky" then M.Slate else M.WoodPlanks }
	box(m, deck, 0, -1, -half, neck, 1, dock.Width, light, stone)
	box(m, deck, neck, -1, -head.Half, head.Length, 1, head.Half * 2, light, stone)
	-- ván sẫm viền hai mép và khe ván ở đầu bến
	for _, z in { -head.Half, head.Half - 1 } do
		box(m, deck, neck, 0, z, head.Length, 0.3, 1, post, SOFT)
	end
	-- mép phía bờ thấp dần để bước lên
	box(m, deck, -5, -1.6, -half, 5, 1, dock.Width, light:Lerp(post, 0.25), stone)
	for _, s in { -1, 1 } do
		box(m, deck, 0, -1.6, s * half - 0.5, neck, 1.4, 1, post)
		for x = 12, neck - 5, 19 do
			box(m, deck, x, FLOOR - top, if s > 0 then half - 1 else -half - 1, 2, top - FLOOR + 3, 2, post)
			box(m, deck, x - 0.3, 3, if s > 0 then half - 1.3 else -half - 1.3, 2.6, 0.6, 2.6, rgb(240, 226, 190))
		end
		for _, x in { neck + 1, dock.Length - 2 } do
			box(m, deck, x, FLOOR - top, s * (head.Half - 1) - 1, 2, top - FLOOR + 3, 2, post)
		end
		-- phao tròn đỏ trắng treo ở cọc ngoài cùng
		for i = 0, 3 do
			part(m, V(1.5, 0.7, 0.6), deck * CF(dock.Length + 0.3, 0.6, s * (head.Half - 1)) * A(0, math.pi / 2, 0) * A(0, 0, i * math.pi / 2) * CF(0, 1, 0), if i % 2 == 0 then rgb(236, 82, 84) else rgb(255, 250, 240), SOFT)
		end
		Props.lamp(m, deck * CF(dock.Length - 7, 0, s * (head.Half - 3)), glow)
	end
	Props.lamp(m, deck * CF(6, 0, half - 1), glow)
	local seat = deck * CF(dock.Length - 0.3, 0, if dock.Land == "hub" then 19.6 else 8.4) * A(0, -math.pi / 2, 0)
	local tint = if dock.Land == "hub" then rgb(236, 96, 88) else Zones.ById[if dock.Land == "cove" or dock.Land == "frost" then "snow" else dock.Land].Color
	local groom = stable(root, stall(dock), dock.Land, tint, post)
	local fisher = angler(m, seat, dock.Land, tint, post)
	return { Land = dock.Land, Groom = groom, Angler = fisher, Model = m, Deck = deck }
end

-- Bến lớn của thị trấn: thêm hàng hoá và cổng cờ dây
local function harbor(root, dock)
	local spots = pier(root, dock)
	local m = spots.Model
	local top, post = dock.Level, PIER.hub[2]
	local from, to = dock.A.X, dock.A.X + dock.Length
	-- hàng hoá trên bến
	for _, c in { { to - 4, 15, 3.4, 0 }, { to - 4, 11, 3, 0 }, { to - 4.2, 14, 2.6, 3.4 }, { from + 34, -3.4, 2.8, 0 } } do
		crate(m, CF(c[1], top + c[4], c[2]), c[3])
	end
	for _, c in { { to - 4, -11 }, { to - 4, -14.4 }, { from + 38, -3.6 }, { from + 52, 3.4 } } do
		barrel(m, CF(c[1], top, c[2]))
	end
	-- cổng cảng với cờ dây
	local gate = CF(from - 3, WorldMap.Base, 0)
	for _, z in { -8, 8 } do
		box(m, gate, -1, -4, z - 1, 2, 18, 2, post)
		box(m, gate, -1.5, 14, z - 1.5, 3, 1, 3, rgb(240, 226, 190))
	end
	box(m, gate, -0.6, 11.6, -8, 1.2, 1, 16, post)
	local flags = { rgb(255, 98, 92), rgb(255, 206, 84), rgb(96, 200, 255), rgb(120, 214, 120) }
	for i = 0, 6 do
		box(m, gate, -0.2, 9.4 - (if i % 2 == 0 then 0 else 0.5), -6.7 + i * 2, 0.4, 2.2, 1.4, flags[i % 4 + 1], SOFT)
	end
	-- mỏ neo đá trên cổng
	box(m, gate, -0.9, 12.6, -0.5, 1.8, 4, 1, rgb(120, 130, 152))
	box(m, gate, -0.9, 13, -2.4, 1.8, 1, 4.8, rgb(120, 130, 152))
	box(m, gate, -0.9, 15.4, -1.5, 1.8, 0.9, 3, rgb(120, 130, 152))
	Build.label(part(m, V(1, 1, 1), gate * CF(0, 20, 0), rgb(255, 255, 255), { Transparency = 1, Collide = false, Shadow = false }), "Town Lake", "Fishing pier", rgb(150, 226, 255), 0, 200)
	return spots
end

-- Nền của một cảnh lẻ: gờ đất thấp nhô khỏi mặt đất. Trả về CFrame mặt nền
local function mound(m, cf: CFrame, w: number, side: Color3, top: Color3): CFrame
	for _, step in { { w + 6, -3, 3.6, side }, { w, -3, 4.4, top } } do
		local s, y, h, c = step[1], step[2], step[3], step[4]
		local k = math.floor(s * 0.22 / 2) * 2
		local opts = if (c :: Color3).R > 0.95 and (c :: Color3).B < 0.7 then { Material = M.Sand } else nil
		box(m, cf, -s / 2, y, -s / 2 + k, s, h, s - 2 * k, c :: Color3, opts)
		box(m, cf, -s / 2 + k, y, -s / 2, s - 2 * k, h, s, c :: Color3, opts)
	end
	return cf * CF(0, 1.4, 0)
end

-- màu cát ngả vàng được Build.guess coi là sa thạch, bãi cát cần cát thật
local SAND, GRASS, STONE = rgb(250, 220, 152), rgb(120, 206, 92), rgb(142, 146, 164)

local function lighthouse(root, cf: CFrame)
	local m = Build.model(root, "Lighthouse")
	local top = mound(m, cf, 36, STONE, rgb(158, 162, 178))
	local red, white = rgb(226, 76, 76), rgb(250, 246, 238)
	box(m, top, -9, 0, -9, 18, 2, 18, rgb(120, 124, 142))
	for i = 0, 4 do
		local w = 12 - i * 1.2
		local c = if i % 2 == 0 then white else red
		box(m, top, -w / 2, 2 + i * 8, -w / 2 + 1.6, w, 8, w - 3.2, c)
		box(m, top, -w / 2 + 1.6, 2 + i * 8, -w / 2, w - 3.2, 8, w, c)
	end
	box(m, top, -5.6, 42, -5.6, 11.2, 1.2, 11.2, rgb(74, 66, 90))
	for _, s in { -5.6, 4.8 } do
		box(m, top, -5.6, 43.2, s, 11.2, 1.8, 0.8, rgb(74, 66, 90))
		box(m, top, s, 43.2, -5.6, 0.8, 1.8, 11.2, rgb(74, 66, 90))
	end
	local lamp = box(m, top, -2.4, 43.2, -2.4, 4.8, 5.4, 4.8, rgb(255, 232, 140), GLOW)
	Build.light(lamp, rgb(255, 230, 150), 60, 3)
	for i = 0, 2 do
		local w = 9 - i * 2.8
		box(m, top, -w / 2, 48.6 + i * 1.8, -w / 2, w, 1.8, w, red)
	end
	-- hai luồng sáng quay
	local beam = Build.model(m, "Beam")
	beam:AddTag("SpinY")
	local core = box(beam, top, -0.5, 45.4, -0.5, 1, 1, 1, rgb(255, 240, 180), GLOW)
	beam.PrimaryPart = core
	for _, s in { -1, 1 } do
		part(beam, V(46, 1.6, 2.4), top * CF(s * 26, 45.9, 0), rgb(255, 244, 190), { Material = M.Neon, Transparency = 0.7, Collide = false, Shadow = false })
	end
	box(m, top, -1.6, 2, -6.4, 3.2, 5, 1, rgb(110, 76, 52))
	for i = 0, 2 do
		box(m, top, -0.9, 12 + i * 8, -5.6 + i * 0.6, 1.8, 2.4, 0.6, rgb(74, 66, 90), SOFT)
	end
	-- nhà của người gác đèn
	box(m, top, 9, 0, -4, 7, 6, 8, white)
	box(m, top, 8.4, 6, -5, 8.2, 1.6, 10, red)
	box(m, top, 9.6, 7.6, -3.4, 5.8, 1.4, 6.8, red)
	box(m, top, 11, 2, -4.3, 3, 2.4, 0.5, rgb(255, 226, 140), GLOW)
end

local OUTCROPS = {
	-- bãi cát với hai cây dừa
	palm = function(m, cf, rng)
		local top = mound(m, cf, 22, SAND, rgb(255, 230, 168))
		Props.palm(m, top * CF(-3, 0, 2), 1.3, nil)
		Props.palm(m, top * CF(5, 0, -4) * A(0, rad(180), 0), 0.95, nil)
		Props.rock(m, top * CF(6, 0, 5), 0.7, rng)
	end,
	-- gò cỏ có cây to
	grove = function(m, cf, rng)
		local top = mound(m, cf, 26, SAND, GRASS)
		Props.oak(m, top * CF(-4, 0, -2), 1.7, rng)
		Props.bush(m, top * CF(6, 0, 4), 1.2, rng)
		Props.flowers(m, top * CF(3, 0, -7), 1.6, rng)
		Props.rock(m, top * CF(8, 0, -4), 0.8, rng)
	end,
	-- vòm đá
	arch = function(m, cf)
		local base = cf * CF(0, -16, 0)
		for _, s in { -1, 1 } do
			box(m, base, s * 15 - 7, 12, -7, 14, 6, 14, STONE:Lerp(rgb(24, 20, 52), 0.15))
			box(m, base, s * 14 - 5, 16, -5, 10, 14, 10, STONE)
			box(m, base, s * 11 - 5, 28, -4.6, 10, 6, 9.2, STONE:Lerp(rgb(255, 255, 255), 0.08))
		end
		box(m, base, -12, 33, -5, 24, 6, 10, STONE:Lerp(rgb(255, 255, 255), 0.12))
		box(m, base, -10, 39, -4, 18, 1.2, 8, GRASS)
		box(m, base, 4, 36, 4.6, 4, 4, 1.2, GRASS, SOFT)
		box(m, base, -16, 30, -5.6, 5, 1, 8, GRASS, SOFT)
	end,
	-- khối băng lớn
	iceberg = function(m, cf)
		local top = mound(m, cf, 24, rgb(166, 218, 246), rgb(246, 252, 255))
		local ice = rgb(178, 228, 252)
		box(m, top, -7, 0, -4, 9, 14, 8, ice)
		box(m, top, -5, 14, -3, 6, 7, 5, ice:Lerp(rgb(255, 255, 255), 0.35))
		box(m, top, 1, 0, -7, 7, 8, 8, ice:Lerp(rgb(255, 255, 255), 0.2))
		box(m, top, -3, 0, 3, 8, 5, 6, ice:Lerp(rgb(60, 130, 200), 0.12))
		box(m, top, 1, 8, -7, 7, 1, 8, rgb(255, 255, 255))
		box(m, top, -7, 14, -4, 2, 1, 8, rgb(255, 255, 255), SOFT)
	end,
	-- đá núi lửa
	ember = function(m, cf, rng)
		local top = mound(m, cf, 22, rgb(70, 58, 70), rgb(92, 78, 88))
		Props.basalt(m, top * CF(-2, 0, 0), 1.5, rng)
		Props.lavapool(m, top * CF(7, 0.4, 5), 0.6, nil)
		Props.deadtree(m, top * CF(5, 0, -6), 1.1, rng)
	end,
	-- cụm pha lê
	gem = function(m, cf, rng)
		local top = mound(m, cf, 22, rgb(126, 100, 184), rgb(168, 134, 224))
		Props.crystal(m, top * CF(-2, 0, 0), 1.6, rng)
		Props.crystal(m, top * CF(6, 0, 6), 0.7, rng)
	end,
	-- mộ hoang dưới gốc cây khô
	grave = function(m, cf, rng)
		local top = mound(m, cf, 22, rgb(82, 78, 62), rgb(92, 122, 78))
		Props.deadwillow(m, top * CF(-4, 0, -4), 0.8, rng)
		for i, x in { -1, 4, 8 } do
			local at = top * CF(x, 0, 3 - i * 2) * A(0, 0, rad(i * 5 - 9))
			box(m, at, -1.3, -0.5, -0.5, 2.6, 4, 1, STONE:Lerp(rgb(70, 90, 70), 0.3))
			box(m, at, -0.8, 3.5, -0.5, 1.6, 0.7, 1, STONE:Lerp(rgb(70, 90, 70), 0.3))
		end
		box(m, top, 6.6, 0, 5, 1.2, 1.8, 1.2, rgb(150, 255, 140), GLOW)
	end,
	-- cổng torii nhỏ giữa đồng
	torii = function(m, cf, rng)
		local top = mound(m, cf, 24, rgb(150, 134, 138), rgb(140, 198, 104))
		local red = rgb(206, 66, 54)
		for _, x in { -5, 5 } do
			box(m, top, x - 0.8, 0, -0.8, 1.6, 12, 1.6, red)
			box(m, top, x - 1.3, 0, -1.3, 2.6, 1.6, 2.6, rgb(70, 60, 66))
		end
		box(m, top, -6.6, 8.6, -0.6, 13.2, 1.1, 1.2, red)
		box(m, top, -8, 11.4, -1, 16, 1.3, 2, red)
		box(m, top, -9, 12.7, -1.4, 18, 0.9, 2.8, rgb(58, 50, 64))
		Props.rock(m, top * CF(8, 0, 6), 0.8, rng)
		for i = 0, 2 do
			box(m, top, 6 - i, 0.05, -7 + i * 3, 2, 0.2, 1.6, rgb(255, 176, 204), SOFT)
		end
	end,
	-- cột thu sét còn tích điện
	rod = function(m, cf, rng)
		local top = mound(m, cf, 22, rgb(92, 104, 134), rgb(118, 146, 132))
		box(m, top, -2.4, 0, -2.4, 4.8, 3, 4.8, rgb(84, 94, 122))
		box(m, top, -0.7, 3, -0.7, 1.4, 17, 1.4, rgb(196, 140, 84), { Material = M.Metal })
		for i = 0, 2 do
			box(m, top, -1.6, 7 + i * 4, -1.6, 3.2, 0.7, 3.2, rgb(255, 226, 96), GLOW)
		end
		box(m, top, -1.2, 20, -1.2, 2.4, 2.4, 2.4, rgb(160, 210, 255), GLOW)
		Props.rock(m, top * CF(6, 0, -5), 1, rng)
	end,
	-- vòng hào quang trên bệ cẩm thạch
	halo = function(m, cf)
		local top = mound(m, cf, 22, rgb(222, 212, 192), rgb(246, 242, 232))
		box(m, top, -3.4, 0, -3.4, 6.8, 2, 6.8, rgb(250, 246, 236))
		box(m, top, -2, 2, -2, 4, 6, 4, rgb(240, 232, 214))
		for i = 0, 11 do
			part(m, V(3.2, 0.9, 0.9), top * CF(0, 14, 0) * A(0, 0, rad(i * 30)) * CF(0, 5, 0), rgb(255, 216, 110), { Material = M.Neon, Collide = false, Shadow = false })
		end
		for _, s in { -1, 1 } do
			box(m, top, s * 7 - 1, 0, 3, 2, 7, 2, rgb(250, 246, 236))
			box(m, top, s * 7 - 1.4, 7, 2.6, 2.8, 0.8, 2.8, rgb(226, 184, 92))
		end
	end,
}

-- Dựng hồ và đất hoang. Trả về chỗ rương ngoài đất hoang { [mã vùng] = { CFrame } } và các bến { Land, Angler, Groom }
function Lakes.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Lakes"
	folder.Parent = root
	local docks = {}
	for _, dock in WorldMap.Docks do
		local spots = if dock.Land == "hub" then harbor(folder, dock) else pier(folder, dock)
		local zone = Zones.ById[dock.Land]
		if zone then
			local mark = part(spots.Model, V(1, 1, 1), spots.Deck * CF(dock.Length - 6, 13, 0), zone.Color, { Transparency = 1, Collide = false, Shadow = false })
			Build.label(mark, zone.Name, `Level {zone.Level} - {zone.MaxLevel}`, zone.Color:Lerp(rgb(255, 255, 255), 0.35), 0, 420)
		end
		table.insert(docks, spots)
	end
	local tower = WorldMap.Lighthouse
	lighthouse(folder, CF(tower.X, WorldMap.land(tower.X, tower.Y), tower.Y))
	local rng = Random.new(21)
	local chests: { [string]: { CFrame } } = {}
	for _, spot in WorldMap.Outcrops do
		local cf = CF(spot.X, WorldMap.land(spot.X, spot.Z), spot.Z)
		OUTCROPS[spot.Kind](Build.model(folder, "Outcrop_" .. spot.Kind), cf, rng)
		-- chỗ không ghi vùng thì tính cho vùng gần nhất; vòm đá không có chỗ đứng
		local owner, best = spot.Chest, math.huge
		for _, zone in Zones.List do
			local d = (zone.Center - Vector2.new(spot.X, spot.Z)).Magnitude
			if not spot.Chest and d < best then
				owner, best = zone.Id, d
			end
		end
		if spot.Kind ~= "arch" then
			chests[owner] = chests[owner] or {}
			table.insert(chests[owner], cf * CF(-7, 1.4, 7) * A(0, rad(rng:NextInteger(0, 3) * 90), 0))
		end
	end
	return chests, docks
end

return Lakes
