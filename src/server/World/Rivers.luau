-- Ven sông hồ: cầu gỗ nhỏ, lau sậy, đá cuội, lá súng. Lòng sông và mặt nước do WorldMap + TerrainBuilder lo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local part = Build.part
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB

local Rivers = {}

-- Màu gỗ cầu theo đảo
local WOOD = { meadow = rgb(196, 148, 94), forest = rgb(146, 108, 74), crystal = rgb(170, 146, 220), volcano = rgb(104, 90, 98), swamp = rgb(112, 96, 74), sakura = rgb(206, 72, 62), thunder = rgb(126, 136, 160), sky = rgb(244, 238, 222) }

-- Cầu gỗ cong ba nhịp bắc ngang dòng chảy; trả về false nếu hai bờ không bằng nhau
local function footbridge(parent, zone, line, t: number, width: number): boolean
	local p = line.A + line.Dir * t
	-- hướng cầu theo trục lưới vuông góc nhất với dòng chảy
	local axis = if math.abs(line.Dir.X) > math.abs(line.Dir.Y) then Vector2.new(0, 1) else Vector2.new(1, 0)
	local half = width + 13
	local a, b = p + axis * half, p - axis * half
	local ha, hb = WorldMap.land(a.X, a.Y), WorldMap.land(b.X, b.Y)
	if math.abs(ha - hb) > 1 or ha < WorldMap.Base - 2 or WorldMap.land(p.X, p.Y) < WorldMap.WaterLevel + 2 or WorldMap.waterAt(a.X, a.Y) or WorldMap.waterAt(b.X, b.Y) or not WorldMap.offRoad(zone, p.X, p.Y, 26) then
		return false
	end
	local m = Build.model(parent, "Footbridge")
	local wood = WOOD[zone.Id] or WOOD.meadow
	local post = wood:Lerp(rgb(24, 20, 52), 0.35)
	local stone = zone.Id == "volcano" or zone.Id == "crystal" or zone.Id == "thunder" or zone.Id == "sky"
	local plank, beam = { Material = if stone then M.Slate else M.WoodPlanks }, { Material = if stone then M.Slate else M.Wood }
	local base = math.max(ha, hb)
	local cf = CFrame.lookAt(V(p.X, base, p.Y), V(a.X, base, a.Y)) -- -Z dọc theo cầu
	local span = half * 2 + 2
	for _, step in { { -span / 2, span * 0.2, 0.5 }, { -span * 0.3, span * 0.6, 1.3 }, { span * 0.3, span * 0.2, 0.5 } } do
		local from, len, y = step[1], step[2], step[3]
		part(m, V(8, 1, len), cf * CF(0, y - 0.5, from + len / 2), wood, plank)
		for _, x in { -4, 4 } do
			part(m, V(0.7, 0.6, len + 0.5), cf * CF(x, y + 2.6, from + len / 2), post, beam)
			part(m, V(0.9, 3.4, 0.9), cf * CF(x, y + 1.2, from + 0.5), post, beam)
		end
	end
	for _, x in { -4, 4 } do
		part(m, V(0.9, 3.4, 0.9), cf * CF(x, 1.7, span / 2 - 0.5), post, beam)
		part(m, V(1.2, base - 12, 1.2), cf * CF(x * 0.8, -(base - 12) / 2 + 0.4, 0), post, beam)
	end
	return true
end

-- keep(x, z, r): ghi chỗ đã dùng để cây cối khác tránh ra
function Rivers.build(parent: Instance, zone, rng: Random, clear: (number, number, number) -> boolean, keep: (number, number, number) -> ())
	local bank: { any } = if zone.Id == "swamp" then { "cattail", "bogrock", "cattail", "cattail" } elseif zone.Id == "sakura" then { "reeds", "petalrock", "reeds" } elseif zone.Id == "thunder" then { "reeds", "stormrock", "stormrock" } elseif zone.Id == "crystal" then { "crystal", "gemrock", "crystal" } elseif zone.Id == "volcano" then { "ashrock", "basalt", "ashrock" } elseif zone.Id == "snow" then { "icecrystal", "snowdrift", "snowrock" } else { "reeds", "reeds", "rock", "reeds", "bush" }
	local n = 0
	for _, w in WorldMap.Streams do
		if w.Zone ~= zone.Id then
			continue
		end
		local bridges = 0
		for i, line in w.Lines do
			if w.Kind ~= "ice" and w.Spring and i >= 2 and bridges < 2 and i % 2 == 0 then
				for _, f in { 0.5, 0.3, 0.7 } do
					local p = line.A + line.Dir * line.Length * f
					if footbridge(parent, zone, line, line.Length * f, w.Width) then
						keep(p.X, p.Y, w.Width + 12)
						bridges += 1
						break
					end
				end
			end
			local side = Vector2.new(-line.Dir.Y, line.Dir.X)
			for t = 4, line.Length, (if w.Spring then 15 else 5) * WorldMap.Cell / 8 do
				for _, s in { -1, 1 } do
					n += 1
					if w.Spring and (n + n // 4) % 2 == 0 then
						continue
					end
					-- dò từ lòng nước ra tới bờ khô đầu tiên
					for d = w.Width - 3, w.Width + 20, 1.5 do
						local p = line.A + line.Dir * t + side * s * d
						if not WorldMap.waterAt(p.X, p.Y) then
							p += side * s * 1.6
							local h = WorldMap.land(p.X, p.Y)
							local kind = bank[n % #bank + 1]
							local scale = if kind == "reeds" then 1 + rng:NextNumber() * 0.6 else 0.45 + rng:NextNumber() * 0.3
							if h > WorldMap.WaterLevel + 1 and h < 24 and clear(p.X, p.Y, 2.4) then
								keep(p.X, p.Y, 2.4)
								Props[kind](parent, CF(p.X, h - 0.4, p.Y) * A(0, rng:NextInteger(0, 3) * math.pi / 2, 0), scale, rng)
							end
							break
						end
					end
				end
			end
			-- lá súng trên hồ
			if not w.Spring and w.Kind == "water" then
				local pad = if zone.Id == "crystal" then rgb(255, 150, 230) elseif zone.Id == "swamp" then rgb(82, 112, 58) else rgb(86, 158, 78)
				for k = 1, 6 do
					local x, z = line.A.X + rng:NextNumber(-w.Width, w.Width), line.A.Y + rng:NextNumber(-w.Width, w.Width)
					local pool = WorldMap.waterAt(x, z)
					if pool then
						local s = rng:NextInteger(3, 5) * 0.5
						local at = CF(x, pool.Top + 0.12, z)
						part(parent, V(s, 0.2, s), at, pad, { Material = M.Grass, Collide = false, Shadow = false })
						if k % 2 == 0 then
							part(parent, V(0.7, 0.6, 0.7), at * CF(0, 0.35, 0), rgb(255, 206, 226), { Collide = false, Shadow = false })
						end
					end
				end
			end
		end
	end
end

return Rivers
