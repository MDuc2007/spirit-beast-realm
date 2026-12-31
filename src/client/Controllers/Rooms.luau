-- Cảnh trong các phòng chơi riêng ở máy người chơi: cửa dungeon, rương kho báu, điểm mà chấm đỏ chỉ đường bám vào, vùng nổ của raid, bầu trời từng chế độ.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)
local Look = require(ReplicatedStorage.Shared.Look)
local Ambience = require(script.Parent.Ambience)
local Effects = require(script.Parent.Effects)
local Pixels = require(script.Parent.Pixels)
local Sound = require(script.Parent.Sound)

local Rooms = { Goal = nil :: Vector3?, Door = nil :: Vector3?, Inside = false } -- Inside: đang ở trong phòng dungeon, raid, tháp...
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local WHITE, SAFE, DANGER = Color3.new(1, 1, 1), rgb(96, 255, 150), rgb(255, 54, 44)

-- ===== Cửa và rương =====
-- Vị trí và cỡ gốc của từng khối, để đóng mở bao nhiêu lần cũng về đúng chỗ
local homes: { [Instance]: { CF: CFrame, Size: Vector3 } } = {}
local function home(part: BasePart)
	if not homes[part] then
		homes[part] = { CF = part.CFrame, Size = part.Size }
		part.Destroying:Once(function()
			homes[part] = nil
		end)
	end
	return homes[part]
end

-- Mở: song sắt rút lên, thu gọn vào trong xà cửa
local function moveBar(part: BasePart, top: number, open: boolean, quick: boolean)
	local h = home(part)
	local goal = { CFrame = h.CF, Size = h.Size }
	if open then
		goal.CFrame = h.CF.Rotation + V(h.CF.X, top, h.CF.Z)
		goal.Size = V(h.Size.X, math.min(h.Size.Y, 1.8), h.Size.Z)
		if h.CF.UpVector.Y < 0.9 then
			goal.Size = h.Size * 0.4 -- miếng huy hiệu xoay chéo
		end
	end
	if quick then
		part.CFrame, part.Size = goal.CFrame, goal.Size
	else
		TweenService:Create(part, TweenInfo.new(if open then 0.9 else 0.35, if open then Enum.EasingStyle.Cubic else Enum.EasingStyle.Bounce), goal):Play()
	end
end

local function door(model: Instance)
	local function apply(quick: boolean)
		local open = model:GetAttribute("Open") == true
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Name == "Bar" then
				moveBar(part, model:GetAttribute("Top") :: number, open, quick)
			end
		end
	end
	model.ChildAdded:Connect(function(part) -- khối tải về muộn
		if part:IsA("BasePart") and part.Name == "Bar" then
			home(part)
			if model:GetAttribute("Open") then
				moveBar(part, model:GetAttribute("Top") :: number, true, true)
			end
		end
	end)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Bar" then
			home(part)
		end
	end
	model:GetAttributeChangedSignal("Open"):Connect(function()
		apply(false)
		local wall = model:FindFirstChild("Wall") :: BasePart?
		if wall and Pixels.near(wall.Position, 140) then
			Sound.play("boom", if model:GetAttribute("Open") then 1.3 else 0.9)
			Pixels.burst(wall.Position - V(0, 6, 0), rgb(170, 160, 150), 10, { Speed = 12, Up = 0.6, Life = 0.6, Matte = true })
		end
	end)
	apply(true)
end

local function chest(model: Instance)
	model:GetAttributeChangedSignal("Open"):Connect(function()
		local hinge = model:GetAttribute("Hinge") :: CFrame?
		if not model:GetAttribute("Open") or not hinge then
			return
		end
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Name == "Lid" then
				-- nắp bật quanh bản lề, bản pixel chia 8 nấc
				local offset = hinge:ToObjectSpace(home(part).CF)
				task.spawn(function()
					local steps = if Look.Pixel then 8 else 16
					for step = 1, steps do
						local k = step / steps
						part.CFrame = hinge * A(math.rad(104 * (if Look.Pixel then k else 1 - (1 - k) ^ 2)), 0, 0) * offset
						task.wait(0.24 / steps)
					end
				end)
			end
		end
		local at = hinge.Position
		Sound.play("reveal", 1)
		Pixels.flash(at + V(0, 3, 0), rgb(255, 220, 110), 26, 5)
		Pixels.burst(at + V(0, 2, 0), rgb(255, 214, 84), 26, { Speed = 26, Up = 1.6, Life = 0.9 })
		for i = 1, 3 do
			Pixels.ring(at, 4 + i * 3, rgb(255, 214, 84), { Delay = i * 0.12, Life = 0.5, Size = V(0.9, 0.5, 0.6) })
		end
	end)
end

local function watch(tag: string, handler: (Instance) -> ())
	CollectionService:GetInstanceAddedSignal(tag):Connect(handler)
	for _, item in CollectionService:GetTagged(tag) do
		handler(item)
	end
end

-- ===== Phòng kế tiếp =====
-- Chỗ chấm đỏ (UI/Tracker) bám và độ cao của chấm. Còn ở phòng cũ thì là cửa (chấm nằm trên xà cửa), qua cửa rồi mới là phòng mới
function Rooms.point(root: BasePart): (Vector3?, number)
	local goal, door = Rooms.Goal, Rooms.Door
	if goal and door then
		door = V(door.X, goal.Y, door.Z)
		if ((root.Position - goal) * V(1, 0, 1)).Magnitude > (door - goal).Magnitude then
			return door, 17
		end
	end
	return goal, 6
end

-- Chỗ cần đi tiếp trong phụ bản (nil = chưa có), cho nút AUTO
function Rooms.next(root: BasePart): Vector3?
	local goal = Rooms.point(root)
	if goal and goal ~= Rooms.Goal and ((goal - root.Position) * V(1, 0, 1)).Magnitude < 4 then
		return Rooms.Goal -- đã tới ngưỡng cửa thì đi thẳng vào phòng
	end
	return goal
end

-- ===== Raid: cả sân sắp nổ, chỉ vòng xanh là an toàn =====
local function blast(center: Vector3, radius: number, safe: { Vector3 }, safeRadius: number, time: number, color: Color3)
	if not Pixels.near(center, 320) then
		return
	end
	Sound.play("error", 0.7)
	local gap = 13
	for x = -math.floor(radius / gap), math.floor(radius / gap) do
		for z = -math.floor(radius / gap), math.floor(radius / gap) do
			local at = center + V(x * gap, 0.4, z * gap)
			local open = (at - center).Magnitude < radius - 3
			for _, spot in safe do
				open = open and (V(spot.X, at.Y, spot.Z) - at).Magnitude > safeRadius + 4
			end
			if open then
				Pixels.spawn({ CF = CF(at), Size = V(gap * 0.8, 0.3, gap * 0.8), Life = time, Hold = 1, Stages = { { 0, DANGER, 0.8 }, { 0.5, DANGER, 0.6 }, { 0.8, rgb(255, 150, 60), 0.35 }, { 0.94, WHITE, 0.1 } } })
			end
		end
	end
	for _, spot in safe do
		for i = 0, 15 do
			local a = i / 16 * math.pi * 2
			local p = V(spot.X + math.cos(a) * safeRadius, center.Y + 0.6, spot.Z + math.sin(a) * safeRadius)
			Pixels.spawn({ CF = CFrame.lookAt(p, V(spot.X, p.Y, spot.Z)), Size = V(safeRadius * 0.32, 1, 1), Life = time, Hold = 1, Colors = { SAFE } })
		end
		for i = 0, 3 do
			-- cột sáng để thấy từ xa
			Pixels.spawn({ CF = CF(spot.X, center.Y + 9 + i * 13, spot.Z), Size = V(2.6 - i * 0.5, 13, 2.6 - i * 0.5), Life = time, Hold = 1, Colors = { SAFE }, Alpha = 0.35 + i * 0.12 })
		end
	end
	task.delay(time, function()
		for i = 1, 3 do
			Pixels.ring(center + V(0, 1, 0), radius * i / 3, color, { Life = 0.6, Size = V(5, 5, 2), Count = 26 })
		end
		for _, spot in safe do
			Pixels.ring(V(spot.X, center.Y + 1, spot.Z), safeRadius, SAFE, { Life = 0.6 })
		end
		Pixels.flash(center + V(0, 8, 0), color, 60, 6)
		Effects.shake(5)
		Sound.play("boom", 0.6)
	end)
end

function Rooms.start()
	watch("RoomDoor", door)
	watch("RoomChest", chest)
	Net.on("Blast", blast)
	Net.on("ModeState", function(state)
		Rooms.Inside = state ~= nil and state.State ~= "lobby"
		Rooms.Goal = if state then state.Goal else nil
		Rooms.Door = if state then state.Door else nil
		Ambience.scene(if state and state.State ~= "lobby" then state.Mode else nil)
	end)
end

return Rooms
