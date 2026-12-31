--!strict
--[[
	Người bán hàng, trứng, pet đứng yên trong thế giới. Máy chủ chỉ đặt một khối đánh dấu (Build.figure);
	hình được vẽ ở máy người chơi khi tới gần và xoá khi đi xa, nên không tính vào số khối của thế giới.
	Người đứng gần sẽ quay mặt về phía người chơi, thở và vung tay nhẹ. Trứng và mảnh giáp dùng tag "Bob" (Ambience).
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local GearModels = require(Shared.Models.GearModels)
local HeroModels = require(Shared.Models.HeroModels)
local MountModels = require(Shared.Models.MountModels)
local PetModels = require(Shared.Models.PetModels)
local Pets = require(Shared.Config.Pets)

local Figures = {}
local NEAR, FAR = 230, 280 -- vẽ khi gần hơn NEAR, xoá khi xa hơn FAR
local LIVELY, LOOK = 90, 26 -- khoảng cách bắt đầu cử động, bắt đầu nhìn theo người chơi
local A = CFrame.Angles
local HIP, SIT = 2, 1.28 -- hông cao chừng này khi đứng; góc gập chân lúc ngồi

type Figure = { Anchor: BasePart, Kind: string, At: CFrame, Rig: any?, Turn: number, Phase: number }
local list: { [Instance]: Figure } = {}
local folder: Folder

local function draw(anchor: BasePart, kind: string): any
	local id, scale = anchor:GetAttribute("FigureId") :: string, anchor:GetAttribute("FigureScale") :: number
	if kind == "hero" or kind == "sitter" then
		return HeroModels.rig(id)
	elseif kind == "egg" then
		return PetModels.egg(Pets.EggById[id], scale)
	elseif kind == "mount" then
		return MountModels.rig(id)
	elseif kind == "gear" then
		return GearModels.gear(id, "Head", scale)
	end
	return PetModels.rig(id, 0, scale)
end

local function show(figure: Figure)
	local rig = draw(figure.Anchor, figure.Kind)
	rig.Model.Name = figure.Anchor.Name
	rig.Model:PivotTo(figure.At)
	rig.Model.Parent = folder
	if figure.Kind == "egg" or figure.Kind == "gear" then
		rig.Model:AddTag("Bob")
	end
	figure.Rig = rig
end

local function hide(figure: Figure)
	if figure.Rig then
		figure.Rig.Model:Destroy()
		figure.Rig = nil
	end
end

local function add(anchor: Instance)
	local kind, at = anchor:GetAttribute("Figure"), anchor:GetAttribute("FigureAt")
	if not list[anchor] and anchor:IsA("BasePart") and type(kind) == "string" and typeof(at) == "CFrame" then
		list[anchor] = { Anchor = anchor, Kind = kind, At = at, Turn = 0, Phase = at.X * 0.7 + at.Z * 0.3 }
	end
end

-- Góc quay thêm để mặt (-Z) của hình hướng về một điểm
local function facing(at: CFrame, point: Vector3): number
	local p = at:PointToObjectSpace(point)
	return math.atan2(-p.X, -p.Z)
end

function Figures.start()
	folder = Instance.new("Folder")
	folder.Name = "Figures"
	folder.Parent = Workspace
	CollectionService:GetInstanceAddedSignal("Figure"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Figure"):Connect(function(anchor)
		local figure = list[anchor]
		if figure then
			hide(figure)
			list[anchor] = nil
		end
	end)
	for _, anchor in CollectionService:GetTagged("Figure") do
		add(anchor)
	end

	-- mỗi lượt vẽ thêm tối đa một hình, hình gần nhất trước, để không khựng khi vừa dịch chuyển tới
	task.spawn(function()
		while true do
			local eye = Workspace.CurrentCamera.CFrame.Position
			local best, bestD = nil :: Figure?, NEAR
			for _, figure in list do
				local d = (figure.At.Position - eye).Magnitude
				if figure.Rig then
					if d > FAR then
						hide(figure)
					end
				elseif d < bestD then
					best, bestD = figure, d
				end
			end
			if best then
				show(best)
			end
			task.wait(if best then 0.05 else 0.4)
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local eye = Workspace.CurrentCamera.CFrame.Position
		local now = os.clock()
		for _, figure in list do
			local rig = figure.Rig
			if not rig or figure.Kind ~= "hero" and figure.Kind ~= "sitter" and figure.Kind ~= "pet" and figure.Kind ~= "mount" or (figure.At.Position - eye).Magnitude > LIVELY then
				continue
			end
			local t = now + figure.Phase
			local goal = if (figure.At.Position - eye).Magnitude < LOOK then math.clamp(facing(figure.At, eye), -1.2, 1.2) else 0
			figure.Turn += (goal - figure.Turn) * math.min(1, dt * 5)
			if figure.Kind == "hero" then
				local breath = math.sin(t * 2)
				rig.Root.CFrame = figure.At * CFrame.new(0, breath * 0.05 + 0.05, 0) * A(0, figure.Turn, breath * 0.012)
				-- thỉnh thoảng giơ tay chào
				local wave = math.clamp(math.sin(t * 0.55) * 6 - 5, 0, 1)
				rig:pose("ArmL", A(breath * 0.05, 0, -0.04 - breath * 0.03))
				rig:pose("ArmR", A(-breath * 0.05 + wave * 2.6, 0, 0.04 + breath * 0.03 + wave * math.sin(t * 9) * 0.25))
			elseif figure.Kind == "mount" then
				MountModels.gait(rig, 0, 0, t)
			elseif figure.Kind == "sitter" then
				-- ngồi câu cá: chân đung đưa, hai tay giữ cần, chỉ quay đầu nhìn người tới gần
				local breath = math.sin(t * 1.6)
				rig.Root.CFrame = figure.At * CFrame.new(0, breath * 0.03 - HIP, 0)
				rig:pose("LegL", A(SIT + math.sin(t * 1.3) * 0.12, 0, 0))
				rig:pose("LegR", A(SIT - math.sin(t * 1.3) * 0.12, 0, 0))
				rig:pose("ArmL", A(1.0 + breath * 0.03, 0, 0.42))
				rig:pose("ArmR", A(1.02 + breath * 0.03, 0, 0))
				rig:pose("Head", A(breath * 0.03, figure.Turn, 0))
			else
				local hop = math.abs(math.sin(t * 2.4)) * math.clamp(math.sin(t * 0.8) * 4 - 1.5, 0, 1)
				rig.Root.CFrame = figure.At * CFrame.new(0, hop * 1.1, 0) * A(0, figure.Turn + math.sin(t * 0.7) * 0.3, 0)
				rig:pose("Tail", A(0, math.sin(t * 6) * 0.35, 0))
			end
		end
	end)
end

return Figures
