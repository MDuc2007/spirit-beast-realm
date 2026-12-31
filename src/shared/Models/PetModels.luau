-- Pet dựng hoàn toàn bằng khối: dùng được cả trong thế giới lẫn ViewportFrame. Mặt hướng -Z.
local Pets = require(script.Parent.Parent.Config.Pets)
local EggModels = require(script.Parent.EggModels)
local Rig = require(script.Parent.Rig)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
local BLACK, WHITE = Color3.fromRGB(28, 24, 36), Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 208, 66)

local PIXEL = 0.2

local PetModels = {}

-- Mắt, má hồng vẽ thẳng lên mặt trước của đầu
local function face(r, y, z, spread, size)
	-- bám đúng lưới pixel: mỗi mắt rộng 2, cao 3 pixel; nhỏ hơn thì cao 2
	local tall = if size >= 0.3 then 3 else 2
	local x = math.max(PIXEL, math.round(spread / PIXEL) * PIXEL)
	local base = math.round((y - tall * PIXEL / 2) / PIXEL) * PIXEL
	local w, h = PIXEL * 2 - 0.02, tall * PIXEL - 0.02
	r:pair({ Size = V(w, h, size), CF = CF(x, base + tall * PIXEL / 2, z), Color = BLACK, Decal = true })
	r:pair({ Size = V(w, PIXEL - 0.02, size), CF = CF(x, base + PIXEL / 2, z), Color = r.Iris or Color3.fromRGB(96, 176, 255), Decal = true })
	for _, side in { -1, 1 } do -- đốm sáng cùng một phía cho cả hai mắt
		r:add({ Size = V(PIXEL - 0.02, PIXEL - 0.02, size), CF = CF(x * side + PIXEL / 2, base + (tall - 0.5) * PIXEL, z), Color = WHITE, Decal = true })
	end
	r:pair({ Size = V(PIXEL - 0.02, PIXEL - 0.02, size), CF = CF(x + PIXEL * 1.5, base - PIXEL / 2, z), Color = Color3.fromRGB(255, 140, 156), Decal = true })
end

local function quadruped(r, d, headSize)
	-- thân, bụng, chân, đầu
	r:add({ Size = V(1.5, 1.35, 1.9), CF = CF(0, 0.95, 0.35), Color = d.A, Shape = "Sphere" })
	r:add({ Size = V(1.15, 1, 1.3), CF = CF(0, 0.78, 0.1), Color = d.B, Shape = "Sphere" })
	r:pair({ Size = V(0.5, 0.75, 0.55), CF = CF(0.42, 0.34, -0.22), Color = d.A, Shape = "Sphere", Joint = "FrontLeg", Pivot = V(0.42, 0.7, -0.22) })
	r:pair({ Size = V(0.52, 0.75, 0.58), CF = CF(0.44, 0.34, 0.85), Color = d.A, Shape = "Sphere", Joint = "BackLeg", Pivot = V(0.44, 0.7, 0.85) })
	r:add({ Size = headSize, CF = CF(0, 1.95, -0.5), Color = d.A, Shape = "Sphere" })
	face(r, 1.95, -0.5 - headSize.Z * 0.465, 0.42, 0.34)
end

local Shapes = {}

function Shapes.cat(r, d)
	quadruped(r, d, V(1.9, 1.65, 1.6))
	r:add({ Size = V(0.75, 0.5, 0.4), CF = CF(0, 1.62, -1.2), Color = d.B, Shape = "Sphere" })
	r:add({ Size = V(0.2, 0.14, 0.14), CF = CF(0, 1.76, -1.4), Color = Color3.fromRGB(255, 130, 150), Shape = "Sphere" })
	r:pair({ Size = V(0.22, 0.75, 0.62), CF = CF(0.6, 2.75, -0.45) * A(0, rad(90), 0) * A(rad(-8), 0, 0), Color = d.A, Shape = "Wedge" })
	r:pair({ Size = V(0.16, 0.45, 0.36), CF = CF(0.58, 2.68, -0.58) * A(0, rad(90), 0) * A(rad(-8), 0, 0), Color = d.C, Shape = "Wedge" })
	r:add({ Size = V(0.32, 1.3, 0.32), CF = CF(0, 1.6, 1.4) * A(rad(28), 0, 0), Color = d.A, Shape = "Sphere", Joint = "Tail", Pivot = V(0, 1.05, 1.15) })
	r:add({ Size = V(0.36, 0.5, 0.36), CF = CF(0, 2.15, 1.68), Color = d.C, Shape = "Sphere", Joint = "Tail" })
	for i = -1, 1 do
		r:add({ Size = V(0.16, 0.12, 0.7), CF = CF(i * 0.28, 2.72 - math.abs(i) * 0.07, -0.5), Color = d.C, Shape = "Sphere", Shadow = false })
	end
end

function Shapes.dog(r, d)
	quadruped(r, d, V(1.75, 1.6, 1.6))
	r:add({ Size = V(0.85, 0.65, 0.75), CF = CF(0, 1.68, -1.25), Color = d.B, Shape = "Sphere" })
	r:add({ Size = V(0.3, 0.22, 0.2), CF = CF(0, 1.88, -1.6), Color = BLACK, Shape = "Sphere" })
	r:pair({ Size = V(0.34, 1, 0.6), CF = CF(0.9, 2.05, -0.4) * A(0, 0, rad(16)), Color = d.C, Shape = "Sphere" })
	r:add({ Size = V(0.34, 0.95, 0.34), CF = CF(0, 1.6, 1.35) * A(rad(38), 0, 0), Color = d.C, Shape = "Sphere", Joint = "Tail", Pivot = V(0, 1.2, 1.15) })
end

function Shapes.fox(r, d)
	quadruped(r, d, V(1.85, 1.5, 1.6))
	r:pair({ Size = V(0.85, 0.75, 0.6), CF = CF(0.42, 1.62, -0.95), Color = d.B, Shape = "Sphere" })
	r:add({ Size = V(0.55, 0.42, 0.7), CF = CF(0, 1.66, -1.35), Color = d.B, Shape = "Sphere" })
	r:add({ Size = V(0.22, 0.18, 0.18), CF = CF(0, 1.78, -1.68), Color = BLACK, Shape = "Sphere" })
	r:pair({ Size = V(0.24, 1.05, 0.72), CF = CF(0.62, 2.78, -0.4) * A(0, rad(90), 0) * A(rad(-10), 0, 0), Color = d.A, Shape = "Wedge" })
	r:pair({ Size = V(0.18, 0.7, 0.42), CF = CF(0.6, 2.7, -0.54) * A(0, rad(90), 0) * A(rad(-10), 0, 0), Color = d.C, Shape = "Wedge" })
	if d.Extras.tails9 then
		for i = -4, 4 do
			local rot = A(0, 0, rad(i * 17)) * A(rad(34), 0, 0)
			local pos = CF(0, 1.1, 1.1) * rot
			r:add({ Size = V(0.4, 1.8, 0.4), CF = pos * CF(0, 0.95, 0), Color = d.A, Shape = "Sphere", Joint = "Tail", Pivot = V(0, 1.1, 1.1) })
			r:add({ Size = V(0.44, 0.62, 0.44), CF = pos * CF(0, 1.75, 0), Color = d.C, Material = NEON, Shape = "Sphere", Joint = "Tail" })
		end
	else
		r:add({ Size = V(0.85, 1.7, 0.85), CF = CF(0, 1.65, 1.6) * A(rad(38), 0, 0), Color = d.A, Shape = "Sphere", Joint = "Tail", Pivot = V(0, 1.05, 1.15) })
		r:add({ Size = V(0.66, 0.75, 0.66), CF = CF(0, 2.3, 2.1) * A(rad(38), 0, 0), Color = d.B, Shape = "Sphere", Joint = "Tail" })
	end
end

function Shapes.bunny(r, d)
	quadruped(r, d, V(1.75, 1.6, 1.55))
	r:add({ Size = V(0.62, 0.42, 0.4), CF = CF(0, 1.62, -1.2), Color = WHITE, Shape = "Sphere" })
	r:add({ Size = V(0.2, 0.15, 0.14), CF = CF(0, 1.78, -1.38), Color = d.C, Shape = "Sphere" })
	r:pair({ Size = V(0.46, 1.65, 0.34), CF = CF(0.42, 3.2, -0.3) * A(rad(-8), 0, rad(-10)), Color = d.A, Shape = "Sphere", Joint = "Ear", Pivot = V(0.36, 2.55, -0.35) })
	r:pair({ Size = V(0.26, 1.25, 0.2), CF = CF(0.42, 3.2, -0.42) * A(rad(-8), 0, rad(-10)), Color = d.B, Shape = "Sphere", Joint = "Ear" })
	r:add({ Size = V(0.62, 0.62, 0.62), CF = CF(0, 1.1, 1.35), Color = WHITE, Shape = "Sphere", Joint = "Tail", Pivot = V(0, 1.1, 1.2) })
end

function Shapes.bear(r, d)
	quadruped(r, d, V(1.95, 1.7, 1.65))
	r:add({ Size = V(0.95, 0.65, 0.55), CF = CF(0, 1.65, -1.22), Color = d.B, Shape = "Sphere" })
	r:add({ Size = V(0.34, 0.22, 0.2), CF = CF(0, 1.84, -1.5), Color = BLACK, Shape = "Sphere" })
	r:pair({ Size = V(0.6, 0.6, 0.35), CF = CF(0.72, 2.6, -0.4), Color = d.A, Shape = "Sphere" })
	r:pair({ Size = V(0.36, 0.36, 0.2), CF = CF(0.72, 2.6, -0.55), Color = d.B, Shape = "Sphere" })
	r:add({ Size = V(0.45, 0.45, 0.45), CF = CF(0, 1.15, 1.32), Color = d.C, Shape = "Sphere", Joint = "Tail", Pivot = V(0, 1.1, 1.2) })
end

function Shapes.bird(r, d)
	r:add({ Size = V(1.75, 1.85, 1.65), CF = CF(0, 1.2, 0), Color = d.A, Shape = "Sphere" })
	r:add({ Size = V(1.35, 1.4, 1), CF = CF(0, 1, -0.4), Color = d.B, Shape = "Sphere" })
	r:add({ Size = V(1.5, 1.35, 1.4), CF = CF(0, 2.3, -0.15), Color = d.A, Shape = "Sphere" })
	r:pair({ Size = V(0.62, 0.7, 0.3), CF = CF(0.34, 2.32, -0.72), Color = d.B, Shape = "Sphere" })
	face(r, 2.36, -0.86, 0.36, 0.3)
	r:add({ Size = V(0.42, 0.3, 0.5), CF = CF(0, 2.08, -0.95), Color = d.C, Shape = "Sphere" })
	if not d.Extras.wings then
		r:pair({ Size = V(0.3, 1.05, 0.85), CF = CF(0.9, 1.25, 0.1) * A(0, 0, rad(14)), Color = d.A, Shape = "Sphere", Joint = "Wing", Pivot = V(0.8, 1.7, 0.1) })
	end
	r:pair({ Size = V(0.42, 0.2, 0.62), CF = CF(0.36, 0.22, -0.2), Color = d.C, Shape = "Sphere" })
	r:add({ Size = V(0.8, 0.24, 0.8), CF = CF(0, 1, 0.95) * A(rad(-28), 0, 0), Color = d.C, Shape = "Sphere", Joint = "Tail", Pivot = V(0, 1, 0.7) })
end

function Shapes.dragon(r, d)
	quadruped(r, d, V(1.7, 1.5, 1.65))
	r:add({ Size = V(1.05, 0.7, 0.85), CF = CF(0, 1.68, -1.25), Color = d.A, Shape = "Sphere" })
	r:pair({ Size = V(0.14, 0.14, 0.12), CF = CF(0.1, 1.7, -1.6), Color = d.A:Lerp(BLACK, 0.45), Decal = true })
	for i = 0, 3 do
		r:add({ Size = V(0.18, 0.5 - i * 0.05, 0.5), CF = CF(0, 2.72 - i * 0.42 + (if i == 0 then 0.05 else 0), 0.05 + i * 0.42) * A(rad(20 * i), 0, 0), Color = d.C, Material = NEON, Shape = "Wedge" })
	end
	r:add({ Size = V(0.62, 0.62, 1.3), CF = CF(0, 0.95, 1.6) * A(rad(-14), 0, 0), Color = d.A, Shape = "Sphere", Joint = "Tail", Pivot = V(0, 0.95, 1.1) })
	r:add({ Size = V(0.4, 0.4, 0.9), CF = CF(0, 1.22, 2.3) * A(rad(-26), 0, 0), Color = d.A, Shape = "Sphere", Joint = "Tail" })
	r:add({ Size = V(0.55, 0.16, 0.55), CF = CF(0, 1.45, 2.78) * A(0, rad(45), 0), Color = d.C, Material = NEON, Joint = "Tail" })
end

function Shapes.ghost(r, d)
	r:add({ Size = V(1.8, 2, 1.7), CF = CF(0, 1.75, 0), Color = d.A, Shape = "Sphere", Transparency = 0.08 })
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		r:add({ Size = V(0.7, 1.1, 0.7), CF = CF(math.cos(a) * 0.5, 0.95, math.sin(a) * 0.45), Color = d.A:Lerp(d.B, 0.35), Shape = "Sphere", Transparency = 0.12 })
	end
	face(r, 1.95, -0.74, 0.38, 0.38)
	r:add({ Size = V(0.24, 0.3, 0.16), CF = CF(0, 1.52, -0.82), Color = BLACK, Shape = "Sphere" })
	r:pair({ Size = V(0.4, 0.72, 0.4), CF = CF(0.98, 1.55, -0.2) * A(0, 0, rad(36)), Color = d.A, Shape = "Sphere", Joint = "Wing", Pivot = V(0.8, 1.8, -0.2) })
end

function Shapes.slime(r, d)
	r:add({ Size = V(2.2, 1.8, 2.1), CF = CF(0, 0.95, 0), Color = d.A, Shape = "Sphere", Transparency = 0.18 })
	r:add({ Size = V(1.5, 1.2, 1.4), CF = CF(0, 0.85, 0), Color = d.B, Shape = "Sphere" })
	r:add({ Size = V(0.5, 0.3, 0.3), CF = CF(-0.5, 1.6, -0.45) * A(0, 0, rad(30)), Color = WHITE, Material = NEON, Shape = "Sphere", Shadow = false })
	face(r, 1.0, -0.98, 0.42, 0.36)
end

local HEAD_TOP = { cat = 2.75, dog = 2.72, fox = 2.65, bunny = 2.7, bear = 2.78, bird = 2.95, dragon = 2.65, ghost = 2.72, slime = 1.85 }

local function extras(r, d)
	local top = HEAD_TOP[d.Shape]
	local hz = if d.Shape == "bird" then -0.15 elseif d.Shape == "ghost" or d.Shape == "slime" then 0 else -0.5
	local e = d.Extras
	if e.wings then
		local y = if d.Shape == "bird" then 1.6 else 1.5
		for i = 0, 2 do
			r:pair({
				Size = V(1.75 - i * 0.35, 0.14, 0.55),
				CF = CF(1.35 - i * 0.16, y + 0.62 - i * 0.3, 0.45 + i * 0.32) * A(0, rad(-14), rad(32 - i * 12)),
				Color = if i == 0 then d.B else d.C, Material = if i == 0 then nil else NEON, Shape = "Sphere", Joint = "Wing", Pivot = V(0.55, y, 0.4),
			})
		end
	end
	if e.horn then
		for i = 0, 3 do
			r:add({ Size = V(0.34 - i * 0.075, 0.3, 0.34 - i * 0.075), CF = CF(0, top + 0.05 + i * 0.24, hz - 0.45 - i * 0.09) * A(rad(-20), rad(i * 25), 0), Color = if i % 2 == 0 then GOLD else d.C, Material = NEON })
		end
	end
	if e.horns then
		r:pair({ Size = V(0.28, 0.75, 0.28), CF = CF(0.5, top + 0.12, hz + 0.05) * A(rad(-14), 0, rad(-24)), Color = d.C, Shape = "Sphere" })
	end
	if e.antlers then
		r:pair({ Size = V(0.18, 1.1, 0.18), CF = CF(0.55, top + 0.4, hz) * A(0, 0, rad(-26)), Color = Color3.fromRGB(150, 104, 66), Shape = "Sphere" })
		r:pair({ Size = V(0.15, 0.65, 0.15), CF = CF(0.92, top + 0.55, hz) * A(0, 0, rad(-66)), Color = Color3.fromRGB(150, 104, 66), Shape = "Sphere" })
		r:pair({ Size = V(0.24, 0.24, 0.24), CF = CF(0.84, top + 0.95, hz), Color = d.C, Material = NEON, Shape = "Sphere" })
	end
	if e.crown then
		r:add({ Size = V(0.24, 1, 1), CF = CF(0, top + 0.08, hz) * A(0, 0, rad(90)), Color = GOLD, Material = METAL, Shape = "Cylinder" })
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2 - math.pi / 2
			r:add({ Size = V(0.17, 0.42, 0.17), CF = CF(math.cos(a) * 0.42, top + 0.32, hz + math.sin(a) * 0.42), Color = GOLD, Material = METAL })
			r:add({ Size = V(0.17, 0.17, 0.17), CF = CF(math.cos(a) * 0.42, top + 0.58, hz + math.sin(a) * 0.42), Color = d.C, Material = NEON, Shape = "Sphere" })
		end
	end
	if e.halo then
		local y = top + (if e.crown then 1.1 elseif e.antlers then 1.25 else 0.55)
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			r:add({ Size = V(0.45, 0.13, 0.13), CF = CF(math.cos(a) * 0.62, y, hz + math.sin(a) * 0.62) * A(0, -a + math.pi / 2, 0), Color = d.C, Material = NEON, Shadow = false })
		end
	end
	if e.spikes then
		for i = -2, 2 do
			for j = 0, 2 do
				r:add({ Size = V(0.24, 0.8, 0.24), CF = CF(0, 0.95, 0.35) * A(rad(20 + j * 34), 0, rad(i * 27)) * CF(0, 0.95, 0), Color = d.C, Shape = "Sphere" })
			end
		end
	end
	if e.hump then
		r:add({ Size = V(0.85, 0.95, 0.85), CF = CF(0, 1.7, 0.6), Color = d.A, Shape = "Sphere" })
	end
	if e.gem then
		local z = if d.Shape == "bird" then -0.82 elseif d.Shape == "ghost" then -0.72 else -1.12
		r:add({ Size = V(0.27, 0.27, 0.16), CF = CF(0, top - 0.32, z) * A(rad(20), 0, rad(45)), Color = d.C, Material = NEON, Shadow = false })
	end
	if e.flame then
		for i = 0, 2 do
			r:add({ Size = V(0.46 - i * 0.1, 0.72 - i * 0.1, 0.46 - i * 0.1), CF = CF(0, top + 0.02 + i * 0.36, hz + 0.45 + i * 0.12), Color = if i == 2 then Color3.fromRGB(255, 236, 130) else Color3.fromRGB(255, 140 + i * 40, 40), Material = NEON, Shape = "Sphere", Joint = "Flame", Pivot = V(0, top, hz + 0.45), Shadow = false })
		end
	end
end

function PetModels.rig(id: string, tier: number?, scale: number?)
	local def = Pets.ById[id]
	local look = def
	if tier == 1 then
		look = table.clone(def)
		look.A = def.A:Lerp(Color3.fromRGB(255, 196, 40), 0.72)
		look.B = def.B:Lerp(Color3.fromRGB(255, 240, 170), 0.6)
	end
	local r = Rig.new(def.Name, scale) :: any
	local hue, saturation = def.C:ToHSV()
	r.Iris = if saturation > 0.3 then Color3.fromHSV(hue, 0.72, 1) else Color3.fromRGB(96, 176, 255)
	Shapes[def.Shape](r, look)
	extras(r, look)
	-- Cầu vồng: đổi sắc theo từng tầng pixel
	local tint = if tier == 2 then function(color: Color3, y: number, base: Color3): Color3
		if base == BLACK or base == WHITE then
			return color
		end
		return color:Lerp(Color3.fromHSV(math.floor(y / 4 * 10) / 10 % 1, 0.7, 1), 0.7)
	end else nil
	r:build(PIXEL, `pet/{id}/{tier or 0}`, tint, true)
	if tier == 1 then
		for _, p in r.Model:GetChildren() do
			if p:IsA("Part") and p.Material == Enum.Material.SmoothPlastic and p.Color ~= BLACK then
				p.Reflectance = 0.12
			end
		end
	end
	return r
end

PetModels.egg = EggModels.rig

return PetModels
