--[[
	Thành tựu. Tiến độ tính thẳng từ dữ liệu người chơi nên không cần lưu thêm gì ngoài số bậc đã nhận thưởng:
	  data.Achievements[Id] = số bậc đã nhận
	Read(data) -> con số hiện tại. Tiers: { mốc, kim cương, vật phẩm thưởng? }.
	Id là khoá trong dữ liệu người chơi, không đổi tên. Thêm bậc chỉ được thêm vào cuối.
]]
local Mounts = require(script.Parent.Mounts)
local Checkpoints = require(script.Parent.Checkpoints)
local Explore = require(script.Parent.Explore)
local F = require(script.Parent.Parent.Formulas)
local Fish = require(script.Parent.Fish)
local Heroes = require(script.Parent.Heroes)
local Pets = require(script.Parent.Pets)
local Quests = require(script.Parent.Quests)
local Weapons = require(script.Parent.Weapons)

local rgb = Color3.fromRGB

local function size(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function counter(key: string)
	return function(data): number
		return data.Counters[key] or 0
	end
end

-- Keys: những phần dữ liệu ảnh hưởng tới tiến độ (để giao diện biết lúc nào cần tính lại)
local List: { any } = {
	{ Id = "kills", Name = "Monster Hunter", Desc = "Defeat %s monsters", Icon = "attack", Color = rgb(255, 92, 92), Read = counter("Kills"), Tiers = { { 50, 10 }, { 500, 30 }, { 3000, 80, { luck = 1 } }, { 15000, 200, { heroticket = 3 } } } },
	{ Id = "bosses", Name = "Boss Slayer", Desc = "Defeat %s bosses", One = "Defeat a boss", Icon = "demon", Color = rgb(255, 120, 60), Read = counter("Bosses"), Tiers = { { 1, 15 }, { 15, 40, { core = 2 } }, { 60, 100, { core = 5 } }, { 200, 250, { core = 12, heroticket = 3 } } } },
	{ Id = "relics", Name = "Relic Keeper", Desc = "Own %s boss weapons", One = "Own a boss weapon", Icon = "trophy", Color = rgb(255, 196, 60), Read = function(data)
		local n = 0
		for _, def in Weapons.ByBoss do
			n += if data.Weapons[def.Id] then 1 else 0
		end
		return n
	end, Tiers = { { 1, 30, { core = 2 } }, { 3, 90, { core = 5 } }, { 6, 300, { heroticket = 5 } }, { 10, 500, { heroticket = 8 } } } },
	{ Id = "forge", Name = "Master Smith", Desc = "Upgrade a weapon to +%s", Icon = "buff", Color = rgb(255, 150, 60), Read = function(data)
		local best = 0
		for _, level in data.WeaponLv do
			best = math.max(best, level)
		end
		return best
	end, Tiers = { { 1, 10 }, { 5, 30, { stone = 20 } }, { 10, 100, { core = 4 } }, { 15, 300, { heroticket = 5 } } } },
	{ Id = "craft", Name = "Ore Smith", Desc = "Craft %s items from ores", One = "Craft an item from ores", Icon = "craft", Color = rgb(255, 170, 70), Read = counter("Crafted"), Tiers = { { 1, 15 }, { 10, 60, { stone = 30 } }, { 40, 200, { core = 6 } } } },
	{ Id = "tuning", Name = "Fine Tuning", Desc = "Upgrade gear %s times", Icon = "gear", Color = rgb(58, 176, 255), Read = counter("Enhanced"), Tiers = { { 5, 10 }, { 50, 40, { stone = 30 } }, { 250, 150, { gearticket = 5 } } } },
	{ Id = "level", Name = "Rising Power", Desc = "Reach level %s", Icon = "stats", Color = rgb(240, 100, 200), Read = function(data)
		return F.topLevel(data)
	end, Tiers = { { 10, 20 }, { 40, 50 }, { 100, 120, { heroticket = 3 } }, { 200, 400, { heroticket = 10 } }, { 260, 500, { heroticket = 10 } }, { 330, 800, { heroticket = 15 } } } },
	{ Id = "story", Name = "Storyteller", Desc = "Complete %s story quests", Icon = "quests", Color = rgb(255, 196, 56), Read = function(data)
		return data.Quest.Index - 1
	end, Tiers = { { 5, 15 }, { 12, 50 }, { 20, 250, { heroticket = 5 } }, { #Quests.Main, 500, { heroticket = 8 } } } },
	{ Id = "bounty", Name = "Bounty Hunter", Desc = "Complete %s bounties", One = "Complete a bounty", Icon = "bounty", Color = rgb(255, 88, 148), Read = counter("Bounties"), Tiers = { { 1, 10 }, { 15, 50, { core = 2 } }, { 60, 150, { core = 6 } } } },
	{ Id = "events", Name = "Event Star", Desc = "Win rewards in %s world events", One = "Win a reward in a world event", Icon = "events", Color = rgb(255, 146, 52), Read = counter("Events"), Tiers = { { 1, 15 }, { 10, 60, { luck = 1 } }, { 40, 200, { heroticket = 3 } } } },
	{ Id = "hatched", Name = "Egg Breaker", Desc = "Hatch %s eggs", Icon = "egg", Color = rgb(190, 130, 255), Read = counter("Hatched"), Tiers = { { 10, 10 }, { 150, 50, { luck = 1 } }, { 1000, 200, { luck = 3 } } } },
	{ Id = "beasts", Name = "Beast Collector", Desc = "Discover %s kinds of pets", Icon = "pets", Color = rgb(74, 200, 96), Read = function(data)
		return size(data.PetIndex)
	end, Tiers = { { 5, 20 }, { 15, 80, { petfood = 5 } }, { 66, 300, { heroticket = 5 } }, { size(Pets.ById), 600, { heroticket = 8 } } } },
	{ Id = "fusion", Name = "Fusion Expert", Desc = "Fuse %s pets", One = "Fuse a pet", Icon = "heart", Color = rgb(255, 130, 170), Read = counter("Fused"), Tiers = { { 1, 10 }, { 20, 60 }, { 100, 200, { luck = 2 } } } },
	{ Id = "heroes", Name = "Hall of Heroes", Desc = "Own %s heroes", Icon = "heroes", Color = rgb(255, 170, 60), Read = function(data)
		return size(data.Heroes)
	end, Tiers = { { 3, 20 }, { 8, 80, { gearticket = 3 } }, { #Heroes.List - #Heroes.Starters + 1, 400, { heroticket = 10 } } } },
	{ Id = "summons", Name = "Wish Upon a Star", Desc = "Summon %s times", Icon = "gacha", Color = rgb(255, 100, 170), Read = counter("Summons"), Tiers = { { 10, 15 }, { 100, 60, { gearticket = 3 } }, { 500, 250, { heroticket = 5 } } } },
	{ Id = "explorer", Name = "World Explorer", Desc = "Discover %s landmarks", Icon = "map", Color = rgb(60, 190, 160), Read = function(data)
		return size(data.Discovered)
	end, Tiers = { { 3, 15 }, { 9, 60 }, { 18, 200, { heroticket = 3 } }, { #Explore.List, 350, { heroticket = 5 } } } },
	{ Id = "pathfinder", Name = "Pathfinder", Desc = "Unlock %s checkpoints", Icon = "portal", Color = rgb(150, 104, 255), Read = Checkpoints.count, Tiers = { { 2, 15 }, { 5, 60 }, { 8, 200, { heroticket = 3 } }, { Checkpoints.Total, 300, { heroticket = 5 } } } },
	{ Id = "sailor", Name = "Beast Rider", Desc = "Own %s mounts", Icon = "mount", Color = rgb(70, 190, 230), Read = function(data)
		return size(data.Boats)
	end, Tiers = { { 2, 20 }, { #Mounts.List, 150, { heroticket = 3 } } } },
	{ Id = "tower", Name = "Tower Climber", Desc = "Reach floor %s of the Endless Tower", Icon = "tower", Color = rgb(70, 170, 255), Read = function(data)
		return data.BestFloor
	end, Tiers = { { 5, 20 }, { 15, 80, { core = 3 } }, { 40, 300, { core = 10 } }, { 80, 500, { heroticket = 8 } } } },
	{ Id = "delver", Name = "Dungeon Delver", Desc = "Clear %s dungeons", One = "Clear a dungeon", Icon = "castle", Color = rgb(150, 100, 255), Read = counter("Dungeons"), Tiers = { { 1, 15 }, { 15, 60, { core = 3 } }, { 75, 250, { heroticket = 4 } } } },
	{ Id = "raider", Name = "Raid Leader", Desc = "Defeat %s raid bosses", One = "Defeat a raid boss", Icon = "raid", Color = rgb(255, 92, 132), Read = counter("Raids"), Tiers = { { 1, 25 }, { 10, 100, { core = 5 } }, { 40, 350, { heroticket = 6 } } } },
	{ Id = "duelist", Name = "Duelist", Desc = "Knock out %s players", One = "Knock out a player", Icon = "pvp", Color = rgb(244, 70, 84), Read = function(data)
		return data.Pvp.Kills
	end, Tiers = { { 1, 15 }, { 25, 60 }, { 150, 250, { heroticket = 3 } } } },
	{ Id = "trader", Name = "Fair Trader", Desc = "Finish %s trades", One = "Finish a trade", Icon = "trade", Color = rgb(96, 214, 120), Read = counter("Trades"), Tiers = { { 1, 15 }, { 20, 80 } } },
	{ Id = "lumber", Name = "Lumberjack", Desc = "Chop down %s trees", One = "Chop down a tree", Icon = "axe", Color = rgb(96, 184, 84), Read = counter("Chopped"), Tiers = { { 1, 10 }, { 60, 50, { stone = 15 } }, { 400, 200, { heroticket = 3 } } } },
	{ Id = "miner", Name = "Deep Miner", Desc = "Break %s rocks in the mines", One = "Break a rock in a mine", Icon = "pickaxe", Color = rgb(240, 156, 62), Read = counter("Mined"), Tiers = { { 1, 10 }, { 80, 50, { stone = 15 } }, { 500, 200, { heroticket = 3 } } } },
	{ Id = "angler", Name = "Angler", Desc = "Catch %s fish", One = "Catch a fish", Icon = "rod", Color = rgb(62, 168, 236), Read = counter("Fished"), Tiers = { { 1, 10 }, { 40, 50, { petfood = 3 } }, { 300, 200, { heroticket = 3 } } } },
	{ Id = "aquarium", Name = "Living Aquarium", Desc = "Catch %s kinds of fish", Icon = "item/fish_carp", Color = rgb(70, 200, 190), Read = function(data)
		return size(data.Fish)
	end, Tiers = { { 5, 20 }, { 15, 80, { luck = 1 } }, { 28, 300, { heroticket = 5 } }, { #Fish.List, 500, { heroticket = 8 } } } },
	{ Id = "treasure", Name = "Treasure Hunter", Desc = "Open %s chests", One = "Open a chest", Icon = "chest", Color = rgb(255, 196, 70), Read = counter("Chests"), Tiers = { { 1, 10 }, { 30, 60, { gearticket = 2 } }, { 200, 220, { heroticket = 3 } } } },
}

local Achievements = { List = List, ById = {} :: { [string]: any }, Total = 0 }
for index, def in List do
	def.Index = index
	Achievements.ById[def.Id] = def
	Achievements.Total += #def.Tiers
end

-- Bậc cao nhất đã đạt (chưa chắc đã nhận thưởng) và con số hiện tại
function Achievements.reached(def, data): (number, number)
	local value, tier = def.Read(data), 0
	for i, entry in def.Tiers do
		if value >= entry[1] then
			tier = i
		end
	end
	return tier, value
end

function Achievements.claimed(def, data): number
	return math.min(data.Achievements[def.Id] or 0, #def.Tiers)
end

-- Số bậc đang chờ nhận, tổng số bậc đã đạt
function Achievements.summary(data): (number, number)
	local waiting, done = 0, 0
	for _, def in List do
		local tier = Achievements.reached(def, data)
		done += tier
		waiting += math.max(0, tier - Achievements.claimed(def, data))
	end
	return waiting, done
end

return Achievements
