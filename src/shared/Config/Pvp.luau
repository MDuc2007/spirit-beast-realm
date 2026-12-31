-- Đấu người với người. Sát thương tính theo % máu tối đa của người bị đánh để mọi cấp đều có cơ hội.
return {
	LockTime = 15, -- giây sau đòn gần nhất mới được tắt PvP / dịch chuyển
	SpawnShield = 5, -- giây không thể đánh và bị đánh sau khi hồi sinh

	Swing = 0.09, -- đòn thường: phần máu mất mỗi giây khi hai bên ngang sức
	Skill = 0.035, -- chiêu: phần máu mất = Skill x Mult của chiêu
	Crit = 1.4,
	MinRatio = 0.6, -- giới hạn chênh lệch lực chiến
	MaxRatio = 1.5,
	SwingCap = 0.18, -- tối đa mỗi đòn thường
	SkillCap = 0.3, -- tối đa mỗi nhịp chiêu
	CastCap = 0.45, -- tối đa của cả một lần dùng chiêu lên cùng một người
	StunTime = 0.6, -- choáng người chơi ngắn hơn choáng quái
	StunEvery = 4,

	Honor = 10,
	HonorPerStreak = 2, -- thưởng thêm khi hạ người đang có chuỗi thắng (tính tối đa 5 mạng)
	CoinKills = 10, -- vàng = bấy nhiêu con quái cùng cấp nạn nhân
	RepeatTime = 300, -- hạ lại cùng một người trong thời gian này thì không có thưởng
	LevelGap = 0.3, -- nạn nhân thấp hơn quá 30% cấp (ít nhất 10 cấp) thì không có thưởng
	LevelGapMin = 10,
	Streaks = { [3] = "Rare", [5] = "Epic", [10] = "Legendary" },
}
