-- Đứng trong vòng đỏ thì trúng, kể cả khi mạng chậm; trúng thì máy người chơi hiện số máu mất. dùng: lune run hurt.luau [live|deferred]
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D, V3 = E.D, E.base.Vector3
T.boot({ deferred = require("@lune/process").args[1] == "deferred" }); T.calm()
local check, WM = T.check, T.WM
local ES, BS, DS, PS, Zones = T.svc("EnemyService"), T.svc("BossService"), T.svc("DataService"), T.svc("ProgressService"), T.cfg("Zones")
T.svc("EventService").run = function() return true end
local a, b = U.client("An", { id = 971 }), T.bot("Binh", { id = 972 })
local king; for _, e in ES.List do if e.Def.Id == "slimeking" and not e.Group then king = e end end
king.Speed, king.NextAttack, king.Brain.Next = 0, 1e12, 1e12
for _, m in { a, b } do E.asServer(DS.set, m.player, "Level", 14); E.asServer(PS.refresh, m.player) end
local home = king.Home; E.asServer(ES.damage, king, a.player, 1)
local function at(x) return WM.ground(home.X + x, home.Z, 3) end
local IN, OUT = at(12), at(38)
local function quiet() king.Speed, king.NextAttack, king.Brain.Next = 0, 1e12, 1e12; king.Pos = home end
-- moves = { { giây, chỗ } }: chỗ máy chủ thấy người đó đứng theo thời gian
local function try(m, ping, moves, shape)
	D[m.player].ping = ping; quiet(); m.goto(moves[1][2]); E.run(0.6); m.hum().Health = m.hum().MaxHealth; E.run(0.2); m.hum().Health = m.hum().MaxHealth
	local t0, i, hits, last = E.now, 1, 0, m.hum().Health
	m.hum().MaxHealth = 1e7; m.hum().Health = 1e7; last = 1e7; shape.Pos, shape.At = home, 1; E.asServer(BS.pending, king, shape, { Damage = 1 })
	while E.now - t0 < 2 + (shape.Last or 0) do quiet(); while moves[i + 1] and E.now - t0 >= moves[i + 1][1] do i += 1 end; m.goto(moves[i][2]); E.step(); local h = m.hum() and m.hum().Health or last; if h < last - 0.5 then hits += 1 end; last = h end
	return hits
end
local function circle() return { Kind = "circle", Radius = 20 } end
for _, m in { a, b } do for _, ping in { 0, 0.12, 0.25, 0.6 } do
	check(try(m, ping, { { 0, IN } }, circle()) == 1, `đứng yên trong vòng, ping {ping}: trúng một lần`)
	check(try(m, ping, { { 0, OUT } }, circle()) == 0, `đứng ngoài, ping {ping}: không trúng`)
end end
-- ping 0,25: người chơi thấy vòng nổ lúc máy chủ đã qua 1 giây; chấm lúc 1,25
check(try(b, 0.25, { { 0, OUT }, { 1.12, IN } }, circle()) == 1, "chạy vào trước lúc thấy nổ: trúng")
check(try(b, 0.25, { { 0, IN }, { 1.12, OUT } }, circle()) == 0, "chạy ra kịp trước lúc thấy nổ: thoát")
check(try(b, 0, { { 0, OUT }, { 1.2, IN } }, circle()) == 0, "vào sau khi nổ xong: không trúng")
-- chiêu rộng: vành, cả sân, quạt, dải, vũng cháy, sóng
local V0, X = home, V3.new(1, 0, 0)
for _, ping in { 0, 0.25 } do for name, make in {
	ring = function() return { Kind = "ring", Inner = 6, Radius = 40 } end, arena = function() return { Kind = "arena", Radius = 46, Safe = { V0 + V3.new(-30, 0, 0) }, SafeRadius = 8 } end,
	cone = function() return { Kind = "cone", Radius = 46, Dir = X, Angle = 0.4 } end, line = function() return { Kind = "line", Length = 46, Width = 8, Dir = X } end, wave = function() return { Kind = "wave", Radius = 44, Speed = 24, Last = 44 / 24 } end,
} do check(try(b, ping, { { 0, IN } }, make()) == 1, `{name} ping {ping}: đứng trong là trúng`) end
	local n = try(b, ping, { { 0, IN } }, { Kind = "circle", Radius = 20, Last = 2, Every = 0.5 }); check(n >= 4 and n <= 5, `vũng cháy 2 giây ping {ping}: {n} nhịp`) end
E.run(1); check(#BS.Hazards == 0, "gỡ hết đòn đã xong: " .. #BS.Hazards)
-- máy người chơi: hiện số máu mất, chớp đỏ
D[a.player].ping = 0; local function labels() local n = 0; for _, x in E.workspace:GetDescendants() do if D[x].class == "TextLabel" and tostring(D[x].props.Text):match("^%-%d") then n += 1 end end; return n end
quiet(); a.goto(IN); E.run(1); a.hum().Health = a.hum().MaxHealth; E.asServer(BS.pending, king, { Kind = "circle", Pos = home, Radius = 20, At = 0.3 }, { Damage = 1 }); local most = 0; for _ = 1, 30 do a.goto(IN); E.step(); most = math.max(most, labels()) end
if most == 0 then local g = a.player:FindFirstChildOfClass("PlayerGui"); for _, x in g:GetDescendants() do if D[x].class == "TextLabel" and tostring(D[x].props.Text):match("^%-%d") then most += 1 end end end
check(most > 0, "hiện số máu mất trên người"); check(E.game:GetService("Lighting"):FindFirstChild("PainFlash") ~= nil, "màn hình chớp đỏ")
T.done()
