--[[
	Vạch ngắm khi giữ nút chiêu: dải thẳng (luồng, sóng, lướt, đạn), vòng tròn đặt tại điểm ngắm (mưa đòn, hố hút, nhảy),
	hoặc vòng quanh người. Vòng mảnh ngoài cùng là tầm xa nhất. Chỉ người chơi trên máy này thấy.
	Mỗi hình là một tấm trong suốt nằm ngang có SurfaceGui luôn hiện trên cùng, nên không bị đất dốc hay cỏ che.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Aim = require(ReplicatedStorage.Shared.Aim)

local Reticle = {}
local WHITE = Color3.new(1, 1, 1)
local PIXELS = 8 -- điểm ảnh trên một stud

local folder: Folder?
local plates: { [string]: any } = {}

-- Tấm phẳng: round = hình tròn, line = độ dày viền (điểm ảnh)
local function plate(name: string, round: boolean, line: number)
	local found = plates[name]
	if found then
		return found
	end
	if not folder then
		local made = Instance.new("Folder")
		made.Name = "Reticle"
		made.Parent = Workspace
		folder = made
	end
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = name, true, false, false, false
	part.Transparency, part.CastShadow, part.Size = 1, false, Vector3.new(4, 0.05, 4)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.AlwaysOnTop, gui.LightInfluence, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Top, true, 0, Enum.SurfaceGuiSizingMode.PixelsPerStud, PIXELS
	gui.MaxDistance = 400
	gui.Parent = part
	local frame = Instance.new("Frame")
	frame.AnchorPoint, frame.Position, frame.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -line * 2, 1, -line * 2)
	frame.BorderSizePixel = 0
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if round then UDim.new(1, 0) else UDim.new(0, 6)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = line
	stroke.Parent = frame
	part.Parent = folder
	found = { Part = part, Frame = frame, Stroke = stroke }
	plates[name] = found
	return found
end

local function lay(name: string, at: CFrame, x: number, z: number, color: Color3, fill: number, edge: number, round: boolean, line: number)
	local p = plate(name, round, line)
	p.Part.Size = Vector3.new(x, 0.05, z)
	p.Part.CFrame = at
	p.Frame.BackgroundColor3, p.Frame.BackgroundTransparency = color, fill
	p.Stroke.Color, p.Stroke.Transparency = color:Lerp(WHITE, 0.45), edge
	p.Used = true
end

-- feet: chỗ chân người chơi. look: hướng ngắm phẳng. distance: số stud tới điểm ngắm (chiêu chọn điểm)
function Reticle.show(skill, color: Color3, feet: Vector3, look: Vector3, distance: number)
	local aim = Aim.of(skill)
	for _, p in plates do
		p.Used = false
	end
	local ground = CFrame.lookAt(feet, feet + look)
	if aim.Kind == "self" then
		local d = math.max(6, aim.Radius * 2)
		lay("Area", ground, d, d, color, 0.78, 0, true, 5)
	elseif aim.Kind == "point" then
		local d = aim.Radius * 2
		lay("Reach", ground, aim.Reach * 2, aim.Reach * 2, color, 0.96, 0.45, true, 3)
		lay("Area", ground * CFrame.new(0, 0.05, -distance), d, d, color, 0.7, 0, true, 5)
		lay("Core", ground * CFrame.new(0, 0.1, -distance), 3, 3, WHITE, 0.2, 0, true, 3)
	elseif aim.Kind == "cone" then
		-- quạt: hai mép và cung ngoài ghép từ các đoạn ngắn
		local half = math.rad(aim.Arc / 2)
		for i = -3, 3 do
			local turn = ground * CFrame.Angles(0, half * i / 3.5, 0)
			lay("Fan" .. i, turn * CFrame.new(0, 0, -aim.Reach * 0.52), aim.Reach * half * 0.2, aim.Reach * 0.9, color, 0.8, 1, false, 2)
			lay("Arc" .. i, turn * CFrame.new(0, 0.05, -aim.Reach), aim.Reach * half / 3.4, 1.2, WHITE, 0.15, 0.4, false, 2)
		end
	else
		lay("Lane", ground * CFrame.new(0, 0, -aim.Reach / 2), aim.Width, aim.Reach, color, 0.72, 0.1, false, 4)
		-- vạch sáng và mũi tên ở cuối tầm
		lay("End", ground * CFrame.new(0, 0.05, -aim.Reach), aim.Width + 2, 1.4, WHITE, 0.1, 0, false, 2)
		local wing = math.max(4, aim.Width * 0.6)
		for side, name in { [-1] = "TipA", [1] = "TipB" } do
			lay(name, ground * CFrame.new(side * wing * 0.35, 0.05, -aim.Reach - 1.4 - wing * 0.32) * CFrame.Angles(0, -side * math.rad(42), 0), wing, 1.2, WHITE, 0.1, 0, false, 2)
		end
	end
	for _, p in plates do
		if not p.Used and not p.Mark then
			p.Part.CFrame = CFrame.new(0, -500, 0)
		end
	end
	Reticle.Shown = true
end

function Reticle.hide()
	if Reticle.Shown then
		Reticle.Shown = false
		for _, p in plates do
			if not p.Mark then
				p.Part.CFrame = CFrame.new(0, -500, 0)
			end
		end
	end
end

-- Vòng dưới chân con quái AUTO đang đánh (nil = cất đi)
function Reticle.mark(at: Vector3?, radius: number?, color: Color3?)
	local p = plate("Mark", true, 5)
	p.Mark = true
	if at and radius and color then
		p.Part.Size = Vector3.new(radius * 2, 0.05, radius * 2)
		p.Part.CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0))
		p.Frame.BackgroundColor3, p.Frame.BackgroundTransparency = color, 0.85
		p.Stroke.Color, p.Stroke.Transparency = color, 0.1
	else
		p.Part.CFrame = CFrame.new(0, -500, 0)
	end
end

Reticle.Shown = false

return Reticle
