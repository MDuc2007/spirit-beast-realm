-- Kho khối dùng chung cho mọi hiệu ứng: khối vuông, cầu, trụ, nêm được tái sử dụng, dời chung một lượt mỗi khung hình.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Look = require(ReplicatedStorage.Shared.Look)

local Pixels = {
	Smooth = not Look.Pixel, -- bản thường: hạt tròn, que tròn, khói mềm thay cho khối vuông
	Cap = 560, -- trần cứng số khối tồn tại cùng lúc
	Density = 1, -- hệ số số lượng hạt (máy cảm ứng dùng ít hơn)
	Range = 260, -- xa camera hơn mức này thì bỏ qua cụm hạt
	Dropped = 0, -- số hạt bị bỏ vì kho đầy (theo dõi khi kiểm thử)
	Beams = 110, -- trần cứng số dải sáng (Beam) cùng lúc
}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(26, 16, 44)
local NEON, MATTE = Enum.Material.Neon, Enum.Material.SmoothPlastic
local PARK = CF(0, 6000, 0) -- chỗ cất khối đang rảnh
local QUEUE = 700 -- số hạt được phép chờ tới lượt
local LIGHTS = 5
local SPARKS, VAPORS = 6, 10 -- số nguồn hạt lấp lánh dùng luân phiên
local FORM = { Block = Enum.PartType.Block, Ball = Enum.PartType.Ball, Cylinder = Enum.PartType.Cylinder, Wedge = Enum.PartType.Wedge }

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = Workspace
Pixels.Folder = folder

local free = {} -- khối rảnh
local live = {} -- hạt đang bay
local waiting = {} -- hạt chờ tới giờ (Delay)
local emitters = {} -- nguồn phát liên tục
local lights = {} -- đèn chớp
local sparks, sparkAt = {}, 0 -- nguồn hạt lấp lánh
local vapors, vaporAt = {}, 0 -- nguồn khói, lửa mềm
local total, low, clock = 0, 0, 0
local parts, frames = {}, {} -- mảng dùng lại cho BulkMoveTo

-- ===== Màu =====
-- Ba nấc màu: gần trắng -> màu chính -> tối dần
function Pixels.ramp(color: Color3): { Color3 }
	return { color:Lerp(WHITE, 0.72), color, color:Lerp(INK, 0.45) }
end

local function stagesOf(o)
	if o.Stages then
		return o.Stages
	end
	local alpha = o.Alpha or 0
	local colors = o.Colors or (if o.Flat then { o.Color } else Pixels.ramp(o.Color))
	local list = {}
	for i, color in colors do
		-- sáng loé lên rất ngắn, giữ màu chính lâu, tối đi ở cuối
		local at = if i == 1 then 0 elseif #colors == 3 then (if i == 2 then 0.16 else 0.76) elseif #colors == 4 then (if i == 2 then 0.14 elseif i == 3 then 0.42 else 0.82) else (i - 1) / #colors
		local before = list[#list]
		if before and before[2] ~= color then
			table.insert(list, { (before[1] + at) / 2, before[2]:Lerp(color, 0.5), alpha }) -- thêm nấc giữa cho màu chuyển dần
		end
		table.insert(list, { at, color, alpha })
	end
	if o.Fade then
		-- tan dần bốn nấc. Fade = true hoặc thời điểm bắt đầu tan (phần đời)
		local a, from = 1 - alpha, if o.Fade == true then 0.6 else o.Fade
		local tail = {}
		for i = 1, 4 do
			tail[i] = { from + (1 - from) * (i - 0.6) / 4, WHITE, alpha + a * i * 0.22 }
		end
		-- trộn hai dãy theo thời gian để màu vẫn chuyển trong lúc tan
		local both, i, j, color, veil = {}, 1, 1, list[1][2], alpha
		while i <= #list or j <= #tail do
			if j > #tail or (i <= #list and list[i][1] <= tail[j][1]) then
				color = list[i][2]
				table.insert(both, { list[i][1], color, veil })
				i += 1
			else
				veil = tail[j][3]
				table.insert(both, { tail[j][1], color, veil })
				j += 1
			end
		end
		return both
	end
	return list
end

-- ===== Kho khối =====
local function newSlot()
	local part = Instance.new("Part")
	part.Name = "Px"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = NEON
	part.Size = V(1, 1, 1)
	part.CFrame = PARK
	part.Parent = folder
	total += 1
	return { Part = part, Material = NEON, Shape = "Block", Size = V(1, 1, 1), Color = part.Color, Alpha = 0 }
end

local function acquire(isLow: boolean?)
	local slot = table.remove(free)
	if slot then
		return slot
	elseif total < Pixels.Cap then
		return newSlot()
	elseif isLow or low <= 0 then
		return nil
	end
	-- hết khối: lấy lại của một hạt thời tiết
	for _, p in live do
		if p.Low and not p.Gone then
			p.Gone = true
			low -= 1
			return p.Slot
		end
	end
	return nil
end

local function paint(p, stage)
	local slot = p.Slot
	if slot.Color ~= stage[2] then
		slot.Color = stage[2]
		slot.Part.Color = stage[2]
	end
	if slot.Alpha ~= stage[3] then
		slot.Alpha = stage[3]
		slot.Part.Transparency = stage[3]
	end
end

local ROD = A(0, math.pi / 2, 0)
local function setSize(p, size: Vector3)
	local slot = p.Slot
	if p.Rod then
		size = V(size.Z, size.X, size.X) -- que tròn: trụ của Roblox nằm theo trục X
	end
	if slot.Size ~= size then
		slot.Size = size
		slot.Part.Size = size
	end
end

-- Cỡ khối đi theo nấc: khối vuông ít nấc, hình tròn nhiều nấc cho mượt. SizeFn: tự tính cỡ
local function resize(p, k: number)
	if p.SizeFn then
		setSize(p, p.SizeFn(p, k))
		return
	end
	local f = 1
	if p.Grow > 0 and k < p.Grow then
		f = 0.25 + 0.75 * k / p.Grow
	elseif k > p.Hold then
		f = 1 + (p.End - 1) * (k - p.Hold) / (1 - p.Hold)
	end
	f = math.max(0.12, math.ceil(f * p.Steps - 0.001) / p.Steps)
	if f ~= p.F then
		p.F = f
		local size = if p.Tall then V(p.Size.X, p.Size.Y * f, p.Size.Z) else p.Size * f
		setSize(p, size)
	end
end

local function launch(o)
	local slot = acquire(o.Low)
	if not slot then
		if not o.Low then
			Pixels.Dropped += 1
		end
		return nil
	end
	local size, shape, rod = o.Size or 0.6, o.Shape or "Block", o.Rod and Pixels.Smooth
	if Pixels.Smooth and not o.Shape and not o.Rock and not o.SizeFn and not o.Tall then
		if type(size) == "number" then
			shape, size = "Ball", size * 1.15
		else
			local a, b = math.min(size.X, size.Y, size.Z), math.max(size.X, size.Y, size.Z)
			if b < a * 1.4 then
				shape = "Ball"
			elseif math.abs(size.X - size.Y) < 0.01 and size.Z > size.X * 1.4 then
				rod = true
			end
		end
	end
	if rod then
		shape = "Cylinder"
	end
	if slot.Shape ~= shape then
		slot.Shape = shape
		slot.Part.Shape = FORM[shape]
		slot.Size = Vector3.zero -- đổi hình có thể kéo theo đổi cỡ: buộc ghi lại
	end
	local p = {
		Slot = slot, Rod = rod, T = 0, Life = o.Life or 0.6, Low = o.Low, Gone = false,
		CF = o.CF or CF(o.Pos), To = o.To, Ease = o.Ease or "Out",
		Vel = o.Vel or Vector3.zero, Gravity = o.Gravity or 0, Drag = o.Drag or 0, Spin = o.Spin,
		Floor = o.Floor, Bounce = o.Bounce or 0.35, Fn = o.Fn, Done = o.Done,
		Size = if type(size) == "number" then V(size, size, size) else size,
		Grow = o.Grow or 0, Hold = o.Hold or 0.45, End = o.End or 0, Steps = o.Steps or (if shape == "Block" then 6 else 16), Tall = o.Tall, SizeFn = o.SizeFn,
		Stages = stagesOf(o), Stage = 1, F = -1, Pos = Vector3.zero, Rot = CF(),
	}
	p.Pos, p.Rot = p.CF.Position, p.CF.Rotation
	local material = if o.Matte then MATTE else NEON
	if slot.Material ~= material then
		slot.Material = material
		slot.Part.Material = material
	end
	paint(p, p.Stages[1])
	resize(p, 0)
	if p.Low then
		low += 1
	end
	table.insert(live, p)
	return p
end

--[[
	Thả một khối. Các trường:
	  CF hoặc Pos, Size (số hoặc Vector3), Life, Delay
	  Color (tự ra 3 nấc màu) / Colors (danh sách nấc) / Stages ({ thời điểm, màu, độ trong }), Flat = giữ một màu, Alpha, Fade, Matte
	  To + Ease ("Out", "In", "Linear"): trượt tới CFrame đích
	  Vel, Gravity, Drag, Spin, Floor, Bounce: bay theo trọng lực
	  Fn(hạt, k, dt) -> CFrame: tự tính vị trí. Done(hạt): gọi khi hết giờ
	  Grow, Hold, End, Steps: lớn dần rồi nhỏ dần theo nấc. Tall: chỉ đổi chiều cao, chân đứng yên
	  Shape: "Block" (mặc định), "Ball" (cỡ lấy cạnh nhỏ nhất), "Cylinder" (trục nằm theo X), "Wedge" (nêm: cạnh cao ở +Z)
	  SizeFn(hạt, k) -> Vector3: tự tính cỡ, thay cho Grow, Hold, End
	  Low: hạt nền (thời tiết), nhường khối cho chiêu thức khi kho đầy
]]
local spare = false
function Pixels.spawn(o)
	o.Low = o.Low or spare
	if o.Delay and o.Delay > 0 then
		if #waiting < QUEUE then
			o.At = clock + o.Delay
			table.insert(waiting, o)
		else
			Pixels.Dropped += 1
		end
		return nil
	end
	return launch(o)
end

-- Chạy f với mật độ hạt giảm (chiêu của người chơi khác), dành khối cho người chơi trên máy này
function Pixels.light(f: (...any) -> (), ...: any)
	local full = Pixels.Density
	Pixels.Density = full * 0.6
	local ok, err = pcall(f, ...)
	Pixels.Density = full
	if not ok then
		warn(err)
	end
end

-- Chạy f với mọi khối thả ra đều là hạt nền (Low): lớp trang trí thêm, kho đầy thì nhường cho hình chính
function Pixels.spare(f: (...any) -> (), ...: any)
	local was = spare
	spare = true
	f(...)
	spare = was
end

function Pixels.near(position: Vector3, range: number?): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude < (range or Pixels.Range)
end

-- Kho càng đầy (nhiều chiêu liền nhau) thì mỗi cụm càng thưa, để hình chính của chiêu sau còn chỗ
local function amount(count: number): number
	local busy = (total - #free + #waiting * 0.5) / Pixels.Cap
	local room = 1 - math.clamp((busy - 0.55) / 0.45, 0, 1) * 0.55
	return math.max(1, math.floor(count * Pixels.Density * room + 0.5))
end
Pixels.amount = amount

local function rnd(a: number, b: number): number
	return a + math.random() * (b - a)
end
Pixels.rnd = rnd

-- ===== Cụm hạt dựng sẵn =====
-- Văng tung toé. opts: Speed, Up, Gravity, Life, Size, Spread (bán kính), Dir (hướng ưu tiên), Square (không xoay) và các trường của spawn
function Pixels.burst(position: Vector3, color: Color3, count: number, opts)
	if not Pixels.near(position) then
		return
	end
	opts = opts or {}
	local speed, up, spread, size, life = opts.Speed or 18, opts.Up or 0.5, opts.Spread or 0.4, opts.Size or 0.6, opts.Life or 0.6
	local dir = opts.Dir
	for _ = 1, amount(count) do
		local a, y = math.random() * math.pi * 2, rnd(-0.4, 1)
		local flat = math.sqrt(math.max(0, 1 - y * y))
		local out = V(math.cos(a) * flat, y + up, math.sin(a) * flat)
		if dir then
			out = out * 0.55 + dir
		end
		Pixels.spawn({
			CF = CF(position + V(rnd(-spread, spread), rnd(-spread, spread) * 0.6, rnd(-spread, spread))) * (if opts.Square then CF() else A(rnd(0, 3), rnd(0, 3), 0)),
			Vel = out * speed * rnd(0.55, 1.15), Gravity = opts.Gravity or 55, Drag = opts.Drag or 1.2, Floor = opts.Floor, Bounce = opts.Bounce,
			Spin = if opts.Square then nil else V(rnd(-9, 9), rnd(-9, 9), 0), Size = size * rnd(0.6, 1.25), Life = life * rnd(0.7, 1.2),
			Color = color, Colors = opts.Colors, Flat = opts.Flat, Matte = opts.Matte, Delay = opts.Delay, Hold = opts.Hold, Low = opts.Low, Fade = opts.Fade,
		})
	end
end

-- Vòng khối vuông toả ra sát mặt đất
function Pixels.ring(position: Vector3, radius: number, color: Color3, opts)
	if not Pixels.near(position) then
		return
	end
	opts = opts or {}
	local count = amount(opts.Count or math.clamp(math.floor(radius * 1.3), 10, 28))
	local from, turn = opts.From or 0.12, opts.Turn or 0
	local function at(r: number, angle: number, y: number)
		local dir = V(math.cos(angle), 0, math.sin(angle))
		local p = position + dir * r + V(0, y, 0)
		return CFrame.lookAt(p, p + dir)
	end
	for i = 0, count - 1 do
		local a = (i + (opts.Offset or 0)) / count * math.pi * 2
		Pixels.spawn({
			CF = at(radius * from, a, 0), To = at(radius, a + turn, opts.Lift or 0), Life = opts.Life or 0.45, Size = opts.Size or V(1.5, 1.5, 0.8),
			Color = color, Colors = opts.Colors, Alpha = opts.Alpha, Grow = 0.2, Hold = opts.Hold or 0.5, End = 0.1,
			Delay = opts.Delay, Ease = opts.Ease, Fade = opts.Fade, Flat = opts.Flat, Matte = opts.Matte,
		})
	end
end

-- Vỏ khối lập phương nở ra: các ô quanh tâm của lưới 3x3x3
function Pixels.shell(position: Vector3, radius: number, color: Color3, opts)
	if not Pixels.near(position) then
		return
	end
	opts = opts or {}
	local life, size = opts.Life or 0.34, opts.Size or radius * 0.34
	local small = opts.Small or Pixels.Density < 1
	for x = -1, 1 do
		for y = -1, 1 do
			for z = -1, 1 do
				local n = math.abs(x) + math.abs(y) + math.abs(z)
				if n > 0 and not (small and n == 2) then
					local dir = V(x, y, z) * (if n == 3 then 0.72 elseif n == 2 then 0.84 else 1)
					Pixels.spawn({
						CF = CF(position + dir * radius * 0.2), To = CF(position + dir * radius), Life = life * rnd(0.85, 1.15), Size = size * (if n == 1 then 1 else 0.8),
						Color = color, Colors = opts.Colors, Delay = opts.Delay, Hold = 0.25, End = 0.12, Matte = opts.Matte,
					})
				end
			end
		end
	end
end

-- Khung vuông bốn thanh (vuông góc trục Z của cf), nở từ from tới to
function Pixels.frame(cf: CFrame, from: number, to: number, color: Color3, opts)
	opts = opts or {}
	local w = opts.Thick or 0.5
	for i = 0, 3 do
		local turn = A(0, 0, i * math.pi / 2)
		Pixels.spawn({
			CF = cf * turn * CF(0, from, 0), To = (opts.To or cf) * turn * CF(0, to, 0), Life = opts.Life or 0.35,
			Size = V(math.max(from, to) * 2, w, w), Color = color, Colors = opts.Colors, Alpha = opts.Alpha, Delay = opts.Delay, Hold = 0.4, End = 0.2, Ease = opts.Ease,
		})
	end
end

-- Hạt hút từ ngoài vào một điểm (nạp chiêu). where: Vector3 hoặc hàm trả về Vector3
function Pixels.gather(where: any, radius: number, color: Color3, count: number, time: number, opts)
	local moving = type(where) == "function"
	local center = if moving then where() else where
	if not center or not Pixels.near(center) then
		return
	end
	opts = opts or {}
	for _ = 1, amount(count) do
		local a, y = math.random() * math.pi * 2, rnd(-0.3, 0.9)
		local offset = V(math.cos(a), y, math.sin(a)) * radius * rnd(0.7, 1.1)
		Pixels.spawn({
			Pos = center + offset, Life = time * rnd(0.6, 1), Size = (opts.Size or 0.55) * rnd(0.7, 1.3), Color = color, Colors = opts.Colors,
			Delay = (opts.Delay or 0) + rnd(0, time * 0.35), Hold = 0.5, End = 0.3,
			Fn = function(_, k)
				local c = if moving then (where() or center) else center
				local s, q, left = math.sin(k * 2.4), math.cos(k * 2.4), 1 - k * k
				return CF(c + V(offset.X * q - offset.Z * s, offset.Y, offset.X * s + offset.Z * q) * left)
			end,
		})
	end
end

-- ===== Nguồn phát liên tục =====
-- make() được gọi rate lần mỗi giây cho tới khi hết duration hoặc gọi handle.Stop()
function Pixels.emitter(rate: number, make: () -> (), duration: number?)
	local handle: any = { Rate = rate, Make = make, Acc = 0, Ends = if duration then clock + duration else math.huge }
	function handle.Stop()
		emitters[handle] = nil
	end
	emitters[handle] = true
	return handle
end

-- Vệt khối nhỏ bám theo một điểm. where() trả về Vector3 hoặc nil (nil = dừng)
function Pixels.trail(where: () -> Vector3?, color: Color3, duration: number, opts)
	opts = opts or {}
	local handle: any
	handle = Pixels.emitter(opts.Rate or 45, function()
		local p = where()
		if not p then
			handle.Stop()
			return
		end
		local r = opts.Spread or 0.4
		Pixels.spawn({
			Pos = p + V(rnd(-r, r), rnd(-r, r), rnd(-r, r)), Vel = V(rnd(-1, 1), rnd(0, 2), rnd(-1, 1)), Life = opts.Life or 0.35,
			Size = opts.Size or 0.6, Color = color, Colors = opts.Colors, Hold = 0.2,
		})
	end, duration)
	return handle
end

-- ===== Đèn chớp =====
function Pixels.flash(position: Vector3, color: Color3, range: number, brightness: number?, time: number?)
	if not Pixels.near(position) then
		return
	end
	local best: any
	for _, item in lights do
		if item.T >= item.Life then
			best = item
			break
		end
	end
	if not best then
		if #lights >= LIGHTS then
			return
		end
		local holder = Instance.new("Attachment")
		holder.Name = "PixelLight"
		holder.Parent = Workspace.Terrain
		local light = Instance.new("PointLight")
		light.Shadows = false
		light.Parent = holder
		best = { Holder = holder, Light = light }
		table.insert(lights, best)
	end
	best.T, best.Life, best.Peak = 0, time or 0.3, brightness or 4
	best.Holder.WorldPosition = position
	best.Light.Color = color
	best.Light.Range = math.min(60, range)
	best.Light.Brightness = best.Peak
	best.Light.Enabled = true
end

-- ===== Hạt lấp lánh có sẵn của Roblox, chỉ điểm thêm cho các khối =====
local GLITTER = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.25, 1.6), NumberSequenceKeypoint.new(1, 0) })
function Pixels.sparkle(position: Vector3, color: Color3, count: number, speed: number?)
	if not Pixels.near(position, 180) then
		return
	end
	sparkAt = sparkAt % SPARKS + 1
	local item = sparks[sparkAt]
	if not item then
		local holder = Instance.new("Attachment")
		holder.Name = "PixelSpark"
		holder.Parent = Workspace.Terrain
		local emitter = Instance.new("ParticleEmitter")
		emitter.Enabled = false
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Size = GLITTER
		emitter.Lifetime = NumberRange.new(0.45, 1)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Drag = 2
		emitter.Parent = holder
		item = { Holder = holder, Emitter = emitter }
		sparks[sparkAt] = item
	end
	item.Holder.WorldPosition = position
	item.Emitter.Color = ColorSequence.new(WHITE, color)
	item.Emitter.Speed = NumberRange.new((speed or 24) * 0.4, speed or 24)
	item.Emitter:Emit(amount(count))
end

-- ===== Khói, lửa mềm: ảnh hạt có sẵn trong Roblox. o: Fire, Speed, Life, Size, Up, Spread (độ), Alpha =====
local PUFF = { Smoke = "rbxasset://textures/particles/smoke_main.dds", Fire = "rbxasset://textures/particles/fire_main.dds" }
function Pixels.vapor(position: Vector3, from: Color3, to: Color3, count: number, o)
	if not Pixels.Smooth or not Pixels.near(position, 180) then
		return
	end
	o = o or {}
	if o.Delay and o.Delay > 0.03 then
		local late = table.clone(o)
		late.Delay = nil
		task.delay(o.Delay, Pixels.vapor, position, from, to, count, late)
		return
	end
	vaporAt = vaporAt % VAPORS + 1
	local item = vapors[vaporAt]
	if not item then
		local holder = Instance.new("Attachment")
		holder.Name = "PixelVapor"
		holder.Parent = Workspace.Terrain
		local emitter = Instance.new("ParticleEmitter")
		emitter.Enabled = false
		emitter.LightInfluence = 0
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-60, 60)
		emitter.Drag = 3
		emitter.Parent = holder
		item = { Holder = holder, Emitter = emitter }
		vapors[vaporAt] = item
	end
	local emitter, size, speed, life = item.Emitter, o.Size or 3, o.Speed or 10, o.Life or 0.7
	item.Holder.WorldPosition = position
	emitter.Texture = if o.Fire then PUFF.Fire else PUFF.Smoke
	emitter.LightEmission = if o.Fire then 0.9 else 0.15
	emitter.Color = ColorSequence.new(from, to)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.45), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, size * (if o.Fire then 0.3 else 1.35)) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.Alpha or 0.25), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(life * 0.7, life * 1.2)
	emitter.Speed = NumberRange.new(speed * 0.4, speed)
	emitter.SpreadAngle = Vector2.new(o.Spread or 180, o.Spread or 180)
	emitter.Acceleration = V(0, o.Up or 5, 0)
	emitter:Emit(Pixels.amount(count))
end

-- ===== Dải sáng mềm (Beam không texture, luôn quay về máy quay) =====
local FADES = 6 -- số nấc tan
local ribbons = { Free = {}, Live = {}, Wait = {}, Total = 0 }
local veils = setmetatable({}, { __mode = "k" }) :: any -- [danh sách độ trong] = { [nấc] = NumberSequence }
local SOLID = { 0, 0 }

local function veil(profile: { number }, level: number): NumberSequence
	local set = veils[profile]
	if not set then
		set = {}
		veils[profile] = set
	end
	if not set[level] then
		local keep, points = 1 - level / FADES, {}
		for i, a in profile do
			points[i] = NumberSequenceKeypoint.new((i - 1) / (#profile - 1), 1 - (1 - a) * keep)
		end
		set[level] = NumberSequence.new(points)
	end
	return set[level]
end

local function blend(color: any): ColorSequence
	if typeof(color) == "Color3" then
		return ColorSequence.new(color)
	end
	local points = {}
	for i, c in color do
		points[i] = ColorSequenceKeypoint.new((i - 1) / (#color - 1), c)
	end
	return ColorSequence.new(points)
end

local function ignite(o)
	local cap = if Pixels.Density < 1 then Pixels.Beams * 0.6 else Pixels.Beams
	if #ribbons.Live >= (if o.Low then cap * 0.75 else cap) then
		return
	end
	local item = table.remove(ribbons.Free)
	if not item then
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Name, b.Name = "PixelBeam", "PixelBeam"
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.Enabled = false
		a.Parent, b.Parent = Workspace.Terrain, Workspace.Terrain
		beam.Parent = a
		ribbons.Total += 1
		item = { A = a, B = b, Beam = beam }
	end
	local beam, late = item.Beam, o.Late
	beam.Color = blend(o.Color or WHITE)
	beam.LightEmission = o.Emission or 0.4
	beam.ZOffset = o.Z or 0
	beam.Segments = o.Segments or 12
	beam.Transparency = veil(o.Alpha or SOLID, 0)
	item.O, item.T, item.Life, item.Level, item.Late = o, 0, o.Life or 0.4, 0, late and blend(late)
	item.New = true
	table.insert(ribbons.Live, item)
end

--[[
	Một dải sáng. Các trường:
	  Fn(k, giây) -> CFrame đầu, CFrame cuối, cong đầu, cong cuối, rộng đầu, rộng cuối (trục X của hai đầu là hướng đi; nil = tắt), hoặc
	  From, To (Vector3 hoặc CFrame), C0, C1, W0, W1 cố định
	  Color: Color3 hoặc danh sách màu từ đầu tới cuối; Late: màu ở nửa sau đời
	  Alpha: danh sách độ trong từ đầu tới cuối; Emission (cộng sáng), Z (nhô về máy quay), Segments
	  Life, Delay, Grow, Hold, End: bề rộng lớn dần rồi hẹp lại; Fade: thời điểm bắt đầu tan (phần đời), mặc định 0.5
	Kho đầy thì bỏ: dải sáng chỉ làm mềm hình khối, thiếu nó chiêu vẫn đủ hình.
]]
function Pixels.beam(o)
	o.Low = o.Low or spare
	if o.Delay and o.Delay > 0 then
		o.At = clock + o.Delay
		if #ribbons.Wait < 200 then
			table.insert(ribbons.Wait, o)
		end
	else
		ignite(o)
	end
end

local function frameOf(where: any): CFrame
	return if typeof(where) == "Vector3" then CF(where) else where
end

local function glide(dt: number)
	for i = #ribbons.Wait, 1, -1 do
		local o = ribbons.Wait[i]
		if o.At <= clock then
			ribbons.Wait[i] = ribbons.Wait[#ribbons.Wait]
			ribbons.Wait[#ribbons.Wait] = nil
			ignite(o)
		end
	end
	for i = #ribbons.Live, 1, -1 do
		local item = ribbons.Live[i]
		local o, beam = item.O, item.Beam
		item.T += dt
		local k = item.T / item.Life
		local a, b, c0, c1, w0, w1
		if k < 1 then
			if o.Fn then
				a, b, c0, c1, w0, w1 = o.Fn(k, item.T)
			elseif item.New then
				a, b = frameOf(o.From), frameOf(o.To)
			end
		end
		if k >= 1 or (o.Fn and not a) then
			beam.Enabled = false
			item.O = nil
			ribbons.Live[i] = ribbons.Live[#ribbons.Live]
			ribbons.Live[#ribbons.Live] = nil
			table.insert(ribbons.Free, item)
			continue
		end
		if a then
			item.A.CFrame, item.B.CFrame = a, b
			beam.CurveSize0, beam.CurveSize1 = c0 or o.C0 or 0, c1 or o.C1 or 0
		end
		local f, grow, hold = 1, o.Grow or 0, o.Hold or 1
		if k < grow then
			f = 0.2 + 0.8 * k / grow
		elseif k > hold then
			f = 1 + ((o.End or 0) - 1) * (k - hold) / (1 - hold)
		end
		beam.Width0, beam.Width1 = (w0 or o.W0 or 1) * f, (w1 or o.W1 or 1) * f
		local fade = o.Fade or 0.5
		local level = if k > fade then math.min(FADES - 1, math.floor((k - fade) / (1 - fade) * FADES)) else 0
		if level ~= item.Level then
			item.Level = level
			beam.Transparency = veil(o.Alpha or SOLID, level)
		end
		if item.Late and k > 0.4 then
			beam.Color = item.Late
			item.Late = nil
		end
		if item.New then
			item.New = nil
			beam.Enabled = true
		end
	end
end

-- đang sáng, tổng số dải đã tạo
function Pixels.beams(): (number, number)
	return #ribbons.Live, ribbons.Total
end

-- ===== Vòng cập nhật =====
local EASE = {
	Linear = function(k: number)
		return k
	end,
	In = function(k: number)
		return k * k
	end,
	Out = function(k: number)
		return 1 - (1 - k) * (1 - k)
	end,
}

local function move(p, k: number, dt: number): CFrame
	local cf
	if p.Fn then
		cf = p.Fn(p, k, dt) or p.CF
	elseif p.To then
		cf = p.CF:Lerp(p.To, EASE[p.Ease](k))
	else
		local vel = p.Vel - V(0, p.Gravity * dt, 0)
		if p.Drag > 0 then
			vel *= math.max(0, 1 - p.Drag * dt)
		end
		local pos = p.Pos + vel * dt
		if p.Floor and pos.Y < p.Floor then
			pos = V(pos.X, p.Floor, pos.Z)
			vel = V(vel.X * 0.55, math.abs(vel.Y) * p.Bounce, vel.Z * 0.55)
		end
		p.Vel, p.Pos = vel, pos
		cf = CF(pos) * p.Rot
	end
	if p.Spin then
		cf *= A(p.Spin.X * p.T, p.Spin.Y * p.T, p.Spin.Z * p.T)
	end
	if p.Rod then
		cf *= ROD
	end
	if p.Tall then
		cf *= CF(0, (p.F - 1) * p.Size.Y / 2, 0)
	end
	return cf
end

local function step(dt: number)
	dt = math.min(dt, 0.1)
	clock += dt
	for i = #waiting, 1, -1 do
		local o = waiting[i]
		if o.At <= clock then
			waiting[i] = waiting[#waiting]
			waiting[#waiting] = nil
			launch(o)
		end
	end
	for handle in table.clone(emitters) do
		if clock > handle.Ends then
			emitters[handle] = nil
		else
			handle.Acc += dt * handle.Rate
			local n = math.floor(handle.Acc)
			handle.Acc -= n
			for _ = 1, math.min(8, n) do
				handle.Make()
			end
		end
	end
	table.clear(parts)
	table.clear(frames)
	local n = 0
	for i = #live, 1, -1 do
		local p = live[i]
		p.T += dt
		local k = p.T / p.Life
		if p.Gone or k >= 1 then
			live[i] = live[#live]
			live[#live] = nil
			if not p.Gone then
				n += 1
				parts[n], frames[n] = p.Slot.Part, PARK
				if p.Low then
					low -= 1
				end
				table.insert(free, p.Slot)
				if p.Done then
					p.Done(p)
				end
			end
		else
			resize(p, k)
			local nextStage = p.Stages[p.Stage + 1]
			while nextStage and k >= nextStage[1] do
				p.Stage += 1
				paint(p, nextStage)
				nextStage = p.Stages[p.Stage + 1]
			end
			n += 1
			parts[n], frames[n] = p.Slot.Part, move(p, k, dt)
		end
	end
	if n > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	glide(dt)
	for _, item in lights do
		if item.T < item.Life then
			item.T += dt
			local k = item.T / item.Life
			item.Light.Brightness = if k >= 1 then 0 else math.ceil((1 - k) * 4) / 4 * item.Peak
			item.Light.Enabled = k < 1
		end
	end
end

-- đang bay, tổng số khối đã tạo, đang chờ, số nguồn phát
function Pixels.count(): (number, number, number, number)
	local sources = 0
	for _ in emitters do
		sources += 1
	end
	local flying = 0
	for _, p in live do
		if not p.Gone then
			flying += 1
		end
	end
	return flying, total, #waiting, sources
end

if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
	Pixels.Density = 0.6
end
RunService.RenderStepped:Connect(step)

return Pixels
