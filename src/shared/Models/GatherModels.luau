--[[
	Cây chặt được, tảng đá và quặng trong hầm, rương ngẫu nhiên, dụng cụ cầm tay, phao câu. Khối tròn mượt, ít khối, máy người chơi dựng (Controllers/Gather).
	Mỗi hàm trả về danh sách khối { Shape, Size, CF, Color, Material, Tr (độ trong), Group (nhóm cử động riêng) } quanh gốc toạ độ.
]]
local Shared = script.Parent.Parent
local Gather = require(Shared.Config.Gather)
local Items = require(Shared.Config.Items)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB
local pi = math.pi
local WHITE, NIGHT = rgb(255, 255, 255), rgb(26, 20, 52)

local GatherModels = {}

export type Spec = { Shape: string?, Size: Vector3, CF: CFrame, Color: Color3, Material: Enum.Material?, Tr: number?, Group: string? }

local function lit(c: Color3, k: number): Color3
	return c:Lerp(WHITE, k)
end
local function dim(c: Color3, k: number): Color3
	return c:Lerp(NIGHT, k)
end

-- Bộ bút: add(khối bất kỳ), ball, tube (ống đứng), box
local function pen()
	local list: { Spec } = {}
	local p = { List = list }
	function p.box(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, group: string?, tr: number?)
		table.insert(list, { Size = size, CF = cf, Color = color, Material = material, Group = group, Tr = tr })
	end
	function p.ball(r: number, at: Vector3, color: Color3, material: Enum.Material?, group: string?, tr: number?)
		table.insert(list, { Shape = "Ball", Size = V(r, r, r) * 2, CF = CF(at), Color = color, Material = material, Group = group, Tr = tr })
	end
	-- ống có trục dọc theo +Y của cf
	function p.tube(r: number, h: number, cf: CFrame, color: Color3, material: Enum.Material?, group: string?, tr: number?)
		table.insert(list, { Shape = "Cylinder", Size = V(h, r * 2, r * 2), CF = cf * A(0, 0, pi / 2), Color = color, Material = material, Group = group, Tr = tr })
	end
	return p
end

-- Dựng một danh sách khối vào parent, gốc đặt ở cf. Trả về các khối theo đúng thứ tự
function GatherModels.build(parent: Instance, specs: { Spec }, cf: CFrame, scale: number?): { BasePart }
	local k, out = scale or 1, {}
	for _, spec in specs do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Shape = if spec.Shape == "Ball" then Enum.PartType.Ball elseif spec.Shape == "Cylinder" then Enum.PartType.Cylinder else Enum.PartType.Block
		part.Material = spec.Material or M.SmoothPlastic
		part.Color = spec.Color
		part.Transparency = spec.Tr or 0
		part.CastShadow = part.Material ~= M.Neon and spec.Size.Magnitude * k > 3
		part.Size = spec.Size * k
		part.CFrame = cf * CF(spec.CF.Position * k) * spec.CF.Rotation
		part.Parent = parent
		table.insert(out, part)
	end
	return out
end

-- ===== Cây =====
local PAINT = rgb(236, 60, 56)
-- Thân có hai vạch sơn và một vết rìu: nhìn là biết chặt được
local function trunk(p, r: number, h: number, bark: Color3)
	p.tube(r, h, CF(0, h / 2 - 0.6, 0), bark, M.Wood)
	p.tube(r * 1.45, 1.1, CF(0, 0.1, 0), dim(bark, 0.16), M.Wood)
	p.tube(r + 0.12, 0.95, CF(0, 3.5, 0), PAINT)
	p.tube(r + 0.1, 0.35, CF(0, 4.5, 0), WHITE)
	p.box(V(r * 1.2, 0.8, 0.5), CF(0, 2.2, -r * 0.86) * A(0.3, 0, 0), rgb(255, 224, 166))
end
local TREES: { [string]: (any, Random) -> () } = {
	meadow = function(p, r)
		trunk(p, 1.1, 9, rgb(140, 96, 62))
		local leaf = Color3.fromHSV(0.27 + r:NextNumber() * 0.04, 0.6, 0.76)
		p.ball(4.3, V(0, 10.4, 0), leaf, M.LeafyGrass)
		p.ball(3.1, V(-3, 8.8, 1.4), dim(leaf, 0.12), M.LeafyGrass)
		p.ball(2.9, V(2.9, 9.2, -1.2), dim(leaf, 0.06), M.LeafyGrass)
		p.ball(2.6, V(0.8, 13, 0.6), lit(leaf, 0.18), M.LeafyGrass)
	end,
	forest = function(p, r)
		trunk(p, 1.25, 11, rgb(112, 82, 62))
		local leaf = Color3.fromHSV(0.38 + r:NextNumber() * 0.03, 0.58, 0.56)
		p.ball(4.6, V(0, 11.6, 0), leaf, M.LeafyGrass)
		p.ball(3.5, V(2.6, 9.6, 2), dim(leaf, 0.14), M.LeafyGrass)
		p.ball(3.4, V(-2.9, 10, -1.4), dim(leaf, 0.08), M.LeafyGrass)
		p.ball(3, V(-0.4, 15, 0), lit(leaf, 0.14), M.LeafyGrass)
	end,
	desert = function(p, r) -- keo tán dù
		trunk(p, 0.95, 9.6, rgb(190, 156, 122))
		local leaf = Color3.fromHSV(0.2 + r:NextNumber() * 0.03, 0.5, 0.68)
		p.tube(5.4, 1.7, CF(0, 9.8, 0) * A(0.05, 0, 0.06), leaf, M.LeafyGrass)
		p.tube(3.6, 1.6, CF(0.5, 11.1, 0), lit(leaf, 0.14), M.LeafyGrass)
		p.ball(2, V(-3.4, 9, 1.8), dim(leaf, 0.14), M.LeafyGrass)
	end,
	snow = function(p, _) -- thông phủ tuyết
		trunk(p, 1, 8, rgb(150, 126, 116))
		local leaf = rgb(92, 150, 152)
		for i, t in { { 4.6, 6.4, 1.7 }, { 3.6, 8.7, 1.7 }, { 2.5, 11, 1.7 } } do
			p.tube(t[1], t[3], CF(0, t[2], 0), dim(leaf, 0.1 - i * 0.03), M.LeafyGrass)
			p.tube(t[1] * 0.82, 0.8, CF(0, t[2] + 1.2, 0), rgb(246, 251, 255), M.Snow)
		end
		p.ball(1.3, V(0, 12.8, 0), rgb(246, 251, 255), M.Snow)
	end,
	volcano = function(p, r) -- cây than hồng
		trunk(p, 1.15, 9, rgb(84, 62, 66))
		local leaf = Color3.fromHSV(0.03 + r:NextNumber() * 0.03, 0.78, 0.94)
		p.ball(3.9, V(0, 10.2, 0), leaf, M.LeafyGrass)
		p.ball(2.9, V(2.8, 8.8, 1), dim(leaf, 0.2), M.LeafyGrass)
		p.ball(2.8, V(-2.7, 9.2, -1), dim(leaf, 0.1), M.LeafyGrass)
		p.ball(2.1, V(0.4, 12.8, 0.4), rgb(255, 196, 92), M.LeafyGrass)
	end,
	crystal = function(p, r)
		trunk(p, 1.1, 9.4, rgb(98, 78, 142))
		local leaf = Color3.fromHSV(0.78 + r:NextNumber() * 0.1, 0.42, 0.96)
		p.ball(3.9, V(0, 10.6, 0), leaf)
		p.ball(2.9, V(-2.8, 9, 1.2), dim(leaf, 0.14))
		p.ball(2.7, V(2.7, 9.4, -1), rgb(150, 224, 255))
		p.ball(2, V(0.6, 13.2, 0), lit(leaf, 0.3), M.Neon, nil, 0.15)
	end,
	swamp = function(p, r) -- cây sần sùi, rêu rủ
		trunk(p, 1.35, 9.6, rgb(92, 82, 78))
		local leaf = Color3.fromHSV(0.27 + r:NextNumber() * 0.05, 0.36, 0.46)
		p.tube(0.5, 5, CF(2, 8.6, 0) * A(0, 0, -0.9), rgb(92, 82, 78), M.Wood)
		p.ball(3.8, V(-0.8, 11, 0), leaf, M.LeafyGrass)
		p.ball(2.7, V(3.8, 10.4, 0.6), dim(leaf, 0.12), M.LeafyGrass)
		for i, x in { -3.2, 0.4, 3.6 } do
			p.box(V(0.7, 3.6 + i % 2, 0.4), CF(x, 7.6, -1.8 + i), lit(leaf, 0.2), M.LeafyGrass)
		end
		p.ball(0.5, V(1.5, 5.6, -1.4), rgb(186, 255, 120), M.Neon)
	end,
	sakura = function(p, r) -- anh đào nở
		trunk(p, 1.05, 9, rgb(112, 78, 74))
		local leaf = Color3.fromHSV(0.93 + r:NextNumber() * 0.03, 0.34, 1)
		p.ball(4.2, V(0, 10.4, 0), leaf, M.LeafyGrass)
		p.ball(3.2, V(-3.4, 9.2, 1), lit(leaf, 0.24), M.LeafyGrass)
		p.ball(3, V(3.2, 9.6, -1), dim(leaf, 0.08), M.LeafyGrass)
		p.ball(2.4, V(0.6, 13, 0.6), lit(leaf, 0.4), M.LeafyGrass)
		p.tube(2.6, 0.12, CF(0.6, 0.1, 0.4), lit(leaf, 0.2))
	end,
	thunder = function(p, r) -- thông bị sét đánh, lá xanh thẫm
		trunk(p, 1.1, 10.4, rgb(86, 90, 116))
		local leaf = Color3.fromHSV(0.58 + r:NextNumber() * 0.03, 0.46, 0.62)
		for i, t in { { 4.2, 6.6, -0.3 }, { 3.3, 8.9, 0.5 }, { 2.3, 11.1, 0 } } do
			p.tube(t[1], 1.7, CF(t[3], t[2], 0) * A(0, 0, t[3] * 0.12), dim(leaf, 0.12 - i * 0.04), M.LeafyGrass)
		end
		p.box(V(0.3, 3.4, 0.4), CF(0.6, 7.4, -4) * A(0.1, 0, 0.5), rgb(255, 236, 120), M.Neon)
		p.box(V(0.3, 2.6, 0.4), CF(0.2, 10, -3) * A(0.1, 0, -0.5), rgb(255, 236, 120), M.Neon)
	end,
	sky = function(p, r) -- cây trắng tán vàng
		trunk(p, 1.05, 9.6, rgb(232, 226, 220))
		local leaf = Color3.fromHSV(0.12 + r:NextNumber() * 0.02, 0.44, 1)
		p.ball(4, V(0, 10.8, 0), leaf, M.LeafyGrass)
		p.ball(2.9, V(-2.9, 9.2, 1.2), lit(leaf, 0.36), M.LeafyGrass)
		p.ball(2.8, V(2.8, 9.6, -1), dim(leaf, 0.06), M.LeafyGrass)
		p.ball(1.9, V(0.4, 13.8, 0), WHITE, M.Neon, nil, 0.2)
	end,
}
function GatherModels.tree(zoneId: string, seed: number): { Spec }
	local p = pen()
	TREES[zoneId](p, Random.new(seed))
	return p.List
end

-- Gốc còn lại sau khi đổ
function GatherModels.stump(item: string): { Spec }
	local p, c = pen(), Items.ById[item].Color
	p.tube(1.25, 1.5, CF(0, 0.6, 0), dim(c, 0.3), M.Wood)
	p.tube(1.02, 0.12, CF(0, 1.36, 0), lit(c, 0.35), M.Wood)
	return p.List
end

-- ===== Tảng đá, mạch quặng, đá quý =====
local BASE = { meadow = rgb(150, 146, 148), forest = rgb(122, 136, 124), desert = rgb(208, 160, 118), snow = rgb(150, 168, 200), volcano = rgb(98, 84, 94), crystal = rgb(124, 104, 172), swamp = rgb(96, 112, 96), sakura = rgb(158, 134, 146), thunder = rgb(112, 120, 146), sky = rgb(224, 224, 236) }
function GatherModels.rock(zoneId: string, item: string, seed: number): { Spec }
	local p, r = pen(), Random.new(seed)
	local def = Items.ById[item]
	local stone = if def.Gather then BASE[zoneId]:Lerp(def.Color, 0.45) else dim(BASE[zoneId], 0.2)
	local a = r:NextNumber() * 6
	p.box(V(5.4, 4.2, 4.8), CF(0, 1.7, 0) * A(0.08, a, 0.1), stone, M.Slate)
	p.box(V(4.2, 3, 4.6), CF(0.3, 3, 0.2) * A(-0.12, a + 0.7, 0.16), lit(stone, 0.12), M.Slate)
	p.box(V(3, 2.6, 2.8), CF(math.cos(a) * 3, 0.8, math.sin(a) * 3) * A(0.2, a + 1.9, 0), dim(stone, 0.12), M.Slate)
	if def.Ore then -- cục kim loại tròn lộ ra khắp mặt
		for i = 0, 5 do
			local k = a + i * 1.05
			local y = 1.2 + (i % 3) * 1.25
			p.ball(0.72 + (i % 2) * 0.26, V(math.cos(k) * (2.9 - y * 0.12), y, math.sin(k) * (2.7 - y * 0.12)), if i % 2 == 0 then def.Color else lit(def.Color, 0.25), M.SmoothPlastic)
		end
		p.ball(0.9, V(0.3, 4.6, 0.2), lit(def.Color, 0.35), M.Neon)
	elseif def.Gem then
		for i = 0, 4 do
			local k, h = a + i * 1.26, if i == 0 then 4.4 else 2.6 + (i % 2) * 0.7
			local out = if i == 0 then 0 else 1.7
			p.box(V(h * 0.3, h, h * 0.3), CF(math.cos(k) * out, 3.6, math.sin(k) * out) * A(math.sin(k) * out * 0.3, k, -math.cos(k) * out * 0.3), if i % 2 == 0 then lit(def.Color, 0.2) else def.Color, M.Neon, nil, 0.08)
		end
	else -- vết nứt sáng màu trên mặt đá
		for i = 0, 2 do
			local k = a + i * 2.1
			p.box(V(1.5, 0.24, 0.5), CF(math.cos(k) * 2.45, 2.4 + i * 0.5, math.sin(k) * 2.45) * A(0, -k + pi / 2, 0.5), lit(stone, 0.5))
		end
	end
	return p.List
end

-- ===== Rương: nắp (Group "Lid") xoay quanh bản lề phía sau =====
GatherModels.Hinge = V(0, 2.4, 1.6)
local CHESTS = {
	wood = { Body = rgb(150, 98, 58), Band = rgb(116, 108, 122), Lock = rgb(255, 214, 96), Glow = false },
	silver = { Body = rgb(84, 104, 170), Band = rgb(222, 232, 250), Lock = rgb(150, 226, 255), Glow = true },
	gold = { Body = rgb(176, 44, 70), Band = rgb(255, 204, 70), Lock = rgb(255, 250, 200), Glow = true },
}
function GatherModels.chest(kind: string): { Spec }
	local p, c = pen(), CHESTS[kind]
	local wood = if kind == "wood" then M.WoodPlanks else M.SmoothPlastic
	p.box(V(4.8, 2.4, 3.3), CF(0, 1.2, 0), c.Body, wood)
	p.box(V(5.1, 0.5, 3.6), CF(0, 0.25, 0), c.Band, M.Metal)
	table.insert(p.List, { Shape = "Cylinder", Size = V(4.8, 3.3, 3.3), CF = CF(0, 2.4, 0), Color = lit(c.Body, 0.1), Material = wood, Group = "Lid" })
	for _, x in { -1.75, 1.75 } do
		p.box(V(0.6, 2.5, 3.5), CF(x, 1.25, 0), c.Band, M.Metal)
		table.insert(p.List, { Shape = "Cylinder", Size = V(0.6, 3.6, 3.6), CF = CF(x, 2.4, 0), Color = c.Band, Material = M.Metal, Group = "Lid" })
	end
	p.ball(0.6, V(0, 2.4, -1.75), c.Lock, M.Neon, "Lid")
	if kind == "gold" then
		for _, x in { -2.2, 0, 2.2 } do
			p.box(V(0.5, 0.9, 0.5), CF(x, 4.4, 0) * A(0, pi / 4, 0), c.Band, M.Neon, "Lid")
		end
	end
	return p.List
end
function GatherModels.chestGlow(kind: string): (boolean, Color3)
	return CHESTS[kind].Glow, CHESTS[kind].Band
end

-- ===== Dụng cụ: cán dọc theo +Y từ chỗ nắm, lưỡi hướng -Z =====
GatherModels.RodTip = V(0, 9.4, -0.9)
function GatherModels.tool(job: string, tier: number): { Spec }
	local p, metal = pen(), Gather.Tiers[tier].Color
	local wood = if tier >= 4 then rgb(92, 66, 110) else rgb(156, 106, 66)
	local shine = if tier >= 5 then M.Neon elseif tier >= 2 then M.Metal else M.SmoothPlastic
	if job == "wood" then
		p.tube(0.2, 4.4, CF(0, 1.3, 0), wood, M.Wood)
		p.box(V(0.42, 1.2, 1), CF(0, 3, -0.25), dim(metal, 0.2), M.Metal)
		p.box(V(0.3, 1.8, 1), CF(0, 3, -1.05), metal, M.Metal)
		p.box(V(0.16, 2.2, 0.4), CF(0, 3, -1.65), lit(metal, 0.4), shine)
	elseif job == "mine" then
		p.tube(0.2, 4.6, CF(0, 1.4, 0), wood, M.Wood)
		p.box(V(0.5, 0.7, 1.1), CF(0, 3.5, 0), dim(metal, 0.2), M.Metal)
		p.box(V(0.36, 0.5, 1.9), CF(0, 3.42, -1.2) * A(-0.24, 0, 0), metal, M.Metal)
		p.box(V(0.36, 0.5, 1.9), CF(0, 3.42, 1.2) * A(0.24, 0, 0), metal, M.Metal)
		p.box(V(0.24, 0.3, 0.7), CF(0, 3.06, -2.3) * A(-0.36, 0, 0), lit(metal, 0.4), shine)
		p.box(V(0.24, 0.3, 0.7), CF(0, 3.06, 2.3) * A(0.36, 0, 0), lit(metal, 0.4), shine)
	else
		p.tube(0.2, 1.8, CF(0, 0, 0), rgb(70, 60, 82))
		p.tube(0.12, 4.4, CF(0, 2.9, 0), metal, if tier >= 5 then M.Neon else M.SmoothPlastic)
		p.tube(0.07, 4.6, CF(0, 7.2, -0.44) * A(-0.19, 0, 0), lit(metal, 0.25))
		p.tube(0.42, 0.5, CF(0, 0.9, -0.45) * A(0, 0, pi / 2), dim(metal, 0.25), M.Metal)
	end
	return p.List
end

function GatherModels.bobber(): { Spec }
	local p = pen()
	p.ball(0.55, V(0, 0, 0), rgb(244, 62, 62))
	p.ball(0.5, V(0, -0.16, 0), WHITE)
	p.tube(0.09, 1.1, CF(0, 0.8, 0), WHITE)
	return p.List
end

return GatherModels
