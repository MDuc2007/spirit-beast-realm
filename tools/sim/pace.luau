-- So tốc độ cày của ba lối đánh khởi đầu: tự đánh ở đồng cỏ. dùng: pace <cấp> <giây>
local T = require("./common"); local U = require("./uitools"); local E = T.E; local process = require("@lune/process")
T.boot({}); local DS = T.svc("DataService"); local lv, sec = tonumber(process.args[1] or "1"), tonumber(process.args[2] or "60")
T.svc("EventService").run = function() return true end
local id = process.args[3]; local a = U.client("An", { id = 777, fresh = true }); a.call("ChooseStarter", id); E.run(1)
local s = a.mod("UI.Manager").Top:FindFirstChild("Starter"); if s then s:Destroy() end
E.asServer(DS.set, a.player, "Level", lv); E.asServer(DS.set, a.player, "Weapon", if lv >= 5 then "iron" else "wood"); E.asServer(T.svc("ProgressService").refresh, a.player)
local want = if lv < 5 then "slime" elseif lv < 9 then "mushroom" else "bee"; local st = T.cfg("Styles").ById[T.cfg("Heroes").ById[id].Style]; local reach = if st.Kind == "shot" then st.Range - 8 else 7
local C = a.mod("Controllers.Combat"); local V3 = E.base.Vector3; local k0, deaths = T.data(a).Counters.Kills, 0
E.asClient(a.player, function() C.setAuto(true) end)
for i = 1, sec * 2 do
	local r, best, bd = a.root(), nil, math.huge
	if r then for _, e in T.svc("EnemyService").List do if e.Def.Id == want and not e.Dead and not e.Elite then local d = (e.Pos - r.Position).Magnitude; if d < bd then best, bd = e, d end end end
		if best and bd > reach + 3 then local dir = (r.Position - best.Pos) * V3.new(1, 0, 1); dir = if dir.Magnitude > 1 then dir.Unit else V3.new(0, 0, 1); local at = best.Pos + dir * reach; a.goto(T.WM.ground(at.X, at.Z, 3)) end end
	E.run(0.5); if a.hum() and a.hum().Health <= 0 then deaths += 1; E.run(6) end
end
print(string.format("%-7s cấp %d (%s): %d quái / %ds, lên cấp %d, chết %d lần", id, lv, want, T.data(a).Counters.Kills - k0, sec, T.data(a).Level, deaths))
