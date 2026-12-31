--[[
	Lái thuyền trên máy của người lái: hướng mũi theo phím di chuyển hoặc cần điều khiển, tránh bờ bằng SeaMap,
	tự lái tới bến đã chọn. Kèm bọt nước sau đuôi mọi con thuyền.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Boats = require(Shared.Config.Boats)
local Look = require(Shared.Look)
local Net = require(Shared.Net)
local SeaMap = require(Shared.SeaMap)
local Signal = require(Shared.Signal)
local WorldMap = require(Shared.WorldMap)
local Effects = require(script.Parent.Effects)
local Guide = require(script.Parent.Guide)
local Sound = require(script.Parent.Sound)

local Boat = {
	Role = nil :: string?, -- "driver" | "rider" | nil
	Course = nil :: string?, -- vùng đang tự lái tới
	Left = 0, -- quãng đường biển còn lại khi tự lái
	Speed = 0,
	Pilot = false, -- AUTO đang lái: chỉ tính phím và cần điều khiển người chơi thật sự bấm
	TookOver = 0, -- lần gần nhất người chơi tự cầm lái
	Changed = Signal.new(),
	Arrived = Signal.new(), -- (mã vùng)
	Refused = Signal.new(), -- (thông báo)
}
local player = Players.LocalPlayer
local V = Vector3.new
local WATER = WorldMap.WaterLevel
local controls: any = nil
local seat: any = nil
local craft: any = nil -- { Hull, Def, Dir (Vector2), X, Z }
local aim: Vector2? = nil
local calling = false

-- Đóng thuyền ở chỗ thợ rồi lên ngay; đang ngồi thuyền thì rời thuyền
function Boat.launch(id: string?)
	if calling then
		return
	end
	calling = true
	task.spawn(function()
		local ok, message = Net.call("CallBoat", id)
		calling = false
		if ok then
			Sound.play("open", 0.7)
		elseif message then
			Boat.Refused:Fire(message)
		end
	end)
end

-- Nút Leave boat, phím B
function Boat.press()
	if Boat.Role then
		Boat.launch()
	end
end

-- Tự lái tới bến của một vùng, nil = tắt
function Boat.sail(id: string?)
	local course = if Boat.Role == "driver" and id and WorldMap.DockOf[id] then id else nil
	if course ~= Boat.Course then
		Boat.Course, aim = course, nil
		Boat.Changed:Fire()
	end
end

-- Hướng người chơi muốn đi trên mặt phẳng ngang, độ dài 0..1
local function wish(humanoid: Humanoid): Vector2
	local move = if Boat.Pilot then Vector3.zero else humanoid.MoveDirection -- AUTO vừa chạy bộ tới bến: hướng đi cũ có thể còn sót
	if move.Magnitude < 0.05 and controls then
		-- đang ngồi thì MoveDirection có thể bằng 0: tự đổi cần điều khiển theo hướng máy quay
		local stick = controls:GetMoveVector()
		if stick.Magnitude > 0.05 then
			local look = Workspace.CurrentCamera.CFrame.LookVector * V(1, 0, 1)
			if look.Magnitude > 0.05 then
				look = look.Unit
				move = look * -stick.Z + V(-look.Z, 0, look.X) * stick.X
			end
		end
	end
	local flat = Vector2.new(move.X, move.Z)
	return if flat.Magnitude > 1 then flat.Unit else flat
end

local function steer(dt: number, humanoid: Humanoid)
	local def, hull = craft.Def, craft.Hull
	local want = wish(humanoid)
	if want.Magnitude > 0.2 then
		Boat.TookOver = os.clock()
		Boat.sail(nil) -- tự tay lái thì thôi tự động
	elseif Boat.Course then
		craft.Think -= dt
		if craft.Think <= 0 or not aim then
			craft.Think = 0.25
			aim, Boat.Left = SeaMap.route(craft.X, craft.Z, Boat.Course)
		end
		if aim then
			local to = aim - Vector2.new(craft.X, craft.Z)
			local berth = SeaMap.berth(Boat.Course) :: Vector2
			if (berth - Vector2.new(craft.X, craft.Z)).Magnitude < def.Length / 2 + 12 or craft.Stuck > 4 then
				local id = Boat.Course
				local there = craft.Stuck <= 4
				Boat.sail(nil)
				craft.Stuck = 0
				if there then
					Boat.Arrived:Fire(id)
				end
			elseif to.Magnitude > 1 then
				want = to.Unit * math.clamp(Boat.Left / 90, 0.35, 1)
			end
		end
	end

	-- xoay mũi dần về hướng muốn đi; quay gấp thì chậm lại
	local push = want.Magnitude
	local dir: Vector2 = craft.Dir
	local turned = 0
	if push > 0.05 then
		local goal = want / push
		local angle = math.atan2(dir.X * goal.Y - dir.Y * goal.X, dir:Dot(goal))
		turned = math.clamp(angle, -def.Turn * dt, def.Turn * dt)
		local c, s = math.cos(turned), math.sin(turned)
		local next = Vector2.new(dir.X * c - dir.Y * s, dir.X * s + dir.Y * c).Unit
		-- quay tại chỗ chỉ cần phần giữa thân thuyền còn trống, nếu không thì sát bờ là kẹt luôn
		if SeaMap.fits(craft.X, craft.Z, next.X, next.Y, def.Length * 0.5, def.Width * 0.8) or not SeaMap.fits(craft.X, craft.Z, dir.X, dir.Y, def.Length * 0.5, def.Width * 0.8) then
			dir = next
		end
		push *= math.clamp(0.25 + 0.75 * math.cos(angle), 0.15, 1)
	end
	local top = def.Speed * push
	Boat.Speed += (top - Boat.Speed) * math.min(1, dt * (if top > Boat.Speed then 1.3 else 1.8))
	if Boat.Speed < 0.3 and push <= 0.05 then
		Boat.Speed = 0
	end
	local x, z, kept = craft.X, craft.Z, 1
	if Boat.Speed > 0 then
		local step = dir * Boat.Speed * dt
		x, z, kept = SeaMap.slide(craft.X, craft.Z, step.X, step.Y, dir.X, dir.Y, def.Length, def.Width)
	end
	if kept == 0 and push > 0.05 then
		-- mũi vướng bờ: trôi ngang chầm chậm theo hướng muốn đi, dần ra khỏi chỗ kẹt
		local drift = want.Unit * 9 * dt
		x, z, kept = SeaMap.slide(craft.X, craft.Z, drift.X, drift.Y, dir.X, dir.Y, def.Length * 0.5, def.Width * 0.8)
		if kept == 0 and SeaMap.open(craft.X + drift.X, craft.Z + drift.Y) then
			x, z, kept = craft.X + drift.X, craft.Z + drift.Y, 0.1
		end
		kept = math.min(kept, 0.4)
	end
	if kept < 0.5 and Boat.Speed > 14 then
		if os.clock() - craft.Bumped > 0.8 then
			craft.Bumped = os.clock()
			Sound.play("hit", 0.6)
			Effects.shake(0.25)
		end
		Boat.Speed *= 0.35
	end
	craft.Stuck = if Boat.Course and kept == 0 then craft.Stuck + dt else 0
	craft.Dir, craft.X, craft.Z = dir, x, z

	-- nhấp nhô theo sóng, nghiêng khi rẽ, ngóc mũi khi tăng tốc
	local t = os.clock()
	craft.Roll += (math.clamp(-turned / math.max(dt, 1e-3) * 0.09 * Boat.Speed / def.Speed, -0.16, 0.16) - craft.Roll) * math.min(1, dt * 4)
	craft.Pitch += (math.clamp((top - Boat.Speed) / def.Speed * 0.12, -0.05, 0.1) - craft.Pitch) * math.min(1, dt * 3)
	local y = WATER + math.sin(t * 1.7) * 0.22 + Boat.Speed / def.Speed * 0.3
	hull.CFrame = CFrame.lookAt(V(x, y, z), V(x + dir.X, y, z + dir.Y)) * CFrame.Angles(craft.Pitch + math.sin(t * 1.3) * 0.015, 0, craft.Roll + math.sin(t * 1.1) * 0.02)
	hull.AssemblyLinearVelocity = V(dir.X, 0, dir.Y) * Boat.Speed
	hull.AssemblyAngularVelocity = Vector3.zero
end

-- ===== Bọt nước =====
local FOAM = 72
local foam: { any } = {}
local nextFoam = 1
local trails: { [Instance]: { At: Vector3, Speed: number } } = {}
local HIDDEN = CFrame.new(0, -500, 0)
local function puff(at: Vector3, drift: Vector3, size: number)
	local item = foam[nextFoam]
	nextFoam = nextFoam % FOAM + 1
	item.Born, item.At, item.Drift, item.Size = os.clock(), at, drift, size
end
local function wakes(dt: number, eye: Vector3)
	for _, model in CollectionService:GetTagged("Boat") do
		local hull = model:FindFirstChild("Hull") :: BasePart?
		local def = Boats.ById[model:GetAttribute("Boat") :: any]
		if hull and def then
			local cf = hull.CFrame
			local mark = trails[model]
			if not mark then
				mark = { At = cf.Position, Speed = 0 }
				trails[model] = mark
			end
			local moved = (cf.Position - mark.At) * V(1, 0, 1)
			local gap = 3.2
			if moved.Magnitude > 60 then
				mark.At = cf.Position
			elseif moved.Magnitude > gap then
				mark.At = cf.Position
				if (cf.Position - eye).Magnitude < 420 then
					local right = cf.RightVector * V(1, 0, 1)
					for _, side in { -1, 1 } do
						puff(V(cf.X, WATER + 0.05, cf.Z) - cf.LookVector * V(1, 0, 1) * (def.Length * 0.38) + right * side * def.Width * 0.36, right * side * 3.4, 1.6 + def.Width * 0.09)
					end
				end
			end
		end
	end
	for model in trails do
		if not model.Parent then
			trails[model] = nil
		end
	end
	local now = os.clock()
	local parts, frames = {}, {}
	for _, item in foam do
		if item.Born then
			local age = (now - item.Born) / 1.5
			if age >= 1 then
				item.Born = nil
				table.insert(parts, item.Part)
				table.insert(frames, HIDDEN)
			else
				-- phình to rồi mờ dần; bản pixel thì theo nấc
				local step = Look.Pixel
				local grow = (if step then math.floor((0.5 + age * 1.1) * 4) / 4 else 0.5 + age * 1.1) * item.Size
				item.Part.Size = if step then V(grow, 0.3, grow) else V(0.3, grow, grow)
				item.Part.Transparency = 0.25 + (if step then math.floor(age * 5) / 5 else age) * 0.7
				table.insert(parts, item.Part)
				table.insert(frames, CFrame.new(item.At + item.Drift * age) * (if step then CFrame.identity else CFrame.Angles(0, 0, math.pi / 2)))
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function readSeat()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local now: any = humanoid and humanoid.Health > 0 and humanoid.SeatPart
	local model = now and now.Parent
	if now and not (model and model:HasTag("Boat")) then
		now = nil
	end
	if now == seat then
		return humanoid
	end
	seat = now
	craft, aim, Boat.Course, Boat.Speed = nil, nil, nil, 0
	Boat.Role = if not now then nil elseif now.Name == "Helm" then "driver" else "rider"
	if Boat.Role == "driver" then
		local hull = model:WaitForChild("Hull", 5)
		if hull then
			local look = hull.CFrame.LookVector * V(1, 0, 1)
			craft = {
				Hull = hull, Def = Boats.ById[model:GetAttribute("Boat")], Dir = Vector2.new(look.X, look.Z).Unit, X = hull.Position.X, Z = hull.Position.Z,
				Roll = 0, Pitch = 0, Think = 0, Stuck = 0, Bumped = 0,
			}
		end
	end
	-- đang ngồi thuyền thì ẩn mọi nút bấm quanh đó
	ProximityPromptService.Enabled = Boat.Role == nil
	Guide.Sailing = Boat.Role ~= nil
	Boat.Changed:Fire()
	return humanoid
end

function Boat.start()
	local folder = Instance.new("Folder")
	folder.Name = "Foam"
	folder.Parent = Workspace
	for i = 1, FOAM do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = Color3.fromRGB(240, 252, 255)
		part.Size = V(2, 0.3, 2)
		part.CFrame = HIDDEN
		if not Look.Pixel then
			part.Shape = Enum.PartType.Cylinder
		end
		part.Parent = folder
		foam[i] = { Part = part }
	end
	task.spawn(function()
		pcall(function()
			local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 15)
			controls = (require :: any)(module):GetControls()
		end)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.B then
			Boat.press()
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		local humanoid = readSeat()
		if craft and humanoid and Boat.Role == "driver" then
			if craft.Hull.Parent and not craft.Hull.Anchored then
				steer(math.min(dt, 0.1), humanoid)
			end
		end
		wakes(dt, Workspace.CurrentCamera.CFrame.Position)
	end)
end

return Boat
