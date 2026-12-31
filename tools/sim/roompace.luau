-- Đo thời gian và sức chịu của người chơi "bình thường" (đúng cấp yêu cầu) trong dungeon, raid, tháp. dùng: roompace <dungeon|raid|tower> [số người] [vùng / raid thứ mấy / cấp]
local T = require("./common"); local E = T.E; local V3 = E.base.Vector3
local process = require("@lune/process"); local what, N = process.args[1], tonumber(process.args[2] or "1")
T.boot({ dt = 1 / 20 }); local DS, ES, PS, GS = T.svc("DataService"), T.svc("EnemyService"), T.svc("ProgressService"), T.svc("GearService")
local F, Weapons, Pets, Zones, Gear = T.mod("ReplicatedStorage.Shared.Formulas"), T.cfg("Weapons"), T.cfg("Pets"), T.cfg("Zones"), T.cfg("Gear")
local function set(b, path, v) E.asServer(DS.set, b.player, path, v) end
local bots = {}; for i = 1, N do bots[i] = T.bot("B" .. i, { id = 900 + i }) end; E.run(3)
local rng = E.base.Random and E.base.Random.new(5) or nil
local function kit(b, level) -- vũ khí mua được, đồ Rare của vùng, 3 pet Rare của trứng vùng
	set(b, "Level", level); set(b, "Stats", { Power = math.floor(level * 1.8), Vitality = math.floor(level * 1.2), Agility = 0, Luck = 0 })
	local best = "wood"; for _, w in Weapons.List do if w.Cost and w.Level <= level then best = w.Id end end; set(b, { "Weapons", best }, true); set(b, "Weapon", best)
	local zone = F.topZone(level).Index; set(b, "Gear", {}); set(b, "Worn", {})
	E.asServer(function() for _, slot in Gear.Slots do local g; repeat g = GS.random(zone, "Rare") until g.Slot == slot.Id; local uid = GS.give(b.player, g); DS.set(b.player, { "Worn", slot.Id }, uid) end end)
	local id; for _, row in Pets.EggById[Zones.List[zone].Id].Pool do if Pets.ById[row[1]].Rarity == "Rare" then id = row[1] end end
	if id then set(b, "Pets", {}); set(b, "Equipped", {}); E.asServer(function() for _ = 1, 3 do T.svc("PetService").give(b.player, id) end end); b.call("EquipBestPets") end
	set(b, { "Items", "hppotion" }, 50); E.asServer(PS.refresh, b.player); E.run(0.5)
	return `cấp {level} {best} sát thương {math.floor(F.damage(T.data(b), 0))} máu {b.hum().MaxHealth}`
end
local function play(limit)
	local t0, low = E.now, 1
	while bots[1].mode and bots[1].mode.State ~= "ended" and E.now - t0 < limit do
		for _, x in bots do local root, hum = x.root(), x.hum()
			if root and hum and hum.Health > 0 and root.Position.X > 2000 and x.mode then low = math.min(low, hum.Health / hum.MaxHealth)
				if hum.Health < hum.MaxHealth * 0.45 then E.asClient(x.player, function() E.find("ReplicatedStorage.Remotes").Call:InvokeServer("UseItem", "hppotion") end) end
				if x.mode.Goal then local d = x.mode.Goal - root.Position; local st = math.min(d.Magnitude, 24 * 0.25); if d.Magnitude > 1 then x.goto(root.Position + V3.new(d.X, 0, d.Z).Unit * st) end
				else local best, bd; for _, e in ES.List do if e.Group and not e.Shield then local d = (e.Pos - root.Position).Magnitude - (if e.Def.Still then 60 else 0); if not bd or d < bd then best, bd = e, d end end end
					if best then local range = Weapons.ById[T.data(x).Weapon].Range; local d = (best.Pos - root.Position).Magnitude - best.Radius
						if d > range * 0.7 then x.goto(root.Position + (best.Pos - root.Position).Unit * math.min(d, 24 * 0.25)) else x.send("Attack", best.Pos - root.Position); for s = 1, 4 do x.send("UseSkill", s, best.Pos - root.Position, (best.Pos - root.Position).Magnitude) end end end end
			end end
		E.run(0.25)
	end
	local m = bots[1].mode; return E.now - t0, low, m and (m.State .. " " .. tostring(m.Won) .. " " .. tostring(m.Stage)) or "bị loại", m and m.Lives
end
local function go(...) assert(bots[1].call("ModeCreate", ...)); local _, list = bots[1].call("ModeList"); for i = 2, N do bots[i].call("ModeJoin", list[1].Id) end; bots[1].call("ModeStart"); E.run(4) end
if what == "raid" then for i, r in T.cfg("Raids").List do if process.args[3] and i ~= tonumber(process.args[3]) then continue end; local info; for _, b in bots do info = kit(b, r.Level + 3) end; go("raid", r.Id); print(r.Id, info, play(700)); E.run(14) end
elseif what == "dungeon" then local only = tonumber(process.args[3] or "0"); for i, z in Zones.List do for d = 1, 3 do if only == i or only == 0 and (d == 1 or i % 2 == 0) then local info; for _, b in bots do info = kit(b, z.Level + 4) end; go("dungeon", z.Id, d); print(z.Id, d, info, play(700)); E.run(14) end end end
else for _, lv in (if process.args[3] then { tonumber(process.args[3]) } else { 5, 20, 45, 75, 110, 150 }) do local info = kit(bots[1], lv); set(bots[1], "BestFloor", 0); go("tower"); local t = play(400); print("tháp", info, t, "tới tầng", T.data(bots[1]).BestFloor, bots[1].mode and bots[1].mode.Stage); bots[1].call("ModeLeave"); E.run(5) end end
print("lỗi", #E.errors, E.errors[1])
