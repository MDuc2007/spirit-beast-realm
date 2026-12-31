-- Cổng dịch chuyển (checkpoint) của từng đảo. Chỉ dựng khung đá; mặt cổng phát sáng do client vẽ (Controllers/Checkpoint).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local GateModels = require(Shared.Models.GateModels)
local WorldMap = require(Shared.WorldMap)
local Build = require(script.Parent.Build)

local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local Gates = {}

function Gates.build(parent: Instance): { [string]: BasePart }
	local anchors = {}
	for _, point in Checkpoints.List do
		local m = Build.model(parent, "Portal_" .. point.Id)
		local cf = Checkpoints.frame(point)
		for _, s in GateModels.stone(point.Color) do
			Build.part(m, s[1], cf * s[2], s[3], { Material = s[4] })
		end
		if point.Id == "hub" then
			-- lối lát đá từ quảng trường ra cổng
			for i = 0, 1 do
				Build.part(m, V(12, 0.7, 9.6), CF(0, WorldMap.Base + 0.05, -62 - i * 9.8), Color3.fromRGB(206, 200, 196), { Material = M.Cobblestone, Shadow = false })
			end
		end
		local anchor = Build.part(m, V(10, 12, 2), cf * CF(GateModels.Middle), point.Color, { Transparency = 1, Collide = false, Shadow = false, Name = "PortalAnchor" })
		anchor:SetAttribute("Checkpoint", point.Id)
		anchor:AddTag("Checkpoint")
		Build.label(anchor, point.Name, "Checkpoint Portal", point.Color:Lerp(Color3.new(1, 1, 1), 0.35), 19, 170)
		anchors[point.Id] = anchor
	end
	return anchors
end

return Gates
