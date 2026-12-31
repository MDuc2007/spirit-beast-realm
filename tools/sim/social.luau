local T = require("./common")
local E = T.E
T.boot({})
local DS, check, Social = T.svc("DataService"), T.check, T.cfg("Social")
local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
while Social.isWeekend(E.epoch + E.now) do E.epoch += 86400 end
local a = T.bot("An", { id = 501 })
E.run(5)
check(T.data(a).Coins == 300, "vàng khởi đầu")
check(a.call("Hatch", "meadow", 1) == false, "ở thị trấn không ấp được"); T.market(a, "meadow"); check(a.call("Hatch", "meadow", 1), "trứng đầu tiên mua được bằng tiền khởi đầu")
check(workspace == nil and E.workspace:GetAttribute("Guide_weapon_meadow") ~= nil and E.workspace:GetAttribute("Guide_npc_meadow") ~= nil and E.workspace:GetAttribute("Guide_market_crystal") ~= nil and E.workspace:GetAttribute("Guide_egg_meadow") ~= nil, "toạ độ dẫn đường")
-- mã quà
local g = T.data(a).Gems
check(a.call("RedeemCode", "sai") == false, "mã sai"); E.run(1.1)
check(a.call("RedeemCode", " spi rit "), "mã đúng, bỏ khoảng trắng"); E.run(1.1)
check(T.data(a).Gems == g + 100, "cộng kim cương"); check(a.call("RedeemCode", "SPIRIT") == false, "không dùng lại"); E.run(1.1)
for _, x in { {}, 5, string.rep("a", 1e5), "__index" } do check(a.call("RedeemCode", x) == false, "mã rác"); E.run(1.1) end
-- quà online
check(a.call("ClaimPlaytime") == false, "chưa đủ giờ"); E.run(305); check(a.call("ClaimPlaytime"), "quà 5 phút"); check(a.call("ClaimPlaytime") == false, "chỉ 1 mốc")
-- bạn bè
local b = T.bot("Binh", { id = 502, friends = { [501] = true }, joinData = { ReferredByPlayerId = 501 } })
E.run(1)
check(a.player:GetAttribute("Friends") == 1 and b.player:GetAttribute("Friends") == 1, "liên kết bạn bè")
check(T.data(b).Referred == true and T.data(a).Invites == 1, "thưởng mời bạn"); check(T.data(b).Items.heroticket == 2, "vé mời")
local PS = T.svc("ProgressService")
local m = PS.socialMult(a.player); check(math.abs(m - 1.1) < 1e-9, "hệ số bạn bè " .. m)
while not Social.isWeekend(E.epoch + E.now) do E.epoch += 86400 end
check(math.abs(PS.socialMult(a.player) - 2.2) < 1e-9, "cuối tuần x2")
E.leave(b.player); E.run(1); check(a.player:GetAttribute("Friends") == 0, "bạn rời đi")
print(table.concat(E.funnel, " ")); T.synced(a, "cuối"); T.done()
