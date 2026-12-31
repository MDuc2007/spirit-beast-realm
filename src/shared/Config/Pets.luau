local rgb = Color3.fromRGB

-- Extras: wings, horn, horns, antlers, halo, crown, spikes, flame, tails9, hump, gem
local function pet(id, name, rarity, power, shape, a, b, c, extras)
	local set = {}
	for _, e in extras or {} do
		set[e] = true
	end
	return { Id = id, Name = name, Rarity = rarity, Power = power, Shape = shape, A = a, B = b, C = c, Extras = set }
end

-- Power = % sát thương cộng thêm ở cấp 1 (nhận thêm một nửa giá trị này vào vàng).
local List = {
	pet("cat", "Tabby Cat", "Common", 3, "cat", rgb(255, 176, 92), rgb(255, 236, 210), rgb(230, 120, 60)),
	pet("bunny", "Fluffy Bunny", "Uncommon", 4.5, "bunny", rgb(250, 246, 250), rgb(255, 190, 208), rgb(255, 150, 180)),
	pet("dog", "Golden Pup", "Rare", 6.5, "dog", rgb(236, 180, 96), rgb(255, 240, 214), rgb(150, 96, 50)),
	pet("chick", "Chick", "Epic", 11, "bird", rgb(255, 224, 82), rgb(255, 244, 180), rgb(255, 150, 46), { "crown" }),
	pet("unicorn", "Baby Unicorn", "Legendary", 20, "dog", rgb(255, 246, 255), rgb(255, 188, 236), rgb(150, 210, 255), { "horn", "wings" }),

	pet("fox", "Forest Fox", "Common", 5, "fox", rgb(240, 124, 54), rgb(255, 240, 224), rgb(70, 44, 40)),
	pet("owl", "Owl", "Uncommon", 7, "bird", rgb(146, 104, 72), rgb(232, 206, 168), rgb(255, 190, 60)),
	pet("hedgehog", "Hedgehog", "Rare", 10.5, "bear", rgb(206, 164, 124), rgb(255, 228, 196), rgb(96, 68, 58), { "spikes" }),
	pet("deer", "Spirit Deer", "Epic", 17, "dog", rgb(176, 118, 70), rgb(255, 232, 200), rgb(140, 255, 150), { "antlers" }),
	pet("leafdragon", "Leaf Dragon", "Legendary", 30, "dragon", rgb(88, 196, 96), rgb(214, 255, 176), rgb(255, 224, 90), { "wings", "horns" }),

	pet("fennec", "Fennec Fox", "Common", 8, "fox", rgb(250, 214, 150), rgb(255, 246, 226), rgb(190, 132, 80)),
	pet("camel", "Baby Camel", "Uncommon", 11, "dog", rgb(214, 160, 92), rgb(246, 216, 164), rgb(140, 90, 50), { "hump" }),
	pet("eagle", "Sand Eagle", "Rare", 17, "bird", rgb(126, 82, 56), rgb(255, 248, 236), rgb(255, 184, 44), { "wings" }),
	pet("sandcat", "Cat Goddess", "Epic", 28, "cat", rgb(62, 60, 92), rgb(255, 204, 72), rgb(80, 240, 220), { "gem" }),
	pet("sphinx", "Royal Sphinx", "Legendary", 48, "cat", rgb(255, 206, 82), rgb(66, 100, 200), rgb(90, 240, 255), { "crown", "wings" }),

	pet("penguin", "Penguin", "Common", 12, "bird", rgb(54, 66, 98), rgb(250, 252, 255), rgb(255, 170, 52)),
	pet("polar", "Polar Bear", "Uncommon", 17, "bear", rgb(246, 250, 255), rgb(206, 224, 246), rgb(90, 120, 160)),
	pet("icefox", "Snow Fox", "Rare", 25, "fox", rgb(214, 236, 255), rgb(255, 255, 255), rgb(100, 190, 255), { "gem" }),
	pet("reindeer", "Comet Reindeer", "Epic", 42, "dog", rgb(150, 110, 96), rgb(236, 244, 255), rgb(120, 220, 255), { "antlers", "halo" }),
	pet("icedragon", "Ice Dragon", "Mythic", 76, "dragon", rgb(134, 212, 255), rgb(240, 252, 255), rgb(70, 130, 255), { "wings", "horns", "gem" }),

	pet("firecat", "Fire Cat", "Common", 17, "cat", rgb(255, 104, 52), rgb(255, 214, 120), rgb(120, 30, 30), { "flame" }),
	pet("hellhound", "Hellhound", "Uncommon", 24, "dog", rgb(68, 40, 52), rgb(255, 104, 48), rgb(255, 190, 60), { "horns" }),
	pet("babybat", "Lava Bat", "Rare", 36, "bird", rgb(104, 40, 58), rgb(255, 140, 70), rgb(255, 210, 80), { "wings", "horns" }),
	pet("kitsune", "Nine-Tailed Fox", "Epic", 60, "fox", rgb(255, 250, 244), rgb(255, 96, 72), rgb(255, 90, 60), { "tails9", "gem" }),
	pet("phoenix", "Phoenix", "Mythic", 105, "bird", rgb(255, 96, 40), rgb(255, 214, 80), rgb(255, 240, 150), { "wings", "flame", "crown" }),

	pet("crystalbunny", "Crystal Bunny", "Common", 24, "bunny", rgb(206, 170, 255), rgb(255, 214, 255), rgb(130, 240, 255), { "gem" }),
	pet("ghost", "Little Ghost", "Uncommon", 34, "ghost", rgb(226, 222, 255), rgb(170, 150, 255), rgb(130, 240, 255)),
	pet("spacebear", "Cosmic Bear", "Rare", 50, "bear", rgb(72, 56, 142), rgb(150, 220, 255), rgb(255, 130, 230), { "halo" }),
	pet("voidicorn", "Void Unicorn", "Epic", 84, "dog", rgb(74, 46, 134), rgb(226, 120, 255), rgb(120, 240, 255), { "horn", "wings", "gem" }),
	pet("galaxydragon", "Galaxy Dragon", "Mythic", 150, "dragon", rgb(82, 54, 190), rgb(255, 130, 230), rgb(120, 246, 255), { "wings", "horns", "halo", "gem" }),

	-- Chỉ rơi từ boss
	pet("b_slime", "Mini King Slime", "Epic", 13, "slime", rgb(72, 190, 255), rgb(200, 240, 255), rgb(255, 214, 72), { "crown" }),
	pet("b_elder", "Mini Treant", "Legendary", 28, "bear", rgb(116, 82, 52), rgb(98, 190, 86), rgb(170, 255, 110), { "antlers", "gem" }),
	pet("b_pharaoh", "Mini Pharaoh", "Legendary", 46, "cat", rgb(66, 86, 170), rgb(255, 200, 62), rgb(90, 240, 255), { "crown", "gem" }),
	pet("b_queen", "Mini Ice Queen", "Legendary", 64, "ghost", rgb(190, 232, 255), rgb(90, 150, 240), rgb(150, 240, 255), { "crown", "halo" }),
	pet("b_dragon", "Mini Demon Dragon", "Mythic", 100, "dragon", rgb(150, 30, 44), rgb(255, 132, 48), rgb(255, 220, 80), { "wings", "horns", "flame" }),
	pet("b_void", "Mini Void Lord", "Mythic", 165, "dragon", rgb(42, 26, 92), rgb(200, 90, 255), rgb(110, 240, 255), { "wings", "horns", "crown", "flame" }),

	-- Trứng thứ hai của từng vùng (bán ở khu chợ)
	pet("duckling", "Duckling", "Common", 4, "bird", rgb(255, 238, 140), rgb(255, 250, 214), rgb(255, 156, 60)),
	pet("piglet", "Piglet", "Uncommon", 6, "bear", rgb(255, 184, 196), rgb(255, 222, 228), rgb(232, 120, 144)),
	pet("pony", "Meadow Pony", "Rare", 8.5, "dog", rgb(196, 132, 84), rgb(255, 236, 206), rgb(255, 206, 96), { "gem" }),
	pet("honeybear", "Honey Bear", "Epic", 14, "bear", rgb(255, 190, 60), rgb(255, 238, 180), rgb(110, 66, 36), { "crown" }),
	pet("cloverdragon", "Clover Dragon", "Legendary", 25, "dragon", rgb(120, 220, 110), rgb(255, 255, 214), rgb(255, 150, 190), { "wings", "halo" }),

	pet("squirrel", "Squirrel", "Common", 6.5, "fox", rgb(176, 104, 60), rgb(255, 228, 196), rgb(94, 54, 36)),
	pet("badger", "Badger", "Uncommon", 9, "bear", rgb(74, 74, 88), rgb(240, 240, 246), rgb(40, 40, 52)),
	pet("raven", "Moon Raven", "Rare", 13.5, "bird", rgb(46, 50, 78), rgb(120, 130, 190), rgb(180, 220, 255), { "wings" }),
	pet("mosswolf", "Moss Wolf", "Epic", 22, "dog", rgb(96, 140, 84), rgb(214, 236, 180), rgb(180, 255, 120), { "spikes", "gem" }),

	pet("meerkat", "Meerkat", "Common", 10, "cat", rgb(216, 176, 120), rgb(255, 238, 208), rgb(104, 70, 48)),
	pet("jackal", "Jackal", "Uncommon", 14.5, "dog", rgb(72, 58, 66), rgb(236, 190, 96), rgb(255, 214, 90)),
	pet("scarab", "Gold Scarab", "Rare", 21.5, "slime", rgb(255, 190, 48), rgb(255, 236, 150), rgb(50, 150, 170), { "horns", "wings" }),
	pet("sunlion", "Sun Lion", "Epic", 36, "cat", rgb(255, 176, 64), rgb(255, 236, 190), rgb(200, 84, 30), { "flame", "crown" }),

	pet("snowhare", "Snow Hare", "Common", 15, "bunny", rgb(236, 246, 255), rgb(200, 226, 255), rgb(120, 180, 240)),
	pet("seal", "Baby Seal", "Uncommon", 21, "bear", rgb(176, 192, 214), rgb(240, 248, 255), rgb(60, 78, 110)),
	pet("snowowl", "Snowy Owl", "Rare", 31, "bird", rgb(244, 250, 255), rgb(196, 214, 240), rgb(255, 196, 70), { "wings", "halo" }),
	pet("frostwolf", "Frost Wolf", "Epic", 52, "dog", rgb(150, 190, 236), rgb(244, 250, 255), rgb(90, 220, 255), { "spikes", "gem" }),

	pet("ember", "Ember Chick", "Common", 21, "bird", rgb(255, 138, 60), rgb(255, 226, 140), rgb(200, 50, 40), { "flame" }),
	pet("magmaslime", "Magma Slime", "Uncommon", 29.5, "slime", rgb(255, 92, 40), rgb(255, 206, 96), rgb(80, 30, 36), { "flame" }),
	pet("ashbear", "Obsidian Bear", "Rare", 45, "bear", rgb(58, 50, 66), rgb(255, 124, 60), rgb(255, 180, 70), { "spikes", "horns" }),
	pet("infernowolf", "Inferno Wolf", "Epic", 74, "dog", rgb(200, 48, 44), rgb(255, 190, 80), rgb(255, 230, 130), { "flame", "horns" }),

	pet("starcat", "Star Cat", "Common", 30, "cat", rgb(96, 84, 190), rgb(214, 206, 255), rgb(255, 226, 110), { "gem" }),
	pet("moonbunny", "Moon Bunny", "Uncommon", 42, "bunny", rgb(226, 220, 255), rgb(170, 190, 255), rgb(255, 232, 150), { "halo" }),
	pet("nebulafox", "Nebula Fox", "Rare", 62, "fox", rgb(150, 80, 220), rgb(255, 190, 240), rgb(110, 236, 255), { "tails9" }),
	pet("cometbird", "Comet Bird", "Epic", 104, "bird", rgb(76, 120, 255), rgb(206, 240, 255), rgb(255, 240, 150), { "wings", "halo", "crown" }),

	-- Chỉ có trong trứng mua bằng kim cương
	pet("forestspirit", "Forest Guardian", "Legendary", 40, "ghost", rgb(176, 255, 176), rgb(110, 200, 120), rgb(255, 250, 170), { "antlers", "halo" }),
	pet("anubis", "Anubis", "Mythic", 62, "dog", rgb(40, 38, 58), rgb(255, 204, 72), rgb(80, 240, 220), { "crown", "gem", "wings" }),
	pet("aurora", "Aurora Phoenix", "Mythic", 90, "bird", rgb(120, 240, 220), rgb(230, 214, 255), rgb(190, 130, 255), { "wings", "halo", "crown" }),
	pet("magmadragon", "Magma Dragon", "Mythic", 126, "dragon", rgb(72, 40, 48), rgb(255, 120, 40), rgb(255, 230, 110), { "wings", "horns", "flame", "gem" }),
	pet("kirin", "Celestial Kirin", "Mythic", 185, "dog", rgb(250, 250, 255), rgb(150, 220, 255), rgb(255, 214, 110), { "horn", "antlers", "wings", "halo", "gem" }),

	-- Bốn vùng cuối
	pet("bogfrog", "Bog Frog", "Common", 29, "slime", rgb(124, 176, 84), rgb(206, 226, 140), rgb(255, 206, 80)),
	pet("lostwisp", "Lost Wisp", "Uncommon", 41, "ghost", rgb(150, 255, 214), rgb(60, 120, 120), rgb(236, 255, 170)),
	pet("mudhog", "Mud Hog", "Rare", 61, "bear", rgb(122, 92, 74), rgb(190, 160, 120), rgb(96, 140, 70), { "spikes" }),
	pet("witchcat", "Witch Cat", "Epic", 102, "cat", rgb(58, 44, 78), rgb(170, 255, 96), rgb(206, 120, 255), { "horns", "gem" }),
	pet("miredragon", "Mire Dragon", "Mythic", 183, "dragon", rgb(70, 106, 78), rgb(180, 220, 110), rgb(196, 96, 255), { "wings", "horns", "spikes", "gem" }),
	pet("swampbat", "Swamp Bat", "Common", 37, "bird", rgb(84, 72, 98), rgb(150, 190, 110), rgb(200, 255, 120), { "wings" }),
	pet("gravepup", "Grave Pup", "Uncommon", 51, "dog", rgb(206, 210, 196), rgb(74, 80, 92), rgb(120, 255, 190)),
	pet("mushbear", "Mushroom Bear", "Rare", 76, "bear", rgb(176, 96, 140), rgb(240, 226, 200), rgb(190, 255, 120), { "hump" }),
	pet("plagueraven", "Plague Raven", "Epic", 127, "bird", rgb(48, 52, 60), rgb(120, 150, 90), rgb(186, 255, 80), { "wings", "crown" }),
	pet("bonedragon", "Bone Dragon", "Mythic", 226, "dragon", rgb(232, 230, 210), rgb(70, 84, 90), rgb(110, 255, 190), { "wings", "horns", "crown", "gem" }),

	pet("shiba", "Shiba Pup", "Common", 36, "dog", rgb(232, 160, 88), rgb(255, 244, 226), rgb(220, 60, 70)),
	pet("petalbunny", "Petal Bunny", "Uncommon", 51, "bunny", rgb(255, 206, 222), rgb(255, 246, 250), rgb(255, 120, 170)),
	pet("tanuki", "Tanuki", "Rare", 74, "bear", rgb(140, 104, 80), rgb(236, 212, 176), rgb(70, 52, 50)),
	pet("spiritfox", "Shrine Fox", "Epic", 125, "fox", rgb(255, 252, 250), rgb(226, 60, 76), rgb(255, 170, 210), { "tails9", "halo" }),
	pet("blossomdragon", "Blossom Dragon", "Mythic", 223, "dragon", rgb(255, 160, 196), rgb(255, 240, 246), rgb(196, 40, 80), { "wings", "horns", "antlers", "gem" }),
	pet("sparrow", "Tea Sparrow", "Common", 45, "bird", rgb(166, 112, 82), rgb(250, 232, 206), rgb(90, 60, 50)),
	pet("paperghost", "Paper Lantern", "Uncommon", 63, "ghost", rgb(255, 120, 84), rgb(255, 226, 150), rgb(90, 40, 50)),
	pet("redpanda", "Red Panda", "Rare", 92, "fox", rgb(206, 92, 52), rgb(255, 238, 214), rgb(64, 40, 44)),
	pet("onibear", "Oni Bear", "Epic", 155, "bear", rgb(216, 62, 62), rgb(250, 206, 150), rgb(255, 220, 100), { "horns", "spikes" }),
	pet("dawnwolf", "Dawn Wolf", "Mythic", 275, "dog", rgb(255, 255, 255), rgb(236, 60, 70), rgb(255, 200, 110), { "flame", "halo", "gem" }),

	pet("voltpup", "Volt Pup", "Common", 44, "dog", rgb(255, 222, 92), rgb(255, 250, 214), rgb(70, 84, 140)),
	pet("cloudhare", "Cloud Hare", "Uncommon", 62, "bunny", rgb(206, 220, 246), rgb(255, 255, 255), rgb(110, 150, 230)),
	pet("stormcat", "Storm Cat", "Rare", 91, "cat", rgb(74, 92, 160), rgb(200, 220, 255), rgb(255, 232, 90), { "gem" }),
	pet("boltwolf", "Bolt Wolf", "Epic", 153, "dog", rgb(60, 74, 130), rgb(160, 230, 255), rgb(255, 236, 100), { "spikes", "horn" }),
	pet("stormdragon", "Storm Dragon", "Mythic", 272, "dragon", rgb(58, 78, 160), rgb(170, 220, 255), rgb(255, 230, 80), { "wings", "horns", "spikes", "gem" }),
	pet("galechick", "Gale Chick", "Common", 54, "bird", rgb(150, 206, 240), rgb(240, 250, 255), rgb(255, 180, 70)),
	pet("rainspirit", "Rain Spirit", "Uncommon", 76, "ghost", rgb(120, 160, 226), rgb(210, 230, 255), rgb(255, 240, 130)),
	pet("runebear", "Rune Bear", "Rare", 113, "bear", rgb(110, 118, 140), rgb(200, 146, 92), rgb(130, 236, 255), { "gem", "horns" }),
	pet("griffin", "Griffin", "Epic", 189, "bird", rgb(206, 156, 92), rgb(255, 246, 226), rgb(84, 120, 220), { "wings", "crown" }),
	pet("thunderbird", "Thunderbird", "Mythic", 336, "bird", rgb(62, 72, 170), rgb(255, 224, 90), rgb(170, 246, 255), { "wings", "horns", "crown", "gem" }),

	pet("cloudcat", "Cloud Cat", "Common", 53, "cat", rgb(244, 248, 255), rgb(196, 220, 250), rgb(130, 190, 255)),
	pet("cherubunny", "Cherub Bunny", "Uncommon", 75, "bunny", rgb(255, 250, 240), rgb(255, 220, 200), rgb(255, 210, 100), { "wings" }),
	pet("halofox", "Halo Fox", "Rare", 111, "fox", rgb(255, 226, 150), rgb(255, 252, 240), rgb(230, 170, 70), { "halo" }),
	pet("pegasus", "Pegasus", "Epic", 186, "dog", rgb(255, 255, 255), rgb(190, 220, 255), rgb(255, 214, 110), { "wings", "halo" }),
	pet("seraphdragon", "Seraph Dragon", "Mythic", 332, "dragon", rgb(255, 250, 236), rgb(255, 214, 120), rgb(130, 216, 255), { "wings", "horns", "halo", "gem" }),
	pet("dove", "Temple Dove", "Common", 66, "bird", rgb(250, 250, 255), rgb(226, 230, 246), rgb(255, 196, 110)),
	pet("sunpup", "Sun Pup", "Uncommon", 93, "dog", rgb(255, 206, 100), rgb(255, 246, 210), rgb(255, 150, 60), { "flame" }),
	pet("skybear", "Sky Bear", "Rare", 137, "bear", rgb(170, 206, 250), rgb(255, 255, 255), rgb(255, 220, 120), { "wings" }),
	pet("lightphoenix", "Light Phoenix", "Epic", 230, "bird", rgb(255, 240, 180), rgb(255, 255, 255), rgb(255, 190, 80), { "wings", "flame", "crown" }),
	pet("archdragon", "Archangel Dragon", "Mythic", 410, "dragon", rgb(255, 255, 255), rgb(236, 190, 80), rgb(160, 236, 255), { "wings", "horns", "halo", "crown", "gem" }),

	pet("b_witch", "Mini Mire Witch", "Mythic", 201, "ghost", rgb(82, 120, 100), rgb(104, 60, 140), rgb(176, 255, 96), { "horns", "gem" }),
	pet("b_shogun", "Mini Shogun", "Mythic", 246, "bear", rgb(178, 34, 54), rgb(44, 38, 54), rgb(255, 196, 216), { "horns", "crown" }),
	pet("b_roc", "Mini Thunder Roc", "Mythic", 300, "bird", rgb(56, 70, 130), rgb(242, 198, 90), rgb(150, 240, 255), { "wings", "crown", "spikes" }),
	pet("b_archon", "Mini Archon", "Mythic", 366, "ghost", rgb(248, 244, 255), rgb(222, 172, 70), rgb(255, 242, 160), { "wings", "halo", "crown", "gem" }),
}

local ById = {}
for index, def in List do
	def.Index = index
	ById[def.Id] = def
end

--[[
	Trứng bán ở khu chợ của từng vùng, mỗi vùng 2 tới 3 loại. Zone = vùng bán. Cost = vàng, Gems = kim cương (có một trong hai).
	Số trong Pool là trọng số; UI luôn hiển thị % thật sau khi tính may mắn. Mã trứng đầu tiên của vùng trùng mã vùng.
]]
local Eggs = {
	{ Id = "meadow", Zone = "meadow", Name = "Meadow Egg", Cost = 300, Level = 1, A = rgb(150, 236, 130), B = rgb(255, 255, 255), Pool = { { "cat", 50 }, { "bunny", 30 }, { "dog", 15 }, { "chick", 4.5 }, { "unicorn", 0.5 } } },
	{ Id = "clover", Zone = "meadow", Name = "Clover Egg", Cost = 1800, Level = 6, A = rgb(255, 224, 120), B = rgb(96, 200, 90), Pool = { { "duckling", 48 }, { "piglet", 31 }, { "pony", 16 }, { "honeybear", 4.5 }, { "cloverdragon", 0.5 } } },

	{ Id = "forest", Zone = "forest", Name = "Forest Egg", Cost = 3500, Level = 12, A = rgb(66, 150, 88), B = rgb(200, 150, 96), Pool = { { "fox", 50 }, { "owl", 30 }, { "hedgehog", 15 }, { "deer", 4.5 }, { "leafdragon", 0.5 } } },
	{ Id = "moss", Zone = "forest", Name = "Mossy Egg", Cost = 9000, Level = 20, A = rgb(150, 116, 78), B = rgb(140, 220, 100), Pool = { { "squirrel", 48 }, { "badger", 31 }, { "raven", 16 }, { "mosswolf", 4.4 }, { "leafdragon", 0.6 } } },
	{ Id = "spirit", Zone = "forest", Name = "Spirit Egg", Gems = 60, Level = 12, A = rgb(190, 255, 200), B = rgb(90, 200, 190), Pool = { { "hedgehog", 62 }, { "deer", 32 }, { "leafdragon", 5 }, { "forestspirit", 1 } } },

	{ Id = "desert", Zone = "desert", Name = "Desert Egg", Cost = 16000, Level = 28, A = rgb(250, 200, 100), B = rgb(66, 100, 200), Pool = { { "fennec", 50 }, { "camel", 30 }, { "eagle", 15 }, { "sandcat", 4.5 }, { "sphinx", 0.5 } } },
	{ Id = "scarab", Zone = "desert", Name = "Scarab Egg", Cost = 36000, Level = 38, A = rgb(60, 160, 170), B = rgb(255, 206, 72), Pool = { { "meerkat", 48 }, { "jackal", 31 }, { "scarab", 16 }, { "sunlion", 4.4 }, { "sphinx", 0.6 } } },
	{ Id = "pharaoh", Zone = "desert", Name = "Pharaoh Egg", Gems = 70, Level = 28, A = rgb(62, 84, 170), B = rgb(255, 206, 72), Pool = { { "eagle", 62 }, { "sandcat", 32 }, { "sphinx", 5.4 }, { "anubis", 0.6 } } },

	{ Id = "snow", Zone = "snow", Name = "Frost Egg", Cost = 55000, Level = 48, A = rgb(170, 226, 255), B = rgb(255, 255, 255), Pool = { { "penguin", 50 }, { "polar", 30 }, { "icefox", 15.3 }, { "reindeer", 4.5 }, { "icedragon", 0.2 } } },
	{ Id = "tundra", Zone = "snow", Name = "Tundra Egg", Cost = 115000, Level = 62, A = rgb(214, 226, 244), B = rgb(90, 140, 220), Pool = { { "snowhare", 48 }, { "seal", 31 }, { "snowowl", 16.3 }, { "frostwolf", 4.4 }, { "icedragon", 0.3 } } },
	{ Id = "aurora", Zone = "snow", Name = "Aurora Egg", Gems = 80, Level = 48, A = rgb(120, 236, 214), B = rgb(206, 150, 255), Pool = { { "icefox", 63 }, { "reindeer", 34 }, { "icedragon", 2.5 }, { "aurora", 0.5 } } },

	{ Id = "volcano", Zone = "volcano", Name = "Magma Egg", Cost = 170000, Level = 75, A = rgb(70, 44, 52), B = rgb(255, 110, 40), Pool = { { "firecat", 50 }, { "hellhound", 30 }, { "babybat", 15.3 }, { "kitsune", 4.5 }, { "phoenix", 0.2 } } },
	{ Id = "obsidian", Zone = "volcano", Name = "Obsidian Egg", Cost = 330000, Level = 92, A = rgb(92, 74, 116), B = rgb(255, 170, 70), Pool = { { "ember", 48 }, { "magmaslime", 31 }, { "ashbear", 16.3 }, { "infernowolf", 4.4 }, { "phoenix", 0.3 } } },
	{ Id = "dragon", Zone = "volcano", Name = "Dragon Egg", Gems = 90, Level = 75, A = rgb(214, 58, 48), B = rgb(255, 220, 110), Pool = { { "babybat", 63 }, { "kitsune", 34 }, { "phoenix", 2.5 }, { "magmadragon", 0.5 } } },

	{ Id = "crystal", Zone = "crystal", Name = "Galaxy Egg", Cost = 480000, Level = 108, A = rgb(120, 70, 220), B = rgb(130, 240, 255), Pool = { { "crystalbunny", 50 }, { "ghost", 30 }, { "spacebear", 15.4 }, { "voidicorn", 4.5 }, { "galaxydragon", 0.1 } } },
	{ Id = "nebula", Zone = "crystal", Name = "Nebula Egg", Cost = 920000, Level = 132, A = rgb(230, 110, 210), B = rgb(120, 236, 255), Pool = { { "starcat", 48 }, { "moonbunny", 31 }, { "nebulafox", 16.4 }, { "cometbird", 4.4 }, { "galaxydragon", 0.2 } } },
	{ Id = "celestial", Zone = "crystal", Name = "Celestial Egg", Gems = 100, Level = 108, A = rgb(250, 248, 255), B = rgb(255, 214, 110), Pool = { { "spacebear", 63 }, { "voidicorn", 34.6 }, { "galaxydragon", 2 }, { "kirin", 0.4 } } },

	{ Id = "swamp", Zone = "swamp", Name = "Swamp Egg", Cost = 1350000, Level = 155, A = rgb(96, 128, 84), B = rgb(186, 255, 110), Pool = { { "bogfrog", 50 }, { "lostwisp", 30 }, { "mudhog", 15.4 }, { "witchcat", 4.5 }, { "miredragon", 0.1 } } },
	{ Id = "bog", Zone = "swamp", Name = "Witch Bog Egg", Cost = 1900000, Level = 178, A = rgb(92, 62, 120), B = rgb(170, 255, 96), Pool = { { "swampbat", 48 }, { "gravepup", 31 }, { "mushbear", 16.4 }, { "plagueraven", 4.4 }, { "miredragon", 0.2 } } },
	{ Id = "grave", Zone = "swamp", Name = "Graveyard Egg", Gems = 110, Level = 155, A = rgb(206, 208, 190), B = rgb(96, 226, 170), Pool = { { "mudhog", 63 }, { "witchcat", 34.6 }, { "miredragon", 2 }, { "bonedragon", 0.4 } } },

	{ Id = "sakura", Zone = "sakura", Name = "Sakura Egg", Cost = 2400000, Level = 200, A = rgb(255, 190, 214), B = rgb(255, 250, 252), Pool = { { "shiba", 50 }, { "petalbunny", 30 }, { "tanuki", 15.4 }, { "spiritfox", 4.5 }, { "blossomdragon", 0.1 } } },
	{ Id = "lantern", Zone = "sakura", Name = "Lantern Egg", Cost = 3000000, Level = 222, A = rgb(232, 80, 66), B = rgb(255, 220, 120), Pool = { { "sparrow", 48 }, { "paperghost", 31 }, { "redpanda", 16.4 }, { "onibear", 4.4 }, { "blossomdragon", 0.2 } } },
	{ Id = "shrine", Zone = "sakura", Name = "Shrine Egg", Gems = 120, Level = 200, A = rgb(250, 248, 246), B = rgb(214, 44, 60), Pool = { { "tanuki", 63 }, { "spiritfox", 34.6 }, { "blossomdragon", 2 }, { "dawnwolf", 0.4 } } },

	{ Id = "thunder", Zone = "thunder", Name = "Thunder Egg", Cost = 3600000, Level = 240, A = rgb(78, 100, 176), B = rgb(255, 230, 90), Pool = { { "voltpup", 50 }, { "cloudhare", 30 }, { "stormcat", 15.4 }, { "boltwolf", 4.5 }, { "stormdragon", 0.1 } } },
	{ Id = "gale", Zone = "thunder", Name = "Gale Egg", Cost = 4300000, Level = 264, A = rgb(150, 206, 240), B = rgb(246, 252, 255), Pool = { { "galechick", 48 }, { "rainspirit", 31 }, { "runebear", 16.4 }, { "griffin", 4.4 }, { "stormdragon", 0.2 } } },
	{ Id = "tempest", Zone = "thunder", Name = "Tempest Egg", Gems = 130, Level = 240, A = rgb(56, 62, 120), B = rgb(150, 240, 255), Pool = { { "stormcat", 63 }, { "boltwolf", 34.6 }, { "stormdragon", 2 }, { "thunderbird", 0.4 } } },

	{ Id = "sky", Zone = "sky", Name = "Cloud Egg", Cost = 5000000, Level = 285, A = rgb(236, 244, 255), B = rgb(150, 200, 255), Pool = { { "cloudcat", 50 }, { "cherubunny", 30 }, { "halofox", 15.4 }, { "pegasus", 4.5 }, { "seraphdragon", 0.1 } } },
	{ Id = "dawn", Zone = "sky", Name = "Dawn Egg", Cost = 5800000, Level = 308, A = rgb(255, 214, 130), B = rgb(255, 255, 246), Pool = { { "dove", 48 }, { "sunpup", 31 }, { "skybear", 16.4 }, { "lightphoenix", 4.4 }, { "seraphdragon", 0.2 } } },
	{ Id = "seraph", Zone = "sky", Name = "Seraph Egg", Gems = 140, Level = 285, A = rgb(255, 252, 244), B = rgb(236, 186, 80), Pool = { { "halofox", 63 }, { "pegasus", 34.6 }, { "seraphdragon", 2 }, { "archdragon", 0.4 } } },
}
local EggById, EggsByZone = {}, {} :: { [string]: { any } }
for index, egg in Eggs do
	egg.Index = index
	EggById[egg.Id] = egg
	EggsByZone[egg.Zone] = EggsByZone[egg.Zone] or {}
	table.insert(EggsByZone[egg.Zone], egg)
end

local Tiers = {
	[0] = { Name = "", Mult = 1 },
	[1] = { Name = "Golden", Mult = 1.5, Color = rgb(255, 206, 70) },
	[2] = { Name = "Rainbow", Mult = 2.5, Color = rgb(255, 120, 220) },
}

return { List = List, ById = ById, Eggs = Eggs, EggById = EggById, EggsByZone = EggsByZone, Tiers = Tiers, MaxTier = 2 }
