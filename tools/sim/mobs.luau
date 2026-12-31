-- Chiêu của quái thường: có đủ cho mọi loại, báo trước, trúng thì mất máu có giới hạn, né ra thì không sao, choáng thì mất chiêu
local T = require("./common"); local U = require("./uitools"); local E = T.E; local V3 = E.base.Vector3; local check = T.check
T.boot({}); T.calm(); T.svc("EventService").run = function() return true end; local ES, BS, MS = T.svc("EnemyService"), T.svc("BossService"), T.svc("MobSkills")
local Config, Enemies = T.cfg("MobSkills"), T.cfg("Enemies"); local WM = T.WM; local Zones = T.cfg("Zones")
local a = U.client("An", { id = 901 }); E.run(3)
local Fx = a.mod("Controllers.BossFx")
E.asServer(T.svc("DataService").set, a.player, "Level", 160); E.asServer(T.svc("ProgressService").refresh, a.player); E.run(0.5)
for _, def in Enemies.List do if not def.Boss then check(Config.ById[def.Id] ~= nil, "có chiêu: " .. def.Id) end end
for id in Config.ById do check(Enemies.ById[id] ~= nil, "có quái: " .. id) end
for _, e in table.clone(ES.List) do E.asServer(ES.remove, e) end
local base = Zones.ById.meadow.Arena; local spot = WM.ground(base.X, base.Y, 3)
E.asServer(T.svc("DataService").set, a.player, "Stats", { Power = 0, Vitality = 300, Agility = 0, Luck = 0 }); E.asServer(T.svc("ProgressService").refresh, a.player); E.run(0.5)
local function full() local h = a.hum(); h.Health = h.MaxHealth; return h.Health end
for _, def in Enemies.List do local skill = Config.ById[def.Id]; if skill then
	E.asServer(T.svc("DataService").set, a.player, "Level", def.Level); E.asServer(T.svc("ProgressService").refresh, a.player); a.goto(spot + V3.new(8, 0, 0)); E.run(0.3); if a.hum().Health <= 0 then E.run(8); a.goto(spot + V3.new(8, 0, 0)); E.run(0.5) end
	local e; E.asServer(function() e = ES.spawn(def, spot, {}) end); local n = Fx.Fired[skill.Fx] or 0
	local function cast() e.NextAttack = E.now + 1e4; MS.cast(e, skill, a.root().Position, E.now); e.NextSkill = E.now + 1e4; e.NextAttack = E.now + 1e4 end
	local h0 = full(); E.asServer(cast); check(#BS.Hazards > 0, "báo trước " .. def.Id); E.run(skill.Warn * 0.7); check(a.hum().Health >= h0, "chưa trúng ngay " .. def.Id)
	local low = h0; for _ = 1, math.ceil((skill.Warn * 0.3 + (skill.Gap or 0) * (skill.Count or 1) + 0.6) / 0.05) do E.run(0.05); low = math.min(low, a.hum().Health) end; local lost = (h0 - low) / a.hum().MaxHealth -- lấy lúc thấp nhất vì máu tự hồi
	check(lost > 0 and lost <= Config.Cap * (if skill.Kind == "burst" or skill.Kind == "beam" then 2.1 else 1.01), `trúng {def.Id}: {lost}`); check((Fx.Fired[skill.Fx] or 0) > n, "client diễn " .. def.Id .. " " .. skill.Fx)
	E.asServer(ES.remove, e); E.run(1); E.asServer(function() e = ES.spawn(def, spot, {}) end); a.goto(spot + V3.new(8, 0, 0)); E.run(0.3)
	h0 = full(); E.asServer(cast); E.run(0.15); a.goto(spot + V3.new(0, 0, 60)); E.run(skill.Warn + 1.6); check(a.hum().Health >= h0 - 1, "né được " .. def.Id)
	E.asServer(ES.remove, e); E.run(0.3); E.asServer(function() e = ES.spawn(def, spot, {}) end); a.goto(spot + V3.new(8, 0, 0)); E.run(0.3)
	h0 = full(); E.asServer(function() cast(); ES.afflict(e, a.player, { Kind = "stun", Duration = 1.5 }, 1, a.root().Position) end); E.run(1.2); check(#BS.Hazards == 0 and a.hum().Health >= h0 - 1, "choáng thì mất chiêu " .. def.Id)
	E.asServer(ES.remove, e); E.run(0.2)
end end
-- tự ra chiêu khi đánh nhau
local e; E.asServer(function() e = ES.spawn(Enemies.ById.wolf, spot, {}) end); for _ = 1, 60 do a.goto(e.Pos + V3.new(6, 3, 0)); full(); E.run(0.5) end; check((e.Skills or 0) >= 2, "tự ra chiêu: " .. tostring(e.Skills))
T.done()
