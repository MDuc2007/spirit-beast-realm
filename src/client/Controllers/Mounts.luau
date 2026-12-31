-- Vẽ thú cưỡi dưới chân người đang cưỡi (thuộc tính Mount của người chơi), và nút lên xuống yên (phím B).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local MountModels = require(Shared.Models.MountModels)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)

local Mounts = {
	Riding = nil :: string?, -- con mình đang cưỡi
	Changed = Signal.new(),
	Refused = Signal.new(), -- (lời báo của máy chủ)
}
local player = Players.LocalPlayer
local views: { [Player]: any } = {}
local folder: Folder
local calling = false
local flat = Vector3.new(1, 0, 1)

-- id: lên đúng con đó; nil: lên con đang dùng, đang cưỡi thì xuống. quiet: AUTO gọi, bị từ chối thì khỏi báo
function Mounts.press(id: string?, quiet: boolean?)
	if calling then
		return
	end
	calling = true
	task.spawn(function()
		local called, ok, message = pcall(Net.call, "Ride", id)
		calling = false
		if called and not ok and message and not quiet then
			Mounts.Refused:Fire(message)
		end
	end)
end

local function clear(owner: Player)
	local view = views[owner]
	if view then
		views[owner] = nil
		view.Rig.Model:Destroy()
	end
end

local function read(owner: Player)
	clear(owner)
	local id = owner:GetAttribute("Mount")
	if type(id) == "string" then
		local rig = MountModels.rig(id)
		rig.Model.Name = "Mount"
		rig.Model.Parent = folder
		views[owner] = { Rig = rig, Phase = 0, Move = 0 }
	end
	if owner == player then
		Mounts.Riding = if type(id) == "string" then id else nil
		Sound.play("open", if Mounts.Riding then 0.8 else 1.2)
		Mounts.Changed:Fire()
	end
end

local function draw(owner: Player, view, dt: number, eye: Vector3, now: number)
	local root = Effects.rootOf(owner)
	local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or (root.Position - eye).Magnitude > 260 then
		view.Rig.Root.CFrame = CFrame.new(0, -150, 0)
		return
	end
	local speed = (root.AssemblyLinearVelocity * flat).Magnitude
	view.Move += (math.min(1, speed / 26) - view.Move) * math.min(1, dt * 7)
	view.Phase += dt * (3 + math.min(speed, 80) * 0.22)
	local at = root.Position - Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight, 0)
	local look = root.CFrame.LookVector * flat
	local base = if look.Magnitude > 0.05 then CFrame.lookAt(at, at + look) else CFrame.new(at)
	view.Rig.Root.CFrame = base * CFrame.new(0, math.abs(math.sin(view.Phase)) * 0.25 * view.Move, 0) * CFrame.Angles(math.cos(view.Phase) * 0.04 * view.Move, 0, 0)
	MountModels.gait(view.Rig, view.Phase, view.Move, now)
end

function Mounts.start()
	folder = Instance.new("Folder")
	folder.Name = "MountViews"
	folder.Parent = Workspace
	local function add(owner: Player)
		owner:GetAttributeChangedSignal("Mount"):Connect(function()
			read(owner)
		end)
		if owner:GetAttribute("Mount") then
			read(owner)
		end
	end
	Players.PlayerAdded:Connect(add)
	for _, owner in Players:GetPlayers() do
		add(owner)
	end
	Players.PlayerRemoving:Connect(clear)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.B then
			Mounts.press()
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local eye, now = Workspace.CurrentCamera.CFrame.Position, os.clock()
		for owner, view in views do
			draw(owner, view, dt, eye, now)
		end
	end)
end

return Mounts
