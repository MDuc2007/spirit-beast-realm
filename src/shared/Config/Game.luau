-- Hằng số chung. Chỉnh cân bằng game ở đây.
return {
	Title = "Spirit Beast Realm",
	-- Đổi hai tên này = mọi người chơi và bảng xếp hạng bắt đầu lại từ đầu. Dữ liệu cũ vẫn nằm dưới tên cũ, đổi tên lại là dùng lại được.
	-- v1 -> v2 ngày 29/12/2026 theo yêu cầu của chủ dự án
	DataStoreName = "PlayerData_v2",
	BoardStoreName = "Board_%s_v2",

	MaxLevel = 330,
	PointsPerLevel = 3,
	GemsPerLevel = 1,
	GemsPer10Levels = 10,

	-- Pet
	BasePetSlots = 3,
	MaxPetSlots = 6,
	BasePetStorage = 40,
	MaxPetStorage = 200,
	PetMaxLevel = 50,
	FuseCount = 4,

	-- Trao đổi
	TradeMinLevel = 5,
	TradeMaxPets = 8,
	TradeConfirmDelay = 3,
	TradeRequestTimeout = 20,

	-- Chiến đấu
	CritMultiplier = 2,
	-- giây trùm của từng đảo hồi lại sau khi bị hạ. Sa mạc, tuyết, pha lê còn phải chờ thời tiết: xem Weather
	BossRespawn = { meadow = 180, forest = 210, desert = 240, snow = 270, volcano = 330, crystal = 360, swamp = 390, sakura = 420, thunder = 450, sky = 480 } :: { [string]: number },
	EnemyRespawn = 9,
	MinDamageShare = 0.05, -- gây ít nhất 5% máu quái thì nhận đủ thưởng

	StatResetCost = 50,

	-- Âm nhạc: điền ID âm thanh bạn có quyền sử dụng (0 = tắt)
	MusicId = 0,
}
