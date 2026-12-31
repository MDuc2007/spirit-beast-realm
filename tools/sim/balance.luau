-- Bảng cân bằng: người chơi đúng cấp (vũ khí mua được, trang bị Rare, một pet hợp vùng) cần mấy đòn để hạ từng con, và con đó cần mấy đòn để hạ người chơi
-- dùng: balance [nhân vật]
local T = require("./common"); local E = T.E; local heroId = require("@lune/process").args[1] or "novice"
math.randomseed(7); T.boot({}); local DS, PS, GS = T.svc("DataService"), T.svc("ProgressService"), T.svc("GearService")
local F, Weapons, Zones, Gear, Enemies = T.mod("ReplicatedStorage.Shared.Formulas"), T.cfg("Weapons"), T.cfg("Zones"), T.cfg("Gear"), T.cfg("Enemies")
local b = T.bot("An", { id = 777 }); local p = b.player
local function set(path, v) E.asServer(DS.set, p, path, v) end
set({ "Heroes", heroId }, 0); set("Hero", heroId)
print("con                cấp   máu      đòn/người  đòn thường  giây(+chiêu)  máu người  trúng mấy đòn thì gục")
for _, def in Enemies.List do
	local zone, level = Zones.ById[def.Zone], def.Level
	set("Level", level); set("Stats", { Power = math.floor(level * 1.8), Vitality = math.floor(level * 1.2), Agility = 0, Luck = 0 })
	local best; for _, w in Weapons.List do if w.Cost and w.Level <= level then best = w end end
	set({ "Weapons", best.Id }, true); set("Weapon", best.Id)
	E.asServer(function() math.randomseed(11); for _, slot in Gear.Slots do local g; repeat g = GS.random(zone.Index, "Rare") until g.Slot == slot.Id; DS.set(p, { "Worn", slot.Id }, GS.give(p, g)) end end)
	E.asServer(PS.refresh, p); local data = T.data(b); local bonus; E.asServer(function() bonus = PS.bonuses(p) end)
	local dmg = F.damage(data, 0, bonus) * (1 + F.critChance(data, bonus) * (F.critMult(bonus) - 1)); local hp = F.enemyHp(def); local life = F.maxHealth(data, bonus); local hit = F.damageTaken(F.enemyDamage(def), bonus)
	local rate = (best.Speed or 2) * 1.9 -- đòn thường cộng chiêu: khoảng 1,9 lần đòn thường
	print(string.format("%-18s %3d %9d %10d %8.1f %12.1f %10d %10.1f", (if def.Boss then "*" else "") .. def.Id, level, hp, dmg, hp / dmg, hp / dmg / rate, life, life / hit))
end
require("@lune/process").exit(0)
