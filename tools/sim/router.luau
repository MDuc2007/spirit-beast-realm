-- Kiểm tra tìm đường của mũi tên dẫn đường: từ thị trấn, trại, chợ tới mọi nơi trong vùng; không chạm biển, ít lội nước, không vòng quá xa
local T = require("./common"); local E = T.E; local check = T.check
E.load(require("@lune/process").env.RBXL or "../../build/SpiritBeastRealm.rbxl")
local WM, Z = T.mod("ReplicatedStorage.Shared.WorldMap"), T.cfg("Zones"); local R = T.mod("StarterPlayer.StarterPlayerScripts.Client.Controllers.Router")
local V3 = E.base.Vector3
local out, worst, clock, trips, tight = {}, 0, 0, 0, 0
local function trip(name, a, b)
	local from, to = V3.new(a.X, 0, a.Y), V3.new(b.X, 0, b.Y); local t = os.clock(); local path
	E.asServer(function() path = R.find(from, to) end); local n = 0; while not path and n < 2000 do E.run(1 / 30); n += 1 end
	t = os.clock() - t; clock += t; trips += 1; worst = math.max(worst, t)
	if not check(path ~= nil, name .. ": có kết quả") then return end
	local len, sea, wet, at = 0, 0, 0, from; local line = { name, from.X, from.Z }
	for _, p in path do local v = p - at; for d = 0, v.Magnitude, 6 do local q = at + v * (d / math.max(1, v.Magnitude)); if not WM.dockAt(q.X, q.Z) then if WM.inland(q.X, q.Z) < 0 then sea += 1 end; local r = WM.waterAt(q.X, q.Z); if r and r.Kind == "water" then wet += 1 end end end; len += v.Magnitude; at = p; table.insert(line, p.X); table.insert(line, p.Z) end
	local direct = (to - from).Magnitude; tight = math.max(tight, len / math.max(60, direct))
	check(sea == 0, `{name}: lấn hồ, núi {sea} điểm`); check(wet <= 9, `{name}: lội nước {wet} điểm`); check(len < direct * 1.6 + 80, `{name}: vòng xa {math.floor(len)}/{math.floor(direct)}`); check((at - to).Magnitude < 1, name .. ": tới đúng đích")
	table.insert(out, table.concat(line, " "))
end
for _, z in Z.List do
	trip(z.Id .. " trại→boss", z.Camp, z.Arena); trip(z.Id .. " trại→chợ", z.Camp, z.Market); trip(z.Id .. " chợ→boss", z.Market, z.Arena); trip(z.Id .. " trại→phụ bản", z.Camp, WM.dungeonGate(z)); trip(z.Id .. " giữa→trại", z.Center, z.Camp)
	if WM.DockOf[z.Id] then local d = WM.DockOf[z.Id]; trip(z.Id .. " boss→bến", z.Arena, d.A - d.Dir * 14) end
end
-- cặp điểm ngẫu nhiên trong cùng một vùng
local rng, turns, naive = E.base.Random.new(7), 0, 0
for _, z in Z.List do local got = 0; for _ = 1, 400 do if got >= 12 then break end; local function spot() for _ = 1, 50 do local x, zz = z.Center.X + rng:NextNumber(-260, 260), z.Center.Y + rng:NextNumber(-260, 260); local r = WM.waterAt(x, zz); if WM.inland(x, zz) > 12 and WM.landAt(x, zz) == z.Id and not r and not WM.isRough(x, zz) then return E.base.Vector2.new(x, zz) end end; return nil end
	local a, b = spot(), spot(); if a and b and (a - b).Magnitude > 150 then got += 1; local ok = false; E.asServer(function() ok = R.clear(V3.new(a.X, 0, a.Y), V3.new(b.X, 0, b.Y)) end); if not ok then naive += 1 end; trip(z.Id .. " ngẫu nhiên " .. got, a, b) end end end
print(naive .. " chuyến có vật cản trên đường thẳng")
require("@lune/fs").writeFile((require("@lune/process").env.RES or "res") .. "/router_paths.txt", table.concat(out, "\n"))
print(string.format("%d chuyến, trung bình %.0f ms, lâu nhất %.0f ms, tỉ lệ vòng lớn nhất %.2f", trips, clock / trips * 1000, worst * 1000, tight))
T.done(); require("@lune/process").exit(0)
