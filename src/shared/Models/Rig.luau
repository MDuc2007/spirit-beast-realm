-- Dựng model từ khối cơ bản, tất cả hàn vào một Root duy nhất.
-- add/pair chỉ ghi lại bản vẽ; build() biến bản vẽ thành pixel 3D rồi tạo Part.
local Voxel = require(script.Parent.Voxel)

local Rig = {}
Rig.__index = Rig

local cache = {} -- [khoá] = danh sách hộp đã gộp, dùng lại cho mọi bản sao cùng loại

function Rig.new(name: string, scale: number?)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	return setmetatable({ Model = model, Root = root, Scale = scale or 1, Joints = {}, Specs = {}, Pivots = {} } :: any, Rig)
end

-- spec: { Size, CF, Color, Shape = "Block"|"Sphere"|"Cylinder"|"Wedge", Material, Transparency, Joint, Pivot, Flat }
-- Joint: đặt tên để animation có thể xoay nhóm khối quanh Pivot. Flat: không tô sáng tối.
function Rig:add(spec)
	if not spec.CF then
		spec.CF = CFrame.new()
	end
	if spec.Joint and not self.Pivots[spec.Joint] then
		self.Pivots[spec.Joint] = spec.Pivot or spec.CF.Position
	end
	table.insert(self.Specs, spec)
end

-- Thêm cặp đối xứng trái/phải qua trục X. Joint nhận hậu tố L/R.
function Rig:pair(spec)
	for _, side in { -1, 1 } do
		local copy = table.clone(spec)
		local p = spec.CF.Position
		local rx, ry, rz = spec.CF:ToEulerAnglesXYZ()
		copy.CF = CFrame.new(p.X * side, p.Y, p.Z) * CFrame.Angles(rx, ry * side, rz * side)
		if spec.Joint then
			copy.Joint = spec.Joint .. (if side < 0 then "L" else "R")
			if spec.Pivot then
				copy.Pivot = Vector3.new(spec.Pivot.X * side, spec.Pivot.Y, spec.Pivot.Z)
			end
		end
		self:add(copy)
	end
end

-- Các khớp chồng lên nhau được phóng rất nhẹ (khác nhau 0.7%) để hai mặt trùng nhau không nhấp nháy
local function separate(boxes)
	local groups, names = {}, {}
	for _, box in boxes do
		if box.Joint ~= "" then
			local g = groups[box.Joint]
			if not g then
				g = { Min = box.Pos, Max = box.Pos, List = {} }
				groups[box.Joint] = g
				table.insert(names, box.Joint)
			end
			g.Min, g.Max = g.Min:Min(box.Pos - box.Size / 2), g.Max:Max(box.Pos + box.Size / 2)
			table.insert(g.List, box)
		end
	end
	table.sort(names)
	for i, name in names do
		local g = groups[name]
		local center, k = (g.Min + g.Max) / 2, 1 + (i - 1) % 5 * 0.007 + 0.007
		for _, box in g.List do
			box.Pos = center + (box.Pos - center) * k
			box.Size *= k
		end
	end
end

-- Khối vô hình làm trục cho một khớp: xoay khớp chỉ phải đổi một mối hàn, dù khớp có bao nhiêu khối
local function hinge(self, name: string, pivot: CFrame): BasePart
	local part = Instance.new("Part")
	part.Name = "Hinge"
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.CFrame = self.Root.CFrame * pivot
	local weld = Instance.new("Weld")
	weld.Part0 = self.Root
	weld.Part1 = part
	weld.C0 = pivot
	weld.Parent = part
	part.Parent = self.Model
	self.Joints[name].Hinge, self.Joints[name].Weld = part, weld
	return part
end

-- px: cạnh một pixel (chưa nhân Scale). key: tên để dùng lại kết quả.
-- hinged: mỗi khớp có một khối trục riêng (quái, pet cử động liên tục). Trang phục nhân vật cũng dùng: Motion đung đưa vải qua khối trục.
function Rig:build(px: number, key: string?, tint, hinged: boolean?)
	local boxes = key and cache[key]
	if not boxes then
		boxes = Voxel.bake(self.Specs, px, tint)
		separate(boxes)
		if key then
			cache[key] = boxes
		end
	end
	local s = self.Scale
	for name, pivot in self.Pivots do
		self.Joints[name] = { Pivot = CFrame.new(pivot * s), Welds = {}, Hinge = nil :: BasePart?, Weld = nil :: Weld? }
	end
	for _, box in boxes do
		local part = Instance.new("Part")
		part.Name = if box.Joint ~= "" then box.Joint else "P"
		part.Size = box.Size * s
		part.Color = box.Color
		part.Material = box.Material
		part.Transparency = box.Transparency
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = box.Material ~= Enum.Material.Neon and box.Transparency == 0
		if box.Shape then
			Voxel.form(part, box.Shape)
		end
		local cf = CFrame.new(box.Pos * s) * (box.Rot or CFrame.identity)
		part.CFrame = self.Root.CFrame * cf
		local joint = box.Joint ~= "" and self.Joints[box.Joint]
		local base = if joint and hinged then joint.Hinge or hinge(self, box.Joint, joint.Pivot) else nil
		local weld = Instance.new("Weld")
		weld.Part0 = base or self.Root
		weld.Part1 = part
		weld.C0 = if base then joint.Pivot:Inverse() * cf else cf
		weld.Parent = part
		part.Parent = self.Model
		if joint then
			table.insert(joint.Welds, { Weld = weld, Local = joint.Pivot:Inverse() * cf })
		end
	end
	return self
end

function Rig:pose(name: string, rotation: CFrame)
	local joint = self.Joints[name]
	if joint and joint.Weld then
		joint.Weld.C0 = joint.Pivot * rotation
	elseif joint then
		for _, item in joint.Welds do
			item.Weld.C0 = joint.Pivot * rotation * item.Local
		end
	end
end

return Rig
