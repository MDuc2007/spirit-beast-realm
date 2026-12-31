-- Tiện ích dựng khối tĩnh cho thế giới. Bản thường dùng khối tròn, trụ, nêm thật; bản pixel ghép hình tròn từ hộp vuông.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Voxel = require(ReplicatedStorage.Shared.Models.Voxel)
local Look = require(ReplicatedStorage.Shared.Look)

local Build = {}
local V = Vector3.new

local rad = math.rad
local FONT = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)

-- Vân của vài chất liệu làm màu tối đi: bù sáng trước khi tô
local M = Enum.Material
local LIFT: { [Enum.Material]: number } = {
	[M.Grass] = 0.05, [M.LeafyGrass] = 0.1, [M.Ground] = 0.06, [M.Rock] = 0.1, [M.Slate] = 0.1, [M.Basalt] = 0.12, [M.Cobblestone] = 0.08,
	[M.Wood] = 0.05, [M.WoodPlanks] = 0.05, [M.Brick] = 0.06, [M.ClayRoofTiles] = 0.06, [M.Sandstone] = 0.04, [M.Limestone] = 0.05,
}
function Build.tint(color: Color3, material: Enum.Material?): Color3
	local lift = material and LIFT[material]
	return if lift then color:Lerp(Color3.new(1, 1, 1), lift) else color
end

-- Không ghi chất liệu thì đoán theo màu: nâu = gỗ, xám = đá, vàng cát = sa thạch, lục = cỏ, trắng tinh = tuyết
function Build.guess(color: Color3, size: Vector3): Enum.Material
	local h, s, v = color:ToHSV()
	h *= 360
	if s < 0.04 and v > 0.96 then
		return M.Snow
	elseif s < 0.2 and v > 0.3 and v < 0.75 then
		return M.Slate
	elseif h > 27 and h < 50 and s > 0.28 and s < 0.62 and v >= 0.86 then
		return M.Sandstone
	elseif h > 10 and h < 42 and s > 0.24 and s < 0.72 and v > 0.24 and v < 0.86 then
		local second = size.X + size.Y + size.Z - math.max(size.X, size.Y, size.Z) - math.min(size.X, size.Y, size.Z)
		return if second > 3 then M.WoodPlanks else M.Wood
	elseif h > 70 and h < 150 and s > 0.3 and v < 0.86 then
		return M.Grass
	end
	return M.SmoothPlastic
end

-- Khối tròn được thay bằng vài hộp xếp bậc; kết quả dùng lại theo hình dạng và tỉ lệ
local stepped = {}
local function boxesOf(shape: string, size: Vector3)
	-- đường kính chia khoảng 5 ô: đủ tròn mà ít khối
	local round = if shape == "Cylinder" then math.min(size.Y, size.Z) else math.min(size.X, size.Y, size.Z)
	local steps = if shape == "Wedge" then 4 elseif round < 1.6 then 1 elseif round < 5 then 3 elseif round < 16 then 5 elseif round < 40 then 7 else 11
	local key = shape .. steps
	local list = stepped[key]
	if not list then
		list = {}
		if steps == 1 then
			table.insert(list, { Vector3.one, Vector3.zero })
		elseif shape == "Wedge" then
			-- bậc thang: cao dần về +Z
			for i = 1, steps do
				table.insert(list, { V(1, 1 / steps, 1 - (i - 1) / steps), V(0, (i - 0.5) / steps - 0.5, (i - 1) / steps / 2) })
			end
		else
			local long = if shape == "Cylinder" then 1 else steps
			local shift = V(if long % 2 == 1 then 0.5 else 0, 0.5, 0.5)
			for _, box in Voxel.bake({ { Size = V(long, steps, steps), CF = CFrame.new(shift), Color = Color3.new(), Shape = if shape == "Ball" then "Sphere" else shape, Flat = true } }, 1) do
				local n = V(long, steps, steps)
				table.insert(list, { box.Size / n, (box.Pos - shift) / n })
			end
		end
		table.sort(list, function(p, q)
			return p[1].X * p[1].Y * p[1].Z > q[1].X * q[1].Y * q[1].Z
		end)
		stepped[key] = list
	end
	return list
end

local function make(parent: Instance, size: Vector3, cf: CFrame, color: Color3, opts): Part
	local part = Instance.new("Part")
	part.Name = opts.Name or "Part"
	part.Anchored = true
	part.Size = size
	part.CFrame = cf
	local material: Enum.Material = opts.Material or Build.guess(color, size)
	part.Color = Build.tint(color, material)
	part.Material = material
	part.Transparency = opts.Transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = opts.Collide ~= false
	part.CanQuery = part.CanCollide
	part.CanTouch = false
	-- khối nhỏ không đổ bóng cho nhẹ máy
	part.CastShadow = opts.Shadow ~= false and math.max(size.X, size.Y, size.Z) > 2.4
	part.Parent = parent
	return part
end

-- opts: Shape ("Ball"|"Cylinder"|"Wedge"), Material, Transparency, Collide, Shadow, Name
-- parent có thể là bản nháp của Build.voxel: khi đó chỉ ghi lại, chưa tạo Part.
function Build.part(parent: any, size: Vector3, cf: CFrame, color: Color3, opts): any
	opts = opts or {}
	if type(parent) == "table" then
		local spec = {
			Size = size, CF = cf, Color = color, Material = opts.Material, Transparency = opts.Transparency,
			Flat = opts.Flat, Shape = if opts.Shape == "Ball" then "Sphere" else opts.Shape, Joint = if opts.Collide == false then "soft" else "solid",
		}
		table.insert(parent.Specs, spec)
		return spec
	end
	if not opts.Shape then
		return make(parent, size, cf, color, opts)
	end
	if not Look.Pixel then
		local part = make(parent, size, cf, color, opts)
		Voxel.form(part, opts.Shape)
		return part
	end
	-- phần tử lớn nhất được trả về để gắn đèn, nhãn...
	local first
	for i, box in boxesOf(opts.Shape, size) do
		local tone = if box[2].Y > 0.3 then color:Lerp(Color3.new(1, 1, 1), 0.1) elseif box[2].Y < -0.3 then color:Lerp(Color3.new(), 0.12) else color
		local part = make(parent, size * box[1], cf * CFrame.new(size * box[2]), if opts.Material == Enum.Material.Neon then color else tone, opts)
		if i == 1 then
			first = part
		end
	end
	return first
end

-- Trụ đứng: cf là tâm trụ
function Build.pillar(parent: any, radius: number, height: number, cf: CFrame, color: Color3, opts)
	opts = opts or {}
	opts.Shape = "Cylinder"
	return Build.part(parent, V(height, radius * 2, radius * 2), cf * CFrame.Angles(0, 0, rad(90)), color, opts)
end

--[[
	Dựng một vật trang trí liền khối bằng pixel cạnh px. draw(draft) vẽ quanh gốc toạ độ bằng Build.part / Build.pillar.
	key: dùng lại kết quả cho các bản sao; mỗi bản sao có thể khác tỉ lệ.
]]
local baked = {}
function Build.voxel(parent: Instance, name: string, cf: CFrame, scale: number, px: number, key: string, draw: (any) -> ())
	local entry: any = baked[key]
	if not entry then
		local draft = { Specs = {}, Lights = {} }
		draw(draft)
		entry = { Boxes = Voxel.bake(draft.Specs :: any, px), Lights = draft.Lights }
		-- máy gộp pixel chỉ giữ màu: tìm lại chất liệu theo màu gần nhất đã vẽ
		for _, b in entry.Boxes do
			if b.Material == M.SmoothPlastic then
				local best = math.huge
				for _, spec in draft.Specs :: any do
					local c: Color3 = spec.Color
					local d = (c.R - b.Color.R) ^ 2 + (c.G - b.Color.G) ^ 2 + (c.B - b.Color.B) ^ 2
					if d < best and spec.Material ~= M.Neon then
						best, b.Material = d, spec.Material or Build.guess(c, spec.Size)
					end
				end
			end
		end
		baked[key] = entry
	end
	local model = Build.model(parent, name)
	for _, box in entry.Boxes do
		local part = make(model, box.Size * scale, cf * CFrame.new(box.Pos * scale) * (box.Rot or CFrame.identity), box.Color, {
			Material = box.Material, Transparency = box.Transparency, Collide = box.Joint == "solid",
			Shadow = box.Material ~= Enum.Material.Neon,
		})
		if box.Shape then
			Voxel.form(part, box.Shape)
		end
	end
	for _, light in entry.Lights do
		local anchor = make(model, V(1, 1, 1), cf * CFrame.new(light[1] * scale), light[2], { Transparency = 1, Collide = false, Shadow = false })
		Build.light(anchor, light[2], light[3], light[4])
	end
	return model
end

function Build.model(parent: any, name: string): any
	if type(parent) == "table" then
		return parent
	end
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

-- night: đèn đường, máy khách tự bật khi trời tối
function Build.light(parent: any, color: Color3, range: number, brightness: number?, night: boolean?): any
	if type(parent) == "table" then
		return nil
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness or 1.5
	if night then
		light:AddTag("NightLight")
	end
	light.Parent = parent
	return light
end

-- Người bán, trứng, pet đứng yên: máy chủ chỉ đánh dấu chỗ, máy người chơi vẽ khi tới gần (Controllers/Figures).
-- kind: "hero" | "egg" | "pet" | "gear"; id: mã nhân vật, trứng, pet hoặc bộ trang bị
function Build.figure(anchor: BasePart, kind: string, id: string, at: CFrame, scale: number?)
	anchor:SetAttribute("Figure", kind)
	anchor:SetAttribute("FigureId", id)
	anchor:SetAttribute("FigureAt", at)
	anchor:SetAttribute("FigureScale", scale or 1)
	anchor:AddTag("Figure")
end

-- Hình vẽ (UI/Icons) đặt trên biển trong thế giới: máy chủ chỉ đánh dấu, máy người chơi vẽ (UI/Glyphs)
function Build.icon(parent: Instance, id: string, position: UDim2, size: UDim2)
	local frame = Instance.new("Frame")
	frame.Name = "Icon"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = position
	frame.Size = size
	frame:SetAttribute("Icon", id)
	frame:AddTag("Icon2D")
	local fit = Instance.new("UIAspectRatioConstraint")
	fit.Parent = frame
	frame.Parent = parent
	return frame
end

-- Chữ trên biển không dùng emoji (phông Roblox thiếu nhiều hình). icon: mã hình đặt trước dòng phụ
function Build.label(parent: Instance, title: string, sub: string?, color: Color3, offset: number, distance: number?, icon: string?)
	-- màu tối (dung nham, bóng đêm) khó đọc trên trời đêm: kéo về phía trắng
	local bright = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	if bright < 0.55 then
		color = color:Lerp(Color3.new(1, 1, 1), math.clamp((0.55 - bright) * 1.2, 0, 0.55))
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(14, 3.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, offset, 0)
	gui.MaxDistance = distance or 140
	gui.LightInfluence = 0
	local function line(text, y, h, c)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, y)
		label.Size = UDim2.fromScale(1, h)
		label.FontFace = FONT
		label.TextScaled = true
		label.TextColor3 = c
		label.Text = text
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2.5
		stroke.Color = Color3.fromRGB(24, 18, 48)
		stroke.Parent = label
		label.Parent = gui
	end
	line(title, 0, if sub then 0.6 else 1, color)
	if sub then
		line(sub, 0.6, 0.4, Color3.new(1, 1, 1))
		if icon then
			-- chữ canh giữa, cao 1.44 stud, mỗi chữ rộng chừng 0.7 stud trên khung rộng 14
			Build.icon(gui, icon, UDim2.fromScale(0.5 - math.min(0.44, #sub * 0.0265 + 0.055), 0.8), UDim2.fromScale(0.2, 0.42))
		end
	end
	gui.Parent = parent
	return gui
end

function Build.prompt(part: BasePart, action: string, object: string, callback, hold: number?)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold or 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Triggered:Connect(callback)
	prompt.Parent = part
	return prompt
end

function Build.emitter(parent: Instance, texture: string, color: Color3, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/" .. texture
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.7
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = parent
	return e
end

return Build
