--[[
	Bộ dựng phim cho màn ra mắt riêng của tướng hiếm nhất (các cảnh nằm ở UI/Legends).
	Cả phim nằm trong một khung phủ màn hình: nền vẽ bằng Frame, tướng và cảnh vật 3D ở trong một ViewportFrame có máy quay riêng.
	Không đụng tới máy quay, điều khiển, ánh sáng của thế giới, nên thoát kiểu nào cũng chỉ cần huỷ khung và ngắt vòng lặp.

	Toạ độ trên màn hình tính từ giữa, đơn vị là 1/720 bề cao (điện thoại ngang cũng cao 720 đơn vị, nửa bề ngang là c.UW / 2).
	Mỗi cảnh là hàm(c) trả về update(t, dt); mọi vị trí tính lại từ t, nên nhảy cóc tới giữa phim vẫn đúng hình.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local GearModels = require(Shared.Models.GearModels)
local HeroModels = require(Shared.Models.HeroModels)
local Look = require(Shared.Look)
local Controllers = script.Parent.Parent.Controllers
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local Cinema = { Playing = nil :: string? } -- mã tướng đang diễn
local new, C = Kit.new, Kit.Colors
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local CENTER = Vector2.new(0.5, 0.5)
local Back, Quart = Enum.EasingStyle.Back, Enum.EasingStyle.Quart
local LATE = 0.3 -- việc xảy ra một lần mà bị nhảy qua lâu hơn chừng này thì bỏ

-- ===== Nhịp =====
-- 0 trước a, 1 sau b, ở giữa lên mượt
local function ramp(t: number, a: number, b: number): number
	local k = math.clamp((t - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end
-- lao nhanh rồi hãm lại
local function rush(t: number, a: number, b: number): number
	local k = 1 - math.clamp((t - a) / (b - a), 0, 1)
	return 1 - k * k * k * k
end
-- chậm rồi nhanh dần
local function fall(t: number, a: number, b: number): number
	local k = math.clamp((t - a) / (b - a), 0, 1)
	return k * k * k
end
-- vọt quá đích một chút rồi về
local function pop(t: number, a: number, b: number): number
	local k = math.clamp((t - a) / (b - a), 0, 1) - 1
	return 1 + 2.7 * k * k * k + 1.7 * k * k
end
-- lên từ a tới b, giữ, xuống từ c tới d
local function swell(t: number, a: number, b: number, c: number, d: number): number
	return ramp(t, a, b) * (1 - ramp(t, c, d))
end
Cinema.ramp, Cinema.rush, Cinema.fall, Cinema.pop, Cinema.swell = ramp, rush, fall, pop, swell

local function rnd(a: number, b: number): number
	return a + math.random() * (b - a)
end
Cinema.rnd = rnd

-- ===== Khối 3D trong khung nhìn =====
-- shape: "Block", "Ball", "Cylinder", "Wedge"; Ball không đều ba chiều thì thành khối bầu dục
local function solid(parent: Instance, shape: string, size: Vector3, color: Color3, alpha: number?, neon: boolean?): BasePart
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape == "Ball" and (size.X ~= size.Y or size.Y ~= size.Z) then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	else
		part.Shape = (Enum.PartType :: any)[shape]
	end
	part.Size, part.Color, part.Transparency = size, color, alpha or 0
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end
Cinema.solid = solid

-- Tam giác abc bằng hai khối nêm; trả về hàm đặt lại ba đỉnh
function Cinema.triangle(parent: Instance, color: Color3, thick: number, alpha: number?): (Vector3, Vector3, Vector3) -> ()
	local one, two = solid(parent, "Wedge", V(thick, 1, 1), color, alpha), solid(parent, "Wedge", V(thick, 1, 1), color, alpha)
	return function(a: Vector3, b: Vector3, c: Vector3)
		-- cạnh dài nhất làm đáy
		local ab, ac, bc = b - a, c - a, c - b
		local d1, d2, d3 = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if d1 > d2 and d1 > d3 then
			c, a = a, c
		elseif d2 > d3 and d2 > d1 then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local normal = ac:Cross(ab)
		if normal.Magnitude < 1e-4 then
			return
		end
		local right = normal.Unit
		local up = bc:Cross(right).Unit
		local back = bc.Unit
		local height = math.max(0.02, math.abs(ab:Dot(up)))
		one.Size, two.Size = V(thick, height, math.max(0.02, math.abs(ab:Dot(back)))), V(thick, height, math.max(0.02, math.abs(ac:Dot(back))))
		one.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
		two.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	end
end

--[[
	Tướng 3D cử động được trong ViewportFrame. Mối hàn không chạy ở ngoài Workspace nên tự tính chỗ đứng từng khối theo khớp.
	weapon: { id, CFrame so với người lúc buông tay } cầm ở tay phải; hero dùng song đao thì tay trái có thêm một chiếc.
	actor.pose(gốc, { ArmR = CFrame, ... }): khớp Torso Head ArmL ArmR LegL LegR Cape Swords WingL WingR
]]
function Cinema.actor(parent: Instance, heroId: string, style: string, weapon: { any }?, paint: Color3?)
	local rig = HeroModels.rig(heroId)
	local groups: { [string]: { any } } = { [""] = { Pivot = CF(), Parts = {} } } :: any
	local known = {}
	for name, joint in rig.Joints do
		local group = { Pivot = joint.Pivot, Parts = {} }
		groups[name] = group :: any
		for _, item in joint.Welds do
			local part = item.Weld.Part1
			known[part] = true
			table.insert(group.Parts, { part, item.Local })
		end
	end
	local base = rig.Root.CFrame
	for _, part in rig.Model:GetChildren() do
		if part:IsA("BasePart") and part ~= rig.Root and not known[part] then
			table.insert((groups[""] :: any).Parts, { part, base:ToObjectSpace(part.CFrame) })
		end
	end
	if weapon then
		for _, side in (if GearModels.OffHand[style] then { 1, -1 } else { 1 }) :: { number } do
			local arm = (groups :: any)[if side > 0 then "ArmR" else "ArmL"]
			local w = GearModels.weapon(weapon[1], weapon[3] or 0.9, style)
			local grip = weapon[2]
			if side < 0 then
				local x, y, z = grip:ToEulerAnglesXYZ()
				grip = CF(-grip.X, grip.Y, grip.Z) * A(x, -y, -z)
			end
			for _, part in w.Model:GetChildren() do
				if part:IsA("BasePart") and part ~= w.Root then
					table.insert(arm.Parts, { part, arm.Pivot:Inverse() * grip * w.Root.CFrame:ToObjectSpace(part.CFrame) })
					part.Parent = rig.Model
				end
			end
			w.Model:Destroy()
		end
	end
	for _, item in rig.Model:GetDescendants() do
		if item:IsA("Weld") then
			item:Destroy()
		elseif paint and item:IsA("BasePart") then
			item.Color, item.Material = paint, Enum.Material.SmoothPlastic
		end
	end
	rig.Model.Name = "Actor"
	rig.Model.Parent = parent
	local actor: any = { Model = rig.Model }
	local last: { [string]: CFrame } = {}
	function actor.pose(root: CFrame, joints: { [string]: CFrame }?)
		for name, group in groups :: any do
			local at = root * group.Pivot * (joints and joints[name] or CFrame.identity)
			if last[name] ~= at then
				last[name] = at
				for _, item in group.Parts do
					item[1].CFrame = at * item[2]
				end
			end
		end
	end
	function actor.show(on: boolean)
		local want = if on then parent else nil
		if rig.Model.Parent ~= want then
			rig.Model.Parent = want
		end
	end
	actor.pose(CF())
	return actor
end

-- Gom nhiều khối thành một cụm cứng: set(CFrame) dời cả cụm
function Cinema.cluster(parts: { BasePart }): (CFrame) -> ()
	local locals = {}
	for i, part in parts do
		locals[i] = part.CFrame
	end
	return function(at: CFrame)
		for i, part in parts do
			part.CFrame = at * locals[i]
		end
	end
end

-- ===== Khung phim =====
local function build(parent: GuiObject)
	local c: any = { UW = 1280, UH = 720, K = 1, Shake = 0, Shapes = {} }
	c.Root = new("Frame", { Name = "Entrance", Size = UDim2.fromScale(1, 1), Color = BLACK, Alpha = 1, ClipsDescendants = true, Active = true, ZIndex = 30, Parent = parent })
	c.Shaker = new("Frame", { Name = "Shaker", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = c.Root })
	local function layer(name: string, z: number)
		return new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), Alpha = 1, ZIndex = z, Parent = c.Shaker })
	end
	c.Back, c.Front, c.Cover = layer("Backdrop", 1), layer("Front", 5), layer("Cover", 7)
	c.View = new("ViewportFrame", { Name = "Set", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Alpha = 1, ZIndex = 3, Ambient = Color3.fromRGB(176, 172, 196), LightColor = Color3.fromRGB(255, 246, 226), LightDirection = V(0.5, -1, 0.8), Parent = c.Shaker })
	c.Camera = Instance.new("Camera")
	c.Camera.FieldOfView = 40
	c.Camera.Parent = c.View
	c.View.CurrentCamera = c.Camera

	function c.measure()
		local size = c.Root.AbsoluteSize
		if size.X > 1 and size.Y > 1 then
			c.K = math.min(size.X / 1280, size.Y / 720)
			c.UW, c.UH = size.X / c.K, size.Y / c.K
		end
	end
	c.measure()

	-- máy quay: mắt, chỗ nhìn, góc mở, nghiêng (rad)
	function c.shoot(eye: Vector3, look: Vector3, fov: number?, roll: number?)
		c.Camera.CFrame = CFrame.lookAt(eye, look) * A(0, 0, roll or 0)
		c.Camera.FieldOfView = fov or 40
	end
	-- điểm 3D nằm đâu trên màn hình: x, y, số đơn vị mỗi stud (nil = ở sau máy quay)
	function c.project(point: Vector3): (number?, number, number)
		local p = c.Camera.CFrame:PointToObjectSpace(point)
		if p.Z > -0.1 then
			return nil, 0, 0
		end
		local k = c.UH / 2 / math.tan(math.rad(c.Camera.FieldOfView / 2)) / -p.Z
		return p.X * k, -p.Y * k, k
	end

	-- ===== Hình phẳng =====
	-- đặt một khung: tâm (x, y), cỡ (w, h), góc xoay. Ghi bằng Scale vì Offset chỉ giữ số nguyên, đi chậm sẽ giật
	function c.put(frame: GuiObject, x: number, y: number, w: number, h: number?, turn: number?)
		frame.Position = UDim2.fromScale(0.5 + x / c.UW, 0.5 + y / c.UH)
		frame.Size = UDim2.fromScale(math.max(0, w) / c.UW, math.max(0, h or w) / c.UH)
		if turn then
			frame.Rotation = turn
		end
	end
	function c.disc(layerOf: GuiObject, color: Color3, alpha: number?, z: number?): Frame
		return new("Frame", { Name = "Disc", AnchorPoint = CENTER, Color = color, Alpha = alpha or 0, Corner = 1, ZIndex = z or 1, Parent = layerOf })
	end
	function c.sheet(layerOf: GuiObject, color: Color3, alpha: number?, z: number?): Frame
		return new("Frame", { Name = "Sheet", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Color = color, Alpha = alpha or 0, ZIndex = z or 1, Parent = layerOf })
	end
	-- nền chuyển sắc nhiều mốc: { {0, màu}, ... }
	function c.sky(stops: { any }, z: number?): Frame
		local frame = c.sheet(c.Back, WHITE, 0, z)
		local keys = {}
		for _, stop in stops do
			table.insert(keys, ColorSequenceKeypoint.new(stop[1], stop[2]))
		end
		new("UIGradient", { Color = ColorSequence.new(keys), Rotation = 90, Parent = frame })
		return frame
	end
	-- quầng sáng tròn mềm: các đĩa mờ chồng nhau. set(x, y, bán kính, độ sáng 0-1, màu?)
	local RINGS = if Manager.Touch then 14 else 20
	-- độ mờ mỗi vòng chọn sao cho cộng dồn từ ngoài vào sáng đều theo bình phương
	local DIM = {}
	do
		local through = 1
		for i = 1, RINGS do
			local want = 1 - 0.82 * (i / RINGS) ^ 1.8
			DIM[i] = 1 - want / through
			through = want
		end
	end
	function c.glow(layerOf: GuiObject, color: Color3, z: number?)
		local hub = new("Frame", { Name = "Glow", AnchorPoint = CENTER, Alpha = 1, ZIndex = z or 1, Parent = layerOf })
		local rings = {}
		for i = 1, RINGS do
			local s = 1 - (i - 1) / RINGS
			rings[i] = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(s, s), Color = color:Lerp(WHITE, (i - 1) / RINGS * 0.55), Alpha = 1, Corner = 1, ZIndex = i, Parent = hub })
		end
		local shown = -1
		return {
			Frame = hub,
			set = function(x: number, y: number, radius: number, power: number)
				hub.Visible = power > 0.01 and radius > 1
				if not hub.Visible then
					return
				end
				c.put(hub, x, y, radius * 2)
				if math.abs(power - shown) > 0.004 then
					shown = power
					for i, ring in rings do
						ring.BackgroundTransparency = 1 - math.min(1, power) * DIM[i]
					end
				end
			end,
		}
	end
	-- vệt sáng thẳng mềm hai mép, tan ở một hoặc hai đầu. set(x, y, dài, rộng, góc, độ sáng); góc 0 = nằm ngang
	function c.beam(layerOf: GuiObject, color: Color3, z: number?, fade: string?)
		local hub = new("Frame", { Name = "Beam", AnchorPoint = CENTER, Alpha = 1, ZIndex = z or 1, Parent = layerOf })
		local keys = if fade == "head"
			then { NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, 0.35), NumberSequenceKeypoint.new(1, 1) }
			else { NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(0.7, 0.1), NumberSequenceKeypoint.new(1, 1) }
		local strips = {}
		for i, w in { 1, 0.82, 0.64, 0.46, 0.28, 0.12 } do
			strips[i] = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, w), Color = color:Lerp(WHITE, ({ 0, 0, 0.1, 0.25, 0.6, 1 })[i]), Alpha = 1, Corner = if fade == "head" then nil else 1, ZIndex = i, Parent = hub })
			new("UIGradient", { Transparency = NumberSequence.new(keys), Parent = strips[i] })
		end
		local shown = -1
		return {
			Frame = hub,
			set = function(x: number, y: number, long: number, wide: number, turn: number, power: number)
				hub.Visible = power > 0.01 and long > 1 and wide > 0.2
				if not hub.Visible then
					return
				end
				c.put(hub, x, y, long, wide, turn)
				if math.abs(power - shown) > 0.004 then
					shown = power
					for i, strip in strips do
						strip.BackgroundTransparency = 1 - math.min(1, power * ({ 0.06, 0.1, 0.16, 0.3, 0.6, 0.95 })[i])
					end
				end
			end,
		}
	end
	-- vòng mảnh. set(x, y, bán kính, dày, độ sáng)
	function c.ring(layerOf: GuiObject, color: Color3, z: number?)
		local frame = new("Frame", { Name = "Ring", AnchorPoint = CENTER, Alpha = 1, Corner = 1, Stroke = { 4, color, 1 }, ZIndex = z or 1, Parent = layerOf })
		local stroke = frame:FindFirstChildOfClass("UIStroke") :: UIStroke
		return {
			Frame = frame,
			set = function(x: number, y: number, radius: number, thick: number, power: number)
				frame.Visible = power > 0.01 and radius > 1
				if frame.Visible then
					c.put(frame, x, y, radius * 2)
					stroke.Thickness, stroke.Transparency = math.max(1, thick * c.K), 1 - math.min(1, power)
				end
			end,
		}
	end
	-- đám mây: các đĩa đặc chồng nhau, sáng ở trên. set(x, y, bề ngang)
	function c.cloud(layerOf: GuiObject, top: Color3, low: Color3, seed: number, z: number?)
		local hub = new("Frame", { Name = "Cloud", AnchorPoint = CENTER, Alpha = 1, ZIndex = z or 1, Parent = layerOf })
		local rng = Random.new(seed)
		for i = 0, 6 do
			local f = i / 6 * 2 - 1
			local s = (1 - f * f * 0.62) * rng:NextNumber(0.3, 0.42)
			local puff = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5 + f * 0.36, 0.62 - s * 0.62 + rng:NextNumber(-0.03, 0.03)), Size = UDim2.fromScale(s, s), Color = WHITE, Corner = 1, ZIndex = rng:NextInteger(1, 3), Parent = hub })
			new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = puff })
			new("UIGradient", { Color = ColorSequence.new(top, low), Rotation = 90, Parent = puff })
		end
		return {
			Frame = hub,
			set = function(x: number, y: number, wide: number)
				c.put(hub, x, y, wide)
			end,
		}
	end

	-- ===== Hạt mềm =====
	-- make() -> { X, Y, VX, VY (đơn vị, đơn vị mỗi giây), S (cỡ), Life, Color, L? (dài, thành vệt), Turn?, Spin?, Pull? (gia tốc hướng về tâm), Sway?, AY? }
	c.Motes = {}
	function c.motes(layerOf: GuiObject, rate: number, make: () -> any, limit: number?)
		local source = { Rate = rate, Make = make, Due = 0, Limit = limit or 46, List = {} :: { any }, Layer = layerOf }
		table.insert(c.Motes, source)
		return source
	end
	function c.burst(source, count: number)
		for _ = 1, count do
			c.emit(source)
		end
	end
	function c.emit(source)
		if #source.List >= source.Limit then
			return
		end
		local p = source.Make()
		p.Age, p.Phase = 0, rnd(0, 6)
		local power = p.Alpha or 0
		if p.L then -- vệt dài bo tròn
			p.Frame = new("Frame", { Name = "Mote", AnchorPoint = CENTER, Color = p.Color, Corner = 1, Parent = source.Layer })
			new("UIGradient", { Color = ColorSequence.new(WHITE, Color3.new(0.86, 0.86, 0.86)), Transparency = NumberSequence.new(power, math.min(1, power + 0.5)), Parent = p.Frame })
			p.Parts = { { p.Frame, power } }
		else -- đốm tròn: quầng mờ và lõi sáng
			p.Frame = new("Frame", { Name = "Mote", AnchorPoint = CENTER, Color = p.Color, Alpha = 0.76, Corner = 1, Parent = source.Layer })
			local core = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), Color = p.Color:Lerp(WHITE, 0.55), Alpha = power, Corner = 1, Parent = p.Frame })
			p.Parts = { { p.Frame, 0.76 }, { core, power } }
		end
		table.insert(source.List, p)
	end
	function c.drift(dt: number)
		for _, source in c.Motes do
			source.Due += dt * source.Rate
			while source.Due >= 1 do
				source.Due -= 1
				c.emit(source)
			end
			for i = #source.List, 1, -1 do
				local p = source.List[i]
				p.Age += dt
				if p.Age >= p.Life then
					p.Frame:Destroy()
					table.remove(source.List, i)
					continue
				end
				if p.Pull then
					local d = math.max(30, math.sqrt(p.X * p.X + p.Y * p.Y))
					p.VX -= p.X / d * p.Pull * dt
					p.VY -= p.Y / d * p.Pull * dt
				end
				p.VY += (p.AY or 0) * dt
				p.X += p.VX * dt + (if p.Sway then math.cos(p.Age * 2.6 + p.Phase) * p.Sway * dt else 0)
				p.Y += p.VY * dt
				local k = p.Age / p.Life
				local s = p.S * (if k < 0.15 then k / 0.15 elseif p.Shrink then 1 - (k - 0.15) / 0.85 else 1)
				local turn = if p.Along then math.deg(math.atan2(p.VY, p.VX)) else (p.Turn or 0) + (p.Spin or 0) * p.Age + (if p.Sway then math.sin(p.Age * 2.6 + p.Phase) * 24 else 0)
				c.put(p.Frame, p.X, p.Y, p.L or s, s, turn)
				local fade = math.clamp((k - 0.7) / 0.3, 0, 1)
				if fade > 0 then
					for _, item in p.Parts do
						item[1].BackgroundTransparency = item[2] + (1 - item[2]) * fade
					end
				end
			end
		end
	end

	-- chớp cả màn hình
	function c.flash(color: Color3, time: number, alpha: number?)
		local sheet = new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), Color = color, Alpha = alpha or 0.12, ZIndex = 20, Parent = c.Root })
		Kit.tween(sheet, time, { BackgroundTransparency = 1 }, Quart)
		task.delay(time, sheet.Destroy, sheet)
	end
	-- vòng sáng nở ra một lần
	function c.wave(x: number, y: number, radius: number, color: Color3, time: number, thick: number?)
		local ring = c.ring(c.Front, color, 4)
		ring.set(x, y, 12, thick or 14, 1)
		Kit.tween(ring.Frame, time, { Size = UDim2.fromScale(radius * 2 / c.UW, radius * 2 / c.UH) }, Quart)
		Kit.tween(ring.Frame:FindFirstChildOfClass("UIStroke"), time, { Transparency = 1, Thickness = 1 })
		task.delay(time, ring.Frame.Destroy, ring.Frame)
	end
	return c
end

-- ===== Bảng tên =====
-- info như của Entrance.play. look: { Hue, Ink, Glow (màu nền bảng), Rise, Decor = hàm(khung bảng, c) }
local function plate(c, info, look)
	local stage = new("Frame", { Name = "Stage", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1280, 720), Alpha = 1, ZIndex = 9, Parent = c.Shaker })
	Manager.autoScale(stage, 0.4, 1.6)
	local mythic = info.Rank >= 6
	local high = if mythic then 186 else 156
	local card = new("Frame", { Name = "Card", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, if mythic then 0.815 else 0.84), Size = UDim2.fromOffset(1280, high), Alpha = 1, Parent = stage })
	local FADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.12), NumberSequenceKeypoint.new(0.78, 0.12), NumberSequenceKeypoint.new(1, 1) })
	local band = new("Frame", { Name = "Band", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 1), Color = look.Ink, Parent = card })
	new("UIGradient", { Transparency = FADE, Parent = band })
	Kit.tween(band, 0.4, { Size = UDim2.fromScale(1.1, 1) }, Quart)
	for i = 0, 1 do
		local line = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, i), Size = UDim2.new(1, 0, 0, if mythic then 5 else 4), Color = look.Hue, ZIndex = 2, Parent = band })
		new("UIGradient", { Transparency = FADE, Parent = line })
	end
	if look.Decor then
		look.Decor(card, c)
	end
	-- độ hiếm: viên nhỏ nằm trên mép bảng
	local pill = new("Frame", { Name = "Rarity", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(if mythic then 330 else 330, if mythic then 42 else 38), Corner = 1, Grad = { look.Hue:Lerp(WHITE, 0.25), look.Hue:Lerp(BLACK, 0.25), 90 }, Stroke = { 3, C.Ink, 0 }, ZIndex = 6, Parent = card })
	local pillScale = new("UIScale", { Scale = 0, Parent = pill })
	Kit.tween(pillScale, 0.35, { Scale = 1 }, Back, nil, 0.12)
	Kit.list(pill, "x", 4, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	for i = 1, info.Rank do
		Kit.icon({ Id = "gacha", Tint = info.Color:Lerp(WHITE, 0.35), Size = UDim2.fromOffset(26, 26), LayoutOrder = if i <= info.Rank / 2 then i else i + 10, Parent = pill })
	end
	Kit.text({ Size = UDim2.fromOffset((utf8.len(info.Rarity) or 8) * 14 + 8, 30), Text = string.upper(info.Rarity), TextSize = 21, LayoutOrder = 8, Parent = pill })
	-- tên: từng chữ rơi xuống
	local name = string.upper(info.Name)
	for i, letter in Kit.spell(name, if mythic then 72 else 58, 1060) do
		local label = Kit.text({
			Display = true, AnchorPoint = CENTER, Position = UDim2.new(0.5, letter.X, 0.47, -110), Size = UDim2.fromOffset(letter.Wide, letter.Size), Text = letter.Char, TextSize = letter.Size, TextTransparency = 1, TextColor3 = WHITE, ZIndex = 5, Parent = card,
			Grad = { WHITE, look.Hue:Lerp(WHITE, 0.12), 90 },
		})
		Kit.tween(label, 0.3, { Position = UDim2.new(0.5, letter.X, 0.47, 0), TextTransparency = 0 }, Back, nil, 0.08 + i * 0.03)
	end
	-- danh hiệu và hệ
	local line = new("Frame", { Name = "Title", AnchorPoint = CENTER, Position = UDim2.fromScale(1.4, 0.83), Size = UDim2.fromOffset(900, 36), Alpha = 1, ZIndex = 5, Parent = card })
	Kit.list(line, "x", 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	if info.Element then
		Kit.element({ Id = info.Element, Pixels = 32, LayoutOrder = 1, Parent = line })
	end
	Kit.text({ Size = UDim2.fromOffset((utf8.len(info.Title) or 8) * 12 + 14, 32), Text = info.Title, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = line })
	Kit.tween(line, 0.45, { Position = UDim2.fromScale(0.5, 0.83) }, Quart, nil, 0.3)
	if info.Note and info.Note ~= "" then
		local note = Kit.text({ AnchorPoint = CENTER, Position = UDim2.new(0.5, 300, 0, -6), Size = UDim2.fromOffset(240, 46), Text = info.Note, TextSize = 32, TextColor3 = C.Gold, Rotation = 6, ZIndex = 8, Parent = card })
		local grow = new("UIScale", { Scale = 0, Parent = note })
		Kit.tween(grow, 0.35, { Scale = 1 }, Back, nil, 0.55)
	end
	return stage
end

--[[
	Diễn một cảnh. act: { Length, Reveal (giây lộ mặt và hiện bảng tên), Look, Play = hàm(c) -> update(t, dt), Cues = { { giây, tiếng, độ cao } } }
	short: bản rút gọn cho lượt quay nhiều. stopped(): bên ngoài muốn dừng (chết, rời game).
	Chạm lần đầu: tới thẳng lúc lộ mặt. Chạm lần nữa: hết cảnh. Trả về true nếu bấm SKIP để bỏ hết các màn sau.
]]
function Cinema.play(parent: GuiObject, info, act, short: boolean?, stopped: (() -> boolean)?): boolean
	local taps, skipAll = 0, false
	local input: RBXScriptConnection
	local loop: RBXScriptConnection
	local c = build(parent)
	Cinema.Playing = info.Id
	local ok, why = pcall(function()
		c.Quiet = State.Data ~= nil and not State.Data.Settings.Shake
		c.Info = info
		Kit.tween(c.Root, 0.16, { BackgroundTransparency = 0 })
		local bars = {}
		for i = 0, 1 do
			bars[i + 1] = new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0), Color = BLACK, ZIndex = 8, Parent = c.Root })
			Kit.tween(bars[i + 1], 0.35, { Size = UDim2.fromScale(1, 0.06) }, Quart)
		end
		local update = act.Play(c)
		local from = if short then math.max(0, act.Reveal - 0.75) else 0
		local stop = if short then act.Reveal + (if info.Rank >= 6 then 1.9 else 1.4) else act.Length
		local t, seen, carded, broken = from, if from > 0 then from else -1, false, nil :: any
		local moments = {} -- việc làm một lần khi t đi qua
		function c.at(when: number, run: () -> ())
			table.insert(moments, { when, run })
		end
		for _, cue in act.Cues or {} do
			c.at(cue[1], function()
				Sound.play(cue[2], cue[3])
			end)
		end
		if act.Moments then
			act.Moments(c)
		end
		local function frame(dt: number)
			t += dt
			c.measure()
			for _, moment in moments do
				if moment[1] > seen and moment[1] <= t and t - moment[1] < LATE then
					moment[2]()
				end
			end
			seen = t
			update(t, dt)
			c.drift(dt)
			if not carded and t >= act.Reveal then
				carded = true
				plate(c, info, act.Look)
			end
			c.Shake *= math.max(0, 1 - dt * 6)
			local s = if c.Quiet then 0 else c.Shake
			c.Shaker.Position = UDim2.new(0.5, rnd(-1, 1) * s * c.K, 0.5, rnd(-1, 1) * s * c.K)
			c.Time = t
		end
		frame(0)
		loop = RunService.RenderStepped:Connect(function(dt)
			local fine, bad = pcall(frame, math.min(dt, 0.1))
			if not fine then
				broken = bad
				loop:Disconnect()
			end
		end)
		local opened = os.clock()
		input = UserInputService.InputBegan:Connect(function(object)
			local tap = object.UserInputType == Enum.UserInputType.MouseButton1 or object.UserInputType == Enum.UserInputType.Touch or object.KeyCode == Enum.KeyCode.ButtonA or object.KeyCode == Enum.KeyCode.Space
			if tap and os.clock() - opened > 0.15 then
				opened = os.clock()
				taps += if t >= act.Reveal then 2 else 1
				if t < act.Reveal then
					t = act.Reveal - 0.02 -- khung hình kế tiếp lộ mặt ngay
				end
			end
		end)
		Kit.button({ Name = "Skip", Text = "SKIP »", Color = C.Base, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 46), Size = UDim2.fromOffset(120, 40), TextSize = 16, ZIndex = 25, Parent = c.Root, Callback = function()
			skipAll = true
		end })
		while t < stop and taps < 2 and not skipAll and not broken and not (stopped and stopped()) do
			task.wait()
		end
		if broken then
			error(broken, 0)
		end
		-- khép lại: chớp màu của tướng rồi tan
		if not (stopped and stopped()) then
			local shut = new("Frame", { Name = "Shut", Size = UDim2.fromScale(1, 1), Color = act.Look.Hue:Lerp(WHITE, 0.6), Alpha = 1, ZIndex = 26, Parent = c.Root })
			Kit.tween(shut, 0.16, { BackgroundTransparency = 0 })
			task.wait(0.17)
		end
	end)
	-- dọn ở mọi lối ra
	if input then
		input:Disconnect()
	end
	if loop then
		loop:Disconnect()
	end
	c.Root:Destroy()
	Cinema.Playing = nil
	if not ok then
		warn("Cinema: " .. tostring(why))
	end
	return skipAll
end

Cinema.Smooth = not Look.Pixel
return Cinema
