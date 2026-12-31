local Services = script.Parent.Services

-- Thế giới dựng trước, DataService chạy cuối cùng: người chơi chỉ được nạp khi mọi hệ thống đã sẵn sàng.
local order = {
	"WorldService",
	"ProgressService",
	"QuestService",
	"AchievementService",
	"CharacterService",
	"EnemyService",
	"PvpService",
	"CombatService",
	"InventoryService",
	"PetService",
	"GearService",
	"DropService",
	"StarterService",
	"GachaService",
	"ShopService",
	"CraftService",
	"SkillService",
	"TradeService",
	"DailyService",
	"ExploreService",
	"GatherService",
	"FishService",
	"CheckpointService",
	"WildsService",
	"EventService",
	"MerchantService",
	"SocialService",
	"FunnelService",
	"WeatherService",
	"ModeService",
	"AfkService",
	"MountService",
	"BoardService",
	"AdminService",
	"DataService",
}

local loaded = {}
for _, name in order do
	loaded[name] = require(Services:FindFirstChild(name))
end
for _, name in order do
	local service = loaded[name]
	if service.start then
		local ok, err = pcall(service.start)
		if not ok then
			warn(`[Main] {name} failed to start: {err}`)
		end
	end
end
print("[Spirit Beast Realm] Server ready")
