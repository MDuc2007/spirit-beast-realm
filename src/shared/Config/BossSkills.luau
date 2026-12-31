--[[
	Bộ chiêu riêng của các trùm vùng. Cách ra đòn ở server/Services/BossKits, hình ở client/Controllers/BossFx.
	Damage = số lần đòn đánh thường của trùm. Mỗi đòn lấy nhiều nhất Cap phần máu tối đa của người đúng cấp (mặc định Cap ở cuối file).
	Phase = 2: chỉ dùng khi đã nổi giận (còn dưới nửa máu). Cool: hồi chiêu (giây). Warn: thời gian báo trước. Open: chỉ dùng ngoài thế giới, không dùng trong phòng riêng.
	Reach mọi chiêu tính cho sân bán kính 46; sân nhỏ hơn thì thu lại theo tỉ lệ.
]]
local rgb = Color3.fromRGB

local BossSkills = {
	Field = 46, -- bán kính sân mà các số dưới đây tính theo
	Rage = 0.5, -- còn dưới chừng này máu thì nổi giận
	RageTime = 2.2, -- giây gầm khi nổi giận
	First = 3.5, -- giây từ lúc vào trận tới chiêu đầu
	Cap = 0.42, -- một đòn lấy nhiều nhất chừng này máu tối đa...
	CapBelow = 8, -- ...của người thấp hơn trùm không quá chừng này cấp
	Idle = 5, -- không còn ai để đánh chừng này giây thì trùm về chỗ, máu giữ nguyên
	Keep = 180, -- vắng người chừng này giây nữa thì mới hồi đầy máu và trận bắt đầu lại từ đầu
}

BossSkills.Kits = {
	-- Nhảy, dồn thạch, tách con
	slimeking = {
		Rest = { 6.5, 4.5 }, Rage = "The King is boiling! Watch the shock waves.",
		Skills = {
			{ Id = "stomp", Name = "Royal Stomp", Cool = 9, Warn = 1.5, Damage = 1.8, Radius = 15, Leaps = { 1, 3 }, High = 26, Wave = { Damage = 1.1, Speed = 24, Radius = 44 } },
			{ Id = "jelly", Name = "Jelly Rain", Cool = 12, Warn = 1.3, Damage = 1.2, Radius = 6.5, Drops = { 7, 11 }, Gap = 0.22, Puddle = { Last = 4, Damage = 0.22 } },
			{ Id = "split", Name = "Royal Split", Cool = 26, Count = { 3, 4 }, Hp = 0.7, Time = 13, Heal = 0.03, Open = true },
			{ Id = "bounce", Name = "Bouncing Decree", Phase = 2, Cool = 15, Warn = 1.1, Damage = 1.2, Speed = 27, Radius = 46, Waves = 4, Gap = 1.05 },
		},
	},
	-- Rễ chạy thành hàng, cây con hồi máu, vòng gai trong ngoài
	elder = {
		Rest = { 6, 4 }, Rage = "The forest awakens! Keep moving.",
		Skills = {
			{ Id = "roots", Name = "Root Lines", Cool = 9, Warn = 1.4, Damage = 1.7, Length = 46, Width = 7, Lines = { 5, 7 }, Volleys = { 1, 2 } },
			{ Id = "saplings", Name = "Healing Saplings", Cool = 24, Count = { 3, 4 }, Hp = 1.1, Time = 14, Heal = 0.008, Far = 27, Open = true },
			{ Id = "thorns", Name = "Ring of Thorns", Cool = 13, Warn = 1.7, Damage = 1.8, Inner = 15, Radius = 40 },
			{ Id = "overgrowth", Name = "Overgrowth", Phase = 2, Cool = 14, Warn = 0.95, Damage = 1.3, Radius = 7, Times = 6, Gap = 0.62 },
		},
	},
	-- Lăng cát dưới chân, tia nắng quay, làn bọ hung, ô phán xét
	pharaoh = {
		Rest = { 5.5, 3.8 }, Rage = "The Sun God answers! Follow the light.",
		Skills = {
			{ Id = "tomb", Name = "Sand Tomb", Cool = 10, Warn = 1.35, Damage = 1.5, Radius = 8, Hold = 1.1, Times = { 1, 2 } },
			{ Id = "beams", Name = "Rays of Ra", Cool = 17, Warn = 1.6, Damage = 0.9, Length = 46, Width = 6, Beams = { 2, 3 }, Spin = 0.5, Last = { 5, 6 } },
			{ Id = "scarabs", Name = "Scarab Lanes", Cool = 12, Warn = 1.5, Damage = 1.6, Width = 10, Lanes = 9, Gap = 1.25 },
			{ Id = "judgement", Name = "Judgement", Phase = 2, Cool = 15, Warn = 1.6, Damage = 2, Radius = 46, Fans = 4, Gap = 1.35 },
		},
	},
	-- Mưa băng, quạt mảnh băng, tường băng kẻ ô, không độ tuyệt đối
	icequeen = {
		Rest = { 5.5, 3.6 }, Rage = "Absolute cold! Hide behind the ice walls.",
		Skills = {
			{ Id = "icicles", Name = "Falling Icicles", Cool = 10, Warn = 1.25, Damage = 1.4, Radius = 6, Drops = { 10, 15 }, Gap = 0.17 },
			{ Id = "shards", Name = "Shard Fan", Cool = 9, Warn = 1.35, Damage = 1.6, Radius = 44, Angle = 0.2, Fans = 3, Step = 0.62, Volleys = { 1, 2 } },
			{ Id = "walls", Name = "Glacier Grid", Cool = 14, Warn = 1.6, Damage = 1.8, Length = 42, Width = 6, Gap = 17, Stand = 2.6 },
			{ Id = "zero", Name = "Absolute Zero", Phase = 2, Cool = 19, Warn = 3, Damage = 3, Cap = 0.55, Radius = 46, Safe = 3, SafeRadius = 8.5 },
		},
	},
	-- Quét lửa, bay rải lửa, suối dung nham, gió cánh đẩy ra vành lửa
	dragon = {
		Rest = { 5, 3.4 }, Rage = "The dragon takes flight! Fire is everywhere.",
		Skills = {
			{ Id = "breath", Name = "Breath Sweep", Cool = 9, Warn = 1.4, Damage = 1.9, Radius = 42, Angle = 0.3, Sweep = 2.1, Last = 2, Back = { false, true } },
			{ Id = "dive", Name = "Burning Skies", Cool = 15, Warn = 1.3, Damage = 1.6, Width = 13, Time = 0.9, Passes = { 1, 3 }, High = 15, Trail = { Last = 4.5, Damage = 0.4 } },
			{ Id = "geysers", Name = "Lava Geysers", Cool = 12, Warn = 1.1, Damage = 1.6, Radius = 6.5, Arms = { 4, 6 }, Steps = 4, Space = 10.5, Gap = 0.3 },
			{ Id = "gale", Name = "Infernal Gale", Phase = 2, Cool = 18, Warn = 1.6, Damage = 0.6, Inner = 26, Radius = 46, Last = 4.5, Push = 9 },
		},
	},
	-- Bước qua khe nứt, hố đen hút người, phân thân, chân trời sự kiện
	voidlord = {
		Rest = { 5, 3.2 }, Rage = "Reality is breaking! Trust the bright ground.",
		Skills = {
			{ Id = "rift", Name = "Rift Step", Cool = 9, Warn = 1.15, Damage = 1.8, Radius = 14, Steps = { 1, 3 } },
			{ Id = "blackhole", Name = "Black Hole", Cool = 17, Warn = 1.5, Damage = 0.5, Core = 8, Pull = 38, Force = 8.5, Last = 4.5, Burst = { Radius = 17, Damage = 2, Warn = 1.2 } },
			{ Id = "echoes", Name = "Void Echoes", Cool = 22, Warn = 1.35, Damage = 1.5, Length = 60, Width = 6, Count = { 2, 3 }, Volleys = 3, Gap = 2.1, Hp = 0.9, Open = true },
			{ Id = "horizon", Name = "Event Horizon", Phase = 2, Cool = 15, Warn = 1.7, Damage = 2.1, Band = 11.5, Bands = 4, Gap = 1.5 },
		},
	},
	-- Vũng lầy giữ chân, mưa vạc độc, xác sống hồi máu, đêm phù thuỷ chỉ chừa quanh đèn
	mirewitch = {
		Rest = { 4.6, 3 }, Rage = "The witching hour is here! Run to the lanterns.",
		Skills = {
			{ Id = "bog", Name = "Grasping Bog", Cool = 9, Warn = 1.15, Damage = 1.6, Radius = 8, Hold = 0.9, Times = { 2, 3 }, Puddle = { Last = 5, Damage = 0.3 } },
			{ Id = "brew", Name = "Cauldron Rain", Cool = 12, Warn = 1.2, Damage = 1.5, Radius = 7, Drops = { 11, 16 }, Gap = 0.17, Puddle = { Last = 4.5, Damage = 0.3 } },
			{ Id = "risen", Name = "Rise, My Dead", Cool = 26, Count = { 3, 5 }, Hp = 0.8, Time = 14, Heal = 0.007, Far = 26, Open = true },
			{ Id = "witching", Name = "Witching Hour", Phase = 2, Cool = 20, Warn = 2.6, Damage = 2.8, Cap = 0.5, Radius = 46, Safe = 3, SafeRadius = 8, Times = 3 },
		},
	},
	-- Rút kiếm lao xuyên sân, trăng khuyết trước rồi sau, bão cánh hoa đảo chiều, nghìn nhát chém
	shogun = {
		Rest = { 4.4, 2.8 }, Rage = "The Shogun draws his second blade!",
		Skills = {
			{ Id = "iai", Name = "Flash Draw", Cool = 9, Warn = 0.95, Damage = 2, Width = 9, Passes = { 2, 4 }, Time = 0.16 },
			{ Id = "crescent", Name = "Twin Crescents", Cool = 11, Warn = 1.5, Damage = 2.1, Radius = 44, Angle = 1.42, Turns = { 2, 4 } },
			{ Id = "petals", Name = "Petal Tempest", Cool = 16, Warn = 1.5, Damage = 1.1, Length = 46, Width = 6, Blades = { 3, 4 }, Spin = 0.55, Last = 3.2 },
			{ Id = "cuts", Name = "Thousand Cuts", Phase = 2, Cool = 15, Warn = 1.35, Damage = 1.8, Length = 44, Width = 6.5, Gap = 16, Volleys = 4, Beat = 0.95 },
		},
	},
	-- Sét đuổi theo chân, bổ nhào kèm sóng, ô bão so le, mắt bão có sóng
	thunderroc = {
		Rest = { 4.2, 2.7 }, Rage = "The storm breaks! Stay in the eye and jump.",
		Skills = {
			{ Id = "bolts", Name = "Chain Lightning", Cool = 10, Warn = 0.95, Damage = 1.6, Radius = 7, Times = { 5, 8 }, Gap = 0.55 },
			{ Id = "swoop", Name = "Thunder Dive", Cool = 14, Warn = 1.15, Damage = 1.9, Width = 13, Time = 0.7, Passes = { 2, 3 }, High = 17, Trail = { Last = 3.5, Damage = 0.4 }, Wave = { Damage = 1.3, Speed = 26, Radius = 46 } },
			{ Id = "cells", Name = "Storm Cells", Cool = 13, Warn = 1.35, Damage = 1.9, Radius = 12, Turns = { 2, 3 } },
			{ Id = "eye", Name = "Eye of the Storm", Phase = 2, Cool = 20, Warn = 2, Damage = 0.9, Inner = 21, Radius = 46, Last = 6, Waves = 4, Speed = 17, Shock = 1.2 },
		},
	},
	-- Thương ánh sáng từ rìa sân, vầng sáng rơi (đứng vào giữa), cánh sáng quay, phán xét cuối cùng
	archon = {
		Rest = { 4, 2.5 }, Rage = "The Archon sheds his chains! This is the final judgement.",
		Skills = {
			{ Id = "spears", Name = "Spears of Dawn", Cool = 10, Warn = 1.15, Damage = 1.8, Width = 7, Count = { 6, 10 }, Gap = 0.24 },
			{ Id = "halos", Name = "Falling Halos", Cool = 12, Warn = 1.35, Damage = 2, Inner = 5.5, Radius = 18, Times = { 2, 3 } },
			{ Id = "wings", Name = "Wings of Light", Cool = 16, Warn = 1.6, Damage = 1.2, Radius = 46, Angle = 0.34, Count = { 3, 4 }, Spin = 0.42, Last = 4.5 },
			{ Id = "final", Name = "Final Judgement", Phase = 2, Cool = 21, Warn = 2.9, Damage = 3, Cap = 0.55, Radius = 46, Safe = 2, SafeRadius = 8.5, Burst = { Warn = 1.15, Radius = 14, Damage = 1.8 }, Cross = { Warn = 1.35, Width = 11, Damage = 1.9 } },
		},
	},
}

--[[
	Tay sai do chiêu gọi ra. Look = mượn hình của con này. Cấp lấy theo trùm lúc gọi. Không cho thưởng, không tính vào nhiệm vụ.
	Đăng ký vào Enemies.ById ở cuối Enemies.luau, không nằm trong danh sách quái ngoài thế giới.
]]
BossSkills.Minions = {
	{ Id = "bossslimelet", Look = "slime", Zone = "meadow", Name = "Royal Slimelet", Level = 13, Shape = "slime", Scale = 1.5, A = rgb(72, 190, 255), B = rgb(40, 120, 220), C = rgb(255, 214, 72), Count = 0 },
	{ Id = "bosssapling", Look = "elder", Zone = "forest", Name = "Healing Sapling", Level = 30, Shape = "golem", Scale = 0.95, A = rgb(140, 100, 62), B = rgb(70, 190, 84), C = rgb(170, 255, 130), Still = true, Count = 0 },
	{ Id = "bossecho", Look = "voidlord", Zone = "crystal", Name = "Void Echo", Level = 158, Shape = "dragon", Scale = 1.5, A = rgb(96, 60, 176), B = rgb(200, 90, 255), C = rgb(190, 240, 255), Still = true, Count = 0 },
	{ Id = "bossghoul", Look = "bogzombie", Zone = "swamp", Name = "Risen Ghoul", Level = 202, Shape = "humanoid", Scale = 1.5, A = rgb(150, 176, 140), B = rgb(70, 50, 90), C = rgb(170, 255, 90), Count = 0 },
} :: { any }

BossSkills.ById = {} :: { [string]: any } -- [mã trùm .. "." .. mã chiêu]
for boss, kit in BossSkills.Kits :: { [string]: any } do
	for _, skill in kit.Skills do
		skill.Boss = boss
		BossSkills.ById[boss .. "." .. skill.Id] = skill
	end
end

-- Số của giai đoạn đang dùng: { bình thường, nổi giận }
function BossSkills.pick(value: any, rage: boolean): any
	return if type(value) == "table" then value[if rage then 2 else 1] else value
end

return BossSkills
