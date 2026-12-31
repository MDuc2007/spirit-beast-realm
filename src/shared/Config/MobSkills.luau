--[[
	Chiêu của quái thường: mỗi loại một chiêu, luôn báo trước trên mặt đất nên né được. Cách ra đòn ở server/Services/MobSkills.
	Kind:
	  leap  : nhảy lên rồi giáng xuống chỗ mục tiêu đang đứng (Radius)
	  dash  : lao thẳng một đường dài Length rộng Width, dừng ở cuối đường
	  cone  : quạt trước mặt, bán kính Radius, nửa góc Angle (radian)
	  slam  : đập đất quanh mình (Radius)
	  burst : Count vòng tròn Radius nổ lần lượt cách nhau Gap giây: vòng đầu ở chỗ mục tiêu, các vòng sau đuổi theo hướng chạy
	  beam  : Count tia dài Length rộng Width, tia giữa nhắm vào mục tiêu, hai tia cạnh lệch Step (radian)
	Damage = số lần đòn đánh thường. Cool: hồi chiêu (giây). Warn: báo trước bao lâu. Reach: mục tiêu trong chừng này stud mới dùng.
	Hold: choáng (giây). Slow, SlowTime: làm chậm. Fx: hình nổ có sẵn trong client/Controllers/BossFx.
]]
return {
	Cap = 0.3, -- một chiêu lấy nhiều nhất chừng này máu tối đa của người thấp hơn quái không quá BossSkills.CapBelow cấp
	First = { 2, 5 }, -- giây từ lúc vào trận tới chiêu đầu, ngẫu nhiên để cả bầy không ra chiêu cùng lúc
	Rest = 0.45, -- giây đứng lại sau khi ra chiêu
	ById = {
		-- Đồng cỏ
		slime = { Name = "Slime Hop", Kind = "leap", Cool = 9, Warn = 1.1, Damage = 1.5, Radius = 6, Reach = 22, High = 9, Fx = "splash" },
		mushroom = { Name = "Spore Cloud", Kind = "slam", Cool = 10, Warn = 1.2, Damage = 1.4, Radius = 9, Reach = 9, Slow = 0.35, SlowTime = 1.5, Fx = "blast" },
		bee = { Name = "Sting Dash", Kind = "dash", Cool = 9, Warn = 0.95, Damage = 1.6, Length = 24, Width = 5, Reach = 20, Fx = "charge" },
		beetle = { Name = "Horn Charge", Kind = "dash", Cool = 10, Warn = 1.1, Damage = 1.8, Length = 26, Width = 6, Reach = 22, Fx = "charge" },
		-- Rừng
		wolf = { Name = "Pounce", Kind = "leap", Cool = 8, Warn = 0.9, Damage = 1.7, Radius = 6, Reach = 24, High = 6, Fx = "blast" },
		goblin = { Name = "Fire Bombs", Kind = "burst", Cool = 10, Warn = 1.05, Damage = 1.4, Radius = 5.5, Count = 3, Gap = 0.35, Reach = 26, Fx = "geyser" },
		treant = { Name = "Root Slam", Kind = "slam", Cool = 11, Warn = 1.25, Damage = 1.9, Radius = 12, Reach = 11, Hold = 0.6, Fx = "vine" },
		spider = { Name = "Venom Spray", Kind = "cone", Cool = 9, Warn = 1.05, Damage = 1.6, Radius = 19, Angle = 0.5, Reach = 16, Slow = 0.4, SlowTime = 1.6, Fx = "fan" },
		-- Sa mạc
		scorpion = { Name = "Tail Sweep", Kind = "cone", Cool = 8, Warn = 1, Damage = 1.8, Radius = 15, Angle = 0.85, Reach = 12, Fx = "fan" },
		mummy = { Name = "Cursed Bandages", Kind = "beam", Cool = 10, Warn = 1.1, Damage = 1.6, Length = 30, Width = 4.5, Count = 1, Reach = 26, Hold = 0.7, Fx = "scarabs" },
		sandgolem = { Name = "Quicksand", Kind = "burst", Cool = 11, Warn = 1.2, Damage = 1.7, Radius = 7, Count = 2, Gap = 0.6, Reach = 28, Slow = 0.4, SlowTime = 1.6, Fx = "tomb" },
		vulture = { Name = "Dive Bomb", Kind = "dash", Cool = 8, Warn = 0.95, Damage = 1.8, Length = 32, Width = 6, Reach = 28, Fx = "charge" },
		-- Băng nguyên
		icewolf = { Name = "Frost Pounce", Kind = "leap", Cool = 8, Warn = 0.9, Damage = 1.8, Radius = 7, Reach = 26, High = 7, Slow = 0.35, SlowTime = 1.4, Fx = "blast" },
		yeti = { Name = "Avalanche Smash", Kind = "slam", Cool = 11, Warn = 1.3, Damage = 2.1, Radius = 14, Reach = 13, Hold = 0.6, Fx = "icicle" },
		icespirit = { Name = "Ice Lances", Kind = "beam", Cool = 9, Warn = 1.05, Damage = 1.6, Length = 34, Width = 3.6, Count = 3, Step = 0.32, Reach = 30, Fx = "icebeam" },
		frostslime = { Name = "Glacial Crash", Kind = "leap", Cool = 9, Warn = 1.15, Damage = 1.9, Radius = 9, Reach = 26, High = 12, Slow = 0.4, SlowTime = 1.5, Fx = "splash" },
		-- Núi lửa
		firebat = { Name = "Flame Dive", Kind = "dash", Cool = 8, Warn = 0.9, Damage = 1.8, Length = 32, Width = 6, Reach = 28, Fx = "charge" },
		magmagolem = { Name = "Magma Eruption", Kind = "burst", Cool = 11, Warn = 1.15, Damage = 1.8, Radius = 7, Count = 3, Gap = 0.45, Reach = 30, Fx = "geyser" },
		demon = { Name = "Hellfire Cone", Kind = "cone", Cool = 9, Warn = 1.05, Damage = 2, Radius = 23, Angle = 0.5, Reach = 19, Fx = "fan" },
		hellhound = { Name = "Triple Pounce", Kind = "leap", Cool = 9, Warn = 0.9, Damage = 2, Radius = 8, Reach = 28, High = 8, Fx = "geyser" },
		-- Vực pha lê
		shade = { Name = "Shadow Step", Kind = "burst", Cool = 9, Warn = 0.95, Damage = 1.8, Radius = 6.5, Count = 3, Gap = 0.35, Reach = 28, Fx = "rift" },
		voidknight = { Name = "Void Cleave", Kind = "cone", Cool = 9, Warn = 1, Damage = 2.1, Radius = 20, Angle = 0.7, Reach = 16, Fx = "fan" },
		crystalgolem = { Name = "Crystal Quake", Kind = "slam", Cool = 11, Warn = 1.3, Damage = 2.3, Radius = 16, Reach = 15, Hold = 0.6, Fx = "thorns" },
		voideye = { Name = "Void Rays", Kind = "beam", Cool = 9, Warn = 1.05, Damage = 1.9, Length = 40, Width = 4, Count = 3, Step = 0.35, Reach = 34, Fx = "voidray" },
		-- Đầm lầy
		bogzombie = { Name = "Rotten Lunge", Kind = "leap", Cool = 8, Warn = 0.9, Damage = 2, Radius = 7, Reach = 24, High = 5, Slow = 0.4, SlowTime = 1.5, Fx = "bog" },
		willowisp = { Name = "Ghost Lights", Kind = "burst", Cool = 9, Warn = 0.95, Damage = 1.9, Radius = 6.5, Count = 4, Gap = 0.32, Reach = 30, Fx = "wisp" },
		plaguetoad = { Name = "Plague Belch", Kind = "cone", Cool = 9, Warn = 1.05, Damage = 2.1, Radius = 24, Angle = 0.55, Reach = 20, Slow = 0.4, SlowTime = 1.8, Fx = "miasma" },
		graveknight = { Name = "Grave Cleave", Kind = "cone", Cool = 9, Warn = 1, Damage = 2.3, Radius = 21, Angle = 0.8, Reach = 17, Hold = 0.5, Fx = "fan" },
		-- Anh đào
		ashigaru = { Name = "Spear Rush", Kind = "dash", Cool = 8, Warn = 0.9, Damage = 2.1, Length = 34, Width = 5.5, Reach = 30, Fx = "slash" },
		kitsune = { Name = "Foxfire", Kind = "burst", Cool = 9, Warn = 0.9, Damage = 2, Radius = 6.5, Count = 4, Gap = 0.3, Reach = 32, Fx = "wisp" },
		lanternyokai = { Name = "Lantern Breath", Kind = "cone", Cool = 9, Warn = 1, Damage = 2.1, Radius = 25, Angle = 0.5, Reach = 21, Fx = "fan" },
		oni = { Name = "Club Quake", Kind = "slam", Cool = 11, Warn = 1.25, Damage = 2.6, Radius = 17, Reach = 16, Hold = 0.6, Fx = "blast" },
		-- Cao nguyên sấm
		stormhawk = { Name = "Lightning Dive", Kind = "dash", Cool = 8, Warn = 0.85, Damage = 2.1, Length = 38, Width = 6, Reach = 34, Fx = "bolt" },
		voltram = { Name = "Volt Charge", Kind = "dash", Cool = 9, Warn = 1, Damage = 2.4, Length = 36, Width = 7.5, Reach = 30, Hold = 0.5, Fx = "bolt" },
		stormdjinn = { Name = "Chain Bolts", Kind = "burst", Cool = 9, Warn = 0.95, Damage = 2.1, Radius = 7, Count = 4, Gap = 0.3, Reach = 34, Fx = "bolt" },
		runegolem = { Name = "Rune Shock", Kind = "slam", Cool = 11, Warn = 1.25, Damage = 2.7, Radius = 18, Reach = 17, Hold = 0.6, Fx = "bolt" },
		-- Thánh địa
		skysentry = { Name = "Feather Volley", Kind = "beam", Cool = 8, Warn = 0.95, Damage = 2, Length = 38, Width = 3.8, Count = 3, Step = 0.28, Reach = 34, Fx = "holyray" },
		templar = { Name = "Righteous Cleave", Kind = "cone", Cool = 9, Warn = 0.95, Damage = 2.4, Radius = 22, Angle = 0.8, Reach = 18, Fx = "fan" },
		sunlion = { Name = "Solar Pounce", Kind = "leap", Cool = 8, Warn = 0.9, Damage = 2.4, Radius = 10, Reach = 30, High = 9, Fx = "holy" },
		seraphorb = { Name = "Seraph Gaze", Kind = "beam", Cool = 9, Warn = 1, Damage = 2.2, Length = 44, Width = 4, Count = 5, Step = 0.3, Reach = 38, Fx = "holyray" },
	} :: { [string]: any },
}
