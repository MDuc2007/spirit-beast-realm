-- Các chế độ chơi theo phòng riêng (tối đa MaxPlayers người) + treo máy. Đồ rơi của Dungeon, Raid, Tower ở Spoils.luau.
-- Lives: số lần được hồi sinh trong phòng (nil = gục là bị loại). Nonstop = bao nhiêu lần cũng được. OwnLoot = trùm trong phòng không rơi theo Drops.luau.
local rgb = Color3.fromRGB

local Modes = {
	MaxPlayers = 6,
	LobbyTime = 20,
	HpPerPlayer = 0.7, -- mỗi người thêm vào làm quái trâu thêm 70%
	RoomRadius = 62,

	Order = { "dungeon", "raid", "tower", "boss", "rush", "arena" },
	dungeon = {
		Name = "Dungeon", Icon = "🏰", Color = rgb(150, 100, 255), PickZone = true, PickDifficulty = true, TimeLimit = 900, Lives = 2, OwnLoot = true,
		Desc = "Fight from room to room. Doors open when every monster is down. Dodge the traps, loot the treasure room, beat the boss.",
		BossHp = 0.5,
		Middle = { "trap", "treasure", "elite" }, -- xáo trộn mỗi lượt; phòng đầu luôn là fight, phòng cuối luôn là boss
		Hp = { 0.8, 1.4, 2.4 }, -- máu quái theo độ khó, nhân với F.enemyHp (đã gồm F.toughness)
		RankTime = { S = { 150, 210, 330 }, A = { 270, 360, 540 } }, -- giây, theo độ khó
		Trap = { Every = 2.6, Radius = 7.5, Delay = 1.3, Damage = 1.6 },
	},
	raid = {
		Name = "Raid", Icon = "🐲", Color = rgb(255, 92, 132), TimeLimit = 720, LobbyTime = 40, MaxPlayers = 8, Lives = 3, OwnLoot = true,
		Desc = "A giant boss for up to 8 players. Break its shield crystals, dodge the meteors, run to the safe zone.",
		Radius = 80, BossHp = 2, HpPerPlayer = 0.65,
		Shields = { 0.66, 0.33 }, -- còn bấy nhiêu máu thì trùm bật khiên
		Crystals = 3, CrystalHp = 2, -- số pha lê; máu mỗi viên so với quái thường cùng cấp
		Pause = { 8, 6.5, 5 }, -- giây giữa hai chiêu lớn theo từng giai đoạn
		Meteor = { Radius = 11, Delay = 1.5, Damage = 1.5 },
		Blast = { Radius = 15, Delay = 3.2, Damage = 3 }, -- cả sân nổ, chỉ vòng xanh là an toàn
	},
	boss = {
		Name = "Boss Challenge", Icon = "👹", Color = rgb(255, 84, 84), PickZone = true, PickDifficulty = true, TimeLimit = 300,
		Desc = "Take on a boss alone or with friends. Higher difficulty, better drops.",
	},
	rush = {
		Name = "Boss Rush", Icon = "⚔️", Color = rgb(255, 160, 50), Level = 20, TimeLimit = 1500,
		Desc = "Fight all 10 bosses back to back. Every boss you beat pays out.",
		BossHp = 0.6,
	},
	tower = {
		Name = "Endless Tower", Icon = "🗼", Color = rgb(70, 190, 255), Level = 5, TimeLimit = 1800, Radius = 50, OwnLoot = true,
		Desc = "Loot on every floor, a boss with guaranteed gear every 5 floors. Start again from any 10th floor you have passed.",
		LevelPerFloor = 3, Count = 4, Step = 10,
	},
	arena = {
		Name = "PvP Arena", Icon = "🏟️", Color = rgb(196, 84, 255), Level = 5, TimeLimit = 180, MinPlayers = 2, LobbyTime = 30, Nonstop = true,
		Desc = "Free-for-all, 3 minutes. Most knockouts wins. Everyone gets a reward by rank.",
	},

	Difficulty = {
		{ Name = "Normal", Level = 1, Hp = 0.8, Reward = 1, Color = rgb(110, 220, 120) },
		{ Name = "Hard", Level = 1.15, Hp = 1.7, Reward = 2, Color = rgb(255, 180, 60) },
		{ Name = "Nightmare", Level = 1.35, Hp = 3.4, Reward = 4, Color = rgb(255, 70, 90) },
	},

	DungeonNames = {
		meadow = "Slime Cave", forest = "Root Maze", desert = "Pharaoh's Tomb",
		snow = "Ice Palace", volcano = "Magma Core", crystal = "Void Temple",
		swamp = "Drowned Crypt", sakura = "Shogun's Castle", thunder = "Storm Spire", sky = "Fallen Cathedral",
	},

	-- Treo máy ở cõi AFK: mỗi phút nhận thưởng tương đương Kills con quái cùng cấp. Thoát game thì không có gì.
	Afk = {
		Name = "AFK Realm", Color = rgb(132, 120, 255),
		Desc = "Travel to a quiet dream island and rest there. You earn rewards every minute while you stay. Leave any time to return to where you were.",
		CoinKills = 6, XpKills = 4, MinutesPerGem = 3, MinutesPerStone = 5,
	},
}

function Modes.limit(modeId: string): number
	return Modes[modeId].MaxPlayers or Modes.MaxPlayers
end

-- Thưởng khi hạ đủ 10 trùm trong Boss Rush
function Modes.rushReward()
	return { Gems = 240, Stones = 40, Gear = 3, Source = "Boss", HeroTicket = 0.6, GearTicket = 0.7 }
end

function Modes.bossReward(zoneIndex: number, difficulty: number)
	local mult = Modes.Difficulty[difficulty].Reward
	return {
		Gems = math.floor((10 + zoneIndex * 5) * mult), Stones = (2 + zoneIndex * 2) * mult, Gear = difficulty, Source = "Boss",
		HeroTicket = 0.06 * mult, GearTicket = 0.15 * mult,
	}
end

-- Thưởng đấu trường theo hạng. Không hạ được ai thì chỉ nhận mức thấp nhất.
function Modes.arenaReward(rank: number, kills: number)
	local tier = if kills <= 0 then 4 else math.min(rank, 4)
	return {
		Honor = ({ 40, 25, 15, 5 })[tier], Gems = ({ 30, 20, 12, 5 })[tier], Stones = ({ 8, 5, 3, 1 })[tier],
		CoinKills = ({ 40, 25, 15, 8 })[tier],
	}
end

return Modes
