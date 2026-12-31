local Heroes = require(script.Parent.Heroes)

--[[
	Mỗi nhân vật có 3 chiêu riêng (Z X C) và 1 chiêu cuối (V, khai báo ở Heroes.luau).
	Pattern (Mult = hệ số sát thương mỗi nhịp, Hits = số nhịp):
	  beam   luồng thẳng tức thì: Range, Width            nova   nổ quanh người: Range
	  rain   mưa đòn vào điểm đã ngắm: Range (bán kính), Cast (ném xa tối đa)
	                                                      buff   tăng sát thương: Bonus, Duration
	  heal   hồi máu cả nhóm: Heal, Range, Mult           wave   sóng bay tới trước: Range, Width
	  dash   lướt chém xuyên qua: Range (quãng lướt), Width
	  leap   nhảy tới điểm đã ngắm rồi giáng xuống: Range (quãng nhảy tối đa), Radius
	  vortex hố hút quái vào giữa rồi nổ: Range (đặt xa tối đa), Radius, Duration, Burst (hệ số cú nổ cuối)
	  zone   vùng dưới chân: Radius, Duration, có thể kèm Heal (hồi mỗi nhịp cho đồng đội trong vùng)
	  volley đạn đuổi mục tiêu nằm trong làn ngắm: Range, Hits viên
	  chain  tia sét trúng mục tiêu trong làn ngắm rồi nảy sang con khác: Range, Hits lần nảy
	Người chơi tự ngắm mọi chiêu (Shared/Aim). Tầm gần, vừa, xa khác nhau theo từng chiêu.
	  cone   chém quạt trước mặt: Range, Arc (độ)
	  fissure  chuỗi nổ chạy dọc hướng ngắm: Range, Width, Hits nhịp nổ, mỗi mục tiêu chỉ trúng một lần
	  boomerang  phi luân bay hết tầm rồi quay về, trúng cả hai lượt: Range, Width
	  flurry  loạt chém rất nhanh ngay trước mặt, theo người: Range, Width, Hits
	  turret  cây hoa mọc ở điểm đã ngắm, bắn quanh nó: Cast, Radius, Duration, Hits
	  orbit  lưỡi kiếm xoay quanh người: Radius, Duration
	  guard  khiên giảm sát thương nhận vào: Reduce, Duration, có thể kèm Heal và Mult (nổ khi bật, tầm Radius)
	Ammo: hình đạn (orb, arrow...), không có thì theo hệ.
	Element: lấy từ nhân vật. Color: lấy màu riêng, không có thì dùng màu hệ.
]]
local rgb = Color3.fromRGB
local Kits = {
	novice = {
		{ Name = "Blade Wave", Icon = "🌊", Pattern = "wave", Mult = 2.5, Range = 46, Width = 9, Hits = 1, Cooldown = 5.5, Color = rgb(90, 214, 255), Desc = "Throw a wave that cuts everything in its path." },
		{ Name = "Ground Slam", Icon = "💥", Pattern = "nova", Mult = 3.2, Range = 20, Hits = 1, Cooldown = 8, Color = rgb(255, 176, 66), Desc = "Smash the ground around you." },
		{ Name = "Meteor Rain", Icon = "☄️", Pattern = "rain", Mult = 1.9, Range = 26, Cast = 45, Hits = 5, Cooldown = 14, Color = rgb(255, 96, 60), Desc = "Call meteors onto the spot you aim at." },
	},
	archer = {
		{ Name = "Piercing Arrow", Icon = "🏹", Pattern = "beam", Mult = 2.5, Range = 80, Width = 6, Hits = 1, Cooldown = 5.5, Ammo = "arrow", Desc = "An arrow that goes through every enemy." },
		{ Name = "Arrow Volley", Icon = "🎯", Pattern = "volley", Mult = 0.72, Range = 60, Hits = 5, Cooldown = 8, Ammo = "arrow", Desc = "Five arrows chase the enemies you aim at." },
		{ Name = "Arrow Rain", Icon = "🌧️", Pattern = "rain", Mult = 1.8, Range = 26, Cast = 70, Hits = 5, Cooldown = 14, Ammo = "arrow", Desc = "Arrows pour down on the spot you aim at." },
	},
	wizard = {
		{ Name = "Magic Missiles", Icon = "✨", Pattern = "volley", Mult = 0.9, Range = 46, Hits = 3, Cooldown = 5.5, Color = rgb(170, 150, 255), Ammo = "orb", Desc = "Three homing bolts of magic." },
		{ Name = "Star Burst", Icon = "🌟", Pattern = "nova", Mult = 3.2, Range = 20, Hits = 1, Cooldown = 8, Color = rgb(255, 214, 110), Desc = "A burst of starlight around you." },
		{ Name = "Gravity Well", Icon = "🌀", Pattern = "vortex", Mult = 0.7, Range = 40, Radius = 20, Duration = 2.4, Hits = 5, Burst = 4.2, Cooldown = 14, Color = rgb(150, 110, 255), Desc = "Pull enemies together, then blast them." },
	},
	ronin = {
		{ Name = "Gale Cutter", Icon = "🌙", Pattern = "wave", Mult = 2.4, Range = 56, Width = 10, Hits = 1, Cooldown = 5.5, Desc = "A flying crescent of wind." },
		{ Name = "Swift Draw", Icon = "💨", Pattern = "dash", Mult = 3.4, Range = 34, Width = 10, Hits = 1, Cooldown = 7.5, Desc = "Rush through enemies in one stroke." },
		{ Name = "Cyclone Cage", Icon = "🌀", Pattern = "vortex", Mult = 0.8, Range = 24, Radius = 22, Duration = 2.4, Hits = 6, Burst = 4.4, Cooldown = 13.5, Desc = "Pull enemies together, then blast them." },
	},
	thief = {
		{ Name = "Twin Chakrams", Icon = "💿", Pattern = "boomerang", Mult = 1.35, Range = 40, Width = 12, Hits = 2, Cooldown = 5, Desc = "Two spinning blades fly out and come back, cutting twice." },
		{ Name = "Quicksand", Icon = "⏳", Pattern = "zone", Mult = 0.62, Radius = 18, Duration = 4, Hits = 6, Cooldown = 8.5, Desc = "The ground swallows and stuns enemies." },
		{ Name = "Scarab Swarm", Icon = "🪲", Pattern = "volley", Mult = 1.05, Range = 46, Hits = 9, Cooldown = 13, Desc = "Golden scarabs hunt down the enemies you aim at." },
	},
	druid = {
		{ Name = "Thorn Flower", Icon = "🌵", Pattern = "turret", Mult = 0.62, Cast = 40, Radius = 15, Duration = 3, Hits = 5, Cooldown = 5.5, Desc = "Plant a flower that shoots thorns all around it." },
		{ Name = "Grasping Roots", Icon = "🪴", Pattern = "zone", Mult = 0.9, Radius = 20, Duration = 4, Hits = 5, Heal = 0.03, Cooldown = 9, Desc = "Roots hurt enemies and heal friends." },
		{ Name = "Spirit Stampede", Icon = "🦌", Pattern = "wave", Mult = 3, Range = 62, Width = 20, Hits = 3, Cooldown = 13.5, Desc = "A herd of forest spirits charges ahead." },
	},
	icemage = {
		{ Name = "Ice Lance", Icon = "🧊", Pattern = "beam", Mult = 2.6, Range = 68, Width = 7, Hits = 1, Cooldown = 5.5, Desc = "Pierce a line of enemies." },
		{ Name = "Frost Nova", Icon = "❄️", Pattern = "nova", Mult = 3.4, Range = 24, Hits = 1, Cooldown = 8, Desc = "Freeze everything around you." },
		{ Name = "Glacial Prison", Icon = "🏔️", Pattern = "vortex", Mult = 0.7, Range = 44, Radius = 24, Duration = 2.6, Hits = 6, Burst = 5.2, Cooldown = 14, Desc = "Trap enemies in ice, then shatter it." },
	},
	berserker = {
		{ Name = "Molten Cleave", Icon = "🌋", Pattern = "fissure", Mult = 2.4, Range = 36, Width = 14, Hits = 5, Cooldown = 5.5, Desc = "Split the ground. Lava bursts out in a line." },
		{ Name = "War Stomp", Icon = "👣", Pattern = "nova", Mult = 0.9, Range = 22, Hits = 3, Cooldown = 8, Desc = "Three burning shockwaves." },
		{ Name = "Inferno Spin", Icon = "🌪️", Pattern = "orbit", Mult = 0.65, Radius = 17, Duration = 5, Hits = 11, Cooldown = 14, Desc = "Spin with burning axes for five seconds." },
	},
	blossom = {
		{ Name = "Petal Fan", Icon = "🌺", Pattern = "cone", Mult = 1.4, Range = 25, Arc = 120, Hits = 2, Cooldown = 5, Desc = "Two wide fans of sharp petals sweep the area in front of you." },
		{ Name = "Blossom Ring", Icon = "🏵️", Pattern = "orbit", Mult = 0.55, Radius = 16, Duration = 4, Hits = 7, Cooldown = 8.5, Desc = "Petal blades circle around you." },
		{ Name = "Falling Sakura", Icon = "🌸", Pattern = "rain", Mult = 1.7, Range = 28, Cast = 34, Hits = 6, Cooldown = 14, Desc = "A storm of sharp petals falls where you aim." },
	},
	dragoon = {
		{ Name = "Dragon Thrust", Icon = "🔱", Pattern = "beam", Mult = 1.4, Range = 36, Width = 10, Hits = 2, Cooldown = 5.5, Desc = "A double thrust of dragon fire." },
		{ Name = "Sky Dive", Icon = "🪽", Pattern = "leap", Mult = 4.2, Range = 38, Radius = 22, Hits = 1, Cooldown = 9, Desc = "Fly up and dive onto your enemies." },
		{ Name = "Dragon Scales", Icon = "🛡️", Pattern = "guard", Mult = 5.5, Radius = 24, Reduce = 0.5, Duration = 7, Hits = 1, Cooldown = 14, Desc = "Explode with fire and halve all damage taken." },
	},
	saint = {
		{ Name = "Holy Bolt", Icon = "⚡", Pattern = "chain", Mult = 1.4, Range = 48, Hits = 5, Cooldown = 5.5, Desc = "Light jumps from enemy to enemy." },
		{ Name = "Sanctuary", Icon = "⛪", Pattern = "zone", Mult = 1.1, Radius = 24, Duration = 6, Hits = 6, Heal = 0.06, Cooldown = 10.5, Desc = "Holy ground heals friends and burns evil." },
		{ Name = "Divine Shield", Icon = "🕊️", Pattern = "guard", Mult = 5, Radius = 26, Reduce = 0.6, Duration = 6, Heal = 0.25, Hits = 1, Cooldown = 15, Desc = "Heal, blast enemies and take far less damage." },
	},
	assassin = {
		{ Name = "Shadow Flurry", Icon = "👤", Pattern = "flurry", Mult = 0.54, Range = 24, Width = 12, Hits = 7, Cooldown = 5, Desc = "Seven lightning-fast cuts right in front of you." },
		{ Name = "Shuriken Storm", Icon = "✴️", Pattern = "volley", Mult = 0.75, Range = 52, Hits = 6, Cooldown = 8, Desc = "Six homing shurikens." },
		{ Name = "Night Domain", Icon = "🌘", Pattern = "zone", Mult = 1.15, Radius = 26, Duration = 5, Hits = 10, Cooldown = 14.5, Desc = "Blades strike from the dark all around you." },
	},
	voidking = {
		{ Name = "Void Rift", Icon = "🌌", Pattern = "wave", Mult = 3, Range = 64, Width = 16, Hits = 1, Cooldown = 5.5, Desc = "Tear space open in a long line." },
		{ Name = "Gravity Crush", Icon = "🧲", Pattern = "vortex", Mult = 0.5, Range = 46, Radius = 28, Duration = 2, Hits = 4, Burst = 3.4, Cooldown = 9, Desc = "Pull enemies into one crushing point." },
		{ Name = "Soul Harvest", Icon = "💀", Pattern = "chain", Mult = 1.5, Range = 50, Hits = 9, Heal = 0.03, Cooldown = 14, Desc = "Reap souls one after another and heal." },
	},
	emperor = {
		{ Name = "Royal Decree", Icon = "📜", Pattern = "fissure", Mult = 3.6, Range = 58, Width = 16, Hits = 6, Cooldown = 5, Desc = "Giant golden swords drop from the sky in a line." },
		{ Name = "Golden Aegis", Icon = "🔆", Pattern = "orbit", Mult = 0.95, Radius = 20, Duration = 5, Hits = 8, Cooldown = 10, Desc = "Golden swords guard you on all sides." },
		{ Name = "Heaven's Judgement", Icon = "🌟", Pattern = "beam", Mult = 2.4, Range = 80, Width = 18, Hits = 5, Cooldown = 14, Desc = "A river of light sweeps the land." },
	},
}

local Skills = {
	Kits = Kits,
	Keys = { "Z", "X", "C", "V" },
	Levels = { 2, 7, 18, Heroes.UltLevel },
}

local lists = {}
for id, hero in Heroes.ById do
	local list = table.clone(Kits[id])
	table.insert(list, hero.Ult)
	for slot, def in list do
		def.Id = if slot == 4 then "ult" else `{id}{slot}`
		def.Index = slot
		def.Key = Skills.Keys[slot]
		def.Level = Skills.Levels[slot]
		def.Element = hero.Element
	end
	lists[id] = list
end

-- 4 chiêu của nhân vật, theo thứ tự phím Z X C V
function Skills.forHero(heroId: string)
	return lists[heroId] or lists.novice
end

return Skills
