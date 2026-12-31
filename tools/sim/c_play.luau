local T = require("./common")
local U = require("./uitools")
local E = T.E
local process = require("@lune/process")
T.boot({ deferred = process.args[1] == "deferred" })
local DS, check = T.svc("DataService"), T.check
local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
local a = U.client("An", { id = 777 })
local function errs(label) if #E.errors + #E.warns > 0 then print(`-- sau {label}: {#E.errors} lỗi {#E.warns} cảnh báo`) end end
errs("khởi động"); local M = a.mod("UI.Manager")
check(T.count(M.Windows) >= 16, "đăng ký cửa sổ: " .. T.count(M.Windows))
set(a, "Coins", 1e7); set(a, "Gems", 9000); set(a, "Level", 60); set(a, "StatPoints", 90); E.run(0.5)
local home = a.root().Position; T.market(a, "meadow"); for i = 1, 5 do a.call("Hatch", "meadow", 3); E.run(0.2) end
a.call("Summon", "gear", 10); a.call("Summon", "hero", 10); a.goto(home); a.call("WearBest"); a.call("EquipBestPets"); E.run(1)
errs("nạp đồ")
-- phím & chuột, tự động đánh
a.call("ModeLeave"); if a.afk then a.call("AfkToggle") end; E.run(2)
local UIS = E.game:GetService("UserInputService")
local En = E.Enum
a.goto(T.WM.ground(T.cfg("Zones").ById.forest.Center.X, T.cfg("Zones").ById.forest.Center.Y, 4)); E.run(1)
for _, k in { "Z", "X", "C", "V", "H", "LeftShift", "T", "E" } do E.fire(E.D[UIS].signals.InputBegan, nil, { KeyCode = En.KeyCode[k], UserInputType = En.UserInputType.Keyboard }, false); E.run(0.3); E.fire(E.D[UIS].signals.InputEnded, nil, { KeyCode = En.KeyCode[k], UserInputType = En.UserInputType.Keyboard }, false) end
E.fire(E.D[UIS].signals.InputBegan, nil, { KeyCode = En.KeyCode.Unknown, UserInputType = En.UserInputType.MouseButton1 }, false); E.run(3); E.fire(E.D[UIS].signals.InputEnded, nil, { KeyCode = En.KeyCode.Unknown, UserInputType = En.UserInputType.MouseButton1 }, false)
errs("phím"); local C = a.mod("Controllers.Combat"); set(a, 'Weapon', 'katana'); set(a, 'Level', 24); set(a, 'Stats', { Power = 43, Vitality = 29, Agility = 0, Luck = 0 }); -- cộng điểm như người chơi cùng cấp, không thì số quái hạ được chỉ do may rủi
 set(a, 'Quest', { Index = 9, Progress = 0, Dropped = true }); -- đã qua hướng dẫn, đứng sẵn ở đảo hợp cấp: đo lúc đánh, không đo lúc đi bộ
 E.asServer(T.svc('ProgressService').refresh, a.player); E.run(0.3); E.asClient(a.player, function() C.setAuto(true) end)
for _, e in a.mod('UI.Bosses').List do E.game:GetService('ReplicatedStorage'):SetAttribute('Boss_' .. e.Def.Id, E.now + 1e6) end -- đếm quái thường nên cho boss vắng: có boss thì AUTO đi đánh boss trước
local hp0 = a.hum().Health; local k0 = T.data(a).Counters.Kills; for _ = 1, 160 do E.run(0.5); if a.hum() then a.hum().Health = a.hum().MaxHealth end end; -- giữ máu đầy: đồ quay ngẫu nhiên, có lượt quá yếu nên chết giữa chừng
 print("tự đánh 80s hạ", T.data(a).Counters.Kills - k0); check(T.data(a).Counters.Kills - k0 > 8, "tự đánh hoạt động"); E.asClient(a.player, function() C.setAuto(false) end)
errs("tự đánh")
-- mọi vùng: hiệu ứng môi trường + quái đều dựng được model
for _, z in T.cfg("Zones").List do a.goto(T.WM.ground(z.Center.X, z.Center.Y, 4)); a.hum().Health = 1e9; E.run(1.5) end
local ER = a.mod("Controllers.EnemyRenderer"); print("quái đang vẽ", T.count(ER.List)); errs("đi các vùng")

T.done()
