-- Bộ component giao diện: nút nổi, cửa sổ, thẻ độ hiếm, biểu tượng, khung xem model 3D, chuyển động.
-- Có hai kiểu: pixel và thường. Kiểu nào do Shared.Look quyết định (src/look/pixel.luau, src/look/smooth.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local IconModels = require(Shared.Models.IconModels)
local ItemModels = require(Shared.Models.ItemModels)
local Look = require(Shared.Look)
local Rarities = require(Shared.Config.Rarities)
local Sound = require(script.Parent.Parent.Controllers.Sound)
local Glyphs = require(script.Parent.Glyphs)
local Icons = require(script.Parent.Icons)

local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local NUNITO = "rbxasset://fonts/families/Nunito.json"
local Back, Quad = Enum.EasingStyle.Back, Enum.EasingStyle.Quad

local Kit = {}

Kit.Font = Font.new(NUNITO, Enum.FontWeight.Heavy)
Kit.FontBold = Font.new(NUNITO, Enum.FontWeight.Bold)
Kit.Colors = {
	Ink = rgb(17, 14, 34), Deep = rgb(25, 22, 47), Base = rgb(38, 34, 68), Raised = rgb(52, 47, 90), Line = rgb(112, 104, 168),
	Text = WHITE, Muted = rgb(186, 182, 216),
	Gold = rgb(255, 196, 56), Cyan = rgb(58, 176, 255), Pink = rgb(255, 88, 148), Green = rgb(74, 200, 96),
	Red = rgb(244, 70, 84), Purple = rgb(146, 92, 255), Orange = rgb(255, 146, 52), Gray = rgb(86, 82, 120),
}
local C = Kit.Colors
for name, color in Look.Colors do
	C[name] = color
end
local SMOOTH = not Look.Pixel

function Kit.tween(object, time: number, props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, delay: number?)
	local t = TweenService:Create(object, TweenInfo.new(time, style or Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	t:Play()
	return t
end

-- Object có đang thật sự hiện trên màn hình không
function Kit.shown(object: any): boolean
	while object do
		if object:IsA("GuiObject") then
			if not object.Visible then
				return false
			end
		elseif object:IsA("ScreenGui") then
			return object.Enabled
		end
		object = object.Parent
	end
	return false
end

-- new("Frame", { Color, Alpha, Corner, Stroke = {dày, màu, trong suốt}, Grad = {màu1, màu2, góc}, Pad, Children, ... })
function Kit.new(class: string, props): any
	local object = Instance.new(class)
	local gui = object:IsA("GuiObject")
	if gui then
		(object :: any).BorderSizePixel = 0
		if class:find("Text") then
			(object :: any).FontFace = Kit.Font;
			(object :: any).TextColor3 = WHITE;
			(object :: any).BackgroundTransparency = 1;
			(object :: any).Text = ""
		end
		if class:find("Button") then
			(object :: any).AutoButtonColor = false
		end
	end
	for key, value in props do
		if key == "Color" and gui then
			(object :: any).BackgroundColor3 = value
			if props.Alpha == nil then
				(object :: any).BackgroundTransparency = 0
			end
		elseif key == "Alpha" then
			(object :: any).BackgroundTransparency = value
		elseif key == "Corner" then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = if value <= 1 then UDim.new(value, 0) else UDim.new(0, math.floor(value * Look.Round + 0.5))
			corner.Parent = object
		elseif key == "Stroke" then
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = value[1]
			stroke.Color = value[2]
			stroke.Transparency = value[3] or 0
			stroke.ApplyStrokeMode = if class:find("Text") and not value.Border then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
			stroke.Parent = object
		elseif key == "Grad" then
			local gradient = Instance.new("UIGradient")
			gradient.Color = ColorSequence.new(value[1], value[2])
			gradient.Rotation = value[3] or 90
			if value.Alpha then
				gradient.Transparency = NumberSequence.new(value.Alpha[1], value.Alpha[2])
			end
			gradient.Parent = object
			if not class:find("Text") and props.Color == nil then
				(object :: any).BackgroundColor3 = WHITE
			end
		elseif key == "Pad" then
			local pad = Instance.new("UIPadding")
			local p = if type(value) == "table" then value else { value, value, value, value }
			pad.PaddingTop, pad.PaddingRight, pad.PaddingBottom, pad.PaddingLeft = UDim.new(0, p[1]), UDim.new(0, p[2]), UDim.new(0, p[3]), UDim.new(0, p[4])
			pad.Parent = object
		elseif key ~= "Children" and key ~= "Parent" then
			(object :: any)[key] = value
		end
	end
	for _, child in props.Children or {} do
		child.Parent = object
	end
	if gui and class:find("Text") and class ~= "TextBox" then
		Glyphs.attach(object) -- emoji trong chữ thành hình vẽ
	end
	object.Parent = props.Parent
	return object
end
local new = Kit.new

-- Display = true: dùng phông tiêu đề của kiểu giao diện đang chọn (cho tiêu đề ngắn, số lớn)
function Kit.text(props)
	local outline = props.Outline
	props.Outline = nil
	props.TextSize = props.TextSize or 18
	if props.Display then
		props.Display = nil
		props.FontFace = Look.Title
		props.TextSize = math.floor(props.TextSize * Look.TitleScale + 0.5)
		outline = outline or math.max(2, props.TextSize / 9)
	end
	if outline ~= false then
		props.Stroke = props.Stroke or { outline or math.clamp(props.TextSize / 12, 1.2, 4), C.Ink, 0.1 }
	end
	return new("TextLabel", props)
end

-- Tách một dòng tiêu đề thành từng chữ cái để làm chuyển động. Cỡ chữ tự co cho vừa bề ngang width.
-- Trả về danh sách { chữ, x tính từ giữa dòng, cỡ chữ đưa cho Kit.text({ Display = true }), bề ngang ô }
function Kit.spell(text: string, size: number, width: number): { { Char: string, X: number, Size: number, Wide: number } }
	local scale, total = Look.TitleScale, 0
	for char in text:gmatch(".") do
		total += Look.advance(char) * scale
	end
	size = math.floor(math.min(size, width / math.max(0.5, total)))
	local out, x = {}, -total * size / 2
	for char in text:gmatch(".") do
		local wide = Look.advance(char) * scale * size
		if char ~= " " then
			table.insert(out, { Char = char, X = x + wide / 2, Size = size, Wide = wide })
		end
		x += wide
	end
	return out
end

function Kit.list(parent, dir: string, gap: number, align: Enum.HorizontalAlignment?, valign: Enum.VerticalAlignment?)
	return new("UIListLayout", {
		FillDirection = if dir == "x" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left, VerticalAlignment = valign or Enum.VerticalAlignment.Top, Parent = parent,
	})
end

-- ===== Chuyển động dùng chung =====
-- Lớp trong căn giữa để phóng to thu nhỏ không làm xô bố cục
local function body(root)
	local frame = new("Frame", { Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = root })
	return frame, new("UIScale", { Parent = frame })
end

-- Nhịp đập mời bấm. on = false để dừng
function Kit.pulse(root: GuiObject, on: boolean)
	local scale = root:FindFirstChild("Pulse") :: any
	if on and not scale then
		scale = new("UIScale", { Name = "Pulse", Parent = root })
		TweenService:Create(scale, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.06 }):Play()
	elseif scale and not on then
		scale:Destroy()
	end
end

-- Nảy nhẹ một cái (số tiền tăng, biểu tượng nhận quà...)
function Kit.bump(scale: UIScale, size: number?)
	scale.Scale = size or 1.18
	Kit.tween(scale, 0.35, { Scale = 1 }, Back)
end

-- Lần lượt bật các phần tử con của một lưới / danh sách
function Kit.stagger(parent: Instance, limit: number?)
	local list = {}
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") and child.Visible then
			table.insert(list, child)
		end
	end
	table.sort(list, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i, child in list do
		if i > (limit or 18) then
			break
		end
		local inner = child:FindFirstChild("Body") or child
		local scale = inner:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = inner })
		scale.Scale = 0.5
		Kit.tween(scale, 0.26, { Scale = 1 }, Back, nil, i * 0.022)
	end
end

-- Vệt sáng quét qua thẻ Legendary / Mythic. Một vòng lặp chung, chỉ chạy cho thẻ đang hiện.
local shines = {}
function Kit.shine(face: GuiObject)
	local band = new("Frame", { Name = "Shine", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.6, 0.5), Size = UDim2.new(0, 26, 1.8, 0), Rotation = 24, Color = WHITE, ZIndex = 4, Parent = face, Grad = { WHITE, WHITE, 0 } })
	local gradient = band:FindFirstChildOfClass("UIGradient") :: UIGradient
	gradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) })
	shines[band] = true
	band.Destroying:Connect(function()
		shines[band] = nil
	end)
end
task.spawn(function()
	while true do
		task.wait(2.6)
		for band in shines do
			if Kit.shown(band) then
				band.Position = UDim2.fromScale(-0.6, 0.5)
				Kit.tween(band, 0.8, { Position = UDim2.fromScale(1.6, 0.5) }, Quad, Enum.EasingDirection.InOut, math.random() * 0.5)
			end
		end
	end
end)

-- ===== Khung xem model 3D =====
-- Model xoay / nhấp nhô chỉ được cập nhật khi khung đang hiện.
local moving = {}
function Kit.viewport(props)
	local frame = new("ViewportFrame", {
		Name = "View", Size = props.Size or UDim2.fromScale(1, 1), Position = props.Position, AnchorPoint = props.AnchorPoint, ZIndex = props.ZIndex, Parent = props.Parent,
		Alpha = 1, Ambient = rgb(182, 178, 204), LightColor = rgb(255, 246, 226), LightDirection = Vector3.new(0.6, -1, 0.9),
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = frame
	frame.CurrentCamera = camera
	local view: any = { Frame = frame, Camera = camera, Angle = props.Angle or 0.42, Tilt = props.Tilt or 0.22, Spin = props.Spin or 0, Sway = props.Sway, Base = props.Angle or 0.42, Phase = math.random() * 6, Lift = 0 }
	local function place()
		local dir = Vector3.new(math.sin(view.Angle), view.Tilt, -math.cos(view.Angle)).Unit
		local center = view.Center - Vector3.new(0, view.Lift, 0)
		camera.CFrame = CFrame.lookAt(center + dir * view.Distance, center)
	end
	function view.show(rig, zoom: number?)
		if view.Model then
			view.Model:Destroy()
		end
		view.Model = rig.Model
		local cf, size = rig.Model:GetBoundingBox()
		view.Center = cf.Position
		local extent = math.max(size.X, size.Y, size.Z * 0.8)
		if rig.Focus then
			view.Center = rig.Root.CFrame * rig.Focus.Center
			extent = rig.Focus.Size
		end
		view.Extent = extent
		view.Distance = extent / 2 / math.tan(math.rad(15)) * (zoom or 1.12)
		rig.Model.Parent = frame
		place()
	end
	if props.Spin or props.Sway then
		moving[view] = place
		frame.Destroying:Connect(function()
			moving[view] = nil
		end)
	end
	return view
end
do
	local clock = 0
	RunService.RenderStepped:Connect(function(dt)
		clock -= dt
		local check = clock <= 0
		if check then
			clock = 0.25
		end
		for view, place in moving do
			if check then
				view.Live = view.Model ~= nil and Kit.shown(view.Frame)
			end
			if view.Live then
				view.Angle += dt * view.Spin
				view.Phase += dt * 2.2
				if view.Sway then -- lắc nhẹ hai bên, luôn quay mặt ra trước
					view.Angle = view.Base + math.sin(view.Phase * 0.4) * view.Sway
				end
				view.Lift = math.sin(view.Phase) * view.Extent * 0.018
				place()
			end
		end
	end)
end

-- Mô hình khối của một biểu tượng. "item/<mã>" là vật phẩm
local function artRig(id: string, tint: Color3?)
	local item = id:match("^item/(.+)$")
	return if item then ItemModels.rig(item) else IconModels.rig(id, tint)
end

-- Biểu tượng. props: Id, Tint, Size, Position, AnchorPoint, ZIndex, Parent, Fit (khung không vuông: tự giữ hình vuông ở giữa).
-- Trả về { Frame, set(mã, màu), show(rig, zoom) đặt một mô hình 3D vào chỗ biểu tượng, dim(bật) làm mờ khi còn khoá }
function Kit.icon(props)
	local view: any, key
	if SMOOTH then
		local frame = new("Frame", { Name = "Icon", Size = props.Size or UDim2.fromScale(1, 1), Position = props.Position, AnchorPoint = props.AnchorPoint, ZIndex = props.ZIndex, Alpha = 1, Parent = props.Parent })
		view = { Frame = frame }
		local art
		local function fresh()
			if art then
				art:Destroy()
			end
			art = new("Frame", { Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = frame })
			if props.Fit then
				new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = art })
			end
			return art
		end
		function view.set(id: string, tint: Color3?)
			local now = id .. (if tint then tint:ToHex() else "")
			if key ~= now then
				key = now
				Icons.draw(fresh(), id, tint)
			end
		end
		function view.show(rig, zoom: number?)
			key = nil
			Kit.viewport({ Angle = 0.28, Tilt = 0.14, Parent = fresh() }).show(rig, zoom)
		end
		function view.dim(on: boolean)
			view.set(if on then "lock" else props.Id, props.Tint)
		end
	else
		view = Kit.viewport({ Size = props.Size, Position = props.Position, AnchorPoint = props.AnchorPoint, ZIndex = props.ZIndex, Parent = props.Parent, Angle = 0.28, Tilt = 0.14, Spin = props.Spin })
		function view.set(id: string, tint: Color3?)
			local now = id .. (if tint then tint:ToHex() else "")
			if key ~= now then
				key = now
				view.show(artRig(id, tint), 1.06)
			end
		end
		function view.dim(on: boolean)
			view.Frame.ImageColor3 = if on then rgb(86, 82, 112) else WHITE
		end
	end
	if props.Id then
		view.set(props.Id, props.Tint)
	end
	return view
end

-- Huy hiệu hệ nguyên tố nhỏ
function Kit.element(props)
	local def = Elements.ById[props.Id or "Neutral"]
	local size = props.Pixels or 26
	local frame = new("Frame", { Name = "Element", AnchorPoint = props.AnchorPoint, Position = props.Position, Size = UDim2.fromOffset(size, size), Corner = 6, Color = def.Color:Lerp(C.Ink, 0.72), Alpha = if SMOOTH then 1 else 0.1, ZIndex = props.ZIndex or 3, LayoutOrder = props.LayoutOrder, Parent = props.Parent })
	local icon = Kit.icon({ Id = def.Id, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = if SMOOTH then UDim2.fromScale(1.08, 1.08) else UDim2.fromScale(0.86, 0.86), Parent = frame })
	return { Root = frame, set = function(id: string)
		local e = Elements.ById[id] or Elements.ById.Neutral
		frame.BackgroundColor3 = e.Color:Lerp(C.Ink, 0.72)
		icon.set(e.Id)
	end }
end

-- ===== Nút =====
local function shades(color: Color3): { any }
	return if SMOOTH then { color:Lerp(WHITE, 0.14), color:Lerp(BLACK, 0.14), 90 } else { color:Lerp(WHITE, 0.16), color:Lerp(BLACK, 0.1), 90 }
end

-- Cạnh tối bên dưới, mặt chuyển sắc, viền sáng trên; bẹp xuống khi bấm rồi nảy lại.
-- props: Text, Icon (emoji), Pixel (mã biểu tượng), Color, Size, Position, AnchorPoint, TextSize, Callback, Corner, Depth, LayoutOrder, Parent
function Kit.button(props)
	local color = props.Color or C.Purple
	local corner = props.Corner or 9
	local depth = props.Depth or 4
	local root = new("TextButton", {
		Name = props.Name or "Button", Size = props.Size, Position = props.Position, AnchorPoint = props.AnchorPoint,
		LayoutOrder = props.LayoutOrder, ZIndex = props.ZIndex, Parent = props.Parent, Visible = props.Visible,
	})
	local inner, scale = body(root)
	local edge = new("Frame", { Name = "Edge", Size = UDim2.fromScale(1, 1), Color = color:Lerp(BLACK, 0.5), Corner = corner, Stroke = if SMOOTH then { 2.5, C.Ink, 0 } else { 2, C.Ink, 0.25 }, Parent = inner })
	local face = new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -depth), Corner = corner, Grad = shades(color), Parent = inner })
	if SMOOTH then -- mảng bóng sáng nửa trên, như nút kẹo
		new("Frame", { Name = "Gloss", Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0.42, 0), Corner = corner, Color = WHITE, Alpha = 0.8, Parent = face })
	else
		new("Frame", { Name = "Gloss", Position = UDim2.fromOffset(corner // 2, 2), Size = UDim2.new(1, -(corner // 2) * 2, 0, 3), Corner = 2, Color = WHITE, Alpha = 0.6, Visible = corner > 1, Parent = face })
	end
	local text = (if props.Icon then props.Icon .. (if props.Text and props.Text ~= "" then " " else "") else "") .. (props.Text or "")
	local label = Kit.text({ Name = "Label", Size = UDim2.fromScale(1, 1), Text = text, TextSize = props.TextSize or 19, Outline = if SMOOTH and props.Outline == nil then math.clamp((props.TextSize or 19) / 9, 1.6, 4) else props.Outline, FontFace = Look.Button, ZIndex = 2, Parent = face })
	local button: any = { Root = root, Body = inner, Scale = scale, Face = face, Label = label, Edge = edge, Enabled = true, Color = color }
	if props.Pixel then
		local h = props.PixelSize or 30
		if text ~= "" then
			button.Pixel = Kit.icon({ Id = props.Pixel, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(h, h), Parent = face })
			if props.Left then -- thẻ chuyển trang: hình bám mép trái
				label.Position, label.Size = UDim2.fromOffset(h + 8, 0), UDim2.new(1, -h - 14, 1, 0)
			end
		else
			button.Pixel = Kit.icon({ Id = props.Pixel, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(h, h), Parent = face })
		end
	end

	local down = false
	local function press(on: boolean)
		if down ~= on then
			down = on
			Kit.tween(face, 0.06, { Position = UDim2.fromOffset(0, if on then depth - 1 else 0) })
			Kit.tween(scale, if on then 0.06 else 0.28, { Scale = if on then 0.93 else 1 }, if on then Quad else Back)
		end
	end
	root.MouseEnter:Connect(function()
		Kit.tween(scale, 0.14, { Scale = 1.05 })
		Sound.play("hover")
	end)
	root.MouseLeave:Connect(function()
		Kit.tween(scale, 0.14, { Scale = 1 })
		press(false)
	end)
	root.MouseButton1Down:Connect(function()
		press(true)
	end)
	root.MouseButton1Up:Connect(function()
		press(false)
	end)
	root.Activated:Connect(function()
		if button.Enabled then
			Sound.play("click")
			if props.Callback then
				props.Callback()
			end
		else
			Sound.play("error")
		end
	end)
	-- hình và chữ đi liền nhau ở giữa nút
	local function center()
		if button.Pixel and label.Text ~= "" and not props.Left then
			local h = props.PixelSize or 30
			local width = (utf8.len(label.Text) or 0) * label.TextSize * 0.56
			button.Pixel.Frame.Position = UDim2.new(0.5, -(width + h) / 2 - 4, 0.5, 0)
			label.Position = UDim2.fromOffset(h / 2 + 2, 0)
		end
	end
	center()
	function button.set(newText: string?, newColor: Color3?, enabled: boolean?)
		if newText then
			label.Text = newText
			center()
		end
		if newColor and newColor ~= button.Color then
			button.Color = newColor
			edge.BackgroundColor3 = newColor:Lerp(BLACK, 0.5);
			(face:FindFirstChildOfClass("UIGradient") :: UIGradient).Color = ColorSequence.new(shades(newColor)[1], shades(newColor)[2])
		end
		if enabled ~= nil then
			button.Enabled = enabled
		end
	end
	return button
end

-- Ô biểu tượng: hình lớn + tên nhỏ bên dưới. Dùng cho cột menu và bảng Menu.
-- props: Id, Text, Color, Size, IconSize, TextSize, Callback, Position, LayoutOrder, Parent. Trả về { Root, Icon, Label, dot(bật) }
function Kit.tile(props)
	local color = props.Color or C.Purple
	local size = props.IconSize or 48
	local root = new("TextButton", { Name = props.Name or props.Id, Size = props.Size, Position = props.Position, LayoutOrder = props.LayoutOrder, Parent = props.Parent })
	local inner, scale = body(root)
	local rest = if SMOOTH then WHITE else props.Back or C.Ink -- màu nền lúc không trỏ chuột
	local lit = if SMOOTH then rgb(255, 255, 214) else color:Lerp(C.Ink, 0.5)
	local back
	if SMOOTH then -- ô màu rực, viền đậm, mép dưới tối để nổi khối
		new("Frame", { Name = "Edge", Size = UDim2.fromScale(1, 1), Color = color:Lerp(BLACK, 0.5), Corner = 11, Stroke = { 2.5, C.Ink, 0 }, Parent = inner })
		back = new("Frame", { Name = "Back", Size = UDim2.new(1, 0, 1, -4), Corner = 11, Grad = { color:Lerp(WHITE, 0.3), color:Lerp(BLACK, 0.12), 90 }, Parent = inner })
		new("Frame", { Name = "Gloss", Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0.4, 0), Corner = 9, Color = WHITE, Alpha = 0.78, Parent = back })
	else
		back = Kit.panel({ Name = "Back", Size = UDim2.fromScale(1, 1), Color = rest, Alpha = props.Alpha or 0.38, Corner = 11, Parent = inner })
		new("Frame", { Name = "Foot", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(0.5, 0, 0, 3), Color = color, Corner = 2, Parent = back })
	end
	local icon = Kit.icon({ Id = props.Id, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, props.Top or 3), Size = UDim2.fromOffset(size, size), Parent = inner })
	local grow = new("UIScale", { Parent = icon.Frame })
	local label = Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if SMOOTH then -5 else -4), Size = UDim2.new(1, 6, 0, 18), Text = props.Text, TextSize = (props.TextSize or 13) + (if SMOOTH then 1 else 0), FontFace = Look.Button, Outline = if SMOOTH then 2.4 else nil, ZIndex = 3, Parent = inner })
	local tile: any = { Root = root, Icon = icon, Label = label, Back = back, Scale = scale }
	root.MouseEnter:Connect(function()
		Kit.tween(grow, 0.18, { Scale = 1.16 }, Back)
		Kit.tween(back, 0.14, { BackgroundColor3 = lit })
		Sound.play("hover")
	end)
	root.MouseLeave:Connect(function()
		Kit.tween(grow, 0.18, { Scale = 1 })
		Kit.tween(back, 0.14, { BackgroundColor3 = rest })
	end)
	root.Activated:Connect(function()
		Sound.play("click")
		Kit.bump(scale, 0.86)
		props.Callback()
	end)
	local dot
	-- true: chấm đỏ. Số: huy hiệu có số bên trong
	function tile.dot(on: any)
		if dot and on and dot:GetAttribute("Text") ~= tostring(on) then
			dot:Destroy()
			dot = nil
		end
		if on and not dot then
			local size = if on == true then 15 else 22
			dot = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -7, 0, 7), Size = UDim2.fromOffset(size, size), Color = C.Red, Corner = if on == true then 4 else 6, Stroke = { 2, WHITE, 0 }, ZIndex = 4, Parent = inner })
			dot:SetAttribute("Text", tostring(on))
			if on ~= true then
				Kit.text({ Size = UDim2.fromScale(1, 1), Text = tostring(on), TextSize = 15, Outline = false, ZIndex = 5, Parent = dot })
			end
			Kit.pulse(dot, true)
		elseif dot and not on then
			dot:Destroy()
			dot = nil
		end
	end
	return tile
end

-- Khối nền tối, không viền
function Kit.inset(props)
	props.Color = props.Color or C.Ink
	props.Alpha = props.Alpha or 0.45
	props.Corner = props.Corner or 12
	props.Stroke = props.Stroke or { 2, C.Line, 1 }
	return new("Frame", props)
end

-- Khung nổi: nền tối trong suốt nhẹ + một viền màu. Dùng cho HUD.
function Kit.panel(props)
	props.Color = props.Color or C.Ink
	props.Alpha = props.Alpha or 0.3
	props.Corner = props.Corner or 9
	if SMOOTH then
		props.Alpha *= 0.6
		props.Stroke = props.Stroke or { 2, C.Ink, 0.15 }
	end
	return new("Frame", props)
end

-- Thanh tiến độ. Trả về bảng có set(tỉ lệ, chữ)
function Kit.bar(props)
	local a, b = props.A or C.Green, props.B or C.Cyan
	local corner = if SMOOTH then 1 else props.Corner or 5
	local root = new("Frame", {
		Name = props.Name or "Bar", Size = props.Size, Position = props.Position, AnchorPoint = props.AnchorPoint, LayoutOrder = props.LayoutOrder, Parent = props.Parent,
		Color = C.Ink, Alpha = props.Alpha or 0.1, Corner = corner, Stroke = { props.Line or 2, C.Ink, 0 },
	})
	local clip = new("Frame", { Name = "Clip", Size = UDim2.fromScale(1, 1), Alpha = 1, ClipsDescendants = true, Parent = root })
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), Corner = corner, Grad = { a, b, 0 }, Parent = clip })
	new("Frame", { Position = UDim2.new(0, 4, 0.14, 0), Size = UDim2.new(1, -8, 0.2, 0), Color = WHITE, Alpha = 0.66, Corner = 2, Parent = fill })
	local label = Kit.text({ Size = UDim2.fromScale(1, 1), TextSize = props.TextSize or 14, FontFace = Look.Button, ZIndex = 3, Parent = root })
	local shown = -1
	local bar = { Root = root, Fill = fill, Label = label }
	function bar.set(ratio: number, text: string?)
		ratio = math.clamp(if ratio == ratio then ratio else 0, 0, 1)
		if math.abs(ratio - shown) > 0.0005 then
			shown = ratio
			Kit.tween(fill, 0.25, { Size = UDim2.fromScale(ratio, 1) })
		end
		if text and label.Text ~= text then
			label.Text = text
		end
	end
	function bar.tint(from: Color3, to: Color3)
		(fill:FindFirstChildOfClass("UIGradient") :: UIGradient).Color = ColorSequence.new(from, to)
	end
	return bar
end

-- ===== Thẻ vật phẩm =====
-- Room: số điểm ảnh chừa ở đáy cho chữ, hình không lấn vào.
-- props: Rarity, Size, Title, Sub, Badge, Icon (emoji) | Rig (hàm trả về rig) | Art (mã biểu tượng, "item/<mã>" cho vật phẩm), Callback, LayoutOrder, Parent
function Kit.card(props)
	local rarity = Rarities[props.Rarity or "Common"]
	local root = new("TextButton", {
		Name = props.Name or "Card", Size = props.Size or UDim2.fromOffset(104, 122), Position = props.Position, AnchorPoint = props.AnchorPoint, LayoutOrder = props.LayoutOrder, Parent = props.Parent, ZIndex = props.ZIndex,
	})
	local inner, scale = body(root)
	new("Frame", { Name = "Edge", Size = UDim2.fromScale(1, 1), Color = rarity.Dark:Lerp(BLACK, 0.5), Corner = 9, Parent = inner })
	local face = new("Frame", {
		Name = "Face", Size = UDim2.new(1, 0, 1, -4), Corner = 9, Grad = if SMOOTH then { rarity.Color:Lerp(WHITE, 0.12), rarity.Color:Lerp(rarity.Dark, 0.62), 90 } else { rarity.Color:Lerp(BLACK, 0.14), rarity.Dark, 90 },
		Stroke = if SMOOTH then { 2.5, rarity.Color:Lerp(WHITE, 0.45), 0 } else { 2, rarity.Color:Lerp(WHITE, 0.2), 0.25 }, ClipsDescendants = true, Parent = inner,
	})
	-- quầng sáng sau vật phẩm
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.74, 0.62), Corner = 1, Color = WHITE, Alpha = if SMOOTH then 0.7 else 0.8, Parent = face })
	if rarity.Rank >= 5 then
		Kit.shine(face)
	end
	local card: any = { Root = root, Body = inner, Scale = scale, Face = face, Built = false }
	if props.Icon then
		card.IconLabel = Kit.text({ Size = UDim2.new(1, 0, 0.74, 0), Text = props.Icon, TextSize = props.IconSize or 46, Outline = false, Parent = face })
	end
	card.Title = Kit.text({
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -3), Size = UDim2.new(1, -6, 0, if props.Sub then 34 else 20),
		Text = props.Title or "", TextSize = props.TextSize or 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 5, Parent = face,
	})
	card.Badge = Kit.text({ Position = UDim2.fromOffset(6, 3), Size = UDim2.new(1, -12, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, Text = props.Badge or "", TextSize = 13, ZIndex = 5, Parent = face })
	card.Mark = Kit.text({ Position = UDim2.fromOffset(6, 3), Size = UDim2.new(1, -12, 0, 20), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 14, ZIndex = 5, Parent = face })
	card.Selected = new("Frame", { Size = UDim2.new(1, 0, 1, -4), Alpha = 1, Corner = 9, Stroke = { 3.5, C.Gold, 0 }, Visible = false, ZIndex = 6, Parent = inner })
	root.MouseEnter:Connect(function()
		Kit.tween(scale, 0.14, { Scale = 1.06 })
		Kit.tween(inner, 0.14, { Position = UDim2.new(0.5, 0, 0.5, -4) })
	end)
	root.MouseLeave:Connect(function()
		Kit.tween(scale, 0.14, { Scale = 1 })
		Kit.tween(inner, 0.14, { Position = UDim2.fromScale(0.5, 0.5) })
	end)
	root.Activated:Connect(function()
		Sound.play("click")
		Kit.bump(scale, 0.92)
		if props.Callback then
			props.Callback(card)
		end
	end)
	function card.build() -- dựng model khi thẻ lọt vào vùng nhìn thấy
		if not card.Built and SMOOTH and props.Art then
			card.Built = true
			card.View = Kit.icon({ Id = props.Art, Fit = true, Position = UDim2.fromOffset(8, 9), Size = if props.Room then UDim2.new(1, -16, 1, -props.Room - 11) else UDim2.new(1, -16, 0.7, -8), ZIndex = 2, Parent = face })
		elseif not card.Built and (props.Rig or props.Art) then
			card.Built = true
			local view = Kit.viewport({ Position = UDim2.fromOffset(4, 6), Size = if props.Room then UDim2.new(1, -8, 1, -props.Room - 4) else UDim2.new(1, -8, 0.8, -4), ZIndex = 2, Parent = face })
			view.show(if props.Art then artRig(props.Art) else props.Rig())
			card.View = view
		end
	end
	if not props.Lazy then
		card.build()
	end
	return card
end

-- Lưới cuộn có tái sử dụng ô và dựng model trễ.
-- set(items): items = { { Key, Order, Make = fn(parent) -> card, Update = fn(card) } }
-- Khi Kit.Fresh = true (vừa mở cửa sổ / đổi tab) các ô bật lên lần lượt.
Kit.Fresh = false
function Kit.grid(props)
	local cell = props.Cell or UDim2.fromOffset(104, 122)
	local scroll = new("ScrollingFrame", {
		Size = props.Size, Position = props.Position, Parent = props.Parent, Alpha = 1, ScrollBarThickness = 6, ScrollBarImageColor3 = C.Line,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Pad = { 10, 12, 12, 12 },
	})
	new("UIGridLayout", { CellSize = cell, CellPadding = props.Gap or UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	local empty = Kit.text({ Size = UDim2.new(1, -40, 0, 80), Position = UDim2.new(0, 20, 0.35, 0), Text = props.Empty or "Nothing here yet", TextSize = 19, TextWrapped = true, TextColor3 = C.Muted, Visible = false, Parent = props.Parent })
	local cards = {}
	local grid = { Scroll = scroll, Cards = cards }
	local queued = false
	local function reveal()
		if queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			local top, bottom = scroll.AbsolutePosition.Y - 140, scroll.AbsolutePosition.Y + scroll.AbsoluteSize.Y + 140
			local built = 0
			for _, card in cards do
				if not card.Built and card.build then
					local y = card.Root.AbsolutePosition.Y
					if y > top - card.Root.AbsoluteSize.Y and y < bottom then
						card.build()
						built += 1
						if built % 8 == 0 then
							task.wait()
						end
					end
				end
			end
		end)
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(reveal)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(reveal)
	function grid.set(items)
		local seen = {}
		for _, item in items do
			seen[item.Key] = true
			local card = cards[item.Key]
			if not card then
				card = item.Make(scroll)
				cards[item.Key] = card
			end
			card.Root.LayoutOrder = item.Order
			if item.Update then
				item.Update(card)
			end
		end
		for key, card in cards do
			if not seen[key] then
				card.Root:Destroy()
				cards[key] = nil
			end
		end
		empty.Visible = #items == 0
		if Kit.Fresh then
			Kit.stagger(scroll)
		end
		reveal()
	end
	return grid
end

-- ===== Tab =====
function Kit.tabs(props) -- props: Items = { {Id, Text, Color, Mã biểu tượng?} }, Size, Position, Parent, Callback, Width
	local root = new("Frame", { Size = props.Size, Position = props.Position, Alpha = 1, Parent = props.Parent })
	Kit.list(root, "x", 8)
	local tabs: any = { Buttons = {} }
	function tabs.select(id: string, silent: boolean?)
		tabs.Current = id
		for key, entry in tabs.Buttons do
			entry.Button.set(nil, if key == id then entry.Color else C.Base)
			entry.Button.Label.TextColor3 = if key == id then WHITE else C.Muted
		end
		if not silent then
			Kit.Fresh = true
			props.Callback(id)
			Kit.Fresh = false
		end
	end
	for i, item in props.Items do
		tabs.Buttons[item[1]] = {
			Color = item[3] or C.Purple,
			Button = Kit.button({
				Text = item[2], Pixel = item[4], PixelSize = 28, Left = true, Color = item[3] or C.Purple, Size = UDim2.new(0, props.Width or 150, 1, 0), TextSize = props.TextSize or 17, LayoutOrder = i, Parent = root,
				Callback = function()
					tabs.select(item[1])
				end,
			}),
		}
	end
	return tabs
end

-- ===== Cửa sổ =====
-- props: Name, Title, Icon (mã biểu tượng), Color, Width, Height, Parent
-- Trả về { Root, Content, Header, Prepare } — Prepare dựng biểu tượng tiêu đề ở lần mở đầu tiên
function Kit.window(props)
	local color = props.Color or C.Purple
	local w, h = props.Width or 920, props.Height or 560
	local root = new("Frame", { Name = props.Name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromOffset(w, h), Alpha = 1, Visible = false, Parent = props.Parent })
	local scale = new("UIScale", { Scale = 0.7, Parent = root })
	new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(-8, 2), Size = UDim2.new(1, 16, 1, 14), Color = rgb(6, 4, 16), Alpha = 0.6, Corner = 20, Parent = root })
	local main = new("Frame", { Name = "Main", Size = UDim2.fromScale(1, 1), Corner = 14, Grad = { C.Base:Lerp(color, 0.06), C.Deep, 90 }, Stroke = if SMOOTH then { 4, C.Ink, 0 } else { 3, color, 0 }, ClipsDescendants = true, Parent = root })
	if SMOOTH then -- dải tiêu đề đặc màu, bóng sáng ở nửa trên
		new("Frame", { Name = "Bar", Size = UDim2.new(1, 0, 0, 50), Color = color, Corner = 14, Parent = main })
		new("Frame", { Name = "BarFoot", Position = UDim2.fromOffset(0, 25), Size = UDim2.new(1, 0, 0, 25), Color = color, Parent = main })
		new("Frame", { Name = "BarGloss", Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 19), Color = WHITE, Alpha = 0.82, Corner = 9, Parent = main })
		new("Frame", { Name = "BarLine", Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 3), Color = C.Ink, Alpha = 0.35, Parent = main })
	else
		new("Frame", { Name = "Bar", Size = UDim2.new(1, 0, 0, 78), Color = color, Grad = { WHITE, WHITE, 90, Alpha = { 0.2, 1 } }, Corner = 14, Parent = main })
	end
	local content = new("Frame", { Name = "Content", Position = UDim2.fromOffset(20, 58), Size = UDim2.new(1, -40, 1, -76), Alpha = 1, Parent = main })
	local header = new("Frame", { Name = "Header", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(420, 46), Alpha = 1, ZIndex = 5, Parent = root })
	local title = Kit.text({ Name = "Title", Display = true, Position = UDim2.fromOffset(78, 2), Size = UDim2.new(1, -78, 1, 0), Text = props.Title, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	local window: any = { Root = root, Body = main, Content = content, Header = header, Title = title, Scale = scale, Color = color, IsOpen = false, Width = w, Height = h }
	function window.Prepare()
		window.Prepare = nil
		window.Icon = Kit.icon({ Id = props.Icon, Position = UDim2.fromOffset(6, -18), Size = UDim2.fromOffset(66, 66), Parent = header })
	end
	window.CloseButton = Kit.button({
		Text = "✕", Color = C.Red, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0, 14), Size = UDim2.fromOffset(52, 52), TextSize = 30, Corner = 10, ZIndex = 6, Parent = root,
		Callback = function()
			window.RequestClose()
		end,
	})
	return window
end

-- Dọn nội dung động
function Kit.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

return Kit
