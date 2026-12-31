--[[
	Đi tới một đảo: đã mở checkpoint thì dịch chuyển (màn hình phủ kín bằng ô vuông rồi mở ra ở nơi mới),
	chưa mở thì bật chấm đỏ chỉ đường tới cổng của đảo đó. Mọi nút "Go", "Teleport" đều đi qua đây.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Controllers = script.Parent.Parent.Controllers
local Checkpoint = require(Controllers.Checkpoint)
local Guide = require(Controllers.Guide)
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Manager = require(script.Parent.Manager)
local Toast = require(script.Parent.Toast)
local Wipe = require(script.Parent.Wipe)

local Travel = { Busy = false }

function Travel.unlocked(id: string): boolean
	return Checkpoints.has(State.Data, id)
end

-- Bật chấm đỏ tới cổng chưa mở
function Travel.guide(id: string)
	local point = Checkpoints.ById[id]
	Guide.track({ Id = "portal_" .. id, Name = point.Name, Color = point.Color, Icon = "portal", Checkpoint = id, Point = WorldMap.ground(point.X, point.Z) })
	Toast.show(`Follow the red dot to the {point.Name} portal`, "info")
	Manager.close()
end

-- Trả về true nếu đã tới nơi. quiet: chưa có checkpoint thì không tự chỉ đường tới cổng
function Travel.go(id: string, quiet: boolean?): boolean
	if Travel.Busy then
		return false
	end
	local point = Checkpoints.ById[id]
	if not Travel.unlocked(id) then
		if quiet then
			Toast.show(`No checkpoint at {point.Name} yet. Follow the red dot!`, "info")
			Manager.close()
		else
			Travel.guide(id)
		end
		return false
	end
	Travel.Busy = true
	Sound.play("reveal", 1.2)
	local open = Wipe.cover(point.Name, point.Color)
	task.wait(0.42)
	local called, ok, message = pcall(Net.call, "Teleport", id)
	if called and ok then
		Manager.close()
		task.wait(0.25)
	end
	open()
	Travel.Busy = false
	if called and ok then
		Checkpoint.arrive(id)
		return true
	end
	Toast.show(if called and type(message) == "string" then message else "Travel failed. Try again.", "error")
	return false
end

return Travel
