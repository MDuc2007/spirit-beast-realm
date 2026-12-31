-- Type: kill (Target = id quái) | killzone (Target = id vùng) | boss | level | hatch | fuse | weapon | craft | talk (Target = vùng của NPC cần gặp)
-- extra (không bắt buộc): Weapon = vũ khí chỉ có từ nhiệm vụ, Items = { [id vật phẩm] = số lượng }
-- Xong là tự nhận thưởng. Vài nhiệm vụ đầu (Starters) tự nối nhau, còn lại phải tới NPC của vùng (By) nhận.
-- Người chơi đang ở giữa chuỗi: chỉ được thêm nhiệm vụ mới vào cuối, không chèn giữa.
local function q(name, desc, kind, target, count, xp, coins, gems, extra)
	return { Name = name, Desc = desc, Type = kind, Target = target, Count = count, Reward = { Xp = xp, Coins = coins, Gems = gems, Weapon = extra and extra.Weapon, Items = extra and extra.Items } }
end

local Main = {
	-- ba việc chỉ cách chơi: nhận nhiệm vụ, mở trứng, chế đồ (thưởng của việc trước đủ để làm việc sau, tests kiểm tra)
	q("How to Take a Quest", "Talk to Captain Rowan and accept a quest", "talk", "meadow", 1, 60, 200, 5),
	q("How to Hatch an Egg", "Hatch 1 egg at the Meadow Market", "hatch", nil, 1, 100, 1600, 5, { Items = { ore_meadow = 8, oakwood = 3, roughstone = 5 } }),
	q("How to Craft Gear", "Craft 1 item at the Crafting Table", "craft", nil, 1, 160, 200, 5),
	-- từ đây trở đi người chơi tự tới NPC nhận
	q("Slime Trouble", "Defeat Green Slimes", "kill", "slime", 8, 300, 200, 5),
	q("Toxic Shrooms", "Defeat Hopping Mushrooms", "kill", "mushroom", 10, 900, 600, 5),
	q("Dethrone the King", "Defeat King Slime", "kill", "slimeking", 1, 2000, 1600, 20, { Items = { core = 1, heroticket = 1 } }),
	q("Into the Woods", "Defeat Forest Wolves", "kill", "wolf", 15, 4000, 2400, 10),
	q("Pet Army", "Hatch 15 eggs in total", "hatch", nil, 15, 4000, 3200, 15),
	q("Forest Thieves", "Defeat Goblins", "kill", "goblin", 20, 8000, 4800, 10, { Weapon = "katana" }),
	q("Fusion", "Fuse 1 Golden pet", "fuse", nil, 1, 8000, 6000, 25),
	q("The Elder Treant", "Defeat the Elder Treant", "kill", "elder", 1, 20000, 12000, 30, { Items = { core = 2, luck = 1 } }),
	q("Dust and Sand", "Defeat monsters in Golden Desert", "killzone", "desert", 50, 45000, 24000, 20, { Weapon = "hammer" }),
	q("Pharaoh's Curse", "Defeat Undying Pharaoh", "kill", "pharaoh", 1, 60000, 48000, 40, { Items = { core = 3, heroticket = 2 } }),
	q("Bitter Cold", "Defeat monsters in Frozen Tundra", "killzone", "snow", 60, 110000, 80000, 25, { Weapon = "scythe" }),
	q("Rising Star", "Reach level 70", "level", nil, 70, 150000, 112000, 60),
	q("The Ice Queen", "Defeat the Ice Queen", "kill", "icequeen", 1, 180000, 140000, 50, { Items = { core = 4, luck = 2 } }),
	q("Burning Hell", "Defeat monsters in Flame Volcano", "killzone", "volcano", 80, 350000, 280000, 40, { Weapon = "demon" }),
	q("Dragon Slayer", "Defeat the Demon Dragon", "kill", "dragon", 1, 400000, 480000, 80, { Items = { core = 5, heroticket = 3 } }),
	q("Beyond the Void", "Defeat monsters in Crystal Abyss", "killzone", "crystal", 100, 900000, 1000000, 60, { Weapon = "galaxy" }),
	q("Legend", "Defeat the Void Lord", "kill", "voidlord", 3, 2000000, 3200000, 200, { Items = { core = 10, heroticket = 10 } }),
}

local STARTERS = 3 -- số nhiệm vụ hướng dẫn, tự nối nhau và không huỷ được
-- NPC giao nhiệm vụ ở trại của từng vùng. Hero = mẫu nhân vật; From, To = nhiệm vụ cốt truyện do người này giao
local Givers = {
	meadow = { Hero = "novice", Name = "Captain Rowan", From = 4, To = 6, Hello = "The slimes are getting bolder. I could use someone like you." },
	forest = { Hero = "druid", Name = "Old Oakley", From = 7, To = 11, Hello = "Hush... the trees are listening. Will you help the forest?" },
	desert = { Hero = "thief", Name = "Merchant Sahra", From = 12, To = 13, Hello = "Sand hides many things, friend. Some of them bite." },
	snow = { Hero = "icemage", Name = "Master Frost", From = 14, To = 16, Hello = "Keep moving, or the cold will take you. I have work for you." },
	volcano = { Hero = "dragoon", Name = "General Drake", From = 17, To = 18, Hello = "The dragon wakes. Only the strong may stand with me." },
	crystal = { Hero = "assassin", Name = "Abyss Watcher", From = 19, To = 20, Hello = "You came far. The void has been watching you." },
}
for zoneId, giver in Givers do
	for i = giver.From, giver.To do
		(Main[i] :: any).By = zoneId
	end
end

-- Nhiệm vụ cốt truyện hiện tại đã nhận chưa
local function taken(data): boolean
	return data.Quest.Index <= STARTERS or data.Quest.Taken == true or data.Quest.Progress > 0
end

-- Vũ khí nào nằm ở nhiệm vụ số mấy
local ByWeapon = {}
for i, quest in Main do
	if quest.Reward.Weapon then
		ByWeapon[quest.Reward.Weapon] = i
	end
end

return {
	Main = Main,
	Starters = STARTERS,
	Givers = Givers,
	taken = taken,
	-- huỷ được không: chỉ nhiệm vụ nhận từ NPC
	canDrop = function(data): boolean
		return data.Quest.Index > STARTERS and data.Quest.Index <= #Main and taken(data)
	end,
	-- nhiệm vụ đang làm; nil = đã xong hết, hoặc phải tới NPC nhận trước
	active = function(data): any
		return if taken(data) then Main[data.Quest.Index] else nil
	end,
	ByWeapon = ByWeapon,
	HuntCount = 15, -- số quái mỗi lần săn (nhận từ NPC, làm lại bao nhiêu lần cũng được)
	TalkRange = 60, -- đứng cách trại chừng này stud thì nói chuyện được với NPC
	BountyGems = 5,
	BountyStones = 3,
	BountyCores = 1,
	BountyMultiplier = 5, -- thưởng = 5 lần phần thưởng của 1 con quái cùng loại, nhân số lượng / 5
}
