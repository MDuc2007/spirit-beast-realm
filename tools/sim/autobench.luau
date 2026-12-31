-- Đo nút AUTO với người chơi đúng cấp: số quái hạ, sát thương, số lần chết, máu thấp nhất, thời gian không đánh ai.
-- TRACE=1: in từng nửa giây máu, việc đang làm, quái ở gần
-- dùng: autobench <nhân vật> <vùng> [giây] [boss]
local T = require("./common"); local U = require("./uitools"); local E = T.E; local V3 = E.base.Vector3
local args = require("@lune/process").args; local heroId, zoneId, limit = args[1] or "novice", args[2] or "meadow", tonumber(args[3] or "60")
math.randomseed(7); T.boot({ dt = 1 / 30 }); local DS, ES, PS, GS = T.svc("DataService"), T.svc("EnemyService"), T.svc("ProgressService"), T.svc("GearService")
local F, Weapons, Pets, Zones, Gear, Heroes = T.mod("ReplicatedStorage.Shared.Formulas"), T.cfg("Weapons"), T.cfg("Pets"), T.cfg("Zones"), T.cfg("Gear"), T.cfg("Heroes")
T.svc("EventService").run = function() return true end
local a = U.client("An", { id = 777 }); local function set(path, v) E.asServer(DS.set, a.player, path, v) end
local zone = Zones.ById[zoneId]; local level = math.floor(zone.Level + (zone.MaxLevel - zone.Level) * 0.5)
set("Level", level); set("Stats", { Power = math.floor(level * 1.8), Vitality = math.floor(level * 1.2), Agility = 0, Luck = 0 }); set({ "Heroes", heroId }, 0); set("Hero", heroId)
local best = "wood"; for _, w in Weapons.List do if w.Cost and w.Level <= level then best = w.Id end end; set({ "Weapons", best }, true); set("Weapon", best)
E.asServer(function() for _, slot in Gear.Slots do local g; repeat g = GS.random(zone.Index, "Rare") until g.Slot == slot.Id; local uid = GS.give(a.player, g); DS.set(a.player, { "Worn", slot.Id }, uid) end end)
set("Quest", { Index = 9, Progress = 0, Dropped = true }); set({ "Items", "hppotion" }, 50); set("Spawn", zoneId); E.asServer(PS.refresh, a.player); E.asServer(T.svc("CharacterService").applyHero, a.player); E.run(0.5)
T.calm(); if args[4] == "boss" and T.svc("WeatherService").List[zoneId] then T.storm(zoneId).End += 1e5 end -- trùm của ba đảo này chỉ ra khi có bão
a.goto(T.WM.ground(if args[4] == "boss" then zone.Arena.X else zone.Center.X, if args[4] == "boss" then zone.Arena.Y + 24 else zone.Center.Y, 3)); E.run(3)
local C = a.mod("Controllers.Combat"); local k0, dealt, deaths, low, idle, casts, landed = T.data(a).Counters.Kills, 0, 0, 1, 0, 0, 0
local TRACE = require("@lune/process").env.TRACE; local Net = T.mod("ReplicatedStorage.Shared.Net"); local fire, all = Net.fire, Net.fireAll; local at = E.now
Net.fireAll = function(n, p, info, ...) if n == "Skill" and p == a.player then casts += 1 end; return all(n, p, info, ...) end
local damage = ES.damage; ES.damage = function(e, by, amount, ...) if by == a.player then dealt += math.min(amount, e.Hp); at = E.now end; return damage(e, by, amount, ...) end
E.asClient(a.player, function() C.setAuto(true) end); local path, last, dead = 0, a.root().Position, false
for _ = 1, limit * 4 do E.run(0.25); local h, r = a.hum(), a.root()
	if h and r then low = math.min(low, h.Health / h.MaxHealth); if h.Health <= 0 and not dead then deaths += 1 end; dead = h.Health <= 0; local d = (r.Position - last).Magnitude; if d < 60 then path += d end; last = r.Position end
	if TRACE and h and r and _ % 2 == 0 then local n, near = 0, ""; for _, e in ES.List do local g = ((e.Pos - r.Position) * V3.new(1, 0, 1)).Magnitude; if g < 22 then n += 1; near ..= ` {e.Def.Id}{if e.Elite then "*" else ""}@{math.floor(g)}` end end
		print(`{_ / 4}s máu {math.floor(h.Health / h.MaxHealth * 100)}% {a.mod("Controllers.AutoFight").Doing} ({math.floor(r.Position.X)},{math.floor(r.Position.Z)}) {n}:{near}`) end
	if E.now - at > 1.5 then idle += 0.25 end end
print(`{heroId} {zoneId} cấp {level} {limit}s: hạ {T.data(a).Counters.Kills - k0}, sát thương {math.floor(dealt)}, chết {deaths}, máu thấp nhất {math.floor(low * 100)}%, đứng không {idle}s, chạy {math.floor(path)} stud, chiêu {casts}, bình máu {50 - (T.data(a).Items.hppotion or 0)}`)
for i = 1, math.min(3, #E.errors) do print("LỖI", E.errors[i]) end
