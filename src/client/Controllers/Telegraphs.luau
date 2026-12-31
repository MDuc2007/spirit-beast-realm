--[[
	Vẽ báo đòn trên mặt đất: đĩa, vành, dải, quạt, vòng sóng (hình lấy từ Shared.Hazard nên khớp vùng trúng đòn).
	Đỏ = sắp trúng, phần sáng lan ra đầy hình đúng lúc đòn nổ. Xanh = ô an toàn. Mép là dải sáng mềm.
	Có kho khối riêng, không dùng chung kho hiệu ứng: kho kia đầy thì báo đòn vẫn phải hiện đủ.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Hazard = require(ReplicatedStorage.Shared.Hazard)
local Pixels = require(script.Parent.Pixels)
local Shapes = require(script.Parent.Shapes)

local Telegraphs = { Live = {} :: { any } }
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local RED, HOT, SAFE = rgb(226, 30, 48), rgb(255, 92, 48), rgb(96, 255, 170)
local PARK = CF(0, 6200, 0)
local PI2 = math.pi * 2
local THIN = 0.1
local FADE = 0.16 -- giây hình tắt sau khi đòn nổ
local FAN = 0.27 -- mỗi nan quạt rộng nhiều nhất chừng này radian
local Upright, Flat = Shapes.Upright, Shapes.Flat

-- ===== Kho =====
local parts: { [string]: { any } } = { Block = {}, Cylinder = {}, Wedge = {} }
local beams: { any } = {}
local FORM = { Block = Enum.PartType.Block, Cylinder = Enum.PartType.Cylinder, Wedge = Enum.PartType.Wedge }

local function takePart(form: string): Part
	local part = table.remove(parts[form])
	if not part then
		part = Instance.new("Part")
		part.Name = "Danger"
		part.Shape = FORM[form]
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.Neon
		part.Parent = Pixels.Folder
	end
	return part
end

local function takeBeam(): any
	local item = table.remove(beams)
	if not item then
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Name, b.Name = "DangerBeam", "DangerBeam"
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.LightEmission = 0.35
		beam.Segments = 14
		a.Parent, b.Parent = Workspace.Terrain, Workspace.Terrain
		beam.Parent = a
		item = { A = a, B = b, Beam = beam }
	end
	return item
end

-- Thêm một khối vào hình. tone 1 = nền, 2 = phần lan, 3 = xanh an toàn, 4 = vùng sẽ quét qua
local ALPHA = { 0.7, 0.42, 0.45, 0.86 }
local function lay(h, form: string, color: Color3, alpha: number, group: number): any
	local part = takePart(form)
	part.Color, part.Transparency = color, alpha
	local item = { Part = part, Form = form, Group = group, Alpha = alpha }
	table.insert(h.Parts, item)
	return item
end

local function line(h, color: Color3, wide: number, group: number): any
	local item = takeBeam()
	item.Beam.Color = ColorSequence.new(color)
	item.Beam.Width0, item.Beam.Width1 = wide, wide
	item.Beam.CurveSize0, item.Beam.CurveSize1 = 0, 0
	item.Beam.Transparency = NumberSequence.new(0.08)
	item.Beam.Enabled = true
	item.Group = group
	table.insert(h.Beams, item)
	return item
end

local function put(item, cf: CFrame, size: Vector3)
	item.Part.Size, item.Part.CFrame = size, cf
end

-- Một cung tròn từ góc a đi dir * span
local function arc(item, base: CFrame, r: number, a: number, span: number)
	local c = Shapes.bend(span, r)
	item.A.CFrame, item.B.CFrame = Shapes.onArc(base, r, a, 1), Shapes.onArc(base, r, a + span, 1)
	item.Beam.CurveSize0, item.Beam.CurveSize1 = c, c
end
local function straight(item, from: Vector3, to: Vector3)
	item.A.CFrame, item.B.CFrame = CF(from), CF(to)
end

local function hoop(h, base: CFrame, r: number, color: Color3, wide: number, group: number): { any }
	local out = {}
	for i = 0, 2 do
		out[i + 1] = line(h, color, wide, group)
		arc(out[i + 1], base, r, i / 3 * PI2, PI2 / 3)
	end
	return out
end

local function disc(item, base: CFrame, r: number, lift: number)
	put(item, base * CF(0, lift, 0) * Upright, V(THIN, r * 2, r * 2))
end

-- Các nan quạt: mỗi nan là một tam giác cân ghép từ hai nêm
local function fan(h, count: number, color: Color3, alpha: number, group: number): { any }
	local list = {}
	for i = 1, count do
		list[i] = { lay(h, "Wedge", color, alpha, group), lay(h, "Wedge", color, alpha, group) }
	end
	return list
end
local function spread(list, base: CFrame, mid: number, half: number, r: number, lift: number)
	local wide = half * 2 / #list
	local long, w = r * math.cos(wide / 2), r * math.sin(wide / 2) * 2
	for i, pair in list do
		local a = mid - half + (i - 0.5) * wide
		-- tam giác: mũi ở tâm, đáy ở vành
		local cf = base * A(0, -a - math.pi / 2, 0) * CF(0, lift, -long) * A(0, math.pi, 0) * Flat
		put(pair[1], cf * CF(0, long / 2, -w / 4), V(THIN, long, w / 2))
		put(pair[2], cf * CF(0, long / 2, w / 4) * A(0, math.pi, 0), V(THIN, long, w / 2))
	end
end

-- ===== Từng loại hình. Trả về hàm cập nhật(t, k): k = 0..1 tới lúc nổ =====
local Kinds: { [string]: (any, any, CFrame, Color3) -> (number, number) -> () } = {}

local function lift(s): number
	return (if s.Pos.Y > 280 then 0.45 else 1.05) + (s.Layer or 0) * 0.24 -- sân trùm có nền lát cao gần 1 stud
end

function Kinds.circle(h, s, base, tone)
	local still = s.Still
	local back = lay(h, "Cylinder", if still then tone else RED, if still then 0.6 else ALPHA[1], 1)
	disc(back, base, s.Radius, 0)
	hoop(h, base * CF(0, 0.15, 0), s.Radius, if still then tone:Lerp(WHITE, 0.3) else HOT:Lerp(WHITE, 0.25), if still then 0.4 else 0.75, 1)
	if still then
		return function() end
	end
	local front = lay(h, "Cylinder", HOT, ALPHA[2], 2)
	return function(_, k)
		disc(front, base, math.max(0.2, s.Radius * k), 0.07)
	end
end

local function open(h, base: CFrame, r: number, high: boolean)
	disc(lay(h, "Cylinder", SAFE, ALPHA[3], 3), base, r, 0.16)
	hoop(h, base * CF(0, 0.3, 0), r, SAFE:Lerp(WHITE, 0.4), 0.8, 3)
	if high then
		-- cột sáng để thấy ô an toàn từ xa
		local up = line(h, SAFE, r * 1.1, 3)
		up.Beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		straight(up, base.Position, base.Position + V(0, 26, 0))
	end
end

function Kinds.ring(h, s, base)
	disc(lay(h, "Cylinder", RED, ALPHA[1], 1), base, s.Radius, 0)
	hoop(h, base * CF(0, 0.15, 0), s.Radius, HOT:Lerp(WHITE, 0.25), 0.8, 1)
	local front = lay(h, "Cylinder", HOT, ALPHA[2], 2)
	open(h, base, s.Inner, false)
	return function(_, k)
		disc(front, base, s.Inner + (s.Radius - s.Inner) * k, 0.07)
	end
end

function Kinds.arena(h, s, base)
	disc(lay(h, "Cylinder", RED, ALPHA[1], 1), base, s.Radius, 0)
	hoop(h, base * CF(0, 0.15, 0), s.Radius, HOT:Lerp(WHITE, 0.25), 1, 1)
	local front = lay(h, "Cylinder", HOT, ALPHA[2] + 0.12, 2)
	for _, spot in s.Safe do
		open(h, base - base.Position + V(spot.X, base.Y, spot.Z), s.SafeRadius, true)
	end
	return function(_, k)
		disc(front, base, math.max(0.2, s.Radius * k), 0.07)
	end
end

function Kinds.line(h, s, base, tone)
	local count, still = s.Count or 1, s.Still
	local rows = {}
	for i = 1, count do
		rows[i] = {
			Back = lay(h, "Block", if still then tone else RED, if still then 0.66 else ALPHA[1], 1),
			Front = if still then nil else lay(h, "Block", HOT, ALPHA[2], 2),
			-- chiều quay: bóng mờ đi trước
			Lead = if s.Spin and s.Spin ~= 0 then lay(h, "Block", RED, ALPHA[4], 1) else nil,
			L = line(h, if still then tone else HOT:Lerp(WHITE, 0.25), if still then 0.35 else 0.6, 1), R = line(h, if still then tone else HOT:Lerp(WHITE, 0.25), if still then 0.35 else 0.6, 1),
		}
	end
	local set = false
	return function(t, k)
		if set and not s.Spin then
			for _, row in rows do
				if row.Front then
					row.Front.Part.Size = V(math.max(0.2, s.Width * k), THIN, row.Long)
				end
			end
			return
		end
		set = true
		local turn = Hazard.turn(s, t)
		for i, row in rows do
			local a = turn + (i - 1) / count * PI2
			local dir = V(math.cos(a), 0, math.sin(a))
			local from, to = base.Position - (if s.Both then dir * s.Length else V(0, 0, 0)), base.Position + dir * s.Length
			if not s.Spin and s.Pos.Y <= 280 then
				-- áp theo độ dốc của đất hai đầu
				from = V(from.X, Shapes.ground(from.X, from.Z, s.Pos.Y) + lift(s), from.Z)
				to = V(to.X, Shapes.ground(to.X, to.Z, s.Pos.Y) + lift(s), to.Z)
			end
			local long = (to - from).Magnitude
			local cf = CFrame.lookAt(from, to) * CF(0, 0, -long / 2)
			row.Long = long
			put(row.Back, cf, V(s.Width, THIN, long))
			if row.Front then
				put(row.Front, cf * CF(0, 0.07, 0), V(math.max(0.2, s.Width * k), THIN, long))
			end
			if row.Lead then
				put(row.Lead, CF(base.Position) * A(0, -(a + s.Spin * 0.4) - math.pi / 2, 0) * CF(0, -0.05, -s.Length / 2), V(s.Width * 0.8, THIN, s.Length))
				row.Lead.Part.Transparency = if t < s.At then ALPHA[4] - 0.1 else 1
			end
			local side = cf.RightVector * s.Width / 2
			straight(row.L, from + side + V(0, 0.15, 0), to + side + V(0, 0.15, 0))
			straight(row.R, from - side + V(0, 0.15, 0), to - side + V(0, 0.15, 0))
		end
	end
end

function Kinds.cone(h, s, base)
	local count, n = s.Count or 1, math.max(1, math.ceil(s.Angle * 2 / FAN))
	local rows = {}
	local path
	if s.Spin and s.Spin ~= 0 then
		local total = math.abs(s.Spin) * s.Last / 2 + s.Angle
		path = fan(h, math.ceil(total * 2 / FAN), RED, ALPHA[4] - 0.06, 4)
		spread(path, base, Hazard.turn(s, s.At) + s.Spin * s.Last / 2, total, s.Radius, -0.05)
	end
	for i = 1, count do
		rows[i] = {
			Back = fan(h, n, RED, ALPHA[1], 1), Front = fan(h, n, HOT, ALPHA[2], 2),
			L = line(h, HOT:Lerp(WHITE, 0.25), 0.6, 1), R = line(h, HOT:Lerp(WHITE, 0.25), 0.6, 1), Rim = line(h, HOT:Lerp(WHITE, 0.25), 0.6, 1),
		}
	end
	local set = false
	return function(t, k)
		local turn = Hazard.turn(s, t)
		for i, row in rows do
			local a = turn + (i - 1) / count * PI2
			spread(row.Front, base, a, s.Angle, math.max(0.3, s.Radius * k), 0.07)
			if set and not s.Spin then
				continue
			end
			spread(row.Back, base, a, s.Angle, s.Radius, 0)
			local p, up = base.Position + V(0, 0.15, 0), base.UpVector
			local function rim(b: number): Vector3
				local d = V(math.cos(b), 0, math.sin(b))
				return p + (d - up * d:Dot(up)) * s.Radius
			end
			straight(row.L, p, rim(a - s.Angle))
			straight(row.R, p, rim(a + s.Angle))
			-- onArc đếm góc từ -Z, ngược chiều với góc của Hazard
			arc(row.Rim, base * CF(0, 0.15, 0), s.Radius, -a - math.pi / 2 - s.Angle, s.Angle * 2)
		end
		set = true
	end
end

-- Vòng sóng: vòng mảnh co vào tâm để báo nhịp, rồi mào sáng dày lan ra, phải nhảy qua
function Kinds.wave(h, s, base, tone)
	local low = hoop(h, base, 2, tone:Lerp(HOT, 0.5), 2.6, 2)
	local mid = hoop(h, base, 2, tone:Lerp(WHITE, 0.35), 1.7, 2)
	local top = hoop(h, base, 2, WHITE, 0.6, 2)
	for _, item in mid do
		item.Beam.Transparency = NumberSequence.new(0.35)
	end
	local cue = hoop(h, base, 2, WHITE, 0.7, 2)
	return function(t)
		local live, left = t >= s.At, s.At - t
		local r = if live then math.max(1, Hazard.front(s, t)) else 0
		for i, item in cue do
			item.Beam.Enabled = not live and left < 0.9
			if item.Beam.Enabled then
				arc(item, base * CF(0, 0.3, 0), 3 + left * 17, (i - 1) / 3 * PI2, PI2 / 3)
			end
		end
		for j, set in { low, mid, top } do
			for i, item in set do
				item.Beam.Enabled = live
				if live then
					arc(item, base * CF(0, (j - 1) * 0.75 - 0.2, 0), r, (i - 1) / 3 * PI2, PI2 / 3)
				end
			end
		end
	end
end

-- ===== Vòng cập nhật =====
local function release(h)
	for _, item in h.Parts do
		item.Part.CFrame = PARK
		table.insert(parts[item.Form], item.Part)
	end
	for _, item in h.Beams do
		item.Beam.Enabled = false
		table.insert(beams, item)
	end
end

local function step()
	local now = os.clock()
	for i = #Telegraphs.Live, 1, -1 do
		local h = Telegraphs.Live[i]
		local s, t = h.Shape, now - h.Start
		local over = t - Hazard.ends(s)
		if over > FADE or h.Stop then
			release(h)
			Telegraphs.Live[i] = Telegraphs.Live[#Telegraphs.Live]
			Telegraphs.Live[#Telegraphs.Live] = nil
			continue
		end
		local k = math.clamp(t / math.max(0.01, s.At), 0, 1)
		h.Update(t, k)
		-- ngay trước khi nổ loé sáng; nổ rồi thì tắt dần; đang cháy thì phập phồng
		if over > 0 then
			for _, item in h.Parts do
				item.Part.Transparency = item.Alpha + (1 - item.Alpha) * math.min(1, over / FADE)
			end
			for _, item in h.Beams do
				item.Beam.Enabled = false
			end
		elseif t > s.At then
			local beat = math.sin(t * 9) * 0.05
			for _, item in h.Parts do
				if item.Group == 4 then
					item.Part.Transparency = 1 - (1 - item.Alpha) * math.clamp(1 - (t - s.At) / s.Last, 0, 1)
				elseif item.Group ~= 3 then
					item.Part.Transparency = math.min(1, item.Alpha + 0.12 + beat)
				end
			end
		elseif k > 0.86 and not h.Warned then
			h.Warned = true
			for _, item in h.Parts do
				if item.Group == 2 then
					item.Part.Color = HOT:Lerp(WHITE, 0.55)
				end
			end
		end
	end
end

-- Vẽ một hình. color = màu của trùm (dùng cho vũng, vệt cháy, sóng). Trả về nhãn để dừng bằng Telegraphs.stop(boss)
function Telegraphs.draw(shape, color: Color3?, boss: number?)
	local make = Kinds[shape.Kind]
	if not make or not Pixels.near(shape.Pos, 330) then
		return
	end
	local r = math.min(shape.Radius or shape.Width or 8, 20)
	local base = if shape.Pos.Y > 280 or shape.Spin then CF(shape.Pos + V(0, lift(shape), 0)) else Shapes.plane(shape.Pos, r, shape.Pos.Y, lift(shape))
	local h: any = { Shape = shape, Start = os.clock(), Parts = {}, Beams = {}, Boss = boss }
	local function begin()
		h.Update = make(h, shape, base, color or HOT)
		table.insert(Telegraphs.Live, h)
	end
	if shape.Still then
		-- vũng và vệt cháy chỉ hiện từ lúc có thật
		task.delay(shape.At, function()
			if not h.Stop then
				begin()
			end
		end)
		table.insert(Telegraphs.Waiting, h)
	else
		begin()
	end
end

Telegraphs.Waiting = {} :: { any }
function Telegraphs.stop(boss: number)
	for _, list in { Telegraphs.Live, Telegraphs.Waiting } do
		for _, h in list do
			if h.Boss == boss then
				h.Stop = true
			end
		end
	end
	table.clear(Telegraphs.Waiting)
end

RunService.RenderStepped:Connect(step)

return Telegraphs
