-- Lệnh admin: chỉ người có tên trong danh sách dùng được; tặng, chỉnh cấp, buff, hồi máu, sự kiện
local T = require("./common"); local U = require("./uitools"); local E = T.E; local D = E.D
T.boot({ deferred = require("@lune/process").args[1] == "deferred" })
local check, A, DS, PS = T.check, T.svc("AdminService"), T.svc("DataService"), T.svc("ProgressService"); local Game = T.cfg("Game")
local a, b = U.client("IamRonaldo67gg", { id = 981 }), T.bot("Binh", { id = 982 }); T.bot("Bill", { id = 983 }); local old = T.bot("chinh20", { id = 984 })
local G = D[E.game].props; G.CreatorType, G.CreatorId = E.Enum.CreatorType.User, 982 -- Binh là chủ game nhưng không có tên trong danh sách
local function run(who, text) local out; E.asServer(function() out = A.run(who.player, text) end); E.run(0.3); return out end
local function d(who) return T.data(who) end
-- không phải admin
local g0, l0 = d(b).Gems, d(b).Level; for _, t in { "/gem 500", "/gem IamRonaldo67gg 500", "/level 50", "/buff", "/admin" } do check(run(b, t) == nil, "người thường không dùng được " .. t) end
check(d(b).Gems == g0 and d(b).Level == l0, "người thường: không đổi gì")
-- tặng
local g = d(a).Gems; check(run(a, "/gem 500") ~= nil and d(a).Gems == g + 500, "tự tặng gem"); run(a, "/gem Binh 70"); check(d(b).Gems == g0 + 70, "tặng gem theo tên"); run(a, "/gem bin 30"); check(d(b).Gems == g0 + 100, "tên viết tắt")
local before = d(b).Gems; local r = run(a, "/gem bi 5"); check(d(b).Gems == before and r:find("matches 2"), "trùng hai người thì hỏi lại: " .. tostring(r)); r = run(a, "/gem nobody 5"); check(r:find("No player"), "không có người: " .. tostring(r))
local c = d(b).Coins; run(a, "/gold all 1000"); check(d(b).Coins == c + 1000, "tặng vàng cả server"); check(d(a).Coins >= 1000, "gồm cả mình")
g = d(a).Gems; for _, t in { "/gem", "/gem -5", "/gem abc", "/gem nan", "/gem inf", "/gem 0", "/gem a b c 5" } do run(a, t) end; check(d(a).Gems == g, "số sai thì không tặng: " .. d(a).Gems - g)
run(a, "/gem 9e99"); check(d(a).Gems <= g + 1e9, "có trần"); check(run(a, "xin chào") == nil and run(a, "") == nil, "chữ thường không phải lệnh")
-- cấp
run(a, "/level 50"); check(d(a).Level == 50 and d(a).StatPoints == 49 * Game.PointsPerLevel, "lên cấp 50, đủ điểm: " .. d(a).StatPoints); check(a.hum().MaxHealth > 100, "máu tăng theo")
run(a, "/level 9999"); check(d(a).Level == Game.MaxLevel, "không quá cấp tối đa"); E.asServer(function() DS.set(a.player, { "Weapons", "katana" }, true); DS.set(a.player, "Weapon", "katana") end); run(a, "/lv 3"); check(d(a).Level == 3 and d(a).StatPoints == 2 * Game.PointsPerLevel, "hạ cấp, trả điểm"); check(T.cfg("Weapons").ById[d(a).Weapon].Level <= 3, "bỏ vũ khí quá cấp: " .. d(a).Weapon)
local x = d(b).Xp + d(b).Level * 1e6; run(a, "/xp Binh 5000"); check(d(b).Xp + d(b).Level * 1e6 > x, "cho kinh nghiệm")
-- buff, hồi máu, vật phẩm
local F = T.mod("ReplicatedStorage.Shared.Formulas"); run(a, "/buff Binh 30"); for _, id in { "coin", "xp", "damage", "luck" } do check(F.boostActive(d(b), id, E.base.os.time() + 29 * 60) and not F.boostActive(d(b), id, E.base.os.time() + 32 * 60), "buff " .. id) end; run(a, "/buff"); check(F.boostActive(d(a), "damage", E.base.os.time() + 60), "buff cho mình")
b.hum().Health = 5; run(a, "/heal Binh"); check(b.hum().Health > 5, "hồi máu"); local n = d(b).Items.heroticket or 0; run(a, "/item Binh heroticket 3"); check(d(b).Items.heroticket == n + 3, "tặng vật phẩm"); run(a, "/item luck"); check((d(a).Items.luck or 0) >= 1, "vật phẩm không ghi số"); check(run(a, "/item Binh gibberish 3"):find("No item"), "mã sai")
check(run(a, "/event goldenhour"):find("Started"), "gọi sự kiện"); check(run(a, "/event goldenhour"):find("still running"), "đang có sự kiện"); check(run(a, "/event"):find("goldenhour"), "liệt kê sự kiện"); check(run(a, "/admin") ~= nil, "bảng lệnh")
-- lệnh thật trong khung chat
local TCS = E.game:GetService("TextChatService"); local cmd = TCS:FindFirstChild("Admin_gem"); check(cmd ~= nil and cmd.PrimaryAlias == "/gem", "có lệnh trong TextChatService")
g = d(a).Gems; E.fire(D[cmd].signals.Triggered, nil, { UserId = 981 }, "/gem 7"); E.run(0.3); check(d(a).Gems == g + 7, "gõ trong chat"); E.fire(D[cmd].signals.Triggered, nil, { UserId = 982 }, "/gem 7"); E.run(0.3)
D[b.player].props.DisplayName = "iamronaldo67gg"; check(run(b, "/gem 1") == nil, "đặt tên hiển thị giống admin cũng không dùng được")
local og = d(old).Gems; for _, t in { "/gem 500", "/admin", "/level 50" } do check(run(old, t) == nil, "chinh20 không còn quyền: " .. t) end; E.fire(D[cmd].signals.Triggered, nil, { UserId = 984 }, "/gem 7"); E.run(0.3); check(d(old).Gems == og, "chinh20 gõ trong chat cũng không được")
-- người không có quyền gõ lệnh thì được báo rõ tên đăng nhập
local Net = T.svc and T.mod("ReplicatedStorage.Shared.Net"); local raw, said = Net.notify, nil; Net.notify = function(p, text, ...) said = { p, text }; return raw(p, text, ...) end; E.fire(D[cmd].signals.Triggered, nil, { UserId = 984 }, "/gem 7"); E.run(0.3); check(said and said[1] == old.player and said[2]:find("@chinh20"), "báo không có quyền"); Net.notify = raw
T.done()
