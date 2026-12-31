-- Kiểm tra riêng cho giao diện mới: HUD theo nhân vật, sự kiện, PvP, giảm giá, biểu tượng, không còn chuyển sinh.
local T = require("./common")
local U = require("./uitools")
local E = T.E
T.boot({})
local D, check = E.D, T.check
local a = U.client("An", { id = 777 })
local M = a.mod("UI.Manager")
local set = function(path, v) E.asServer(T.svc("DataService").set, a.player, path, v) end
local function client(f) E.asClient(a.player, f) end
local function find(root, name) for _, x in root:GetDescendants() do if D[x].name == name then return x end end; return nil end
local function text(root) local out = {}; for _, x in root:GetDescendants() do if (D[x].class == "TextLabel" or D[x].class == "TextButton") and U.visible(x) then table.insert(out, D[x].props.Text or "") end end; return table.concat(out, "|") end
E.run(6)
local main = find(M.Hud, "Main")
local n = 0; for _, x in D[main].children do if D[x].class == "TextButton" then n += 1 end end
check(n == 5, "cột chính có 5 nút: " .. n)
-- thanh chiêu theo nhân vật và cấp
set("Level", 1); E.run(0.5); check(text(find(M.Hud, "Skill1")):find("Lv.2") ~= nil and text(find(M.Hud, "Skill4")):find("Lv.10") ~= nil, "ô khoá ghi cấp: " .. text(find(M.Hud, "Skill1")))
set("Level", 60); E.run(0.5)
local Skills, Heroes, Icons = T.cfg("Skills"), T.cfg("Heroes"), T.mod("ReplicatedStorage.Shared.Models.IconModels")
local missing = {}
for _, h in Heroes.List do for _, s in Skills.forHero(h.Id) do if not Icons.Icons[s.Pattern] then missing[s.Pattern] = true end end end
for _, e in T.cfg("Elements").List do if not Icons.Icons[e.Id] then missing[e.Id] = true end end
check(next(missing) == nil, "mọi kiểu chiêu và hệ có biểu tượng " .. (next(missing) or ""))
-- hộp tên hệ trong cửa sổ nhân vật
client(function() M.open("Heroes") end); E.run(1)
check(text(M.Windows.Heroes.Root):find("Neutral") ~= nil or text(M.Windows.Heroes.Root):find("Strong vs") ~= nil, "bảng nhân vật ghi hệ")
client(function() M.close() end); E.run(0.6)
-- sự kiện: hiện dòng, giảm giá, tắt khi hết
T.market(a, "desert"); T.cfg("Events").ById.market.Duration = 30; E.asServer(T.svc("EventService").run, "market"); E.run(1.5)
check(text(find(M.Hud, "Tracker")):find("Market Day") ~= nil, "HUD hiện sự kiện")
client(function() M.open("Shop", "item") end); E.run(1)
local F = T.mod("ReplicatedStorage.Shared.Formulas"); local cur, cost = F.itemCost(T.cfg("Items").ById.coin, 60, 1)
check(text(M.Windows.Shop.Root):find("-50%%") ~= nil and text(M.Windows.Shop.Root):find("💎 " .. cost) ~= nil, `giá ngày hội chợ {cur} {cost}`)
client(function() M.open("Events") end); E.run(1); check(text(M.Windows.Events.Root):find("HAPPENING NOW") ~= nil, "cửa sổ sự kiện")
E.run(45); check(text(find(M.Hud, "Tracker")):find("Market Day") == nil, "hết sự kiện thì dòng biến mất")
client(function() if M.Current then M.close() end end); E.run(0.6)
-- PvP
client(function() M.open("Menu") end); E.run(1); U.click(find(M.Windows.Menu.Root, "Pvp")); E.run(0.8)
check(a.player:GetAttribute("Pvp") == true and text(M.Windows.Menu.Root):find("PvP: ON") ~= nil, "bật PvP từ menu: " .. tostring(a.player:GetAttribute("Pvp")))
client(function() M.close() end); E.run(0.8); check(text(find(M.Hud, "Profile")):find("PVP") ~= nil, "huy hiệu PvP trên HUD")
-- số khung hình 3D đang có và số khối bên trong
local v, p = 0, 0; for _, x in a.gui():GetDescendants() do if D[x].class == "ViewportFrame" then v += 1 elseif E.isA(D[x].class, "BasePart") then p += 1 end end
print("khung 3D trong giao diện:", v, "khối:", p)
T.done()
