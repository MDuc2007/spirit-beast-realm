--[[
	Kiểu chiến đấu: quyết định đòn đánh thường (giữ chuột / nút đánh). Vũ khí vẫn quyết định sát thương, tốc độ, tầm gốc.
	Kind:
	  melee  = chém trước mặt (Arc = tích vô hướng tối thiểu, càng thấp càng rộng)
	  line   = đâm xuyên một đường (tầm x Reach, rộng Width)
	  shot   = bắn đạn đuổi theo mục tiêu trong tầm Range, nổ lan Splash
	  sweep  = quét tròn quanh người
	Combo: hệ số từng nhịp, nhịp cuối là đòn kết (gây hiệu ứng hệ). Speed, Reach, Targets: nhân / cộng vào chỉ số vũ khí.
	Lunge: số stud lướt tới mục tiêu mỗi nhịp.
]]
local List = {
	{ Id = "sword", Name = "Swordsman", Icon = "⚔️", Desc = "Balanced three-hit combo.", Kind = "melee", Arc = 0.1, Combo = { 1, 1, 1.6 }, Speed = 1, Reach = 1, Targets = 0, Lunge = 3 },
	{ Id = "samurai", Name = "Samurai", Icon = "🌬️", Desc = "Quick draws, then a rushing finisher.", Kind = "melee", Arc = 0.2, Combo = { 0.9, 0.9, 0.9, 2.1 }, Speed = 1.12, Reach = 1.1, Targets = 0, Lunge = 7 },
	{ Id = "dual", Name = "Dual Blades", Icon = "🗡️", Desc = "Five lightning-fast cuts.", Kind = "melee", Arc = 0.25, Combo = { 0.65, 0.65, 0.65, 0.65, 1.5 }, Speed = 1.45, Reach = 0.9, Targets = -1, Lunge = 6 },
	{ Id = "caster", Name = "Caster", Icon = "🔮", Desc = "Attacks from a distance with magic orbs.", Kind = "shot", Range = 40, Splash = 7, Shots = 1, Combo = { 1, 1, 1.7 }, Speed = 1, Reach = 1, Targets = 0, Lunge = 0 },
	{ Id = "archer", Name = "Archer", Icon = "🏹", Desc = "Arrows from far away. Every fourth shot hits much harder.", Kind = "shot", Range = 50, Splash = 6, Shots = 1, Combo = { 0.95, 0.95, 0.95, 2.2 }, Speed = 1.15, Reach = 1, Targets = 0, Lunge = 0 },
	{ Id = "brawler", Name = "Berserker", Icon = "🪓", Desc = "Slow, heavy swings that hit everything nearby.", Kind = "sweep", Combo = { 1.35, 1.35, 2.4 }, Speed = 0.76, Reach = 1.05, Targets = 2, Lunge = 4 },
	{ Id = "lancer", Name = "Lancer", Icon = "🔱", Desc = "Long thrusts that pierce a whole line.", Kind = "line", Width = 6, Combo = { 1, 1, 1.8 }, Speed = 0.95, Reach = 1.75, Targets = 2, Lunge = 2 },
	{ Id = "dancer", Name = "Blade Dancer", Icon = "🌸", Desc = "Spinning steps that never stop.", Kind = "sweep", Combo = { 0.7, 0.7, 0.7, 1.5 }, Speed = 1.3, Reach = 0.95, Targets = 1, Lunge = 4 },
	{ Id = "reaper", Name = "Reaper", Icon = "💀", Desc = "Wide dark arcs that drink life.", Kind = "melee", Arc = -0.35, Combo = { 1.1, 1.1, 2 }, Speed = 0.92, Reach = 1.3, Targets = 3, Lunge = 3, Drain = 0.004 },
	{ Id = "commander", Name = "Sword Commander", Icon = "👑", Desc = "Commands flying swords from afar.", Kind = "shot", Range = 46, Splash = 0, Shots = 3, Combo = { 0.45, 0.45, 0.8 }, Speed = 1, Reach = 1, Targets = 0, Lunge = 0 },
}

-- Tên gọi vũ khí theo kiểu đánh (xem Formulas.weaponName)
local Nouns = {
	samurai = "Katana", dual = "Daggers", caster = "Staff", archer = "Bow", brawler = "Axe", lancer = "Spear", dancer = "Fans", reaper = "Scythe", commander = "Greatsword",
}

local ById = {}
for index, def in List do
	def.Index = index
	def.Weapon = Nouns[def.Id]
	ById[def.Id] = def
end

return { List = List, ById = ById }
