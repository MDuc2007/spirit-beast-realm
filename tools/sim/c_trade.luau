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
check(T.count(M.Windows) >= 14, "đăng ký cửa sổ: " .. T.count(M.Windows))
set(a, "Coins", 1e7); set(a, "Gems", 9000); set(a, "Level", 60); set(a, "StatPoints", 90); E.run(0.5)
local home = a.root().Position; T.market(a, "meadow"); for i = 1, 5 do a.call("Hatch", "meadow", 3); E.run(0.2) end
a.call("Summon", "gear", 10); a.call("Summon", "hero", 10); a.goto(home); a.call("WearBest"); a.call("EquipBestPets"); E.run(1)
errs("nạp đồ")
-- hai client: trao đổi qua giao diện
local b = U.client("Binh", { id = 778 }); errs("client 2")
local MB = b.mod("UI.Manager"); set(b, "Level", 20); set(b, "Coins", 1e5); E.run(0.3); local spot = b.root().Position; T.market(b, "meadow"); b.call("Hatch", "meadow", 3); b.goto(spot); E.run(0.5)
a.call("TradeRequest", b.player.UserId); E.run(0.5)
local yes; for _, x in U.buttons(MB.Top) do if U.label(x):find("Accept") then yes = x end end; check(yes ~= nil, "hiện lời mời"); if yes then U.click(yes) end; E.run(1)
check(M.Current == M.Windows.Trade and MB.Current == MB.Windows.Trade, "cả hai mở cửa sổ trao đổi")
local function press(who, text) local m = who == a and M or MB; for _, x in U.buttons(m.Windows.Trade.Root) do if U.label(x):find(text, 1, true) then U.click(x); E.run(0.4); return true end end; return false end
local bp = next(T.data(b).Pets); b.call("TradeToggle", "Pets", bp); E.run(0.3)
check(press(a, "Ready"), "nút sẵn sàng A"); check(press(b, "Ready"), "nút sẵn sàng B"); E.run(3.5)
check(press(a, "CONFIRM"), "xác nhận A"); check(press(b, "CONFIRM"), "xác nhận B"); E.run(1)
check(T.data(a).Pets[bp] ~= nil, "đổi pet qua giao diện"); check(M.Current == nil and MB.Current == nil, "tự đóng cửa sổ"); errs("trao đổi UI")
-- chế độ qua giao diện, gục, vào lại
E.asClient(a.player, function() M.open("Modes") end); E.run(1); check(#U.buttons(M.Windows.Modes.Root) > 5, "nút chế độ"); a.call("ModeCreate", "boss", "meadow", 1); a.call("ModeStart"); E.run(6); errs("chế độ UI"); a.hum().Health = 0; E.run(8)
E.leave(b.player); E.leave(a.player); E.run(3); errs("rời game"); T.done()
