local T = require("./common")
local E = T.E
T.boot({})
local check, D = T.check, E.D
local DS, PS = T.svc("DataService"), T.svc("ProgressService")
local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
local Explore, Zones, Game = T.cfg("Explore"), T.cfg("Zones"), T.cfg("Game")
local V3 = E.base.Vector3
local a = T.bot("An"); set(a, "Level", 200); set(a, { "Stats", "Vitality" }, 1e6); E.asServer(PS.refresh, a.player); E.run(1)
-- 18 địa danh
local tk0 = T.data(a).Items.heroticket or 0
for _, m in Explore.List do a.goto(V3.new(m.X, T.WM.height(m.X, m.Z) + 5, m.Z)); E.run(1.3); check(T.data(a).Discovered[m.Id], "địa danh " .. m.Id) end
check(a.events.Discover == #Explore.List, #Explore.List .. " thông báo khám phá: " .. tostring(a.events.Discover)); check((T.data(a).Items.heroticket or 0) == tk0 + #Zones.List, "mỗi vùng một vé hoàn thành")
-- rương ngẫu nhiên (luật mọc lại, tranh nhau mở: gather.luau)
local chests = {}
for _, x in E.workspace:GetDescendants() do if D[x].class == "ProximityPrompt" and x.ActionText == "Open chest" then table.insert(chests, x) end end
check(#chests == (Explore.Chests.Land + Explore.Chests.Wild) * #Zones.List, "số rương " .. #chests)
local g0, n0 = T.data(a).Coins, T.data(a).Counters.Chests
for _, p in chests do
	local pos = p.Parent.Position; local h = T.WM.height(pos.X, pos.Z)
	check(pos.Y > h - 3 and pos.Y < h + 25, "rương nằm trên mặt đất"); a.goto(pos + V3.new(2, 1, 0)); E.run(0.1); E.fire(D[p].signals.Triggered, nil, a.player)
end
E.run(0.3); check(T.data(a).Coins > g0 and T.data(a).Counters.Chests == n0 + #chests, "mở đủ rương")
g0 = T.data(a).Coins; for _, p in chests do if D[p].signals.Triggered then E.fire(D[p].signals.Triggered, nil, a.player) end end; E.run(0.2); check(T.data(a).Coins == g0, "rương đã mở thì thôi")
-- mọi nút tương tác ở thị trấn đều mở cửa sổ
local opened = 0; for _, x in E.workspace:GetDescendants() do if D[x].class == "ProximityPrompt" and not ({ ["Open chest"] = 1, Chop = 1, Mine = 1, ["Enter mine"] = 1, ["Leave mine"] = 1 })[x.ActionText] then local n = a.events.OpenWindow or 0; E.fire(D[x].signals.Triggered, nil, a.player); E.run(0.1); if (a.events.OpenWindow or 0) > n then opened += 1 end end end; print("NPC/quầy mở cửa sổ:", opened)
T.synced(a, "explore"); T.done()
