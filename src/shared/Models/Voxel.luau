--!native
--!optimize 2
--[[
	Biến các khối tròn/nghiêng thành pixel 3D (voxel).
	1. Quét mọi khối vào lưới ô vuông cạnh px, mỗi ô lấy màu của khối nằm ngoài cùng tại đó.
	2. Tô sáng tối theo tầng như pixel art.
	Bản giao diện thường (Look.Pixel = false) không biến khối tròn, khối nghiêng thành ô vuông: chúng là Ball, Cylinder, Wedge và hộp xoay thật,
	còn nét vẽ theo ô thì các bậc thang ở viền được lấp bằng nêm (ramps) thành đường xiên thẳng.
	3. Gộp các ô cùng màu thành hộp lớn: ô nằm trong lòng mô hình không ai thấy nên hộp được phép đi xuyên qua.
]]
local Look = require(script.Parent.Parent.Look)

local Voxel = {}
local SMOOTH = not Look.Pixel

local floor, abs, sqrt, min, max = math.floor, math.abs, math.sqrt, math.min, math.max
local WHITE, SHADE = Color3.new(1, 1, 1), Color3.fromRGB(34, 20, 62)
local GRID = 512 -- số ô tối đa mỗi trục khi mã hoá toạ độ
local HALF = GRID // 2

local PLAIN = Enum.Material.SmoothPlastic
-- Chỉ giữ chất liệu phát sáng, kim loại và kính; còn lại phẳng màu để ra nét pixel
local KEEP = { [Enum.Material.Neon] = true, [Enum.Material.Metal] = true, [Enum.Material.Glass] = true }

-- Decal: vẽ lên lớp ngoài cùng ở mặt trước (mắt, mũi, miệng) thay vì thêm khối
export type Spec = { Size: Vector3, CF: CFrame, Color: Color3, Shape: string?, Material: Enum.Material?, Transparency: number?, Joint: string?, Flat: boolean?, Decal: boolean?, Slope: string? }
export type Box = { Size: Vector3, Pos: Vector3, Color: Color3, Material: Enum.Material, Transparency: number, Joint: string, Shape: string?, Rot: CFrame? }

-- Độ sâu của điểm so với mặt khối (dương = bên trong)
local function depth(shape: string, x: number, y: number, z: number, hx: number, hy: number, hz: number): number
	if shape == "Sphere" then
		return (1 - sqrt((x / hx) ^ 2 + (y / hy) ^ 2 + (z / hz) ^ 2)) * min(hx, hy, hz)
	elseif shape == "Cylinder" then
		return min(hx - abs(x), hy - sqrt(y * y + z * z))
	end
	local d = min(hx - abs(x), hy - abs(y), hz - abs(z))
	if shape == "Wedge" then
		d = min(d, (z / hz - y / hy) * 0.5 * min(hy, hz) + 0.001)
	end
	return d
end

function Voxel.material(material: Enum.Material?): Enum.Material
	return if material and KEEP[material] then material else PLAIN
end

-- Gộp ô thành hộp. solid = đục (được đi xuyên ô kín bên trong)
local function merge(cells: { [number]: number }, solid: boolean, emit: (number, number, number, number, number, number, number) -> ())
	local G2 = GRID * GRID
	local exposed, order = {}, {}
	for key in cells do
		if not (solid and cells[key + 1] and cells[key - 1] and cells[key + GRID] and cells[key - GRID] and cells[key + G2] and cells[key - G2]) then
			exposed[key] = true
			table.insert(order, key)
		end
	end
	table.sort(order)
	local done = {}
	local step = { 1, GRID, G2 }
	local AXES = { { 1, 2, 3 }, { 2, 3, 1 }, { 3, 1, 2 } }
	for _, start in order do
		if done[start] then
			continue
		end
		local class = cells[start]
		local bestLo, bestHi, bestGain = nil, nil, 0
		for _, axes in AXES do
			local lo, hi = { 0, 0, 0 }, { 0, 0, 0 }
			local function slab(axis: number, at: number): boolean
				local u, v = axis % 3 + 1, (axis + 1) % 3 + 1
				local base = start + at * step[axis]
				for i = lo[u], hi[u] do
					for j = lo[v], hi[v] do
						local key = base + i * step[u] + j * step[v]
						local c = cells[key]
						if not c then
							return false
						elseif solid then
							if exposed[key] and c ~= class then
								return false
							end
						elseif c ~= class or done[key] then
							return false
						end
					end
				end
				return true
			end
			for _, axis in axes do
				while slab(axis, hi[axis] + 1) do
					hi[axis] += 1
				end
				while slab(axis, lo[axis] - 1) do
					lo[axis] -= 1
				end
			end
			local gain = 0
			for i = lo[1], hi[1] do
				for j = lo[2], hi[2] do
					for k = lo[3], hi[3] do
						local key = start + i + j * GRID + k * G2
						if exposed[key] and not done[key] then
							gain += 1
						end
					end
				end
			end
			if gain > bestGain then
				bestLo, bestHi, bestGain = lo, hi, gain
			end
		end
		local lo, hi = bestLo :: any, bestHi :: any
		for i = lo[1], hi[1] do
			for j = lo[2], hi[2] do
				for k = lo[3], hi[3] do
					done[start + i + j * GRID + k * G2] = true
				end
			end
		end
		local x, y, z = start % GRID, start // GRID % GRID, start // G2
		emit(x + lo[1] - HALF, y + lo[2] - HALF, z + lo[3] - HALF, hi[1] - lo[1] + 1, hi[2] - lo[2] + 1, hi[3] - lo[3] + 1, class)
	end
end

-- Lấp bậc thang của lưới ô bằng nêm: chỗ trống có sàn bên dưới và vách bên cạnh, sàn và vách đều ngắn (tối đa REACH ô) thì là một bậc.
-- emit(tâm, cỡ, hướng ra khỏi sàn, hướng vào vách, lớp màu), đơn vị ô
local REACH = 3
-- slope[ô] = "any": vuốt theo mọi hướng. "xy" hoặc "zy": ô thuộc một bức vẽ phẳng, chỉ những ô này mới được vuốt viền, và chỉ trong mặt phẳng của bức vẽ
local function ramps(cells: { [number]: number }, slope: { [number]: string }, emit: (Vector3, Vector3, Vector3, Vector3, number) -> ())
	local step = { 1, GRID, GRID * GRID }
	local unit = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
	local order = {}
	for key in slope do
		if cells[key] then
			table.insert(order, key)
		end
	end
	table.sort(order)
	-- hai trục của mặt phẳng, trục chạy dọc
	for _, plane in { { 1, 2, 3, "xy" }, { 3, 2, 1, "zy" }, { 1, 3, 2, "xz" } } :: { any } do
		local u: number, v: number, along: number, face: string = plane[1], plane[2], plane[3], plane[4]
		for _, su in { -1, 1 } do
			for _, sv in { -1, 1 } do
				local du, dv, da = step[u] * su, step[v] * sv, step[along]
				-- ô trống at: sàn ở at - dv, vách ở at + du
				local function bend(at: number): (number, number, number)
					local floorClass = cells[at - dv]
					if cells[at] or not floorClass or not (slope[at - dv] == face or slope[at - dv] == "any") or not (slope[at + du] == face or slope[at + du] == "any") or not cells[at + du] then
						return 0, 0, 0
					end
					local n = 1
					while n <= REACH and cells[at - du * n - dv] and not cells[at - du * n] do
						n += 1
					end
					local m = 1
					while m <= REACH and cells[at + dv * m + du] and not cells[at + dv * m] do
						m += 1
					end
					-- quá dài là mặt phẳng thật, gặp ô đặc ở đầu kia là cái rãnh
					if n > REACH or m > REACH or cells[at - du * n] or cells[at + dv * m] or n > 1 and m > 1 and n ~= m then
						return 0, 0, 0
					end
					return n, m, floorClass
				end
				for _, key in order do
					local at = key + dv
					local n, m, class = bend(at)
					if n > 0 then
						local n0, m0, c0 = bend(at - da)
						if n0 ~= n or m0 ~= m or c0 ~= class then -- đầu dãy
							local long = 1
							while true do
								local n1, m1, c1 = bend(at + da * long)
								if n1 ~= n or m1 ~= m or c1 ~= class then
									break
								end
								long += 1
							end
							local x, y, z = at % GRID - HALF, at // GRID % GRID - HALF, at // (GRID * GRID) - HALF
							local base = Vector3.new(x + 0.5, y + 0.5, z + 0.5)
							local center = base - unit[u] * (su * (n - 1) / 2) + unit[v] * (sv * (m - 1) / 2) + unit[along] * ((long - 1) / 2)
							emit(center, Vector3.new(long, m, n), unit[v] * sv, unit[u] * su, class)
						end
					end
				end
			end
		end
	end
end

-- Đặt hình thật cho một Part: cầu dẹt dùng SpecialMesh vì Ball luôn tròn đều
function Voxel.form(part: Part, shape: string?)
	local size = part.Size
	if shape == "Sphere" or shape == "Ball" then
		local long, short = max(size.X, size.Y, size.Z), min(size.X, size.Y, size.Z)
		if long - short < long * 0.02 then
			part.Shape = Enum.PartType.Ball
		else
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
	elseif shape == "Cylinder" then
		local d = min(size.Y, size.Z)
		part.Size = Vector3.new(size.X, d, d)
		part.Shape = Enum.PartType.Cylinder
	elseif shape == "Wedge" then
		part.Shape = Enum.PartType.Wedge
	end
end

-- Hộp có nằm thẳng theo trục không (xoay bội số 90 độ vẫn tính là thẳng)
local function upright(cf: CFrame): boolean
	local x, y = cf.RightVector, cf.UpVector
	return max(abs(x.X), abs(x.Y), abs(x.Z)) > 0.9995 and max(abs(y.X), abs(y.Y), abs(y.Z)) > 0.9995
end

-- tint(màu, y) cho phép đổi màu theo chiều cao (pet cầu vồng)
function Voxel.bake(specs: { Spec }, px: number, tint: ((Color3, number, Color3) -> Color3)?): { Box }
	local G2 = GRID * GRID
	local layers, names = {}, {}
	local classes, classOf = {}, {}
	local decals = {}
	local real: { Box } = {} -- khối tròn, nghiêng giữ nguyên hình (bản thường)

	local function classId(color: Color3, material: Enum.Material): number
		local key = color:ToHex() .. material.Name
		local id = classOf[key]
		if not id then
			id = #classes + 1
			classes[id] = { Color = color, Material = material }
			classOf[key] = id
		end
		return id
	end
	local function layerOf(joint: string, tr: number)
		local name = joint .. (if tr > 0 then "|" .. tr else "")
		local layer = layers[name]
		if not layer then
			layer = { Cells = {}, Depth = {}, Slope = {}, Joint = joint, Tr = tr }
			layers[name] = layer
			table.insert(names, name)
		end
		return layer
	end

	for _, spec in specs do
		if spec.Decal then
			table.insert(decals, spec)
			continue
		end
		if SMOOTH and (spec.Shape and spec.Shape ~= "Block" or not upright(spec.CF)) then
			local s, tr = spec.Size, spec.Transparency or 0
			table.insert(real, {
				Size = Vector3.new(max(s.X, 0.05), max(s.Y, 0.05), max(s.Z, 0.05)), Pos = spec.CF.Position, Rot = spec.CF.Rotation, Shape = spec.Shape,
				Color = if tint then tint(spec.Color, spec.CF.Y, spec.Color) else spec.Color, Material = Voxel.material(spec.Material), Transparency = if tr > 0.05 then tr else 0, Joint = spec.Joint or "",
			})
			continue
		end
		local tr = spec.Transparency or 0
		tr = if tr > 0.05 then tr else 0
		local layer = layerOf(spec.Joint or "", tr)
		local shape, material = spec.Shape or "Block", Voxel.material(spec.Material)
		local size = spec.Size
		if shape == "Cylinder" then
			local d = min(size.Y, size.Z)
			size = Vector3.new(size.X, d, d)
		end
		local hx, hy, hz = max(size.X, px) / 2, max(size.Y, px) / 2, max(size.Z, px) / 2
		local cx, cy, cz, r00, r01, r02, r10, r11, r12, r20, r21, r22 = spec.CF:GetComponents()
		local ex = abs(r00) * hx + abs(r01) * hy + abs(r02) * hz
		local ey = abs(r10) * hx + abs(r11) * hy + abs(r12) * hz
		local ez = abs(r20) * hx + abs(r21) * hy + abs(r22) * hz
		-- ba tông màu: tối ở chân, thường, sáng ở đỉnh
		local banded = not SMOOTH and material ~= Enum.Material.Neon and tr == 0 and not spec.Flat and ey * 2 >= px * 3.5
		local tones = {}
		local function class(y: number): number
			local t = (y - cy + ey) / (2 * ey)
			local tone = if not banded then 2 elseif t < 0.26 then 1 elseif t > 0.8 then 3 else 2
			local color = if tone == 1 then spec.Color:Lerp(SHADE, 0.2) elseif tone == 3 then spec.Color:Lerp(WHITE, 0.14) else spec.Color
			if tint then
				return classId(tint(color, y, spec.Color), material)
			elseif not tones[tone] then
				tones[tone] = classId(color, material)
			end
			return tones[tone]
		end
		local cells, depths, slopes = layer.Cells, layer.Depth, layer.Slope
		local hit = false
		local function put(i: number, j: number, k: number, d: number)
			local key = (i + HALF) + (j + HALF) * GRID + (k + HALF) * G2
			local old = depths[key]
			if not old or d <= old + 0.001 then
				depths[key] = d
				cells[key] = class((j + 0.5) * px)
				slopes[key] = spec.Slope
			end
			hit = true
		end
		for i = floor((cx - ex) / px), floor((cx + ex) / px) do
			local dx = (i + 0.5) * px - cx
			for j = floor((cy - ey) / px), floor((cy + ey) / px) do
				local dy = (j + 0.5) * px - cy
				for k = floor((cz - ez) / px), floor((cz + ez) / px) do
					local dz = (k + 0.5) * px - cz
					local d = depth(shape, r00 * dx + r10 * dy + r20 * dz, r01 * dx + r11 * dy + r21 * dz, r02 * dx + r12 * dy + r22 * dz, hx, hy, hz)
					if d > -0.0005 then
						put(i, j, k, d)
					end
				end
			end
		end
		if not hit then -- chi tiết nhỏ hơn một ô vẫn phải hiện
			local j, k = floor(cy / px), floor(cz / px)
			put(floor(cx / px), j, k, 0)
			if abs(cx) < px * 0.3 then
				put(floor(-cx / px - 0.001), j, k, 0)
			end
		end
	end

	-- mặt trước (phía -Z) của các khối thật tại (x, y); nil = không có khối nào ở đó
	local function front(x: number, y: number): number?
		local best: number? = nil
		for _, box in real do
			if box.Transparency > 0.8 then
				continue
			end
			local cf = (box.Rot :: CFrame) + box.Pos
			local h = box.Size / 2
			local o, dir = cf:PointToObjectSpace(Vector3.new(x, y, -1000)), cf:VectorToObjectSpace(Vector3.zAxis)
			local t: number? = nil
			if box.Shape == "Sphere" then
				local a, b = o / h, dir / h
				local aa, bb, cc = b:Dot(b), a:Dot(b), a:Dot(a) - 1
				local disc = bb * bb - aa * cc
				t = if disc >= 0 then (-bb - sqrt(disc)) / aa else nil
			else
				local lo, hi = -math.huge, math.huge
				for _, axis in { { o.X, dir.X, h.X }, { o.Y, dir.Y, h.Y }, { o.Z, dir.Z, h.Z } } do
					if abs(axis[2]) < 1e-6 then
						if abs(axis[1]) > axis[3] then
							hi = -math.huge
						end
					else
						local p, q = (-axis[3] - axis[1]) / axis[2], (axis[3] - axis[1]) / axis[2]
						lo, hi = max(lo, min(p, q)), min(hi, max(p, q))
					end
				end
				t = if lo <= hi then lo else nil
			end
			if t and (not best or t - 1000 < best) then
				best = t - 1000
			end
		end
		return best
	end

	for _, spec in decals do
		if SMOOTH then
			local p, s = spec.CF.Position, spec.Size
			local z = front(p.X, p.Y)
			local cellZ: number? = nil
			for _, name in names do
				if layers[name].Tr == 0 then
					for k = floor(p.Z / px) - 4, floor(p.Z / px) + 5 do
						if layers[name].Cells[floor(p.X / px) + HALF + (floor(p.Y / px) + HALF) * GRID + (k + HALF) * G2] then
							cellZ = min(cellZ or math.huge, k * px)
							break
						end
					end
				end
			end
			if z and (not cellZ or z < cellZ) then
				-- dán miếng mỏng nằm sát mặt cong: đo độ nghiêng ở hai mép
				local a, b = front(p.X, p.Y - s.Y * 0.4), front(p.X, p.Y + s.Y * 0.4)
				local l, r = front(p.X - s.X * 0.4, p.Y), front(p.X + s.X * 0.4, p.Y)
				local tilt = if a and b then math.atan2(b - a, s.Y * 0.8) else 0
				local yaw = if l and r then -math.atan2(r - l, s.X * 0.8) else 0
				local thick = max(px * 0.4, 0.04)
				table.insert(real, {
					Size = Vector3.new(s.X, s.Y, thick), Pos = Vector3.new(p.X, p.Y, z), Rot = CFrame.Angles(tilt, yaw, 0), Shape = nil,
					Color = spec.Color, Material = Voxel.material(spec.Material), Transparency = 0, Joint = spec.Joint or "",
				})
				continue
			end
		end
		local id = classId(spec.Color, Voxel.material(spec.Material))
		local own = layerOf(spec.Joint or "", 0)
		local p, hx, hy = spec.CF.Position, spec.Size.X / 2, spec.Size.Y / 2
		local near, far = floor(p.Z / px) - 4, floor(p.Z / px) + 5
		local function paint(i: number, j: number)
			local at = (i + HALF) + (j + HALF) * GRID
			for k = near, far do
				local key = at + (k + HALF) * G2
				for _, name in names do
					local layer = layers[name]
					if layer.Cells[key] then
						if layer ~= own then
							layer.Cells[key] = nil
						end
						own.Cells[key] = id
						return
					end
				end
			end
			own.Cells[at + (floor(p.Z / px) + HALF) * G2] = id
		end
		local any = false
		for i = floor((p.X - hx) / px), floor((p.X + hx) / px) do
			for j = floor((p.Y - hy) / px), floor((p.Y + hy) / px) do
				if abs((i + 0.5) * px - p.X) <= hx + 1e-4 and abs((j + 0.5) * px - p.Y) <= hy + 1e-4 then
					paint(i, j)
					any = true
				end
			end
		end
		if not any then
			paint(floor(p.X / px), floor(p.Y / px))
		end
	end

	local boxes = {}
	for _, name in names do
		local layer = layers[name]
		merge(layer.Cells, layer.Tr == 0, function(x, y, z, w, h, d, class)
			table.insert(boxes, {
				Size = Vector3.new(w, h, d) * px,
				Pos = Vector3.new(x + w / 2, y + h / 2, z + d / 2) * px,
				Color = classes[class].Color,
				Material = classes[class].Material,
				Transparency = layer.Tr,
				Joint = layer.Joint,
			})
		end)
		if SMOOTH and layer.Tr == 0 then
			ramps(layer.Cells, layer.Slope, function(center, size, up, wall, class)
				table.insert(boxes, {
					Size = size * px, Pos = center * px, Rot = CFrame.fromMatrix(Vector3.zero, up:Cross(wall), up, wall), Shape = "Wedge",
					Color = classes[class].Color, Material = classes[class].Material, Transparency = 0, Joint = layer.Joint,
				})
			end)
		end
	end
	table.move(real, 1, #real, #boxes + 1, boxes)
	return boxes
end

return Voxel
