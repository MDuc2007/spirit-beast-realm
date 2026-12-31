-- Thú cưỡi dựng bằng khối, mặt hướng -Z, chân chạm y = 0. Lưng cao bằng Saddle trong Config/Mounts cộng 1,8 (hông người cưỡi).
local Mounts = require(script.Parent.Parent.Config.Mounts)
local Rig = require(script.Parent.Rig)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, rgb = math.rad, Color3.fromRGB
local NEON = Enum.Material.Neon
local BLACK, GOLD = rgb(28, 24, 36), rgb(255, 208, 66)
local PIXEL = 0.4
local MountModels = {}

local function eyes(r, x: number, y: number, z: number, iris: Color3)
	r:pair({ Size = V(0.2, 0.7, 0.5), CF = CF(x, y, z), Color = BLACK, Decal = true })
	r:pair({ Size = V(0.24, 0.3, 0.24), CF = CF(x + 0.02, y + 0.14, z - 0.08), Color = iris, Decal = true })
end

-- Thân bốn chân: back = độ cao lưng, long = chiều dài thân, leg = bề dày chân
local function body(r, c, back: number, long: number, wide: number, leg: number)
	local deep = back * 0.46
	r:add({ Size = V(wide, deep, long), CF = CF(0, back - deep / 2, 0), Color = c.A, Shape = "Sphere" })
	r:add({ Size = V(wide * 0.9, deep * 0.7, long * 0.8), CF = CF(0, back - deep * 0.68, -0.1), Color = c.B, Shape = "Sphere" })
	local top = back - deep * 0.7
	for _, p in { { "FrontLeg", -long * 0.32 }, { "BackLeg", long * 0.32 } } do
		local x = wide * 0.34
		r:pair({ Size = V(leg, top, leg * 1.1), CF = CF(x, top / 2 + 0.2, p[2]), Color = c.A, Joint = p[1], Pivot = V(x, top, p[2]) })
		r:pair({ Size = V(leg * 1.15, 0.6, leg * 1.3), CF = CF(x, 0.3, p[2] - 0.05), Color = c.C, Joint = p[1] })
	end
	-- yên và dây cương
	r:add({ Size = V(wide * 1.04, 0.5, 2), CF = CF(0, back - 0.05, 0.1), Color = c.Cloth })
	r:pair({ Size = V(0.3, deep * 0.62, 1.6), CF = CF(wide / 2, back - deep * 0.36, 0.1), Color = c.Cloth })
	r:add({ Size = V(wide * 0.7, 0.5, 0.4), CF = CF(0, back + 0.35, 1.05), Color = GOLD })
	r:add({ Size = V(wide * 0.5, 0.6, 0.4), CF = CF(0, back + 0.35, -0.9), Color = GOLD })
end

local Shapes: { [string]: (any, any, number) -> () } = {}

-- Ngựa con
function Shapes.raft(r, c, back)
	body(r, c, back, 4.6, 1.9, 0.6)
	r:add({ Size = V(1.1, 2.6, 1.3), CF = CF(0, back + 0.7, -2.3) * A(rad(-28), 0, 0), Color = c.A, Joint = "Head", Pivot = V(0, back - 0.3, -1.8) })
	r:add({ Size = V(1.2, 1.2, 2.2), CF = CF(0, back + 1.8, -3.2) * A(rad(-12), 0, 0), Color = c.A, Shape = "Sphere", Joint = "Head" })
	r:add({ Size = V(1.1, 0.8, 0.8), CF = CF(0, back + 1.45, -4.1), Color = c.B, Joint = "Head" })
	r:add({ Size = V(0.5, 2.8, 0.8), CF = CF(0, back + 1.4, -1.6) * A(rad(-28), 0, 0), Color = c.C, Joint = "Head" })
	r:pair({ Size = V(0.4, 0.8, 0.4), CF = CF(0.4, back + 2.7, -2.6), Color = c.A, Joint = "Head" })
	eyes(r, 0.6, back + 1.95, -3.3, rgb(120, 78, 50))
	r:add({ Size = V(0.7, 2.4, 0.7), CF = CF(0, back - 0.9, 2.5) * A(rad(-20), 0, 0), Color = c.C, Shape = "Sphere", Joint = "Tail", Pivot = V(0, back - 0.2, 2.2) })
end

-- Sói bão
function Shapes.skiff(r, c, back)
	body(r, c, back, 5, 2, 0.7)
	r:add({ Size = V(2.4, 2.2, 2), CF = CF(0, back - 0.3, -1.9), Color = c.B, Shape = "Sphere" })
	r:add({ Size = V(1.9, 1.7, 1.8), CF = CF(0, back + 0.8, -3), Color = c.A, Shape = "Sphere", Joint = "Head", Pivot = V(0, back, -2) })
	r:add({ Size = V(0.9, 0.8, 1.4), CF = CF(0, back + 0.5, -4.1), Color = c.B, Joint = "Head" })
	r:add({ Size = V(0.5, 0.4, 0.4), CF = CF(0, back + 0.85, -4.75), Color = BLACK, Joint = "Head" })
	r:pair({ Size = V(0.6, 1.1, 0.5), CF = CF(0.6, back + 1.9, -2.7), Color = c.A, Joint = "Head" })
	r:pair({ Size = V(0.3, 0.6, 0.3), CF = CF(0.6, back + 1.8, -2.95), Color = c.C, Joint = "Head" })
	eyes(r, 0.8, back + 1, -3.6, rgb(130, 240, 255))
	r:add({ Size = V(1.1, 1.1, 2.8), CF = CF(0, back - 0.2, 3.4) * A(rad(24), 0, 0), Color = c.A, Shape = "Sphere", Joint = "Tail", Pivot = V(0, back - 0.4, 2.3) })
	r:add({ Size = V(0.8, 0.8, 1), CF = CF(0, back + 0.4, 4.6), Color = c.B, Shape = "Sphere", Joint = "Tail" })
end

-- Nai ngọc
function Shapes.sloop(r, c, back)
	body(r, c, back, 4.8, 2, 0.6)
	r:add({ Size = V(1.1, 2.8, 1.2), CF = CF(0, back + 0.8, -2.4) * A(rad(-22), 0, 0), Color = c.A, Joint = "Head", Pivot = V(0, back - 0.3, -1.9) })
	r:add({ Size = V(1.3, 1.3, 1.9), CF = CF(0, back + 2.2, -3.2), Color = c.A, Shape = "Sphere", Joint = "Head" })
	r:add({ Size = V(0.8, 0.7, 0.8), CF = CF(0, back + 1.95, -4.1), Color = c.B, Joint = "Head" })
	r:pair({ Size = V(0.9, 0.4, 0.4), CF = CF(0.9, back + 2.6, -2.7), Color = c.A, Joint = "Head" })
	eyes(r, 0.65, back + 2.35, -3.4, rgb(110, 255, 190))
	for _, p in { { 0.5, 3.4, 0.4, 1.6 }, { 1, 4.2, 0.4, 1.6 }, { 1.5, 5, 0.4, 1.4 }, { 1.5, 3.9, 0.9, 0.4 }, { 0.5, 4.9, 0.4, 1.2 } } do
		r:pair({ Size = V(p[3], p[4], 0.4), CF = CF(p[1], back + p[2], -2.7), Color = c.Glow, Material = NEON, Joint = "Head" })
	end
	r:add({ Size = V(0.8, 0.9, 0.8), CF = CF(0, back - 0.2, 2.5), Color = c.B, Shape = "Sphere", Joint = "Tail", Pivot = V(0, back - 0.3, 2.2) })
end

-- Sư tử rồng
function Shapes.longboat(r, c, back)
	body(r, c, back, 5.6, 2.5, 0.9)
	r:add({ Size = V(3.8, 3.6, 1.8), CF = CF(0, back + 0.7, -2.6), Color = c.C, Shape = "Sphere", Joint = "Head", Pivot = V(0, back - 0.2, -2.2) })
	r:add({ Size = V(2.2, 2, 1.8), CF = CF(0, back + 0.9, -3.7), Color = c.A, Shape = "Sphere", Joint = "Head" })
	r:add({ Size = V(1.4, 1, 1), CF = CF(0, back + 0.45, -4.8), Color = c.B, Joint = "Head" })
	r:add({ Size = V(0.6, 0.4, 0.3), CF = CF(0, back + 0.9, -5.3), Color = BLACK, Joint = "Head" })
	r:pair({ Size = V(0.5, 1.8, 0.5), CF = CF(0.9, back + 2.7, -3) * A(rad(24), 0, 0), Color = GOLD, Joint = "Head" })
	eyes(r, 0.9, back + 1.2, -4.4, rgb(255, 220, 90))
	r:add({ Size = V(0.6, 0.6, 3), CF = CF(0, back + 0.2, 3.8) * A(rad(26), 0, 0), Color = c.A, Joint = "Tail", Pivot = V(0, back - 0.4, 2.6) })
	r:add({ Size = V(1.2, 1.4, 1.2), CF = CF(0, back + 1.1, 5.2), Color = c.Glow, Material = NEON, Shape = "Sphere", Joint = "Tail" })
end

-- Phượng hoàng: hai chân chim, cánh lớn, đuôi dài
function Shapes.phoenix(r, c, back)
	r:add({ Size = V(2.4, 2.4, 4.4), CF = CF(0, back - 1.1, 0), Color = c.A, Shape = "Sphere" })
	r:add({ Size = V(2, 1.8, 2.2), CF = CF(0, back - 1.3, -1.2), Color = c.B, Shape = "Sphere" })
	r:pair({ Size = V(0.5, back - 2, 0.5), CF = CF(0.7, (back - 2) / 2 + 0.2, 0.2), Color = c.C, Joint = "FrontLeg", Pivot = V(0.7, back - 1.9, 0.2) })
	r:pair({ Size = V(1, 0.4, 1.5), CF = CF(0.7, 0.2, -0.2), Color = c.C, Joint = "FrontLeg" })
	r:add({ Size = V(2.1, 0.5, 1.9), CF = CF(0, back + 0.05, 0.1), Color = c.Cloth })
	r:add({ Size = V(1.4, 0.5, 0.4), CF = CF(0, back + 0.4, 1), Color = GOLD })
	r:add({ Size = V(1.1, 2.4, 1.2), CF = CF(0, back + 0.4, -2.1) * A(rad(-20), 0, 0), Color = c.A, Joint = "Head", Pivot = V(0, back - 0.6, -1.7) })
	r:add({ Size = V(1.5, 1.4, 1.6), CF = CF(0, back + 1.8, -2.7), Color = c.A, Shape = "Sphere", Joint = "Head" })
	r:add({ Size = V(0.6, 0.6, 1.1), CF = CF(0, back + 1.6, -3.8), Color = GOLD, Joint = "Head" })
	for i = -1, 1 do
		r:add({ Size = V(0.4, 1.5, 0.4), CF = CF(i * 0.4, back + 3, -2.3 + math.abs(i) * 0.3) * A(rad(20), 0, rad(-i * 16)), Color = c.Glow, Material = NEON, Joint = "Head" })
	end
	eyes(r, 0.7, back + 1.95, -3, rgb(255, 240, 150))
	for i, p in { { 2.2, 2.6, c.A }, { 4.2, 2.2, c.C }, { 5.8, 1.6, c.Glow } } do
		r:pair({ Size = V(2, 0.5, p[2]), CF = CF(p[1], back - 0.4 + i * 0.2, 0.2 + i * 0.2), Color = p[3], Material = if i == 3 then NEON else nil, Joint = "Wing", Pivot = V(1.1, back - 0.5, 0) })
	end
	for i = -1, 1 do
		r:add({ Size = V(0.7, 0.4, 3.6), CF = CF(i * 0.8, back - 0.9, 3.6) * A(rad(-10), rad(i * 12), 0), Color = c.A, Joint = "Tail", Pivot = V(0, back - 1, 2) })
		r:add({ Size = V(0.9, 0.5, 0.9), CF = CF(i * 1.2, back - 1.2, 5.5), Color = c.Glow, Material = NEON, Joint = "Tail" })
	end
end

local COLORS: { [string]: any } = {
	raft = { A = rgb(196, 140, 88), B = rgb(238, 210, 168), C = rgb(104, 66, 46), Cloth = rgb(214, 74, 74), Glow = GOLD },
	skiff = { A = rgb(96, 128, 176), B = rgb(226, 238, 250), C = rgb(62, 82, 128), Cloth = rgb(52, 60, 110), Glow = rgb(130, 240, 255) },
	sloop = { A = rgb(92, 176, 132), B = rgb(222, 246, 216), C = rgb(44, 104, 86), Cloth = rgb(244, 236, 210), Glow = rgb(140, 255, 200) },
	longboat = { A = rgb(150, 104, 226), B = rgb(236, 220, 255), C = rgb(88, 50, 168), Cloth = rgb(44, 32, 84), Glow = rgb(230, 130, 255) },
	phoenix = { A = rgb(255, 122, 52), B = rgb(255, 214, 110), C = rgb(222, 64, 48), Cloth = rgb(126, 30, 52), Glow = rgb(255, 226, 96) },
}

function MountModels.rig(id: string, scale: number?)
	local def = Mounts.ById[id]
	local r = Rig.new(def.Name, scale) :: any
	Shapes[id](r, COLORS[id], def.Saddle + 1.8)
	r:build(PIXEL, "mount/" .. id, nil, true)
	return r
end

-- Dáng chạy: phase tăng dần theo quãng đường, move 0..1
function MountModels.gait(rig, phase: number, move: number, now: number)
	local s = math.sin(phase) * 0.75 * move
	rig:pose("FrontLegL", A(s, 0, 0))
	rig:pose("FrontLegR", A(-s, 0, 0))
	rig:pose("BackLegL", A(-s, 0, 0))
	rig:pose("BackLegR", A(s, 0, 0))
	rig:pose("Head", A(math.sin(phase + 0.6) * 0.08 * move + math.sin(now * 1.4) * 0.03, 0, 0))
	rig:pose("Tail", A(-0.25 * move, math.sin(now * 2.2) * 0.25, 0))
	local flap = math.sin(now * (4 + move * 5)) * (0.18 + 0.4 * move)
	rig:pose("WingL", A(0, 0, -flap))
	rig:pose("WingR", A(0, 0, flap))
end

return MountModels
