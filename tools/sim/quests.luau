-- Cốt truyện: vài nhiệm vụ đầu tự nối nhau, còn lại nhận từ NPC; xong là tự nhận thưởng. Săn quái lặp lại. Tỉ lệ quay thưởng.
local T = require("./common")
local E = T.E
T.boot({})
local check, DS, PS = T.check, T.svc("DataService"), T.svc("ProgressService")
local set = function(b, path, v) E.asServer(DS.set, b.player, path, v) end
local Q, Enemies, Items = T.cfg("Quests"), T.cfg("Enemies"), T.cfg("Items")
local a = T.bot("An"); set(a, "Coins", 1e9); set(a, "Level", 60); set(a, "Gems", 1e5); E.run(0.2)
for _, w in T.cfg("Weapons").List do if w.Quest then check(not w.Cost and Q.ByWeapon[w.Id] ~= nil, "nhiệm vụ cho " .. w.Id); check(select(2, a.call("BuyWeapon", w.Id)):find("^Reward for the quest") ~= nil, "không bán " .. w.Id) end end
local kill = function(id) E.asServer(function() PS.Event:Fire(a.player, "kill", id, 1) end) end
local function hatch() T.market(a, "meadow"); a.call("Hatch", "meadow", 3); E.run(0.3) end
check(a.call("ClaimQuest") == false, "không còn lệnh nhận thưởng bằng tay")
for i, q in Q.Main do check((i > Q.Starters) == (q.By ~= nil), "nhiệm vụ " .. i .. " có người giao đúng"); if q.Type == "kill" and q.By then check(Enemies.ById[q.Target].Zone == q.By, "NPC giao quái cùng vùng " .. i) end end
for i, q in Q.Main do
	if not check(T.data(a).Quest.Index == i, `đang ở nhiệm vụ {i}: {T.data(a).Quest.Index}`) then break end
	local target = if q.Type == "kill" then q.Target else nil
	if q.Type == "killzone" then for _, e in Enemies.List do if e.Zone == q.Target then target = e.Id; break end end end
	if q.By then
		-- chưa nhận thì đánh quái không tính; đứng xa, sai NPC thì không nhận được
		if target then kill(target); E.run(0.1); check(T.data(a).Quest.Index == i and T.data(a).Quest.Progress == 0 and not Q.taken(T.data(a)), "chưa nhận thì không tính " .. i) end
		a.goto(T.WM.ground(0, 0, 3)); E.run(0.2); local ok, why = a.call("TakeQuest", q.By); check(ok == false and tostring(why):find("^Talk to") ~= nil, "đứng xa không nhận được " .. i)
		local wrong = if q.By == "meadow" then "forest" else "meadow"; T.npc(a, wrong); check(a.call("TakeQuest", wrong) == false, "NPC khác không giao " .. i)
		T.npc(a, q.By); ok, why = a.call("TakeQuest", q.By); check(ok, `nhận {i}: {why}`); E.run(0.2)
		if T.data(a).Quest.Index == i then check(Q.taken(T.data(a)) and a.call("TakeQuest", q.By) == false, "không nhận hai lần " .. i) end
	else
		check(Q.taken(T.data(a)), "nhiệm vụ khởi đầu không cần nhận " .. i)
	end
	local g, stones, n = T.data(a).Gems, T.data(a).Items.core or 0, a.events.QuestDone or 0
	if T.data(a).Quest.Index ~= i then g = 0; n -= 1; stones = 0 end -- loại tích luỹ: nhận là xong ngay
	if target then for _ = 1, q.Count do kill(target) end
	elseif q.Type == "hatch" then for _ = 1, 8 do if T.data(a).Quest.Index ~= i then break end; set(a, "Gems", 1e5); g = 1e5; hatch() end
	elseif q.Type == "talk" then T.npc(a, q.Target); a.call("TakeQuest", q.Target)
	elseif q.Type == "craft" then T.market(a, "meadow"); set(a, "Items", { ore_meadow = 500, gem_meadow = 50, oakwood = 200, roughstone = 200 }); local ok, why = a.call("Craft", "gear", "Head", "plain"); check(ok, "chế đồ: " .. tostring(why))
	elseif q.Type == "weapon" then T.market(a, "meadow"); a.call("BuyWeapon", "iron")
	elseif q.Type == "fuse" then
		for _ = 1, 40 do local by = {}; for u, p in T.data(a).Pets do if p.Tier == 0 then by[p.Id] = by[p.Id] or {}; table.insert(by[p.Id], u) end end
			local done; for _, l in by do if #l >= 4 then local ok, w = a.call("FusePet", l[1]); if ok then done = true; break end; print("fuse", w) end end; if done then break end; hatch() end
	elseif q.Type == "level" and T.data(a).Level < q.Count then set(a, "Level", q.Count); E.asServer(function() PS.Event:Fire(a.player, "level", nil, q.Count) end) end
	E.run(0.2)
	check(T.data(a).Quest.Index == i + 1, `xong {i} {q.Name} là tự sang nhiệm vụ sau: {T.data(a).Quest.Index}/{T.data(a).Quest.Progress}`)
	check(T.data(a).Gems >= g + q.Reward.Gems, "tự nhận kim cương " .. i); check((a.events.QuestDone or 0) > n and a.last.QuestDone[1] >= i, "client được báo " .. i)
	if q.Reward.Weapon then check(T.data(a).Weapons[q.Reward.Weapon], "nhận vũ khí " .. q.Reward.Weapon) end
	if q.Reward.Items and q.Reward.Items.core then check((T.data(a).Items.core or 0) >= stones + q.Reward.Items.core, "nhận vật phẩm " .. i) end
end
print("nhiệm vụ cuối:", T.data(a).Quest.Index, #Q.Main); check(a.call("TakeQuest", "crystal") == false, "hết chuỗi không nhận thêm"); T.synced(a, "quest")
-- săn quái: nhận từ NPC, đổi được, xong tự nhận, làm lại được
local F = T.mod("ReplicatedStorage.Shared.Formulas"); a.goto(T.WM.ground(0, 0, 3)); E.run(0.2)
check(a.call("TakeHunt", "meadow", "slime") == false, "xa NPC không nhận săn"); T.npc(a, "meadow"); check(a.call("TakeHunt", "meadow", "wolf") == false, "không săn quái vùng khác")
check(a.call("TakeHunt", "meadow", "slime"), "nhận săn"); check(a.call("TakeHunt", "meadow", "slime") == false, "không nhận trùng"); check(a.call("TakeHunt", "meadow", "bee") and T.data(a).Bounty.Target == "bee", "đổi loại săn")
for round = 1, 2 do local n, st = T.data(a).Counters.Bounties, T.data(a).Items.stone or 0; if round == 2 then check(a.call("TakeHunt", "meadow", "bee"), "nhận lại lần hai") end; for _ = 1, Q.HuntCount do kill("bee") end; E.run(0.2); check(T.data(a).Bounty.Target == nil and T.data(a).Counters.Bounties == n + 1 and T.data(a).Items.stone == st + Q.BountyStones, "săn xong tự nhận " .. round) end
-- nhiệm vụ boss: đủ cấp mới nhận, hạ một lần là xong, thưởng nhiều hơn săn, làm lại được; sau phần hướng dẫn chỉ còn đánh quái và boss
for i, q in Q.Main do if i > Q.Starters then check(q.Type == "kill" or q.Type == "killzone", "nhiệm vụ " .. i .. " là đánh quái hoặc boss: " .. q.Type) end end
for _, def in Enemies.List do if def.Boss and Q.Givers[def.Zone] then local r, m = F.bountyReward(def, 1), F.bountyReward(Enemies.ByZone[def.Zone][1], Q.HuntCount); check(r.Xp > m.Xp and r.Coins > m.Coins and r.Gems > m.Gems and Q.huntCount(def) == 1, "thưởng boss " .. def.Id) end end
set(a, "Level", 12); check(a.call("TakeHunt", "meadow", "slimeking") == false, "thiếu cấp không nhận boss"); set(a, "Level", 13)
for round = 1, 2 do local n, g, c = T.data(a).Counters.Bounties, T.data(a).Gems, T.data(a).Items.core or 0; local ok, why = a.call("TakeHunt", "meadow", "slimeking"); check(ok, "nhận boss: " .. tostring(why)); check(T.data(a).Bounty.Count == 1, "một lần"); kill("slimeking"); E.run(0.2); check(T.data(a).Bounty.Target == nil and T.data(a).Counters.Bounties == n + 1 and T.data(a).Gems >= g + Q.Boss.Gems and T.data(a).Items.core == c + Q.Boss.Cores, "xong boss lần " .. round) end
set(a, "Level", 70)
local low = T.bot("Binh"); T.npc(low, "forest"); check(low.call("TakeHunt", "forest", "wolf") == false, "chưa đủ cấp không săn vùng cao"); check(low.call("TakeQuest", "meadow") == false, "nhiệm vụ khởi đầu không cần nhận")
-- dữ liệu bản cũ: đã đủ tiến độ mà chưa bấm nhận thì vào game là được trao
local QS = T.svc("QuestService"); set(low, "Quest", { Index = 3, Progress = 8 }); E.asServer(QS.sync, low.player); E.run(0.2); check(T.data(low).Quest.Index == 4 and T.data(low).Quest.Progress == 0, "trao bù nhiệm vụ đã xong: " .. T.data(low).Quest.Index)
set(low, "Quest", { Index = 7, Progress = 6 }); check(Q.taken(T.data(low)), "đang làm dở từ bản cũ thì không phải nhận lại"); T.synced(low, "bản cũ")
-- gacha: 200k lượt mỗi banner
local G, cfg = T.svc("GachaService"), T.cfg("Gacha")
for _, id in cfg.Order do
	local b, pity, rng, n, cnt = cfg[id], {}, E.base.Random and E.base.Random.new(7) or nil, 200000, {}
	pity = { Hard = 0, Soft = 0 }
	local gap, maxGap, soft, maxSoft = 0, 0, 0, 0
	for _ = 1, n do
		local r = G.roll(b, pity, rng or { NextNumber = function(_, x, y) return if x then x + math.random() * (y - x) else math.random() end })
		cnt[r] = (cnt[r] or 0) + 1; gap += 1; soft += 1
		if r == "Legendary" or r == "Mythic" then maxGap = math.max(maxGap, gap); gap = 0; soft = 0 elseif r == "Epic" then maxSoft = math.max(maxSoft, soft); soft = 0 end
	end
	local line = id .. ": "; for _, x in b.Rates do line ..= `{x[1]} {math.floor((cnt[x[1]] or 0) / n * 1e4 + 0.5) / 100}% (công bố {x[2]}%)  ` end
	print(line, "| khoảng cách dài nhất tới Huyền thoại", maxGap, "Sử thi", maxSoft); check(maxGap <= b.HardPity.Every, "bảo hiểm cứng " .. id); check(maxSoft <= b.SoftPity.Every, "bảo hiểm mềm " .. id)
end
T.done()
