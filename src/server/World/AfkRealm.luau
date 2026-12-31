-- Cõi AFK: đảo mơ lơ lửng ở một góc trời riêng, cách xa bản đồ chính. Mỗi người có một bệ thiền.
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local part, pillar = Build.part, Build.pillar
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB

local AfkRealm = {}
-- X trên 1500 để phần trời theo vùng (Ambience) không tưởng là đang ở trên đảo; tránh dãy phòng phụ bản ở Z = 3000
local ORIGIN = CF(3200, 320, -3200)
local RADIUS = 48

local ROCK, DEEP = rgb(116, 96, 168), rgb(52, 40, 96)
local GRASS, STONE = rgb(92, 150, 178), rgb(214, 208, 244)

function AfkRealm.build(parent: Instance)
	local m = Build.model(parent, "AfkRealm")
	-- thân đảo thuôn dần xuống dưới
	for i, tier in { { 45, 7, -5 }, { 37, 8, -12 }, { 28, 9, -20 }, { 18, 10, -29 }, { 9, 12, -39 } } do
		pillar(m, tier[1], tier[2], ORIGIN * CF((i % 2) * 2 - 1, tier[3], (i % 3) - 1), ROCK:Lerp(DEEP, i * 0.18), { Material = M.Slate })
	end
	for i = 0, 7 do
		local at = ORIGIN * A(0, i * 0.79, 0)
		part(m, V(4, 9 + (i % 3) * 6, 4), at * CF(0, -15 - (i % 3) * 2, -26 - (i % 2) * 7), ROCK:Lerp(DEEP, 0.4), { Material = M.Slate })
		part(m, V(2.4, 6 + (i % 2) * 5, 2.4), at * CF(5, -11, -36), rgb(150, 110, 255), { Material = M.Neon, Transparency = 0.25, Shadow = false })
	end
	pillar(m, RADIUS, 2, ORIGIN * CF(0, -1, 0), GRASS, { Material = M.Grass })
	pillar(m, 15, 0.6, ORIGIN * CF(0, 0.1, 0), STONE, { Material = M.Marble })
	local glow = pillar(m, 12.4, 0.6, ORIGIN * CF(0, 0.2, 0), rgb(150, 120, 255), { Material = M.Neon, Transparency = 0.35, Shadow = false })
	pillar(m, 11.4, 0.6, ORIGIN * CF(0, 0.26, 0), STONE:Lerp(ROCK, 0.25), { Material = M.Marble })
	Build.emitter(glow, "sparkles_main.dds", rgb(200, 180, 255), {
		Rate = 14, Lifetime = NumberRange.new(3, 6), Speed = NumberRange.new(2, 4), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(70, 70), Size = NumberSequence.new(0.8, 0),
	})
	-- cây mơ ở giữa
	local rng = Random.new(31)
	Props.blossom(m, ORIGIN * CF(0, 0.5, 0), 2.6, rng)
	local heart = part(m, V(1, 1, 1), ORIGIN * CF(0, 16, 0), rgb(200, 160, 255), { Transparency = 1, Collide = false, Shadow = false })
	Build.light(heart, rgb(190, 160, 255), 60, 1.6)

	-- bệ thiền: vòng trong 10, vòng ngoài 14, mặt quay ra trời sao
	local pads = {}
	for index, ringInfo in { { 10, 23, 0 }, { 14, 36, 0.5 } } do
		for i = 0, ringInfo[1] - 1 do
			local at = ORIGIN * A(0, (i + ringInfo[3]) / ringInfo[1] * math.pi * 2, 0) * CF(0, 0, -ringInfo[2])
			pillar(m, 3.6, 0.7, at * CF(0, 0.35, 0), STONE, { Material = M.Marble })
			pillar(m, 2.7, 0.7, at * CF(0, 0.42, 0), if index == 1 then rgb(130, 220, 255) else rgb(200, 140, 255), { Material = M.Neon, Transparency = 0.3, Shadow = false })
			table.insert(pads, at * CF(0, 0.8, 0))
		end
	end
	for i = 0, 5 do
		local at = ORIGIN * A(0, (i + 0.25) / 6 * math.pi * 2, 0)
		Props.lamp(m, at * CF(0, 0, -29.5), rgb(190, 170, 255))
		Props.crystal(m, at * CF(6, 0, -43), 0.8, rng)
		Props.flowers(m, at * CF(-9, 0, -30), 1.3, rng)
	end
	-- đảo nhỏ trôi quanh, cao thấp xen kẽ
	for i = 0, 9 do
		local far = 74 + (i % 3) * 22
		Props.floatrock(m, ORIGIN * A(0, i / 10 * math.pi * 2 + 0.2, 0) * CF(0, -22 + (i * 7) % 19, -far), 1.1 + (i % 3) * 0.5, rng)
	end
	return { Position = ORIGIN.Position, Radius = RADIUS, Pads = pads }
end

return AfkRealm
