-- Nhà cửa, quầy hàng, tàu thuyền. Cây đá hoa ở Nature, lều đèn thùng gỗ ở Goods; nơi khác gọi chung qua Props.
local Build = require(script.Parent.Build)
local Goods = require(script.Parent.Goods)
local Nature = require(script.Parent.Nature)
local Look = require(game:GetService("ReplicatedStorage").Shared.Look)
local part = Build.part
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB

local Props: { [string]: any } = table.clone(Nature)
for name, value in Goods do
	Props[name] = value
end

local WHITE = Color3.new(1, 1, 1)

-- ===== Công trình =====
-- Nhà gỗ: nóc chạy dọc, đầu hồi và cửa hướng -Z. smoke: ống khói nhả khói
function Props.house(parent, cf, wall: Color3, roof: Color3, tall: number?, smoke: boolean?)
	local m = Build.model(parent, "House")
	local h = math.round(9 * (tall or 1))
	local timber, stone = rgb(104, 72, 50), rgb(150, 146, 146)
	local wood, plaster, tile = { Material = M.Wood }, { Material = M.Plaster }, { Material = M.ClayRoofTiles }
	local trim = { Material = M.Wood, Collide = false }
	local function b(x: number, y: number, z: number, w: number, hh: number, d: number, color: Color3, opts: any?): any
		return part(m, V(w, hh, d), cf * CF(x + w / 2, y + hh / 2, z + d / 2), color, opts)
	end
	local top = 2 + h
	b(-7.6, -1, -6.6, 15.2, 3, 13.2, stone, { Material = M.Cobblestone })
	b(-7, 2, -6, 14, h, 12, wall, plaster)
	-- khung gỗ lộ ra ngoài tường
	for _, x in { -7.5, 6.3 } do
		for _, z in { -6.5, 5.3 } do
			b(x, 1.6, z, 1.2, h + 0.6, 1.2, timber, wood)
		end
	end
	b(-7.4, top - 1, -6.6, 14.8, 1, 13.2, timber, wood)
	for _, z in { -6.4, 5.8 } do
		b(-6.6, 2 + h * 0.5, z, 13.2, 0.7, 0.6, timber, trim)
	end
	for _, x in { -7.3, 6.7 } do
		b(x, 2 + h * 0.5, -5.6, 0.6, 0.7, 11.2, timber, trim)
	end
	-- mái ngói hai nhịp: trên dốc, dưới xoè ra khỏi tường; ván diềm hai đầu, đầu hồi trát vữa
	for _, s in { -1, 1 } do
		for i, seg in { { 0, 8.1, 5.2, 2.6 }, { 5, 2.8, 9.4, -1.1 } } do
			local w, h2 = seg[3] - seg[1], seg[4] - seg[2]
			local at = cf * CF(s * (seg[1] + seg[3]) / 2, top + (seg[2] + seg[4]) / 2, 0) * A(0, 0, s * math.atan2(h2, w))
			local long = math.sqrt(w * w + h2 * h2) + 0.3
			part(m, V(long, 0.8, 15.6), at, roof:Lerp(if i == 1 then WHITE else Color3.new(), 0.05), tile)
			for _, z in { -7.9, 7.9 } do
				part(m, V(long, 1.1, 0.5), at * CF(0, -0.25, z), timber, trim)
			end
		end
	end
	for i, w in { 14.4, 10.4, 6.8, 3.6 } do
		b(-w / 2 + 0.4, top + (i - 1) * 1.75, -5.8, w - 0.8, 1.8, 11.6, wall, plaster)
	end
	b(-0.9, top + 7.5, -8.1, 1.8, 0.9, 16.2, roof:Lerp(Color3.new(), 0.28), tile)
	b(-0.4, top, -6.2, 0.8, 6.6, 0.5, timber, trim)
	-- ống khói
	b(3.4, top + 1, 1.6, 2.4, 8.4, 2.4, rgb(168, 104, 84), { Material = M.Brick })
	local cap = b(3, top + 9.2, 1.2, 3.2, 0.8, 3.2, stone, { Material = M.Cobblestone })
	if smoke then
		Build.emitter(cap, "smoke_main.dds", rgb(226, 226, 234), {
			Rate = 3, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(2.5, 4), SpreadAngle = Vector2.new(9, 9), Acceleration = V(0.8, 0.3, 0),
			Size = NumberSequence.new(1.4, 5), Transparency = NumberSequence.new(0.55, 1), LightEmission = 0.1,
		})
	end
	-- cửa, bậc thềm, mái hiên và đèn
	b(-2, 2, -6.5, 4, 5.8, 0.7, timber:Lerp(Color3.new(), 0.3), { Material = M.Wood })
	b(-1.5, 2, -6.8, 3, 5.2, 0.5, rgb(150, 98, 60), { Material = M.WoodPlanks })
	b(0.7, 4.2, -7, 0.4, 0.4, 0.3, rgb(255, 214, 110), { Collide = false })
	b(-2.6, 0, -8.6, 5.2, 1, 2.2, stone, { Material = M.Cobblestone })
	b(-2, 1, -7.4, 4, 0.8, 1, stone, { Material = M.Cobblestone })
	b(-3, 8, -8.8, 6, 0.6, 2.6, roof:Lerp(Color3.new(), 0.1), tile)
	for _, x in { -2.8, 2.2 } do
		b(x, 1, -8.6, 0.6, 7, 0.6, timber, wood)
	end
	local lantern = b(2.9, 6, -7.2, 0.8, 1.1, 0.8, rgb(255, 214, 130), { Material = M.Neon, Collide = false })
	Build.light(lantern, rgb(255, 196, 110), 22, 1.4, true)
	-- cửa sổ: khung, kính sáng đèn, cánh chớp, bồn hoa
	local shutter = roof:Lerp(rgb(60, 60, 90), 0.25)
	local function window(at: CFrame, w: number, boxed: boolean)
		local function g(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, opts)
			return part(m, V(sx, sy, sz), at * CF(x, y, z), color, opts)
		end
		g(0, 0, 0, w + 0.8, 3.4, 0.5, timber, trim)
		g(0, 0, -0.16, w, 2.6, 0.4, rgb(255, 222, 142), { Material = M.Neon, Collide = false, Shadow = false, Name = "Window" })
		g(0, 0, -0.3, 0.3, 2.6, 0.4, timber, trim)
		g(0, 0.1, -0.3, w, 0.3, 0.4, timber, trim)
		if boxed then
			for _, s in { -1, 1 } do
				g(s * (w / 2 + 1), 0, -0.1, 1.1, 3.2, 0.4, shutter, { Material = M.WoodPlanks, Collide = false })
			end
			g(0, -2.1, -0.6, w + 0.8, 0.8, 1.2, timber, trim)
			for k = -1, 1 do
				g(k * 0.9, -1.4, -0.6, 0.8, 0.8, 0.8, ({ rgb(255, 120, 150), rgb(255, 214, 90), rgb(236, 236, 255) })[k + 2], { Collide = false })
			end
		end
	end
	for _, x in { -4.7, 4.7 } do
		window(cf * CF(x, 5.4, -6.2), 2, x < 0)
	end
	window(cf * CF(0, top + 2.4, -6.1), 2, false)
	for _, s in { -1, 1 } do
		window(cf * CF(s * 7.1, 5.4, 0) * A(0, -s * math.pi / 2, 0), 2.4, true)
	end
	return m
end

-- Quầy hàng lớn của thị trấn, mặt hướng -Z. kind: loại hàng bày (weapon, item, gacha, trade)
function Props.stall(parent, cf, a: Color3, b: Color3, kind: string?)
	local m = Build.model(parent, "Stall")
	part(m, V(24, 1, 16), cf * CF(0, 0.5, 0), rgb(206, 196, 184), { Material = M.Limestone })
	part(m, V(23, 0.3, 15), cf * CF(0, 1.02, 0), rgb(176, 130, 84), { Material = M.WoodPlanks })
	local bulb = Goods.booth({ M = m, CF = cf * CF(0, 1.1, 1), S = 1.14 }, 17, { Post = rgb(136, 92, 60), Roof = { a, b } }, kind or "item", 7)
	Build.light(bulb, rgb(255, 200, 120), 26, 1.3, true)
	return m
end

function Props.gate(parent, cf, color: Color3)
	local m = Build.model(parent, "Gate")
	local stone = rgb(176, 182, 200)
	for _, x in { -10, 10 } do
		part(m, V(5.4, 2, 5.4), cf * CF(x, 1, 0), stone:Lerp(Color3.new(), 0.25), { Material = M.Slate })
		part(m, V(4, 19, 4), cf * CF(x, 11, 0), stone, { Material = M.Slate })
		part(m, V(4.3, 1, 4.3), cf * CF(x, 6, 0), color, { Material = M.Neon, Shadow = false })
		part(m, V(4.3, 1, 4.3), cf * CF(x, 16, 0), color, { Material = M.Neon, Shadow = false })
		local orb = part(m, V(3.4, 3.4, 3.4), cf * CF(x, 23.4, 0), color, { Material = M.Neon, Shape = "Ball", Shadow = false })
		Build.light(orb, color, 30, 1.4)
	end
	part(m, V(26, 3.4, 4.6), cf * CF(0, 20.6, 0), stone:Lerp(Color3.new(), 0.12), { Material = M.Slate })
	part(m, V(15, 0.7, 4.9), cf * CF(0, 20.6, 0), color, { Material = M.Neon, Shadow = false })
	return m
end

-- Hộp theo góc nhỏ nhất, tính bằng stud quanh cf
local function box(m, cf: CFrame, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, opts: any?): any
	return part(m, V(w, h, d), cf * CF(x + w / 2, y + h / 2, z + d / 2), color, opts)
end
Props.box = box

-- Thuyền buồm: mũi hướng -Z, cf ở mặt nước. style = { Hull, Sail, Flag, Torn = buồm rách }
function Props.ship(parent, cf, style)
	local m = Build.model(parent, "Ship")
	local hull: Color3 = style.Hull
	local deep, pale, trim = hull:Lerp(rgb(24, 20, 52), 0.3), hull:Lerp(rgb(255, 236, 200), 0.32), style.Flag :: Color3
	-- thân tàu nở dần từ đáy lên
	box(m, cf, -3, -4, -13, 6, 2, 27, deep)
	box(m, cf, -5, -2, -17, 10, 3, 34, deep)
	box(m, cf, -6, 1, -19, 12, 3, 38, hull)
	box(m, cf, -6.4, 2.6, -18, 12.8, 0.8, 36, trim)
	box(m, cf, -4, 0, -23, 8, 4, 4, hull)
	box(m, cf, -2, 1.6, -27, 4, 2.8, 4, hull)
	box(m, cf, -0.6, 3.6, -34, 1.2, 1.2, 9, pale)
	box(m, cf, -5.4, 4, -19, 10.8, 0.4, 28, pale)
	-- lan can
	for _, x in { -6, 5 } do
		box(m, cf, x, 4, -19, 1, 2, 27, hull)
		box(m, cf, x - 0.2, 6, -19, 1.4, 0.6, 27, pale)
	end
	for _, x in { -4, 3 } do
		box(m, cf, x, 4, -24, 1, 2, 5, hull)
	end
	box(m, cf, -3, 4, -24.6, 6, 2, 1, hull)
	-- khoang lái
	box(m, cf, -6, 4, 8, 12, 6, 11, hull)
	box(m, cf, -6.6, 10, 7.4, 13.2, 0.8, 12.2, pale)
	box(m, cf, -1.6, 4.4, 7.6, 3.2, 4.4, 0.6, deep)
	for _, x in { -4, -1, 2 } do
		box(m, cf, x, 6, 18.8, 2, 2, 0.5, rgb(255, 222, 130), { Material = M.Neon, Collide = false })
	end
	for _, x in { -6.6, 5.6 } do
		box(m, cf, x, 10.8, 7.4, 1, 2, 12.2, hull)
	end
	box(m, cf, -6.6, 10.8, 18.6, 13.2, 2, 1, hull)
	box(m, cf, -1, 13, 18.2, 2, 2.4, 2, rgb(255, 206, 110), { Material = M.Neon, Collide = false })
	-- cột buồm và buồm căng gió
	local function mast(z: number, h: number, w: number)
		box(m, cf, -0.8, 4, z, 1.6, h, 1.6, pale)
		box(m, cf, -w / 2 - 1, h - 1, z - 0.9, w + 2, 1, 1, pale)
		box(m, cf, -w / 2 - 1, h * 0.36, z - 0.9, w + 2, 1, 1, pale)
		local top, low = h - 1, h * 0.36 + 1
		local mid = (top - low)
		if style.Torn then
			box(m, cf, -w / 2, low + mid * 0.5, z - 1.4, w * 0.62, mid * 0.5, 0.6, style.Sail, { Collide = false })
			box(m, cf, w * 0.12, low + mid * 0.72, z - 1.4, w * 0.36, mid * 0.28, 0.6, style.Sail, { Collide = false })
			return
		end
		box(m, cf, -w / 2, top - mid * 0.25, z - 1.8, w, mid * 0.25, 0.8, style.Sail, { Collide = false })
		box(m, cf, -w / 2, low + mid * 0.25, z - 2.8, w, mid * 0.5, 0.8, style.Sail, { Collide = false })
		box(m, cf, -w / 2, low, z - 1.8, w, mid * 0.25, 0.8, style.Sail, { Collide = false })
		box(m, cf, -w / 2, top - mid * 0.25 - 0.4, z - 2.7, w, 0.6, 1, trim, { Collide = false })
		-- dấu chân linh thú trên buồm
		local u, y = w / 12, low + mid * 0.4
		if not Look.Pixel then
			local soft = { Collide = false, Shape = "Ball" }
			part(m, V(4.4 * u, 3 * u, 0.5), cf * CF(0, y + 1.2 * u, z - 2.9), trim, soft)
			for k = -1, 1 do
				part(m, V(1.6 * u, 1.9 * u, 0.5), cf * CF(k * 2.1 * u, y + (if k == 0 then 4.3 else 3.6) * u, z - 2.9), trim, soft)
			end
			return
		end
		box(m, cf, -2 * u, y, z - 3.1, 4 * u, 2.4 * u, 0.4, trim, { Collide = false })
		for k = -1, 1 do
			box(m, cf, (k * 2.2 - 0.75) * u, y + (if k == 0 then 3.8 else 3) * u, z - 3.1, 1.5 * u, 1.5 * u, 0.4, trim, { Collide = false })
		end
	end
	mast(0, 34, 20)
	mast(-13, 24, 13)
	box(m, cf, -2.4, 31, -1.6, 4.8, 2, 4.8, hull)
	box(m, cf, -0.4, 38, 0.4, 0.8, 5, 0.8, pale)
	box(m, cf, 0.4, 40.4, 0.6, 5, 2.6, 0.4, trim, { Collide = false })
	-- cửa pháo
	for i = 0, 2 do
		for _, x in { -6.3, 5.3 } do
			box(m, cf, x, -0.6, -11 + i * 8, 1, 1.6, 2, rgb(36, 30, 48), { Collide = false })
		end
	end
	return m
end

return Props
