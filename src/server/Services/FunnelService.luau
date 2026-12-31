-- Đo xem người chơi mới bỏ game ở bước nào (Creator Dashboard > Analytics > Funnels).
local AnalyticsService = game:GetService("AnalyticsService")

local DataService = require(script.Parent.DataService)
local ProgressService = require(script.Parent.ProgressService)

local FunnelService = {}

local STEPS = { join = 1, kill = 2, level = 3, hatch = 4, weapon = 5, summon = 6, fuse = 7 }
local NAMES = { "Joined the game", "First kill", "Reached level 2", "First hatch", "First weapon bought", "First summon", "First fusion" }

local function reach(player: Player, kind: string)
	local data, step = DataService.get(player), STEPS[kind]
	if not data or not step or data.Funnel[kind] then
		return
	end
	DataService.set(player, { "Funnel", kind }, true)
	task.spawn(pcall, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, NAMES[step])
	end)
end

function FunnelService.start()
	DataService.Loaded:Connect(function(player)
		reach(player, "join")
	end)
	ProgressService.Event:Connect(reach)
end

return FunnelService
