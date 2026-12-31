--[[
	Màn ra mắt riêng của 5 tướng hiếm nhất, dựng bằng UI/Cinema. Legendary khoảng 4 giây, Mythic khoảng 6 giây.
	  dragoon   rồng đen lượn qua trời, Drake lao xuống cắm giáo giữa vòng lửa, rồng trỗi dậy sau lưng
	  saint     Seraphina hạ xuống trong các luồng nắng và lông vũ, rồi xoè đôi cánh ánh sáng
	  assassin  màn hình đen, đôi mắt sáng lên, các phân thân chém rách màn đêm
	  voidking  cả thế giới bị hút vào hố đen, mảnh tinh thể ghép thành ngai, Dark King đứng dậy bước ra
	  emperor   cổng trời mở, nghìn kiếm vàng xếp thành vầng hào quang sau lưng Sky Emperor
	Người đứng trước mặt máy quay, mặt hướng -Z; bên phải màn hình là -X.
]]
local Cinema = require(script.Parent.Cinema)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local ramp, rush, fall, pop, swell, rnd, solid = Cinema.ramp, Cinema.rush, Cinema.fall, Cinema.pop, Cinema.swell, Cinema.rnd, Cinema.solid
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local CENTER = Vector2.new(0.5, 0.5)
local new = Kit.new
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local LITE = Manager.Touch -- điện thoại: bớt hình phụ

local Acts: { [string]: any } = {}

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function mix(a: { [string]: CFrame }, b: { [string]: CFrame }, k: number): { [string]: CFrame }
	local out = {}
	for name, cf in a do
		out[name] = cf:Lerp(b[name] or CFrame.identity, k)
	end
	for name, cf in b do
		out[name] = out[name] or CFrame.identity:Lerp(cf, k)
	end
	return out
end

-- Hoa văn hai bên bảng tên: các thanh bo tròn { x, y, dài, rộng, góc, màu } bên phải, bên trái lật lại
local function ornament(card: Frame, list: { any })
	for _, item in list do
		for side = -1, 1, 2 do
			local bar = new("Frame", { Name = "Ornament", AnchorPoint = CENTER, Position = UDim2.new(0.5, side * item[1], 0.5, item[2]), Size = UDim2.fromOffset(item[3], item[4]), Rotation = side * item[5], Color = item[6], Corner = item[7] or 1, ZIndex = 4, Parent = card })
			new("UIGradient", { Color = ColorSequence.new(WHITE, rgb(190, 180, 200)), Rotation = 90, Parent = bar })
		end
	end
end

-- ===== DRAKE =====
local FIRE = { rgb(255, 236, 150), rgb(255, 170, 48), rgb(255, 96, 24), rgb(206, 34, 20) }

-- Rồng ghép từ các khối cầu gối nhau và màng cánh tam giác. set(sống lưng: 0 đầu -> 1 đuôi, lên, đập cánh, cỡ)
local function dragon(parent: Instance, body: Color3, skin: Color3, eye: Color3)
	local LINKS = if LITE then 20 else 28
	local links, model = {}, Instance.new("Folder")
	model.Name = "Dragon"
	for i = 1, LINKS do
		links[i] = solid(model, "Ball", V(1, 1, 1), body)
	end
	local ridge = {}
	for i = 1, 9 do
		ridge[i] = Cinema.triangle(model, skin, 0.12)
	end
	local pale, ivory = body:Lerp(skin, 0.45), rgb(236, 178, 92)
	local skull, snout, jaw = solid(model, "Ball", V(1.9, 1.5, 2.4), body), solid(model, "Ball", V(1.2, 0.86, 2.3), pale), solid(model, "Ball", V(0.9, 0.42, 1.9), body)
	local eyes = { solid(model, "Ball", V(0.62, 0.3, 0.42), eye, 0, true), solid(model, "Ball", V(0.62, 0.3, 0.42), eye, 0, true) }
	local horns = { Cinema.triangle(model, ivory, 0.3), Cinema.triangle(model, ivory, 0.3), Cinema.triangle(model, ivory, 0.22), Cinema.triangle(model, ivory, 0.22) }
	local wings = {}
	for side = 1, 2 do
		local bones, sails = {}, {}
		for i = 1, 5 do
			bones[i] = solid(model, "Cylinder", V(1, 0.4, 0.4), body)
			sails[i] = Cinema.triangle(model, skin, 0.08)
		end
		wings[side] = { Bones = bones, Sails = sails }
	end
	local function bone(part: BasePart, a: Vector3, b: Vector3, w: number)
		part.Size = V((b - a).Magnitude, w, w)
		part.CFrame = CFrame.lookAt((a + b) / 2, b) * A(0, pi / 2, 0)
	end
	model.Parent = parent
	-- rear: đang ngóc đầu lên trời, hai cánh dang ngang và mặt nhìn ra máy quay
	return function(spine: ((number) -> Vector3)?, up: Vector3, flap: number, size: number, rear: boolean?)
		model.Parent = if spine then parent else nil
		if not spine then
			return
		end
		for i, link in links do
			local f = (i - 1) / (LINKS - 1)
			-- cổ thon, thân phình, đuôi nhọn
			local r = if f < 0.34 then lerp(0.62, 1.35, ramp(f, 0.05, 0.34)) else lerp(1.35, 0.1, ramp(f, 0.42, 1))
			link.Size = V(1, 1, 1) * r * 2 * size
			link.CFrame = CF(spine(f))
		end
		local function frameAt(f: number): (Vector3, Vector3, Vector3, Vector3)
			local p = spine(f)
			local ahead = (spine(math.max(0, f - 0.04)) - spine(f + 0.04)).Unit
			local right = ahead:Cross(up).Unit
			return p, ahead, right, right:Cross(ahead)
		end
		for i, fin in ridge do
			local f = 0.12 + i * 0.08
			local p, ahead, _, top = frameAt(f)
			local r = (if f < 0.4 then 1.2 else lerp(1.3, 0.3, f)) * size
			fin(p + top * r * 0.6 + ahead * r * 0.7, p + top * r * 0.6 - ahead * r * 0.7, p + top * r * 1.9 - ahead * r * 0.9)
		end
		local p, _, right, top = frameAt(0)
		local look = (spine(0) - spine(0.05)).Unit:Lerp(V(0.12, -0.4, -1).Unit, if rear then 0.93 else 0.45).Unit
		local head = CFrame.lookAt(p, p + look, if rear then V(0.1, 1, 0) else top)
		for part, at in { [skull] = CF(0, 0.2, -0.5), [snout] = CF(0, -0.1, -2), [jaw] = CF(0, -0.68, -1.7) * A(-0.22, 0, 0) } :: { [any]: CFrame } do
			local mesh = part.Size
			if not part:GetAttribute("Rest") then
				part:SetAttribute("Rest", mesh)
			end
			part.Size = (part:GetAttribute("Rest") :: Vector3) * size
			part.CFrame = head * CF(at.Position * size) * at.Rotation
		end
		for i, item in eyes do
			local s = if i == 1 then 1 else -1
			item.Size = V(0.62, 0.3, 0.42) * size
			item.CFrame = head * CF(V(s * 0.55, 0.42, -1.5) * size) * A(0, s * -0.35, s * 0.5)
		end
		for i, horn in horns do
			local s, small = if i % 2 == 1 then 1 else -1, i > 2
			local x = if small then 0.85 else 0.45
			horn((head * CF(V(s * x, 0.7, -0.4) * size)).Position, (head * CF(V(s * (x + 0.4), 0.4, 0.3) * size)).Position, (head * CF(V(s * (x + 0.8), if small then 0.9 else 2.1, if small then 1.9 else 2.4) * size)).Position)
		end
		local s0, ahead, side, over = frameAt(if rear then 0.22 else 0.36)
		right = side
		if rear then
			right, over = V(1, 0, 0), V(1, 0, 0):Cross(ahead).Unit
		end
		for i, wing in wings do
			local s = if i == 1 then 1 else -1
			local O = right * s * cos(flap) + over * sin(flap)
			local O2 = right * s * cos(flap * 1.5 - 0.15) + over * sin(flap * 1.5 - 0.15)
			local shoulder = s0 + right * s * 0.7 * size
			local elbow = shoulder + (O * 3.4 + ahead * 1.5) * size
			local wrist = elbow + (O2 * 3.4 + ahead * 1.3) * size
			local t1, t2 = wrist + (O2 * 5 - ahead * 1.6) * size, wrist + (O2 * 2.8 - ahead * 5.2) * size
			local t3, t4 = elbow + (O2 * 0.8 - ahead * 6.4) * size, s0 + (O * 1 - ahead * 5) * size
			bone(wing.Bones[1], shoulder, elbow, 0.62 * size)
			bone(wing.Bones[2], elbow, wrist, 0.5 * size)
			bone(wing.Bones[3], wrist, t1, 0.3 * size)
			bone(wing.Bones[4], wrist, t2, 0.24 * size)
			bone(wing.Bones[5], elbow, t3, 0.24 * size)
			wing.Sails[1](wrist, t1, t2)
			wing.Sails[2](wrist, t2, elbow)
			wing.Sails[3](elbow, t2, t3)
			wing.Sails[4](elbow, t3, shoulder)
			wing.Sails[5](shoulder, t3, t4)
		end
	end
end

-- Ngọn lửa: các giọt nhọn đầu lồng nhau (đỏ, cam, vàng), ngọn lắc theo gió, một giọt con tách ra bay lên.
-- Mỗi giọt = một đĩa tròn và một khung vuông xoay 45 độ tiếp tuyến với nó. set(x, y chân lửa, cao, giây, độ sáng)
local FLAME = { { 0, 0.33, 4 }, { 0.36, 0.2, 4 }, { 0, 0.23, 3 }, { 0.26, 0.15, 3 }, { 0, 0.13, 1 }, { 0.15, 0.08, 1 } } -- lên bao nhiêu, bán kính, màu
local function flame(c, layer: Frame, phase: number)
	local hub = new("Frame", { Name = "Flame", AnchorPoint = Vector2.new(0.5, 1), Alpha = 1, ZIndex = 4, Parent = layer })
	local drops = {}
	for i, item in FLAME do
		local drop = new("Frame", { Name = "Drop", AnchorPoint = CENTER, Size = UDim2.fromScale(item[2] * 2, item[2] * 2), Alpha = 1, ZIndex = i, Parent = hub })
		new("Frame", { Size = UDim2.fromScale(1, 1), Color = FIRE[item[3]], Corner = 1, Parent = drop })
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5 - 0.354), Size = UDim2.fromScale(0.5, 0.5), Rotation = 45, Color = FIRE[item[3]], Corner = 0.06, Parent = drop })
		drops[i] = drop
	end
	local spark = new("Frame", { Name = "Drop", AnchorPoint = CENTER, Color = FIRE[3], Corner = 1, Parent = hub })
	return function(x: number, y: number, h: number, t: number)
		hub.Visible = h > 1
		if not hub.Visible then
			return
		end
		hub.Position = UDim2.fromScale(0.5 + x / c.UW, 0.5 + y / c.UH)
		hub.Size = UDim2.fromScale(h / c.UW, h / c.UH)
		for i, item in FLAME do
			local up = item[1]
			local sway = sin(t * 8 + phase + up * 5)
			drops[i].Position = UDim2.fromScale(0.5 + sway * 0.24 * up, 0.67 - up * (0.9 + sin(t * 12 + phase * 2 + i) * 0.1))
			drops[i].Rotation = sway * (6 + 40 * up)
		end
		local k = (t * 1.3 + phase) % 1
		local s = 0.13 * (1 - k)
		spark.Position = UDim2.fromScale(0.5 + sin(phase * 3 + k * 5) * 0.12, 0.24 - k * 0.34)
		spark.Size = UDim2.fromScale(s, s)
	end
end

local function bezier(a: Vector3, b: Vector3, d: Vector3, e: Vector3, k: number): Vector3
	local q = 1 - k
	return a * q * q * q + b * 3 * q * q * k + d * 3 * q * k * k + e * k * k * k
end

local HIT = 1.86
Acts.dragoon = {
	Length = 4.2, Reveal = 1.95,
	Look = { Hue = rgb(255, 122, 36), Ink = rgb(52, 8, 16), Decor = function(card)
		local list = {}
		for i = 0, 4 do -- lưỡi lửa liếm lên hai đầu bảng
			table.insert(list, { 430 + i * 30, 20 - (i % 2) * 14 - i * 3, 74 - i * 9, 16, -62 + i * 6, FIRE[2 + i % 3] })
		end
		ornament(card, list)
	end },
	Cues = { { 0.05, "open", 0.5 }, { 0.5, "boom", 0.5 }, { 1.15, "open", 0.7 }, { HIT, "boom", 0.8 }, { HIT + 0.1, "reveal", 0.8 }, { 2.7, "level", 0.85 } },
	Moments = function(c)
		c.at(HIT, function()
			c.flash(rgb(255, 214, 150), 0.45)
			c.Shake = 30
			c.burst(c.Embers, 26)
			local x, y = c.project(V(0, 0.4, 0))
			c.wave(x or 0, y, 620, FIRE[1], 0.6, 18)
			c.wave(x or 0, y, 420, FIRE[3], 0.7, 12)
		end)
	end,
	Play = function(c)
		c.sky({ { 0, rgb(26, 8, 22) }, { 0.45, rgb(88, 18, 28) }, { 0.78, rgb(214, 74, 30) }, { 1, rgb(255, 166, 66) } })
		c.View.Ambient, c.View.LightColor, c.View.LightDirection = rgb(168, 128, 136), rgb(255, 214, 170), V(0.7, -0.7, 0.9)
		local sun = c.glow(c.Back, rgb(255, 150, 60), 2)
		local smoke = {}
		for i = 1, 5 do
			smoke[i] = c.cloud(c.Back, rgb(92, 22, 36), rgb(150, 44, 34), i * 7, 3)
		end
		local trail, core = c.beam(c.Back, FIRE[3], 5, "head"), c.beam(c.Back, FIRE[2], 6, "head")
		local ground = c.glow(c.Front, FIRE[3], 1)
		local flames = {}
		local count = if LITE then 11 else 16
		for i = 1, count do
			local a = i / count * pi * 2 + 0.2
			local behind = sin(a) > -0.1
			table.insert(flames, { Draw = flame(c, if behind then c.Back else c.Front, i * 1.7), At = V(cos(a), 0, sin(a)), Size = 1 + (i * 7 % 5) * 0.12 })
		end
		c.Embers = c.motes(c.Front, 16, function()
			return { X = rnd(-640, 640), Y = rnd(120, 380), VX = rnd(-40, 40), VY = rnd(-380, -140), S = rnd(8, 20), Life = rnd(1, 2), Color = FIRE[math.random(1, 3)], Sway = 70, Shrink = true }
		end, if LITE then 26 else 44)
		local wyrm = dragon(c.View, rgb(66, 16, 26), rgb(128, 26, 26), rgb(255, 196, 70))
		local drake = Cinema.actor(c.View, "dragoon", "lancer", { "dragonfang", CF(1.5, 1.9, -0.3) * A(rad(-90), 0, 0), 0.95 })
		local dive = { ArmR = A(2.7, 0, -0.1), ArmL = A(-0.7, 0, -0.9), LegL = A(0.5, 0, 0), LegR = A(-0.6, 0, 0), Cape = A(-1.5, 0, 0), Head = A(-0.35, 0, 0) }
		local land = { ArmR = A(0.75, 0, 0.35), ArmL = A(-0.5, 0, -1), LegL = A(1.05, 0, -0.1), LegR = A(-0.95, 0, 0.1), Cape = A(-1, 0, 0), Head = A(-0.2, 0, 0) }
		local stand = { ArmR = A(0.12, 0, 0.5), ArmL = A(-0.15, 0, -0.35), LegL = A(0.12, 0, -0.12), LegR = A(-0.08, 0, 0.12), Cape = A(-0.35, 0, 0), Head = A(0.06, 0.1, 0) }
		-- giáo dựng đứng khi đã đứng dậy: xoay cả cánh tay cho mũi giáo hướng lên
		return function(t: number, _dt: number)
			local after = t - HIT
			-- máy quay: ngước lên trời, theo người lao xuống, rồi nhìn từ dưới thấp
			local tilt, follow = ramp(t, 1.42, HIT), ramp(t, 1.1, 1.4)
			local y = lerp(21, 0, math.clamp((t - 1.1) / (HIT - 1.1), 0, 1) ^ 1.7)
			local drift = math.max(0, after)
			c.shoot(V(lerp(0, 3.6, ramp(t, HIT, HIT + 0.9)) - drift * 0.5, lerp(1.6, 1.1, tilt) + ramp(t, 2.1, 3) * 0.5, -15.4 - rush(t, HIT + 0.25, HIT + 1.3) * 4.6), V(0, lerp(9.5, y + 2.8, follow) + ramp(t, HIT + 0.3, HIT + 1.1) * 0.5, 0), 40, lerp(0.1, -0.03, ramp(t, 0, 1.6)))
			sun.set(0, lerp(420, 210, tilt), 560, 0.75 + ramp(t, HIT, HIT + 0.2) * 0.25)
			for i, puff in smoke do
				puff.set((i - 3) * 330 + sin(t * 0.4 + i) * 30 - t * 14, 250 + (i % 2) * 70 - (1 - tilt) * -190, 560)
			end
			-- rồng: lượn từ xa tới rồi vụt qua đầu máy quay; sau cú đáp thì trỗi dậy sau lưng
			if t < 1.5 then
				local k = t / 1.36
				wyrm(function(f)
					return bezier(V(-34, 16, 96), V(38, 30, 62), V(14, 10, 14), V(-10, 13, -30), math.clamp(k - f * 0.17, -0.2, 1.2)) + V(0, sin(t * 9 - f * 7) * 0.7, 0)
				end, V(0, 1, 0), 0.25 + sin(t * 9) * 0.55, 1.15)
			elseif t < HIT + 0.05 then
				wyrm(nil, V(0, 1, 0), 0, 1)
			else
				local rise = rush(t, HIT + 0.1, HIT + 0.95)
				local sway = sin(t * 1.6) * 0.5
				wyrm(function(f)
					-- cổ cong hình chữ S, đầu nghiêng sang phải màn hình
					local y = lerp(-14, 11.6, rise) - f * 25
					return V(-5.4 * (1 - ramp(f, 0, 0.3)) + sin(f * 9 + 0.4) * 1.5 + sway * (1 - f), y + sin((1 - f) * 3) * 0.4, 17 - 4.5 * (1 - ramp(f, 0, 0.22)))
				end, V(0, 0, 1), 0.5 + sin(t * 2.4) * 0.09 - (1 - rise) * 0.5, 1.6, true)
			end
			-- người
			drake.show(t > 1.15)
			if t > 1.15 then
				local up = ramp(t, HIT + 0.35, HIT + 0.85)
				local pose = if after < 0 then dive else mix(land, stand, up)
				pose.Cape = pose.Cape * A(sin(t * 7) * 0.12, 0, sin(t * 5) * 0.05)
				if after >= 0 then
					pose.ArmR = land.ArmR:Lerp(A(1.55, 0, 0.28), up)
				end
				drake.pose(CF(0, if after < 0 then y else -0.78 * (1 - up) + sin(t * 2.4) * 0.03 * up, 0) * A(if after < 0 then -0.35 else 0, if after < 0 then 0 else -0.28 * up, 0), pose)
			end
			local x, top, k = c.project(V(0, y + 4, 0))
			local streak = if t > 1.1 then 1 - ramp(t, HIT, HIT + 0.28) else 0
			trail.set(x or 0, top - 330, 760, 240, -90, streak * 0.9)
			core.set(x or 0, top - 250, 620, 90, -90, streak)
			-- vòng lửa quanh chỗ đáp
			local gx, gy = c.project(V(0, 0, 0))
			local lit = ramp(t, HIT, HIT + 0.12)
			ground.set(gx or 0, gy, 430 + sin(t * 8) * 20, lit * 0.8)
			local wide = lerp(0.6, 5.2, rush(t, HIT, HIT + 0.5))
			for i, item in flames do
				local fx, fy, fk = c.project(item.At * wide)
				local h = 2.1 * item.Size * pop(t, HIT + i * 0.008, HIT + 0.35 + i * 0.008) * (0.82 + sin(t * 6 + i * 2) * 0.12)
				item.Draw(fx or 0, fy + 10, if fx then h * fk * lit else 0, t)
			end
			_ = k
		end
	end,
}

-- ===== SERAPHINA =====
local OPEN = 1.85
Acts.saint = {
	Length = 4.2, Reveal = 1.95,
	Look = { Hue = rgb(255, 196, 70), Ink = rgb(74, 54, 96), Decor = function(card)
		local list = {}
		for i = 0, 4 do -- cánh lông vũ
			table.insert(list, { 396 + i * 26, -6 - i * 9, 104 - i * 8, 15, -14 - i * 13, if i % 2 == 0 then WHITE else rgb(255, 226, 150) })
		end
		ornament(card, list)
	end },
	Cues = { { 0.05, "reveal", 1.5 }, { 0.7, "coin", 0.6 }, { 1.2, "coin", 0.75 }, { OPEN, "open", 0.8 }, { OPEN + 0.05, "reveal", 1.2 }, { 2.5, "level", 1.15 } },
	Moments = function(c)
		c.at(OPEN, function()
			c.flash(rgb(255, 252, 230), 0.7)
			c.Shake = 8
			c.burst(c.Feathers, 16)
			local x, y = c.project(V(0, 3.6, 0))
			c.wave(x or 0, y, 680, WHITE, 0.8, 14)
			c.wave(x or 0, y, 460, rgb(255, 214, 110), 0.9, 8)
		end)
	end,
	Play = function(c)
		c.sky({ { 0, rgb(255, 246, 214) }, { 0.35, rgb(190, 224, 255) }, { 0.75, rgb(122, 176, 246) }, { 1, rgb(214, 226, 255) } })
		c.View.Ambient, c.View.LightColor, c.View.LightDirection = rgb(196, 192, 206), rgb(255, 244, 220), V(0.2, -1, 0.7)
		local sun = c.glow(c.Back, rgb(255, 232, 160), 2)
		local shafts = {}
		for i = 1, 7 do
			shafts[i] = c.beam(c.Back, rgb(255, 242, 190), 3, "head")
		end
		local halo = c.glow(c.Back, rgb(255, 236, 170), 4)
		-- cánh ánh sáng: lông mọc dọc một cung vai, ba hàng chồng nhau. { số lông, dài ở gốc, dài ở đầu cánh, rộng, tụt xuống }
		local quills = {}
		for row, spec in { { 13, 190, 390, 40, 0 }, { 11, 120, 250, 36, 6 }, { 9, 64, 130, 32, 10 } } do
			for i = 0, spec[1] - 1 do
				for side = -1, 1, 2 do
					local f = i / (spec[1] - 1)
					local bar = new("Frame", { Name = "Quill", AnchorPoint = CENTER, Color = WHITE, Corner = 1, ZIndex = 4 + row, Parent = c.Back })
					new("UIStroke", { Color = rgb(255, 206, 110), Thickness = 1, Transparency = 0.45, Parent = bar })
					new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.55, rgb(255, 250, 236)), ColorSequenceKeypoint.new(1, if row == 1 then rgb(255, 206, 96) else rgb(255, 232, 170)) }), Rotation = if side > 0 then 0 else 180, Parent = bar })
					table.insert(quills, { Frame = bar, Side = side, F = f, Long = lerp(spec[2], spec[3], f), Wide = spec[4], Drop = spec[5], Row = row })
				end
			end
		end
		local clouds = {}
		for i = 1, 8 do
			clouds[i] = c.cloud(if i <= 5 then c.Back else c.Front, WHITE, rgb(196, 214, 250), i * 5, if i <= 5 then 9 else 1)
		end
		c.Feathers = c.motes(c.Front, 7, function()
			return { X = rnd(-600, 600), Y = rnd(-420, -120), VX = rnd(-20, 20), VY = rnd(70, 150), S = rnd(9, 15), L = rnd(42, 70), Life = rnd(1.8, 2.8), Color = if math.random() < 0.7 then WHITE else rgb(255, 230, 160), Sway = 90, Turn = rnd(-60, 60) }
		end, if LITE then 18 else 30)
		c.motes(c.Front, 12, function()
			return { X = rnd(-560, 560), Y = rnd(-60, 380), VX = 0, VY = rnd(-120, -50), S = rnd(8, 18), Life = rnd(1, 1.8), Color = rgb(255, 226, 130), Shrink = true, Sway = 30 }
		end, 22)
		local ring = {}
		for i = 1, 26 do
			ring[i] = solid(c.View, "Cylinder", V(0.4, 0.2, 0.2), rgb(255, 224, 120), 0, true)
		end
		local saint = Cinema.actor(c.View, "saint", "caster")
		local shut = { ArmR = A(1.15, 0, -0.55), ArmL = A(1.15, 0, 0.55), Head = A(-0.42, 0, 0), WingL = A(0, 1.1, 0), WingR = A(0, -1.1, 0), LegL = A(0.12, 0, 0), LegR = A(-0.22, 0, 0) }
		local wide = { ArmR = A(0.45, 0, 1.15), ArmL = A(0.45, 0, -1.15), Head = A(0.12, 0, 0), WingL = A(0, -0.25, 0.12), WingR = A(0, 0.25, -0.12), LegL = A(0.05, 0, -0.03), LegR = A(-0.3, 0, 0.03) }
		return function(t: number, _dt: number)
			local y = lerp(10.5, 0.7, rush(t, 0.1, 1.9) * 0.55 + ramp(t, 0.1, 1.85) * 0.45) + sin(t * 1.9) * 0.14
			local open = pop(t, OPEN - 0.05, OPEN + 0.6)
			local near = ramp(t, 0, OPEN)
			c.shoot(V(sin(t * 0.5) * 1.2, lerp(1.4, 2.4, near), lerp(-19, -16, near) - rush(t, OPEN, OPEN + 1.2) * 4), V(0, lerp(y * 0.8 + 2, 3.5, ramp(t, 0.8, 2)), 0), 40)
			sun.set(0, -400, 640, 0.9)
			for i, shaft in shafts do
				local a = rad(90 + (i - 4) * 15 + sin(t * 0.7 + i) * 2.5)
				local long = 1050
				shaft.set(cos(a) * (long / 2 - 60), -430 + sin(a) * (long / 2 - 60), long, 120 + (i % 3) * 50, math.deg(a), (0.34 + 0.14 * sin(t * 2 + i * 1.9)) * ramp(t, 0.05 * i, 0.4 + 0.05 * i))
			end
			local bx, by, k = c.project(V(0, y + 3.7, 0.8))
			halo.set(bx or 0, by, 400 * (0.5 + open * 0.5), 0.35 + open * 0.55)
			local beat = sin(t * 2.6) * 4
			local unit = k / 55
			for _, q in quills do
				q.Frame.Visible = open > 0.02
				if q.Frame.Visible then
					-- khép: lông rủ dọc thân; xoè: gốc cánh vẫn rủ, đầu cánh chĩa ngang và hơi hếch lên
					local a = rad(lerp(84, lerp(80, -22, q.F ^ 0.85) + beat * q.F, open))
					local rootX = (16 + q.F * 210 * open) * unit
					local rootY = (-sin(q.F * 2) * 150 * open + q.Drop) * unit
					local long = q.Long * lerp(0.35, 1, open) * unit
					c.put(q.Frame, (bx or 0) + q.Side * (rootX + cos(a) * long / 2), by - 10 * unit + rootY + sin(a) * long / 2, long, q.Wide * unit, q.Side * math.deg(a))
				end
			end
			for i, cloud in clouds do
				if i <= 5 then
					cloud.set((i - 3) * 330 + sin(t * 0.5 + i * 2) * 24, 300 + (i % 2) * 46, 520)
				else
					cloud.set((i - 7) * 520 + sin(t * 0.4 + i) * 40, 440 - ramp(t, 0.6, 2) * 20, 640)
				end
			end
			saint.pose(CF(0, y, 0) * A(0, sin(t * 0.9) * 0.1 * (1 - near), 0), mix(shut, wide, open))
			for i, part in ring do
				local a = i / #ring * pi * 2 + t * 0.8
				part.CFrame = CF(0, y + 7.1 + (1 - open) * 1.2, 0.2) * A(-0.35, 0, 0) * CFrame.lookAt(V(cos(a), 0, sin(a)) * 1.35 * math.max(0.05, open), V(0, 0, 0))
				part.Transparency = 1 - math.clamp(open, 0, 1)
			end
		end
	end,
}

-- ===== NIGHTSHADE =====
local CUT = 1.9
local TILT = -24 -- góc của nhát chém xé màn đêm
local CUTS = { { 0.95, 16, -90, 1 }, { 1.2, -38, 60, -1 }, { 1.45, 8, 120, 1 } } -- giây, góc, độ lệch, chiều lao của phân thân
Acts.assassin = {
	Length = 4.2, Reveal = 2,
	Look = { Hue = rgb(178, 92, 255), Ink = rgb(14, 8, 28), Decor = function(card)
		ornament(card, { { 470, -8, 210, 7, -34, rgb(214, 160, 255) }, { 470, 6, 210, 7, 34, WHITE }, { 440, 0, 60, 5, 0, rgb(178, 92, 255) } })
	end },
	Cues = { { 0.22, "pop", 0.5 }, { 0.95, "swing", 1.1 }, { 1.2, "swing", 1.3 }, { 1.45, "swing", 1.2 }, { CUT - 0.1, "swing", 0.7 }, { CUT, "reveal", 0.75 }, { CUT + 0.03, "boom", 1.1 }, { 2.7, "level", 0.8 } },
	Moments = function(c)
		for _, cut in CUTS do
			c.at(cut[1], function()
				c.Shake = 9
			end)
		end
		c.at(CUT, function()
			c.flash(rgb(226, 190, 255), 0.35, 0.15)
			c.Shake = 24
			c.burst(c.Wisps, 14)
		end)
	end,
	Play = function(c)
		c.sky({ { 0, rgb(18, 8, 44) }, { 0.55, rgb(58, 24, 112) }, { 1, rgb(126, 58, 176) } })
		c.View.Ambient, c.View.LightColor, c.View.LightDirection = rgb(170, 152, 206), rgb(214, 196, 255), V(-0.7, -0.6, 0.8)
		local shine = c.glow(c.Back, rgb(196, 160, 255), 2)
		local moon = c.disc(c.Back, rgb(238, 226, 255), 0, 3)
		new("UIGradient", { Color = ColorSequence.new(WHITE, rgb(196, 170, 246)), Rotation = 60, Parent = moon })
		local spots = {}
		for i, spot in { { -0.18, -0.2, 0.16 }, { 0.2, 0.05, 0.22 }, { -0.1, 0.24, 0.12 }, { 0.12, -0.28, 0.09 } } do
			spots[i] = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 + spot[1], 0.5 + spot[2]), Size = UDim2.fromScale(spot[3], spot[3]), Color = rgb(196, 176, 236), Alpha = 0.45, Corner = 1, Parent = moon })
		end
		local mist = {}
		for i = 1, 7 do
			mist[i] = c.cloud(if i <= 4 then c.Back else c.Front, rgb(92, 48, 150), rgb(38, 16, 76), i * 11, if i <= 4 then 6 else 1)
		end
		-- nóc nhà
		local roof = Instance.new("Folder")
		for side = -1, 1, 2 do
			local slope = solid(roof, "Wedge", V(40, 7, 8), rgb(26, 16, 48))
			slope.CFrame = CF(0, -3.5, side * 4) * A(0, if side > 0 then pi else 0, 0)
		end
		local ridge = solid(roof, "Cylinder", V(40, 0.7, 0.7), rgb(70, 44, 116))
		ridge.CFrame = CF(0, 0, 0)
		roof.Parent = c.View
		c.Wisps = c.motes(c.Front, 10, function()
			return { X = rnd(-640, 640), Y = rnd(60, 380), VX = rnd(-60, 60), VY = rnd(-200, -60), S = rnd(10, 24), Life = rnd(1, 1.8), Color = if math.random() < 0.6 then rgb(168, 84, 255) else rgb(228, 170, 255), Sway = 60, Shrink = true }
		end, if LITE then 18 else 30)

		-- màn đen hai nửa, xẻ theo đường chéo
		local halves = {}
		for i = 1, 2 do
			halves[i] = new("Frame", { Name = "Night", AnchorPoint = CENTER, Color = rgb(5, 3, 10), ZIndex = 2, Parent = c.Cover })
		end
		local dim = c.glow(c.Cover, rgb(120, 50, 200), 3)
		local eyes = {}
		for i = 1, 2 do
			eyes[i] = { Halo = c.glow(c.Cover, rgb(196, 80, 255), 7), Lens = new("Frame", { Name = "Eye", AnchorPoint = CENTER, Color = rgb(246, 220, 255), Corner = 1, ZIndex = 5, Parent = c.Cover }) }
			new("UIGradient", { Color = ColorSequence.new(rgb(206, 92, 255), WHITE), Rotation = if i == 1 then 0 else 180, Parent = eyes[i].Lens })
			-- mí mắt đen che nửa trên cho ánh nhìn sắc
			eyes[i].Lid = new("Frame", { Name = "Lid", AnchorPoint = CENTER, Color = rgb(5, 3, 10), ZIndex = 6, Parent = c.Cover })
		end
		-- hai phân thân: thay nhau lao ngang màn đen, sau khi lộ mặt thì đứng mờ hai bên
		local lunge = { ArmR = A(1.5, 0, 0.5), ArmL = A(-0.9, 0, -0.7), LegL = A(1.1, 0, 0), LegR = A(-1, 0, 0), Head = A(0.1, 0, 0) }
		local guard = { ArmR = A(0.35, 0, 0.62), ArmL = A(0.35, 0, -0.62), LegL = A(0.3, 0, -0.22), LegR = A(-0.25, 0, 0.22), Head = A(-0.06, 0, 0) }
		local FLARE = CF(1.5, 1.9, -0.3) * A(-0.35, 0, rad(-96)) -- hai lưỡi xoè ra hai bên
		local twins = {}
		for i = 1, 2 do
			local view = new("ViewportFrame", { Name = "Shadow", AnchorPoint = CENTER, Alpha = 1, Ambient = rgb(210, 200, 230), LightColor = WHITE, LightDirection = V(0.4, -1, 0.8), Visible = false, ZIndex = 8, Parent = c.Back })
			local camera = Instance.new("Camera")
			camera.FieldOfView = 34
			camera.CFrame = CFrame.lookAt(V(0, 3.2, -15), V(0, 3, 0))
			camera.Parent = view
			view.CurrentCamera = camera
			twins[i] = { View = view, Body = Cinema.actor(view, "assassin", "dual", { "void", FLARE }, rgb(106, 48, 184)) }
		end
		local lines = {}
		for i = 1, #CUTS + 1 do
			lines[i] = c.beam(c.Cover, rgb(188, 96, 255), 8)
		end
		local shade = Cinema.actor(c.View, "assassin", "dual", { "void", FLARE })
		local low = { ArmR = A(0.5, 0, 1), ArmL = A(0.5, 0, -1), LegL = A(1.05, 0, -0.1), LegR = A(-1, 0, 0.1), Head = A(-0.1, 0, 0) }
		return function(t: number, _dt: number)
			local after = math.max(0, t - CUT)
			c.shoot(V(-2.6 + after * 0.7, 1.5 + ramp(t, CUT, 3.4) * 0.5, -15.5 - rush(t, CUT + 0.1, CUT + 1.1) * 4), V(0, 3.3, 0), 40, 0.05 - after * 0.015)
			moon.Visible = t > CUT - 0.2
			c.put(moon, 190, -120 + after * 6, 470)
			shine.set(190, -120 + after * 6, 480, 0.8)
			for i, cloud in mist do
				local far = i <= 4
				cloud.set((if far then i - 2.5 else i - 6) * (if far then 420 else 560) + sin(t * 0.5 + i) * 40 + after * (if i % 2 == 0 then 26 else -26), if far then 290 else 420, if far then 560 else 640)
			end
			-- hai nửa màn đêm
			local gap = -8 + 28 * ramp(t, CUT - 0.06, CUT) + 1150 * fall(t, CUT, CUT + 0.55)
			local a = rad(TILT)
			for i, half in halves do
				local s = if i == 1 then 1 else -1
				half.Visible = t < CUT + 0.6
				c.put(half, -sin(a) * s * (650 + gap), cos(a) * s * (650 + gap), 2900, 1300, TILT)
			end
			-- đôi mắt: hé, chớp một cái, rồi nheo lại
			local lid = swell(t, 0.2, 0.34, 0.9, 0.96) * (1 - swell(t, 0.52, 0.57, 0.6, 0.66))
			dim.set(0, -30, 420, 0.3 * ramp(t, 0.1, 0.6) * (1 - ramp(t, 0.85, 1)))
			for i, eye in eyes do
				local s = if i == 1 then -1 else 1
				eye.Lens.Visible = lid > 0.03
				c.put(eye.Lens, s * 80, -40, 108, 46 * lid, s * -8)
				eye.Lid.Visible = eye.Lens.Visible
				c.put(eye.Lid, s * 76, -68, 150, 50, s * -20)
				eye.Halo.set(s * 80, -34, 150, lid * 0.5)
			end
			local busy: any = nil
			for i, cut in CUTS do
				local k = (t - cut[1] + 0.12) / 0.3
				if k > 0 and k < 1.05 then
					local twin = twins[(i - 1) % 2 + 1]
					busy = twin
					twin.View.Parent, twin.View.ZIndex, twin.View.Visible, twin.View.ImageTransparency = c.Cover, 6, true, 0
					twin.Body.pose(A(0, if cut[4] > 0 then rad(68) else rad(-68), 0), lunge)
					c.put(twin.View, cut[4] * lerp(-900, 900, k), cut[3] * 0.5, 560)
				end
				lines[i].set(0, cut[3], 1700 * rush(t, cut[1] - 0.02, cut[1] + 0.12), 30 * (1 - ramp(t, cut[1] + 0.1, cut[1] + 0.5)) + 3, cut[2], 1 - ramp(t, CUT - 0.05, CUT + 0.1))
				lines[i].Frame.Visible = lines[i].Frame.Visible and t > cut[1] - 0.02
			end
			local last = lines[#lines]
			last.set(0, 0, 2400 * rush(t, CUT - 0.12, CUT), 64 * (1 - ramp(t, CUT, CUT + 0.4)) + 2, TILT, if t > CUT - 0.12 then 1 - ramp(t, CUT + 0.1, CUT + 0.4) else 0)
			-- người và hai phân thân
			local up = ramp(t, CUT + 0.15, CUT + 0.6)
			local pose = mix(low, guard, up)
			shade.show(t > CUT - 0.3)
			shade.pose(CF(0, -0.8 * (1 - up) + 0.3 + sin(t * 2.6) * 0.04 * up, 0) * A(0, 0.15 * up, 0), pose)
			local step = rush(t, CUT + 0.35, CUT + 0.95)
			for i, twin in twins do
				if twin == busy then
					continue
				end
				local s = if i == 1 then -1 else 1
				twin.View.Visible = step > 0.01
				if twin.View.Visible then
					twin.View.Parent, twin.View.ZIndex, twin.View.ImageTransparency = c.Back, 8, 1 - 0.72 * step
					twin.Body.pose(A(0, s * -0.35, 0), guard)
					c.put(twin.View, s * 400 * step, 30 + sin(t * 2.2 + i * 2) * 8, 560)
				end
			end
		end
	end,
}

-- ===== DARK KING =====
local HOLE = V(0, 4.6, 6)
local BIRTH, RISE = 2.35, 3.1
-- Mảnh tinh thể dẹt nằm trong mặt phẳng XY: nhọn hai đầu, lõi sáng ở giữa
local function shard(parent: Instance, h: number, w: number, dark: Color3, bright: Color3): (CFrame) -> ()
	local folder = Instance.new("Folder")
	local top, low = V(0, h, 0), V(0, -h * 0.16, 0)
	Cinema.triangle(folder, dark, 0.5)(top, V(-w, h * 0.2, 0), low)
	Cinema.triangle(folder, dark:Lerp(bright, 0.32), 0.5)(top, V(w, h * 0.2, 0), low)
	Cinema.triangle(folder, bright, 0.56)(V(0, h * 0.8, 0), V(-w * 0.24, h * 0.22, 0), V(w * 0.24, h * 0.22, 0))
	local parts = {}
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			part.Parent = parent
		end
	end
	folder:Destroy()
	return Cinema.cluster(parts)
end
-- góc xoè, cao, rộng, tâm x, tâm y, lùi
local THRONE = {
	{ 0, 8.6, 1.1, 0, 2, 2.2 }, { 16, 7.6, 1, -0.7, 2, 2.1 }, { -16, 7.6, 1, 0.7, 2, 2.1 }, { 33, 6.6, 0.95, -1.2, 1.8, 2 }, { -33, 6.6, 0.95, 1.2, 1.8, 2 },
	{ 52, 5.6, 0.9, -1.6, 1.4, 1.9 }, { -52, 5.6, 0.9, 1.6, 1.4, 1.9 }, { 74, 4.6, 0.8, -1.8, 1, 1.6 }, { -74, 4.6, 0.8, 1.8, 1, 1.6 }, { 14, 3, 0.7, -2.2, -0.4, -0.2 }, { -14, 3, 0.7, 2.2, -0.4, -0.2 },
}
Acts.voidking = {
	Length = 6, Reveal = RISE,
	Look = { Hue = rgb(196, 96, 255), Ink = rgb(20, 6, 42), Decor = function(card)
		local list = {}
		for i = 0, 5 do
			table.insert(list, { 446 + i * 34, 26 - i * 4 - (i % 2) * 20, 92 - i * 9, 20 - i * 2, -74 + i * 9, if i % 2 == 0 then rgb(116, 58, 206) else rgb(214, 150, 255), 3 })
		end
		ornament(card, list)
	end },
	Cues = { { 0.05, "open", 0.4 }, { 0.6, "boom", 0.4 }, { 1.2, "open", 0.45 }, { BIRTH - 0.12, "reveal", 0.5 }, { BIRTH, "boom", 0.55 }, { 2.55, "pop", 0.6 }, { 2.7, "pop", 0.7 }, { 2.85, "pop", 0.8 }, { RISE, "boom", 0.7 }, { RISE + 0.05, "reveal", 0.6 }, { 4.35, "swing", 0.55 }, { 4.42, "boom", 0.6 }, { 4.6, "level", 0.7 } },
	Moments = function(c)
		c.at(BIRTH, function()
			c.flash(rgb(214, 150, 255), 0.5)
			c.Shake = 26
			local x, y = c.project(HOLE)
			c.wave(x or 0, y, 760, rgb(196, 110, 255), 0.7, 22)
		end)
		c.at(RISE, function()
			c.flash(rgb(150, 60, 240), 0.5, 0.2)
			c.Shake = 18
			c.wave(0, -40, 640, rgb(226, 160, 255), 0.7, 14)
		end)
		c.at(4.4, function()
			c.Shake = 26
			local x, y = c.project(V(0, 0, -2.6))
			c.wave(x or 0, y, 700, rgb(226, 160, 255), 0.7, 20)
			c.burst(c.Souls, 14)
		end)
	end,
	Play = function(c)
		c.sky({ { 0, rgb(10, 4, 24) }, { 0.5, rgb(42, 14, 84) }, { 0.82, rgb(98, 34, 150) }, { 1, rgb(46, 14, 86) } })
		local day = c.sky({ { 0, rgb(92, 168, 246) }, { 0.6, rgb(190, 226, 255) }, { 1, rgb(255, 226, 178) } }, 2)
		c.View.LightDirection = V(0.5, -0.8, 0.9)
		local aura = c.glow(c.Back, rgb(168, 76, 255), 5)
		-- thế giới bên ngoài: mặt trời, mây, đồi, cây; từng thứ một bị cuốn đi
		local world: { any } = {}
		local function piece(x: number, y: number, w: number, h: number, late: number, z: number, draw: (Frame) -> ())
			local hub = new("Frame", { Name = "World", AnchorPoint = CENTER, Alpha = 1, ZIndex = z, Parent = c.Back })
			draw(hub)
			local q = V(x, y - -20, 0)
			table.insert(world, { Frame = hub, R = q.Magnitude, Turn = math.atan2(q.Y, q.X), W = w, H = h, Late = late })
		end
		local function dot(hub: Frame, x: number, y: number, s: number, color: Color3, low: Color3)
			local d = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(s, s), Color = WHITE, Corner = 1, Parent = hub })
			new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = d })
			new("UIGradient", { Color = ColorSequence.new(color, low), Rotation = 90, Parent = d })
		end
		piece(420, -230, 130, 130, 0.1, 3, function(hub)
			dot(hub, 0.5, 0.5, 1, rgb(255, 246, 190), rgb(255, 206, 90))
		end)
		for i, at in { { -430, -210, 230 }, { -60, -270, 170 }, { 250, -130, 200 } } do
			piece(at[1], at[2], at[3], at[3] * 0.6, i * 0.06, 3, function(hub)
				for j = 0, 3 do
					dot(hub, 0.2 + j * 0.2, 0.55 - (j % 2) * 0.12, 0.62, WHITE, rgb(214, 232, 255))
				end
			end)
		end
		for i, at in { { -520, 420, 760, 0 }, { 480, 430, 820, 1 }, { 20, 520, 900, 2 } } do
			piece(at[1], at[2], at[3], at[3], 0.34 + i * 0.08, 4, function(hub)
				dot(hub, 0.5, 0.5, 1, if at[4] == 1 then rgb(134, 206, 96) else rgb(112, 190, 92), rgb(54, 128, 78))
			end)
		end
		for i, at in { { -560, 30, 120 }, { -430, 60, 96 }, { -300, 96, 84 }, { 330, 70, 110 }, { 470, 40, 128 }, { 590, 60, 100 }, { 190, 116, 78 } } do
			piece(at[1], at[2], at[3], at[3] * 1.4, 0.12 + i * 0.05, 5, function(hub)
				new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.16, 0.5), Color = rgb(122, 82, 58), Corner = 0.4, Parent = hub })
				dot(hub, 0.5, 0.36, 0.96, rgb(150, 220, 104), rgb(52, 142, 84))
				dot(hub, 0.4, 0.26, 0.5, rgb(196, 240, 130), rgb(120, 200, 96))
			end)
		end
		-- hố đen: đĩa bồi tụ nghiêng, lõi đen
		local discs = {}
		for i = 1, 9 do
			local f = (i - 1) / 8
			discs[i] = { Part = solid(c.View, "Cylinder", V(0.05, 1, 1), rgb(112, 40, 214):Lerp(rgb(255, 226, 255), f * f), 0.8 - f * 0.25, true), R = lerp(7.4, 2.7, f), Y = i * 0.012 }
		end
		local heart = solid(c.View, "Ball", V(1, 1, 1), BLACK, 0, true)
		local rim = c.ring(c.Back, rgb(240, 196, 255), 8)
		local glare = c.glow(c.Back, rgb(206, 130, 255), 7)
		c.Dust = c.motes(c.Front, 40, function()
			local a, r = rnd(0, pi * 2), rnd(420, 760)
			local x, y = cos(a) * r, sin(a) * r * 0.8
			return { X = x, Y = y, VX = -sin(a) * 260, VY = cos(a) * 260, S = rnd(5, 11), L = rnd(30, 90), Life = 1, Color = if math.random() < 0.5 then rgb(206, 130, 255) else rgb(255, 230, 255), Pull = 1500, Along = true, Alpha = 0.1 }
		end, if LITE then 26 else 46)
		c.Souls = c.motes(c.Front, 0, function()
			return { X = rnd(-620, 620), Y = rnd(40, 380), VX = rnd(-40, 40), VY = rnd(-240, -80), S = rnd(10, 24), Life = rnd(1, 1.9), Color = if math.random() < 0.6 then rgb(168, 84, 255) else rgb(236, 180, 255), Sway = 60, Shrink = true }
		end, if LITE then 20 else 34)
		-- ngai và nền
		local seats = {}
		for i, spec in THRONE do
			local a = i * 2.4
			seats[i] = { Set = shard(c.View, spec[2], spec[3], rgb(48, 24, 92), rgb(158, 88, 246)), Home = CF(spec[4], spec[5], spec[6]) * A(0, 0, rad(spec[1])), Away = CF(cos(a) * 16, 5 + sin(a) * 11, -4 + (i % 3) * 3) * A(i, i * 2, i * 3) }
		end
		local seat = solid(c.View, "Block", V(3.6, 0.9, 2.6), rgb(44, 24, 82))
		local floor = {}
		for i, r in { 9, 7.2, 5 } do
			floor[i] = solid(c.View, "Cylinder", V(0.1, r * 2, r * 2), ({ rgb(30, 12, 58), rgb(60, 24, 112), rgb(34, 14, 66) })[i], 0.12)
			floor[i].CFrame = CF(0, -0.2 + i * 0.03, 0) * A(0, 0, pi / 2)
		end
		local king = Cinema.actor(c.View, "voidking", "reaper", { "voiddiamond", CF(1.5, 1.9, -0.35) * A(rad(-90), 0, 0), 0.95 })
		local eyes = { c.glow(c.Front, rgb(236, 110, 255), 3), c.glow(c.Front, rgb(236, 110, 255), 3) }
		local arc = c.beam(c.Front, rgb(206, 120, 255), 3)
		local sit = { LegL = A(1.42, 0, -0.16), LegR = A(1.42, 0, 0.16), ArmR = A(1.5, 0, 0.34), ArmL = A(0.6, 0, -0.45), Head = A(-0.34, 0, 0.06), Cape = A(0.1, 0, 0) }
		local walk = { LegL = A(0, 0, -0.08), LegR = A(0, 0, 0.08), ArmR = A(1.5, 0, 0.3), ArmL = A(-0.2, 0, -0.4), Head = A(0.02, 0, 0), Cape = A(-0.4, 0, 0) }
		local slam = { LegL = A(0.5, 0, -0.1), LegR = A(-0.45, 0, 0.1), ArmR = A(1.15, 0, 0.75), ArmL = A(0.2, 0, -1.2), Head = A(0.05, 0.12, 0), Cape = A(-0.75, 0, 0) }
		return function(t: number, _dt: number)
			local gone = t >= BIRTH
			-- máy quay
			if not gone then
				c.shoot(V(sin(t * 0.8) * 1.5, 4.2, -14.5 + ramp(t, 0.6, BIRTH) * 2.5), V(0, 4.3, 0), 40, sin(t * 1.4) * 0.05 + ramp(t, 1.2, BIRTH) * 0.18)
			else
				local back = ramp(t, RISE + 0.35, RISE + 1.3)
				c.shoot(V(lerp(2.4, -1.6, ramp(t, BIRTH, 5.6)), lerp(1.4, 2, back), lerp(-13.4, -21, back)), V(0, lerp(4.5, 3.4, back), 0), 42, lerp(-0.06, 0.02, back))
			end
			day.BackgroundTransparency = ramp(t, 0.6, 1.6)
			for _, item in world do
				local k = fall(t, 0.4 + item.Late, 1.45 + item.Late)
				item.Frame.Visible = k < 0.985
				if item.Frame.Visible then
					local r, a, s = item.R * (1 - k), item.Turn + k * k * 5, (1 - k) ^ 0.75
					-- rung nhẹ trước khi bật gốc
					local shake = swell(t, 0.2, 0.45, 0.6 + item.Late, 0.8 + item.Late) * 5
					c.put(item.Frame, cos(a) * r + sin(t * 50 + item.R) * shake, -20 + sin(a) * r, item.W * s, item.H * s, k * k * 260)
				end
			end
			-- hố đen lớn dần rồi sụp vào trong
			local s = pop(t, 0.35, 1) * lerp(1, 1.5, ramp(t, 1, 2)) * (1 - fall(t, BIRTH - 0.28, BIRTH))
			local alive = s > 0.02 and not gone
			for i, disc in discs do
				disc.Part.Parent = if alive then c.View else nil
				if alive then
					local r = disc.R * s * (1 + sin(t * 6 + i) * 0.015)
					disc.Part.Size = V(0.05, r * 2, r * 2)
					disc.Part.CFrame = CF(HOLE) * A(0, 0, 0.32) * A(-0.3, 0, 0) * CF(0, disc.Y, 0) * A(0, 0, pi / 2)
				end
			end
			heart.Parent = if alive then c.View else nil
			local hx, hy, hk = c.project(HOLE)
			if alive then
				heart.Size = V(1, 1, 1) * 4 * s
				heart.CFrame = CF(HOLE)
			end
			rim.set(hx or 0, hy, 2.12 * s * hk, 9, if alive then 0.9 else 0)
			glare.set(hx or 0, hy, 7 * s * hk, if alive then 0.8 else 0)
			c.Dust.Rate = if t > 0.5 and t < BIRTH - 0.3 then 40 else 0
			c.Souls.Rate = if gone then 14 else 0
			aura.set(0, if gone then -70 else hy, if gone then 520 else 640, if gone then 0.75 + sin(t * 3) * 0.08 else ramp(t, 0.9, 1.7) * 0.6)
			-- ngai ghép lại từ các mảnh bay tới
			seat.Parent = if gone then c.View else nil
			seat.CFrame = CF(0, lerp(-3, 1.55, rush(t, BIRTH, BIRTH + 0.35)), 0.9)
			for i, item in seats do
				local k = rush(t, BIRTH - 0.05 + i * 0.035, BIRTH + 0.36 + i * 0.035)
				item.Set(if gone then item.Away:Lerp(item.Home, k) else CF(0, -60, 0))
			end
			for _, plate in floor do
				plate.Transparency = 1 - 0.88 * ramp(t, BIRTH, BIRTH + 0.3)
			end
			-- nhà vua: bóng tối với đôi mắt sáng, rồi đứng dậy bước ra, giáng lưỡi hái
			king.show(gone)
			if gone then
				local lit = ramp(t, RISE - 0.02, RISE + 0.1)
				c.View.ImageColor3 = rgb(74, 48, 118):Lerp(WHITE, lit)
				local stand, step = ramp(t, RISE + 0.35, RISE + 0.8), ramp(t, RISE + 0.7, RISE + 1.25)
				local blow = rush(t, 4.28, 4.46)
				local stride = sin(step * pi * 2) * 0.55
				local pose = mix(mix(sit, walk, stand), slam, blow)
				pose.LegL *= A(stride, 0, 0)
				pose.LegR *= A(-stride, 0, 0)
				pose.ArmR *= A(swell(t, 4, 4.28, 4.3, 4.42) * 1.1, 0, 0)
				pose.Cape *= A(sin(t * 3.4) * 0.09, 0, sin(t * 2.3) * 0.05)
				local y = lerp(0.12, 0, stand) + math.abs(stride) * -0.12 - blow * 0.2
				king.pose(CF(0, y + sin(t * 2) * 0.03, lerp(0.7, -2.6, math.max(stand * 0.25, step))) * A(0, blow * 0.18, 0), pose)
				for i, eye in eyes do
					local ex, ey, ek = c.project(V(if i == 1 then 0.36 else -0.36, 4.5, -0.35))
					eye.set(ex or 0, ey, 0.62 * ek, (1 - lit) * ramp(t, BIRTH + 0.3, BIRTH + 0.5) * 0.95)
				end
				arc.set(0, 60, 1500 * rush(t, 4.32, 4.46), 70 * (1 - ramp(t, 4.45, 4.8)) + 2, 14, if t > 4.32 then 1 - ramp(t, 4.5, 4.85) else 0)
			else
				c.View.ImageColor3 = WHITE
				eyes[1].set(0, 0, 0, 0)
				eyes[2].set(0, 0, 0, 0)
				arc.set(0, 0, 0, 0, 0, 0)
			end
		end
	end,
}

-- ===== SKY EMPEROR =====
local GATE = -17 -- z của cổng trời
local CROWN = 3.25
local GOLD, PALE, RED = rgb(255, 200, 70), rgb(255, 240, 190), rgb(196, 34, 48)

-- Một vòng kiếm vàng: khung vuông xoay được, kiếm chĩa ra ngoài. show(bao nhiêu phần đã hiện)
local function swords(layer: Frame, count: number, inner: number, z: number)
	local hub = new("Frame", { Name = "Swords", AnchorPoint = CENTER, Alpha = 1, ZIndex = z, Parent = layer })
	local list = {}
	for i = 1, count do
		local a = i / count * pi * 2
		local dir = Vector2.new(cos(a), sin(a))
		local turn = math.deg(a)
		local one = new("Frame", { Name = "Sword", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 + dir.X * (inner + 0.5) / 4, 0.5 + dir.Y * (inner + 0.5) / 4), Size = UDim2.fromScale(0.25 * (1 - inner) * 1.9, 0.036), Rotation = turn, Alpha = 1, Parent = hub })
		local blade = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.24, 0.5), Size = UDim2.fromScale(0.76, 0.5), Color = WHITE, Corner = 1, Parent = one })
		new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 196, 66)), ColorSequenceKeypoint.new(0.45, PALE), ColorSequenceKeypoint.new(1, WHITE) }), Parent = blade })
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.6, 0.5), Size = UDim2.fromScale(0.62, 0.12), Color = rgb(255, 214, 110), Corner = 1, ZIndex = 2, Parent = one })
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.23, 0.5), Size = UDim2.fromScale(0.055, 1.25), Color = rgb(255, 176, 40), Corner = 1, ZIndex = 3, Parent = one })
		new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.03, 0.5), Size = UDim2.fromScale(0.2, 0.3), Color = rgb(206, 110, 26), Corner = 1, ZIndex = 1, Parent = one })
		list[i] = one
	end
	local shown = -1
	return hub, function(f: number)
		local n = math.floor(f * count + 0.5)
		if n ~= shown then
			shown = n
			for i, one in list do
				one.Visible = i <= n
			end
		end
	end
end

Acts.emperor = {
	Length = 6.2, Reveal = CROWN,
	Look = { Hue = rgb(255, 190, 50), Ink = rgb(92, 14, 30), Decor = function(card)
		local list = {}
		for i = 0, 6 do -- vành nguyệt quế
			local a = rad(150 - i * 21)
			table.insert(list, { 500 + cos(a) * 66, -8 + -sin(a) * 58, 40, 14, -math.deg(a) + 48, if i % 2 == 0 then GOLD else PALE })
		end
		table.insert(list, { 500, 0, 26, 26, 45, rgb(255, 246, 214), 4 })
		ornament(card, list)
	end },
	Cues = { { 0.05, "reveal", 0.9 }, { 0.75, "boom", 0.5 }, { 1.1, "open", 0.5 }, { 2.3, "swing", 1.2 }, { 2.5, "swing", 1.35 }, { 2.7, "swing", 1.5 }, { 2.9, "swing", 1.65 }, { CROWN, "boom", 0.75 }, { CROWN + 0.05, "level", 1 }, { CROWN + 0.45, "reveal", 1.1 }, { 4.5, "level", 1.25 } },
	Moments = function(c)
		c.at(0.75, function()
			c.Shake = 10
		end)
		c.at(CROWN, function()
			c.flash(rgb(255, 250, 220), 0.7)
			c.Shake = 24
			c.burst(c.Petals, 24)
			c.wave(0, -70, 820, WHITE, 0.8, 20)
			c.wave(0, -70, 560, GOLD, 0.9, 14)
		end)
		c.at(4.4, function()
			c.wave(0, -70, 760, PALE, 0.9, 10)
		end)
	end,
	Play = function(c)
		c.sky({ { 0, rgb(58, 128, 226) }, { 0.42, rgb(150, 206, 255) }, { 0.7, rgb(255, 236, 190) }, { 1, rgb(255, 206, 120) } })
		c.View.Ambient, c.View.LightColor, c.View.LightDirection = rgb(190, 180, 186), rgb(255, 238, 200), V(0.4, -1, 0.8)
		local sun = c.glow(c.Back, rgb(255, 226, 130), 2)
		local rays = {}
		for i = 1, 12 do
			rays[i] = c.beam(c.Back, rgb(255, 232, 150), 3, "head")
		end
		local rings = {}
		for i, spec in (if LITE then { { 14, 0.42, 520 }, { 20, 0.6, 760 } } else { { 16, 0.42, 500 }, { 22, 0.58, 700 }, { 30, 0.68, 920 } }) :: { any } do
			local hub, show = swords(c.Back, spec[1], spec[2], 8 - i)
			rings[i] = { Hub = hub, Show = show, Wide = spec[3], Way = if i % 2 == 0 then -1 else 1 }
		end
		local far, near = {}, {}
		for i = 1, 6 do
			far[i] = c.cloud(c.Back, WHITE, rgb(255, 214, 160), i * 3, 9)
			if i <= 4 then
				near[i] = c.cloud(c.Front, WHITE, rgb(255, 224, 186), i * 13, 1)
			end
		end
		-- cờ hai bên, buông xuống lúc lộ mặt
		local flags = {}
		for i = 1, 2 do
			local flag = new("Frame", { Name = "Flag", AnchorPoint = Vector2.new(0.5, 0), Color = WHITE, ClipsDescendants = true, ZIndex = 10, Parent = c.Back })
			new("UIGradient", { Color = ColorSequence.new(rgb(224, 48, 60), rgb(140, 14, 40)), Rotation = 90, Parent = flag })
			for _, x in { 0.08, 0.92 } do
				new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(0.06, 1), Color = GOLD, Parent = flag })
			end
			new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12), Color = GOLD, ZIndex = 2, Parent = flag })
			Kit.icon({ Id = "gacha", Tint = rgb(255, 214, 90), AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.7, 0.24), Fit = true, Parent = flag })
			flags[i] = flag
		end
		local gleam = c.glow(c.Front, rgb(255, 244, 200), 2)
		c.Petals = c.motes(c.Front, 0, function()
			return { X = rnd(-660, 660), Y = rnd(-420, -200), VX = rnd(-30, 30), VY = rnd(110, 230), S = rnd(9, 15), L = rnd(16, 30), Life = rnd(1.8, 2.8), Color = ({ GOLD, PALE, rgb(255, 120, 110), WHITE })[math.random(1, 4)], Sway = 110, Turn = rnd(-80, 80), Spin = rnd(-160, 160) }
		end, if LITE then 24 else 44)

		-- cổng trời: cột, xà, mái cong, hai cánh cửa đỏ đinh vàng
		local gate = Instance.new("Folder")
		local function block(shape: string, size: Vector3, at: CFrame, color: Color3)
			local part = solid(gate, shape, size, color)
			part.CFrame = CF(0, 0, GATE) * at
			return part
		end
		for side = -1, 1, 2 do
			for i, x in { 5.4, 9.6 } do
				local tall = if i == 1 then 13 else 10.5
				block("Cylinder", V(tall, 1.5, 1.5), CF(side * x, tall / 2 - 1.5, 0) * A(0, 0, pi / 2), rgb(255, 246, 232))
				for _, y in { -1.2, tall - 2 } do
					block("Cylinder", V(0.8, 2.1, 2.1), CF(side * x, y, 0) * A(0, 0, pi / 2), GOLD)
				end
			end
			block("Block", V(4.4, 1, 1.4), CF(side * 7.5, 8.4, 0), GOLD)
			-- mái phụ và mái chính vểnh đầu
			block("Block", V(5.6, 0.6, 3.4), CF(side * 8, 9.6, 0) * A(0, 0, side * 0.1), rgb(64, 132, 206))
			block("Block", V(8.4, 0.7, 4), CF(side * 3.9, 13.1, 0) * A(0, 0, side * -0.06), rgb(74, 146, 220))
			block("Block", V(2.2, 0.6, 4), CF(side * 8.7, 13.3, 0) * A(0, 0, side * 0.42), rgb(74, 146, 220))
			block("Ball", V(1, 1, 1), CF(side * 9.7, 14, 0), GOLD)
			block("Ball", V(0.9, 0.9, 0.9), CF(side * 10.8, 10.2, 0), GOLD)
		end
		block("Block", V(12, 1.4, 1.6), CF(0, 11.6, 0), rgb(255, 246, 232))
		block("Block", V(12.4, 0.4, 1.9), CF(0, 12.4, 0), GOLD)
		block("Ball", V(2.6, 2.6, 1.2), CF(0, 11.7, -0.8), GOLD)
		block("Ball", V(1.7, 1.7, 1), CF(0, 11.7, -1.2), rgb(255, 250, 230))
		gate.Parent = c.View
		local doors = {}
		for side = -1, 1, 2 do
			local parts = {}
			local function leaf(shape: string, size: Vector3, at: CFrame, color: Color3)
				local part = solid(gate, shape, size, color)
				part.CFrame = at
				table.insert(parts, part)
			end
			leaf("Block", V(4.7, 12.4, 0.5), CF(side * -2.35, 4.7, 0), RED)
			for _, x in { 0.2, 4.5 } do
				leaf("Block", V(0.36, 12.4, 0.62), CF(side * -x, 4.7, 0), GOLD)
			end
			for _, y in { -1.3, 4.7, 10.7 } do
				leaf("Block", V(4.7, 0.36, 0.62), CF(side * -2.35, y, 0), GOLD)
			end
			for i = 0, 5 do
				leaf("Ball", V(0.7, 0.7, 0.7), CF(side * -(1.4 + i % 2 * 1.9), 1 + (i // 2) * 3.7, -0.3), GOLD)
			end
			table.insert(doors, { Set = Cinema.cluster(parts), Side = side })
		end
		-- bệ mây dưới chân
		for i, r in { 4.6, 3.4 } do
			solid(c.View, "Cylinder", V(0.5, r * 2, r * 2), if i == 1 then rgb(255, 214, 110) else rgb(255, 250, 240)).CFrame = CF(0, -0.62 + i * 0.22, 0) * A(0, 0, pi / 2)
		end
		local lord = Cinema.actor(c.View, "emperor", "commander", { "heavensedge", CF(1.5, 1.9, -0.35) * A(rad(-90), 0, 0), 0.95 })
		local calm = { ArmR = A(1.5, 0, 0.16), ArmL = A(-0.35, 0, 0.2), LegL = A(0.05, 0, -0.06), LegR = A(-0.05, 0, 0.06), Head = A(-0.24, 0, 0), Cape = A(-0.15, 0, 0) }
		local hail = { ArmR = A(1.95, 0, 0.3), ArmL = A(0.35, 0, -1), LegL = A(0.12, 0, -0.14), LegR = A(-0.1, 0, 0.14), Head = A(0.14, 0, 0), Cape = A(-0.55, 0, 0) }
		local rest = { ArmR = A(1.5, 0, 0.42), ArmL = A(0.1, 0, -0.5), LegL = A(0.1, 0, -0.12), LegR = A(-0.08, 0, 0.12), Head = A(0.06, 0, 0), Cape = A(-0.45, 0, 0) }
		return function(t: number, _dt: number)
			local go = ramp(t, 0.9, 2.9)
			c.shoot(V(sin(t * 0.6) * 0.8 * (1 - go) - ramp(t, CROWN, 6) * 0.9, lerp(2.4, 2, go), lerp(-47, -14.6, go) - rush(t, CROWN, CROWN + 1.2) * 6), V(0, lerp(5.2, 3.4, go) + ramp(t, CROWN, CROWN + 0.8) * 0.5, 0), 42)
			local open = ramp(t, 0.7, 2)
			for _, door in doors do
				door.Set(CF(door.Side * 4.7, 0, GATE) * A(0, door.Side * -1.95 * open, 0))
			end
			gate.Parent = if c.Camera.CFrame.Position.Z < GATE - 0.5 then c.View else nil
			local x, y = c.project(V(0, 4.2, 0))
			local crown = pop(t, CROWN - 0.05, CROWN + 0.5)
			sun.set(x or 0, y, 420 + open * 160, 0.55 + open * 0.4)
			for i, ray in rays do
				local a = i / #rays * pi * 2 + t * 0.16
				local long = 900
				ray.set((x or 0) + cos(a) * long / 2, y + sin(a) * long / 2, long, 90 + (i % 2) * 70, math.deg(a), (0.2 + 0.3 * crown) * open)
			end
			-- luồng sáng tràn ra khe cửa
			gleam.set(x or 0, y, 180 + open * 520, swell(t, 0.75, 1.3, 1.9, 2.9) * 0.9)
			for i, ring in rings do
				local begin = 2.05 + i * 0.12
				ring.Show(math.clamp((t - begin) / 0.85, 0, 1))
				local s = lerp(0.62, 1, ramp(t, begin, CROWN - 0.1)) * lerp(1, 1.12, crown)
				c.put(ring.Hub, x or 0, y, ring.Wide * s * 1.3)
				ring.Hub.Rotation = ring.Way * (t * 9 + rush(t, CROWN - 0.1, CROWN + 1) * 60)
			end
			for i, cloud in far do
				cloud.set((i - 3.5) * 300 + sin(t * 0.4 + i * 2) * 26, 290 + (i % 2) * 44 + (1 - go) * -20, 500)
			end
			for i, cloud in near do
				-- mây rẽ sang hai bên khi máy quay tiến vào
				local s = if i % 2 == 0 then 1 else -1
				cloud.set(s * (if i <= 2 then lerp(330, 1000, go) else 520) + sin(t * 0.5 + i) * 24, if i <= 2 then lerp(210, 330, go) else 430, 760)
			end
			local drop = rush(t, CROWN + 0.02, CROWN + 0.55)
			for i, flag in flags do
				local s = if i == 1 then -1 else 1
				flag.Visible = drop > 0.01
				flag.Position = UDim2.fromScale(0.5 + s * (0.5 - 118 / c.UW), 0)
				flag.Size = UDim2.fromScale(126 / c.UW, 0.68 * drop)
				flag.Rotation = sin(t * 1.8 + i) * 1.2
			end
			c.Petals.Rate = if t > CROWN then 16 else 0
			local up, down = ramp(t, CROWN - 0.3, CROWN), ramp(t, CROWN + 1, CROWN + 1.5)
			local pose = mix(mix(calm, hail, up), rest, down)
			pose.Cape *= A(sin(t * 3) * 0.08, 0, sin(t * 2.1) * 0.05)
			lord.show(t > 0.7)
			lord.pose(CF(0, 0.05 + sin(t * 1.7) * 0.1, 0) * A(0, -0.1 * down, 0), pose)
		end
	end,
}

return Acts
