local T = require("./common")
local E = T.E
T.boot({})
local DS, check, ES = T.svc("DataService"), T.check, T.svc("EnemyService")
local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
local V3 = E.base.Vector3
local a, b, c = T.bot("An"), T.bot("Binh"), T.bot("Chi")
E.run(4)
local function buff(x, level, weapon) set(x, "Level", level); set(x, { "Stats", "Vitality" }, 2000); set(x, "Weapon", weapon); set(x, { "Stats", "Power" }, 300); E.asServer(T.svc("ProgressService").refresh, x.player) end
for _, x in { a, b, c } do buff(x, 330, "archonedge") end
E.run(0.5)
local function rooms() local n = 0; for _, ch in E.workspace:GetChildren() do if ch.Name:match("^Room_") then n += 1 end end; return n end
local function fight(list, seconds, stopFn)
	local t0 = E.now
	while E.now - t0 < seconds and not (stopFn and stopFn()) do
		for _, x in list do
			local root = x.root()
			if root and root.Position.X > 2000 and x.mode and x.mode.Goal then x.goto(x.mode.Goal + V3.new(0, 3, 0))
			elseif root and root.Position.X > 2000 then
				local best, bd
				for _, e in ES.List do if e.Group then local d = (e.Pos - root.Position).Magnitude; if not bd or d < bd then best, bd = e, d end end end
				if best then
					if bd > 8 then x.goto(best.Pos + V3.new(best.Radius + 2, 3, 0)) end
					x.send("Attack", best.Pos - x.root().Position)
					for s = 1, 4 do x.send("UseSkill", s, best.Pos - x.root().Position, (best.Pos - x.root().Position).Magnitude) end
				end
			end
		end
		E.run(0.25)
	end
	return E.now - t0
end
-- hầm ngục 2 người
check(a.call("ModeCreate", "dungeon", "meadow"), "mở phòng"); check(a.call("ModeCreate", "dungeon", "meadow") == false, "không mở 2 phòng")
local _, list = b.call("ModeList"); check(#list == 1 and list[1].Host == "An", "thấy phòng")
check(b.call("ModeJoin", list[1].Id), "Bình vào"); check(b.call("ModeStart") == false, "khách không bắt đầu được")
check(b.call("AfkToggle") == false, "không AFK trong phòng")
local g0, tk = T.data(b).Gems, T.count(T.data(b).Gear)
check(a.call("ModeStart"), "bắt đầu"); E.run(2)
check(a.root().Position.X > 2000 and b.root().Position.X > 2000, "đưa vào phòng"); check(rooms() == 1, "1 phòng")
check(a.call("Teleport", "hub") == false, "không dịch chuyển khi đang đấu")
check(c.call("ModeJoin", list[1].Id) == false, "không vào giữa trận")
local t = fight({ a, b }, 300, function() return a.mode == nil end)
print("hầm ngục:", t, "giây"); check(a.mode == nil, "kết thúc"); check(T.data(b).Gems > g0, "có thưởng kim cương"); check(T.count(T.data(b).Gear) >= tk + 2, "có trang bị")
E.run(2); check(a.root().Position.Magnitude < 300, "về thị trấn"); check(rooms() == 0, "dọn phòng")
local grouped = 0; for _, e in ES.List do if e.Group then grouped += 1 end end; check(grouped == 0, "dọn quái phòng")
-- boss 3 độ khó, cả 6 vùng
for zi, z in T.cfg("Zones").List do
	local d = (zi - 1) % 3 + 1
	E.run(0.3); check(a.call("ModeCreate", "boss", z.Id, d), "boss " .. z.Id); a.call("ModeStart"); E.run(4)
	local info = a.mode; local t = fight({ a }, 310, function() return a.mode == nil end); print("boss", info and info.Title, "xong sau", t); E.run(2)
	check(rooms() == 0, "dọn phòng boss " .. z.Id)
end
-- liên chiến
set(a, "Stats", { Power = 3000, Vitality = 4000, Agility = 0, Luck = 0 }); E.asServer(T.svc("ProgressService").refresh, a.player)
a.call("ModeCreate", "rush"); a.call("ModeStart"); E.run(4); local t2 = fight({ a }, 1500, function() a.hum().Health = a.hum().MaxHealth; return a.mode == nil end); print("liên chiến:", t2, "kỷ lục", T.data(a).BestRush); check(T.data(a).BestRush == 10, "đủ 10 boss"); E.run(2)
-- tháp: leo rồi tự rời
a.call("ModeCreate", "tower"); a.call("ModeStart"); E.run(4); fight({ a }, 90); print("tháp tầng", T.data(a).BestFloor, a.mode and a.mode.Stage); check(T.data(a).BestFloor > 5, "leo tháp"); a.call("ModeLeave"); E.run(8); check(a.mode == nil and rooms() == 0, "rời tháp"); check(a.root().Position.Magnitude < 300, "rời tháp về thị trấn")
-- gục trong phòng
buff(c, 5, "wood"); set(c, "Stats", { Power = 0, Vitality = 0, Agility = 0, Luck = 0 }); E.asServer(T.svc("ProgressService").refresh, c.player); E.run(0.3)
c.call("ModeCreate", "tower"); c.call("ModeStart"); E.run(5); c.hum().Health = 0; E.run(8); check(c.mode == nil, "gục = bị loại"); check(c.root() and c.root().Position.Magnitude < 300 and c.hum().Health > 0, "hồi sinh ở thị trấn"); check(rooms() == 0, "dọn phòng sau khi gục")
-- thoát game giữa trận + tự bắt đầu sau sảnh chờ
b.call("ModeCreate", "dungeon", "forest"); E.run(22); check(rooms() == 1, "tự bắt đầu"); E.leave(b.player); E.run(6); check(rooms() == 0, "thoát game dọn phòng")
-- chủ phòng rời sảnh
c.call("ModeCreate", "tower"); E.run(0.2); _, list = a.call("ModeList"); a.call("ModeJoin", list[1].Id); c.call("ModeLeave"); E.run(0.2); check(a.mode and a.mode.Host == a.player.UserId, "chuyển chủ phòng"); a.call("ModeLeave"); E.run(0.2); _, list = a.call("ModeList"); check(#list == 0, "xoá phòng trống")
T.synced(a, "modes"); T.done()
