--[[
	Từng chiêu của các trùm vùng (số liệu ở Config/BossSkills). Mỗi hàm chạy trong luồng riêng, xong thì trùm trở lại đánh thường.
	c = đồ nghề trong BossService (Cast): c:strike báo đòn và hẹn giờ trúng, c:move dời trùm, c:wait chờ, c:minion gọi tay sai, c:force kéo đẩy người chơi.
	Fx trong hình = cảnh client diễn khi đòn nổ (Controllers/BossFx).
]]
local V = Vector3.new
local PI2 = math.pi * 2
local flat = V(1, 0, 1)
local Kits: { [string]: { [string]: (any, any) -> () } } = { slimeking = {}, elder = {}, pharaoh = {}, icequeen = {}, dragon = {}, voidlord = {}, mirewitch = {}, shogun = {}, thunderroc = {}, archon = {} }

local function angleOf(dir: Vector3): number
	return math.atan2(dir.Z, dir.X)
end
local function dirOf(a: number): Vector3
	return V(math.cos(a), 0, math.sin(a))
end

-- Các vòng tròn rơi rải rác, vài vòng đầu nhắm vào chỗ từng người đang đứng
local function scatter(c, s, fx: string, still: any?): { any }
	local shapes, fighters, n = {}, c:fighters(), c:pick(s.Drops)
	for i = 1, n do
		local at
		if i % 3 == 1 and #fighters > 0 then
			at = c:clamp(fighters[(i // 3) % #fighters + 1].Pos, 46)
		else
			at = c:around(i * 2.4 + c:random(-0.4, 0.4), 44 * math.sqrt(c:random(0.03, 0.9)))
		end
		table.insert(shapes, { Kind = "circle", Pos = at, Radius = s.Radius, At = s.Warn + (i - 1) * s.Gap, Fx = fx })
	end
	return shapes
end

-- ===== King Slime =====
-- Nhảy lên người mục tiêu, chạm đất toả một vòng sóng phải nhảy qua
function Kits.slimeking.stomp(c, s)
	local leaps = c:pick(s.Leaps)
	for i = 1, leaps do
		local at, warn = c:clamp(c:aim()), if i == 1 then s.Warn else s.Warn * 0.82
		c:strike({ { Kind = "circle", Pos = at, Radius = s.Radius, At = warn, Fx = "splash" } }, { Damage = s.Damage }, { Kind = "leap", Time = warn, High = s.High })
		if i == leaps then
			c:strike({ { Kind = "wave", Pos = at, Radius = s.Wave.Radius, Speed = s.Wave.Speed, At = warn } }, { Damage = s.Wave.Damage })
		end
		c:move(at, warn - 0.35, 0.35)
		c:wait(warn + (if i == leaps then 0.9 else 0.25))
	end
end

function Kits.slimeking.jelly(c, s)
	local drops = scatter(c, s, "jelly")
	c:strike(drops, { Damage = s.Damage }, { Kind = "cast", Time = s.Warn })
	local puddles = {}
	for i, drop in drops do
		puddles[i] = { Kind = "circle", Pos = drop.Pos, Radius = drop.Radius, At = drop.At, Last = s.Puddle.Last, Still = true, Fx = "puddle" }
	end
	c:strike(puddles, { Damage = s.Puddle.Damage, Slow = 0.35, SlowTime = 0.7 })
	c:wait(s.Warn + #drops * s.Gap * 0.6)
end

-- Tách thành thạch con: không diệt kịp thì chúng nhập lại và trả máu cho vua
function Kits.slimeking.split(c, s)
	local boss, n = c.Enemy, c:pick(s.Count)
	c:show({ Pose = { Kind = "pound", Time = 1.3, Beats = { 0.7 } } })
	c:wait(0.7)
	for i = 1, n do
		c:minion("bossslimelet", c:clamp(boss.Pos + dirOf(i / n * PI2) * (boss.Radius + 8)), s.Hp, s.Time, { Rejoin = s.Heal })
	end
	c:wait(0.8)
end

-- Nhún tại chỗ, mỗi nhún một vòng sóng
function Kits.slimeking.bounce(c, s)
	c:centre()
	local at, waves, beats = c:clamp(c.Enemy.Pos), {}, {}
	for i = 1, s.Waves do
		beats[i] = s.Warn + (i - 1) * s.Gap
		waves[i] = { Kind = "wave", Pos = at, Radius = s.Radius * c.Scale, Speed = s.Speed, At = beats[i] }
	end
	c:strike(waves, { Damage = s.Damage }, { Kind = "pound", Time = beats[s.Waves] + 0.5, Beats = beats })
	c:wait(beats[s.Waves] + 1)
end

-- ===== Elder Treant =====
function Kits.elder.roots(c, s)
	local boss, n = c.Enemy, c:pick(s.Lines)
	local dir = c:toward()
	c:face(dir)
	for i = 1, c:pick(s.Volleys) do
		local a = angleOf(dir) + (i - 1) * PI2 / n / 2
		c:strike({ { Kind = "line", Pos = boss.Pos, Dir = dirOf(a), Length = s.Length * c.Scale, Width = s.Width, Count = n, At = s.Warn, Fx = "roots" } }, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn })
		c:wait(s.Warn + 0.15)
	end
	c:wait(0.4)
end

-- Cây con bơm máu cho cây già tới khi bị chặt
function Kits.elder.saplings(c, s)
	local n, turn = c:pick(s.Count), c:random(0, PI2)
	c:show({ Pose = { Kind = "cast", Time = 1.1 } })
	c:wait(0.9)
	for i = 1, n do
		c:minion("bosssapling", c:around(turn + i / n * PI2, s.Far), s.Hp, s.Time, { Heal = s.Heal })
	end
	c:wait(0.5)
end

-- Gai mọc vòng ngoài (chạy vào sát cây), rồi mọc ngay quanh thân (chạy ra)
function Kits.elder.thorns(c, s)
	local at = c.Enemy.Pos
	c:strike({ { Kind = "ring", Pos = at, Inner = s.Inner, Radius = s.Radius * c.Scale, At = s.Warn, Fx = "thorns" } }, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn })
	c:wait(s.Warn)
	c:strike({ { Kind = "circle", Pos = at, Radius = s.Inner + 3, At = s.Warn * 0.85, Fx = "thorns" } }, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn * 0.85 })
	c:wait(s.Warn * 0.85 + 0.4)
end

-- Rễ đuổi theo chân từng người: phải chạy liên tục
function Kits.elder.overgrowth(c, s)
	c:show({ Pose = { Kind = "channel", Time = s.Times * s.Gap + s.Warn } })
	for _ = 1, s.Times do
		local shapes = {}
		for i, info in c:fighters() do
			if i <= 6 then
				table.insert(shapes, { Kind = "circle", Pos = c:clamp(info.Pos, 46), Radius = s.Radius, At = s.Warn, Fx = "vine" })
			end
		end
		if #shapes > 0 then
			c:strike(shapes, { Damage = s.Damage, Slow = 0.3, SlowTime = 0.6 })
		end
		c:wait(s.Gap)
	end
	c:wait(s.Warn)
end

-- ===== Undying Pharaoh =====
function Kits.pharaoh.tomb(c, s)
	for _ = 1, c:pick(s.Times) do
		local shapes = {}
		for i, info in c:fighters() do
			if i <= 8 then
				table.insert(shapes, { Kind = "circle", Pos = c:clamp(info.Pos, 46), Radius = s.Radius, At = s.Warn, Fx = "tomb" })
			end
		end
		c:strike(shapes, { Damage = s.Damage, Hold = s.Hold }, { Kind = "cast", Time = s.Warn })
		c:wait(s.Warn + 0.2)
	end
	c:wait(0.3)
end

-- Đứng giữa sân, các tia nắng quay quanh người
function Kits.pharaoh.beams(c, s)
	c:centre()
	local n, last = c:pick(s.Beams), c:pick(s.Last)
	local side = if c:random(0, 1) < 0.5 then -1 else 1
	-- tia đầu đứng lệch khỏi mục tiêu nửa khoảng, đi về phía mục tiêu
	local from = angleOf(c:toward()) - side * PI2 / n / 2
	c:strike({ { Kind = "line", Pos = c.Enemy.Pos, Dir = dirOf(from), Length = s.Length * c.Scale, Width = s.Width, Count = n, At = s.Warn, Last = last, Spin = s.Spin * side, Every = 0.6, Fx = "sunbeam" } }, { Damage = s.Damage }, { Kind = "channel", Time = s.Warn + last })
	c:wait(s.Warn + last + 0.2)
end

-- Bọ hung tràn qua các làn lẻ, rồi các làn chẵn
function Kits.pharaoh.scarabs(c, s)
	local dir = c:toward()
	local side, reach, width = V(-dir.Z, 0, dir.X), 46 * c.Scale, s.Width * c.Scale
	c:face(dir)
	for turn = 0, 1 do
		local shapes = {}
		for i = 1, s.Lanes do
			local x = (i - (s.Lanes + 1) / 2) * width
			if i % 2 == turn and math.abs(x) < reach then
				table.insert(shapes, { Kind = "line", Pos = c:clamp(c.Centre + side * x, 46), Dir = dir, Both = true, Length = math.sqrt(reach * reach - x * x), Width = width, At = s.Warn, Fx = "scarabs" })
			end
		end
		c:strike(shapes, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn })
		c:wait(if turn == 0 then s.Gap + 0.25 else s.Warn + 0.3)
	end
end

-- Cả sân chia tám ô: bốn ô sáng nổ, rồi tới bốn ô kia
function Kits.pharaoh.judgement(c, s)
	c:centre()
	local a, wide = angleOf(c:toward()), math.pi / s.Fans / 2
	for i = 0, 2 do
		c:strike({ { Kind = "cone", Pos = c.Enemy.Pos, Dir = dirOf(a + i * wide * 2), Radius = s.Radius * c.Scale, Angle = wide, Count = s.Fans, At = s.Warn, Fx = "judgement" } }, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn })
		c:wait(s.Warn + 0.1)
	end
	c:wait(0.4)
end

-- ===== Ice Queen =====
function Kits.icequeen.icicles(c, s)
	local drops = scatter(c, s, "icicle")
	c:strike(drops, { Damage = s.Damage, Slow = 0.3, SlowTime = 1 }, { Kind = "cast", Time = s.Warn })
	c:wait(s.Warn + #drops * s.Gap)
end

-- Ba quạt mảnh băng có khe hở, loạt sau bắn đúng vào khe
function Kits.icequeen.shards(c, s)
	local a = angleOf(c:toward())
	c:face(dirOf(a))
	for i = 1, c:pick(s.Volleys) do
		local shapes, n = {}, s.Fans + i - 1
		for j = 1, n do
			table.insert(shapes, { Kind = "cone", Pos = c.Enemy.Pos, Dir = dirOf(a + (j - (n + 1) / 2) * s.Step), Radius = s.Radius * c.Scale, Angle = s.Angle, At = s.Warn, Fx = "shards" })
		end
		c:strike(shapes, { Damage = s.Damage, Slow = 0.3, SlowTime = 1 }, { Kind = "slam", Time = s.Warn })
		c:wait(s.Warn + 0.1)
	end
	c:wait(0.4)
end

-- Tường băng kẻ ô quanh mục tiêu: đứng giữa ô
function Kits.icequeen.walls(c, s)
	local at, a = c:clamp(c:aim(), 26), c:random(0, PI2)
	local offsets = if c.Rage then { -s.Gap, 0, s.Gap } else { -s.Gap / 2, s.Gap / 2 }
	local shapes = {}
	for axis = 0, 1 do
		local dir = dirOf(a + axis * math.pi / 2)
		for _, x in offsets do
			table.insert(shapes, { Kind = "line", Pos = c:clamp(at + dirOf(a + (axis + 1) * math.pi / 2) * x, 46), Dir = dir, Both = true, Length = s.Length * 0.7 * c.Scale, Width = s.Width, At = s.Warn, Stand = s.Stand, Fx = "icewall" })
		end
	end
	c:strike(shapes, { Damage = s.Damage, Slow = 0.35, SlowTime = 1.2 }, { Kind = "cast", Time = s.Warn })
	c:wait(s.Warn + 0.5)
end

-- Cả sân đóng băng, chỉ sau ba bức tường băng là an toàn
function Kits.icequeen.zero(c, s)
	c:centre()
	local safe, turn = {}, c:random(0, PI2)
	for i = 1, s.Safe do
		safe[i] = c:around(turn + i / s.Safe * PI2 + c:random(-0.3, 0.3), c:random(20, 32))
	end
	c:strike({ { Kind = "arena", Pos = c:clamp(c.Centre), Radius = s.Radius * c.Scale, Safe = safe, SafeRadius = s.SafeRadius, At = s.Warn, Fx = "zero" } }, { Damage = s.Damage, Cap = s.Cap, Slow = 0.5, SlowTime = 1.5 }, { Kind = "channel", Time = s.Warn })
	c:wait(s.Warn + 0.7)
end

-- ===== Demon Dragon =====
function Kits.dragon.breath(c, s)
	local side = if c:random(0, 1) < 0.5 then -1 else 1
	for i = 1, if c:pick(s.Back) then 2 else 1 do
		local a = angleOf(c:toward())
		c:face(dirOf(a))
		local warn = if i == 1 then s.Warn else s.Warn * 0.7
		c:strike({ { Kind = "cone", Pos = c.Enemy.Pos, Dir = dirOf(a - side * s.Sweep / 2), Radius = s.Radius * c.Scale, Angle = s.Angle, At = warn, Last = s.Last, Spin = side * s.Sweep / s.Last, Every = 1, Fx = "breath" } }, { Damage = s.Damage }, { Kind = "breath", Time = warn + s.Last, At = warn })
		c:wait(warn + s.Last)
		side = -side
	end
	c:wait(0.4)
end

-- Cất cánh, bay ngang sân, thả một vệt lửa cháy mãi
function Kits.dragon.dive(c, s)
	local passes, boss = c:pick(s.Passes), c.Enemy
	local a = c:random(0, PI2)
	c:show({ Pose = { Kind = "fly", Time = passes * (s.Warn + s.Time) + 0.5, High = s.High } })
	for i = 1, passes do
		a += if i == 1 then 0 else math.pi * 0.62
		local dir, over = dirOf(a), c:clamp(c:aim(), 24)
		local from, to = c:clamp(over - dir * 60), c:clamp(over + dir * 60)
		local line = { Kind = "line", Pos = from, Dir = ((to - from) * flat).Unit, Length = ((to - from) * flat).Magnitude, Width = s.Width, At = s.Warn + s.Time * 0.5, Fx = "firebomb" }
		c:strike({ line }, { Damage = s.Damage })
		local trail = table.clone(line)
		trail.At += 0.45 -- không trúng cùng lúc với cú bổ nhào
		trail.Last, trail.Width, trail.Still, trail.Fx = s.Trail.Last, s.Width * 0.75, true, "firetrail"
		c:strike({ trail }, { Damage = s.Trail.Damage })
		c:move(from, s.Warn - 0.15)
		c:wait(s.Warn)
		c:move(to, s.Time)
		c:wait(s.Time)
	end
	boss.Move = nil
	c:wait(0.5)
end

-- Suối dung nham phun dần ra ngoài theo các nhánh
function Kits.dragon.geysers(c, s)
	local n, a = c:pick(s.Arms), angleOf(c:toward())
	for turn = 0, if c.Rage then 1 else 0 do
		local shapes = {}
		for i = 1, n do
			for j = 1, s.Steps do
				local r = (c.Enemy.Radius + 2 + (j - 0.5) * s.Space) * c.Scale
				local at = c.Enemy.Pos + dirOf(a + (i + turn / 2) / n * PI2) * r
				if ((at - c.Centre) * flat).Magnitude < 50 * c.Scale then
					table.insert(shapes, { Kind = "circle", Pos = c:clamp(at, 50), Radius = s.Radius * c.Scale, At = s.Warn + (j - 1) * s.Gap, Fx = "geyser" })
				end
			end
		end
		c:strike(shapes, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn })
		c:wait(s.Warn + s.Steps * s.Gap)
	end
	c:wait(0.3)
end

-- Đập cánh: gió đẩy mọi người ra vành lửa quanh sân
function Kits.dragon.gale(c, s)
	c:centre()
	local at = c:clamp(c.Centre)
	c:strike({ { Kind = "ring", Pos = at, Inner = s.Inner * c.Scale, Radius = s.Radius * c.Scale, At = s.Warn, Last = s.Last, Every = 0.5, Fx = "firering" } }, { Damage = s.Damage }, { Kind = "gale", Time = s.Warn + s.Last, At = s.Warn })
	c:force(at, 46 * c.Scale, -s.Push, s.Warn, s.Last)
	c:wait(s.Warn + s.Last + 0.4)
end

-- ===== Void Lord =====
-- Biến mất rồi hiện ra ngay chỗ mục tiêu
function Kits.voidlord.rift(c, s)
	for i = 1, c:pick(s.Steps) do
		local at, warn = c:clamp(c:aim()), if i == 1 then s.Warn else s.Warn * 0.88
		c:strike({ { Kind = "circle", Pos = at, Radius = s.Radius, At = warn, Fx = "rift" } }, { Damage = s.Damage }, { Kind = "blink", Time = warn, To = at })
		c:move(at, 0.05, warn - 0.2)
		c:wait(warn + 0.3)
	end
	c:wait(0.3)
end

function Kits.voidlord.blackhole(c, s)
	local at = c:clamp((c.Enemy.Pos + c:aim()) / 2, 22)
	c:strike({ { Kind = "circle", Pos = at, Radius = s.Core, At = s.Warn, Last = s.Last, Every = 0.5, Fx = "blackhole" } }, { Damage = s.Damage }, { Kind = "channel", Time = s.Warn + s.Last })
	c:force(at, s.Pull * c.Scale, s.Force, s.Warn, s.Last)
	c:wait(s.Warn + s.Last - s.Burst.Warn * 0.5)
	c:strike({ { Kind = "circle", Pos = at, Radius = s.Burst.Radius, At = s.Burst.Warn, Fx = "implode" } }, { Damage = s.Burst.Damage })
	c:wait(s.Burst.Warn + 0.4)
end

-- Phân thân đứng quanh sân, cả bọn cùng bắn tia
function Kits.voidlord.echoes(c, s)
	local n, turn, echoes = c:pick(s.Count), c:random(0, PI2), {}
	c:show({ Pose = { Kind = "cast", Time = 1 } })
	c:wait(0.8)
	for i = 1, n do
		echoes[i] = c:minion("bossecho", c:around(turn + i / n * PI2, 30), s.Hp, s.Volleys * s.Gap + 1)
	end
	c:wait(0.7)
	for _ = 1, s.Volleys do
		local shapes = {}
		table.insert(echoes, c.Enemy)
		for _, mob in echoes do
			if not mob.Dead then
				local dir = c:toward(mob.Pos)
				mob.Part.CFrame = CFrame.lookAt(mob.Pos, mob.Pos + dir)
				table.insert(shapes, { Kind = "line", Pos = mob.Pos, Dir = dir, Length = s.Length * c.Scale, Width = s.Width, At = s.Warn, Fx = "voidray" })
			end
		end
		table.remove(echoes)
		c:strike(shapes, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn })
		c:wait(s.Gap)
	end
end

-- Các vành đồng tâm nổ so le: vành sáng còn trống là chỗ đứng
function Kits.voidlord.horizon(c, s)
	c:centre()
	local at, band = c:clamp(c.Centre), s.Band * c.Scale
	for turn = 0, 2 do
		local shapes = {}
		for i = 1, s.Bands do
			if i % 2 == (turn + 1) % 2 then
				table.insert(shapes, if i == 1
					then { Kind = "circle", Pos = at, Radius = band, At = s.Warn, Layer = s.Bands, Fx = "horizon" }
					else { Kind = "ring", Pos = at, Inner = (i - 1) * band, Radius = i * band, At = s.Warn, Layer = s.Bands - i, Fx = "horizon" })
			end
		end
		c:strike(shapes, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn })
		c:wait(s.Gap + 0.3)
	end
	c:wait(0.3)
end

-- Dải chạy hết bề ngang sân, đi qua điểm through theo hướng dir
local function chord(c, through: Vector3, dir: Vector3, width: number, at: number, fx: string): any
	local side = V(-dir.Z, 0, dir.X)
	local x, reach = ((through - c.Centre) * flat):Dot(side), 46 * c.Scale
	x = math.clamp(x, -reach * 0.86, reach * 0.86)
	return { Kind = "line", Pos = c:clamp(c.Centre + side * x, 46), Dir = dir, Both = true, Length = math.sqrt(reach * reach - x * x), Width = width, At = at, Fx = fx }
end

-- ===== Mire Witch =====
-- Bùn mở dưới chân từng người, giữ chân rồi để lại vũng lầy
function Kits.mirewitch.bog(c, s)
	for i = 1, c:pick(s.Times) do
		local warn = if i == 1 then s.Warn else s.Warn * 0.85
		local traps, pools = {}, {}
		for j, info in c:fighters() do
			if j <= 8 then
				local at = c:clamp(info.Pos, 46)
				table.insert(traps, { Kind = "circle", Pos = at, Radius = s.Radius, At = warn, Fx = "bog" })
				table.insert(pools, { Kind = "circle", Pos = at, Radius = s.Radius, At = warn + 0.4, Last = s.Puddle.Last, Still = true, Fx = "mire" })
			end
		end
		c:strike(traps, { Damage = s.Damage, Hold = s.Hold }, { Kind = "cast", Time = warn })
		c:strike(pools, { Damage = s.Puddle.Damage, Cap = 0.12, Slow = 0.4, SlowTime = 0.7 })
		c:wait(warn + 0.15)
	end
	c:wait(0.3)
end

function Kits.mirewitch.brew(c, s)
	local drops = scatter(c, s, "brew")
	c:strike(drops, { Damage = s.Damage }, { Kind = "channel", Time = s.Warn + #drops * s.Gap })
	local pools = {}
	for i, drop in drops do
		if i % 2 == 1 then
			table.insert(pools, { Kind = "circle", Pos = drop.Pos, Radius = drop.Radius, At = drop.At + 0.3, Last = s.Puddle.Last, Still = true, Fx = "mire" })
		end
	end
	c:strike(pools, { Damage = s.Puddle.Damage, Cap = 0.12, Slow = 0.4, SlowTime = 0.7 })
	c:wait(s.Warn + #drops * s.Gap * 0.7)
end

-- Xác sống bò lên đuổi người chơi; còn đứng được thì còn truyền máu cho phù thuỷ
function Kits.mirewitch.risen(c, s)
	local n, turn = c:pick(s.Count), c:random(0, PI2)
	c:show({ Pose = { Kind = "cast", Time = 1.1 } })
	c:wait(0.9)
	for i = 1, n do
		c:minion("bossghoul", c:around(turn + i / n * PI2, s.Far), s.Hp, s.Time, { Heal = s.Heal })
	end
	c:wait(0.5)
end

-- Bóng đêm trùm cả sân, chỉ quanh các ngọn đèn là an toàn; đèn đổi chỗ mỗi lượt
function Kits.mirewitch.witching(c, s)
	c:centre()
	local turn, n = c:random(0, PI2), s.Safe
	for i = 1, s.Times do
		local safe, warn = {}, if i == 1 then s.Warn else s.Warn * 0.88
		for j = 1, n do
			safe[j] = c:around(turn + j / n * PI2, if i % 2 == 1 then 27 else 21)
		end
		c:strike({ { Kind = "arena", Pos = c:clamp(c.Centre), Radius = s.Radius * c.Scale, Safe = safe, SafeRadius = s.SafeRadius, At = warn, Fx = "witching" } }, { Damage = s.Damage, Cap = s.Cap }, { Kind = "channel", Time = warn })
		c:wait(warn + 0.25)
		turn += math.pi / n
	end
	c:wait(0.4)
end

-- ===== Crimson Shogun =====
-- Tra kiếm, rồi lao xuyên qua mục tiêu tới tận rìa sân
function Kits.shogun.iai(c, s)
	local boss = c.Enemy
	for i = 1, c:pick(s.Passes) do
		local warn, dir, from = if i == 1 then s.Warn else s.Warn * 0.86, c:toward(), boss.Pos
		local to = c:clamp(c:aim() + dir * 20)
		local gap = (to - from) * flat
		if gap.Magnitude > 4 then
			dir = gap.Unit
		end
		c:face(dir)
		c:strike({ { Kind = "line", Pos = c:clamp(from), Dir = dir, Length = gap.Magnitude + 6, Width = s.Width, At = warn, Fx = "slash" } }, { Damage = s.Damage }, { Kind = "slam", Time = warn })
		c:move(to, s.Time, warn - s.Time * 0.5)
		c:wait(warn + 0.3)
	end
	c:wait(0.3)
end

-- Nửa vòng trăng trước mặt, rồi nửa vòng sau lưng: bước qua sát người trùm
function Kits.shogun.crescent(c, s)
	local a = angleOf(c:toward())
	for i = 1, c:pick(s.Turns) do
		local warn = if i == 1 then s.Warn else s.Warn * 0.9
		c:face(dirOf(a))
		c:strike({ { Kind = "cone", Pos = c.Enemy.Pos, Dir = dirOf(a), Radius = s.Radius * c.Scale, Angle = s.Angle, At = warn, Fx = "crescent" } }, { Damage = s.Damage }, { Kind = "slam", Time = warn })
		c:wait(warn + 0.12)
		a += math.pi
	end
	c:wait(0.4)
end

-- Các dải cánh hoa quay quanh trùm rồi đảo chiều, gió hút nhẹ vào giữa
function Kits.shogun.petals(c, s)
	c:centre()
	local n, side = c:pick(s.Blades), if c:random(0, 1) < 0.5 then -1 else 1
	local a = angleOf(c:toward()) - side * PI2 / n / 2
	for i = 1, 2 do
		local warn = if i == 1 then s.Warn else 0.95
		c:strike({ { Kind = "line", Pos = c.Enemy.Pos, Dir = dirOf(a), Length = s.Length * c.Scale, Width = s.Width, Count = n, At = warn, Last = s.Last, Spin = s.Spin * side, Every = 0.6, Fx = "petals" } }, { Damage = s.Damage }, { Kind = "channel", Time = warn + s.Last })
		c:force(c:clamp(c.Centre), 46 * c.Scale, 3.5, warn, s.Last)
		c:wait(warn + s.Last)
		a += side * s.Spin * s.Last
		side = -side
	end
	c:wait(0.3)
end

-- Những loạt chém song song cắt ngang sân, mỗi loạt một hướng
function Kits.shogun.cuts(c, s)
	local a = c:random(0, PI2)
	for i = 1, s.Volleys do
		local dir, shapes = dirOf(a), {}
		local side, aim = V(-dir.Z, 0, dir.X), c:aim()
		for j = -2, 2 do
			local through = aim + side * j * s.Gap
			if math.abs(((through - c.Centre) * flat):Dot(side)) < 40 * c.Scale then
				table.insert(shapes, chord(c, through, dir, s.Width, s.Warn, "cut"))
			end
		end
		c:strike(shapes, { Damage = s.Damage }, { Kind = "slam", Time = s.Warn })
		c:wait(if i == s.Volleys then s.Warn else s.Warn + 0.1)
		a += math.pi * 0.36
	end
	c:wait(0.5)
end

-- ===== Thunder Roc =====
-- Sét giáng vào chỗ đang đứng và chỗ sắp chạy tới: phải đổi hướng
function Kits.thunderroc.bolts(c, s)
	local times, before = c:pick(s.Times), {}
	c:show({ Pose = { Kind = "channel", Time = times * s.Gap + s.Warn } })
	for _ = 1, times do
		local shapes = {}
		for i, info in c:fighters() do
			if i <= 6 then
				local old = before[info.Player] or info.Pos
				local step = (info.Pos - old) * flat
				table.insert(shapes, { Kind = "circle", Pos = c:clamp(info.Pos, 46), Radius = s.Radius, At = s.Warn, Fx = "bolt" })
				if step.Magnitude > 4 then
					table.insert(shapes, { Kind = "circle", Pos = c:clamp(info.Pos + step.Unit * s.Radius * 2.6, 46), Radius = s.Radius, At = s.Warn + 0.1, Fx = "bolt" })
				end
				before[info.Player] = info.Pos
			end
		end
		if #shapes > 0 then
			c:strike(shapes, { Damage = s.Damage })
		end
		c:wait(s.Gap)
	end
	c:wait(s.Warn)
end

-- Bổ nhào ngang sân, để lại vệt điện; chạm đất toả một vòng sóng
function Kits.thunderroc.swoop(c, s)
	local passes, boss, a = c:pick(s.Passes), c.Enemy, c:random(0, PI2)
	local rest = 0.55
	c:show({ Pose = { Kind = "fly", Time = passes * (s.Warn + s.Time + rest), High = s.High } })
	for _ = 1, passes do
		a += math.pi * 0.7
		local dir, over = dirOf(a), c:clamp(c:aim(), 24)
		local from, to = c:clamp(over - dir * 60), c:clamp(over + dir * 60)
		local gap = (to - from) * flat
		local line = { Kind = "line", Pos = from, Dir = gap.Unit, Length = gap.Magnitude, Width = s.Width, At = s.Warn + s.Time * 0.5, Fx = "swoop" }
		local trail = table.clone(line)
		trail.At += 0.45 -- không trúng cùng lúc với cú bổ nhào
		trail.Last, trail.Width, trail.Still, trail.Fx = s.Trail.Last, s.Width * 0.6, true, "static"
		c:strike({ line }, { Damage = s.Damage })
		c:strike({ trail }, { Damage = s.Trail.Damage, Cap = 0.12 })
		c:strike({ { Kind = "wave", Pos = to, Radius = s.Wave.Radius * c.Scale, Speed = s.Wave.Speed, At = s.Warn + s.Time } }, { Damage = s.Wave.Damage, Cap = 0.18 })
		c:move(from, s.Warn - 0.15)
		c:wait(s.Warn)
		c:move(to, s.Time)
		c:wait(s.Time + rest)
	end
	boss.Move = nil
	c:wait(0.8)
end

-- Các ô bão xếp tổ ong nổ so le: ô vừa nổ xong là chỗ đứng cho lượt sau
function Kits.thunderroc.cells(c, s)
	local home = c:clamp(c.Centre)
	local gap = (c:aim() - home) * flat
	local far = gap.Magnitude
	local inner = far > 12 and far < 26
	local a = if far > 1 then angleOf(gap) else c:random(0, PI2)
	for i = 1, c:pick(s.Turns) do
		local shapes = {}
		local tight = (i % 2 == 1) == inner
		if not tight then
			table.insert(shapes, { Kind = "circle", Pos = home, Radius = s.Radius * c.Scale, At = s.Warn, Fx = "bolt" })
		end
		for j = 0, 5 do
			local b = a + (j + (if tight == inner then 0 else 0.5)) / 6 * PI2
			table.insert(shapes, { Kind = "circle", Pos = c:around(b, if tight then 20 else 35), Radius = (if tight then s.Radius * 0.82 else s.Radius) * c.Scale, At = s.Warn, Fx = "bolt" })
		end
		c:strike(shapes, { Damage = s.Damage }, { Kind = "cast", Time = s.Warn })
		c:wait(s.Warn + 0.15)
	end
	c:wait(0.4)
end

-- Vành bão khép quanh sân, chỉ mắt bão là yên; trong mắt bão phải nhảy qua từng vòng sóng
function Kits.thunderroc.eye(c, s)
	c:centre()
	local at = c:clamp(c.Centre)
	c:strike({ { Kind = "ring", Pos = at, Inner = s.Inner * c.Scale, Radius = s.Radius * c.Scale, At = s.Warn, Last = s.Last, Every = 0.5, Fx = "stormring" } }, { Damage = s.Damage, Cap = 0.3 }, { Kind = "gale", Time = s.Warn + s.Last, At = s.Warn })
	local waves = {}
	for i = 1, s.Waves do
		waves[i] = { Kind = "wave", Pos = at, Radius = (s.Inner + 2) * c.Scale, Speed = s.Speed, At = s.Warn + 0.4 + (i - 1) * (s.Last - 1) / s.Waves }
	end
	c:strike(waves, { Damage = s.Shock, Cap = 0.3 })
	c:wait(s.Warn + s.Last + 0.4)
end

-- ===== Fallen Archon =====
-- Thương ánh sáng phóng ngang sân từng cây một, xen kẽ nhắm người và nhắm bừa
function Kits.archon.spears(c, s)
	local shapes, fighters, n = {}, c:fighters(), c:pick(s.Count)
	local a = c:random(0, PI2)
	for i = 1, n do
		local through = if i % 2 == 1 and #fighters > 0 then fighters[(i // 2) % #fighters + 1].Pos else c:around(c:random(0, PI2), c:random(10, 36))
		shapes[i] = chord(c, through, dirOf(a + i * 1.94), s.Width, s.Warn + (i - 1) * s.Gap, "spear")
	end
	c:strike(shapes, { Damage = s.Damage }, { Kind = "channel", Time = s.Warn + n * s.Gap })
	c:wait(s.Warn + n * s.Gap + 0.3)
end

-- Vầng sáng rơi quanh đầu: đứng yên giữa vòng, rồi bước ra trước khi tâm vòng nổ
function Kits.archon.halos(c, s)
	for i = 1, c:pick(s.Times) do
		local warn = if i == 1 then s.Warn else s.Warn * 0.85
		local rings, cores = {}, {}
		for _, info in c:fighters() do
			local at, free = c:clamp(info.Pos, 46), #rings < 6
			for _, ring in rings do
				free = free and ((ring.Pos - at) * flat).Magnitude > s.Radius + s.Inner
			end
			if free then
				table.insert(rings, { Kind = "ring", Pos = at, Inner = s.Inner, Radius = s.Radius, At = warn, Fx = "halo" })
				table.insert(cores, { Kind = "circle", Pos = at, Radius = s.Inner + 2.5, At = 0.95, Fx = "holy" })
			end
		end
		c:strike(rings, { Damage = s.Damage }, { Kind = "cast", Time = warn })
		c:wait(warn + 0.05)
		c:strike(cores, { Damage = s.Damage * 0.8 })
		c:wait(1.05)
	end
	c:wait(0.2)
end

-- Cánh sáng quét quanh trùm; lúc nổi giận có thêm một vòng sóng giữa chừng
function Kits.archon.wings(c, s)
	c:centre()
	local n, side = c:pick(s.Count), if c:random(0, 1) < 0.5 then -1 else 1
	local at = c.Enemy.Pos
	local from = angleOf(c:toward()) - side * PI2 / n / 2
	c:strike({ { Kind = "cone", Pos = at, Dir = dirOf(from), Radius = s.Radius * c.Scale, Angle = s.Angle, Count = n, At = s.Warn, Last = s.Last, Spin = s.Spin * side, Every = 0.6, Fx = "wing" } }, { Damage = s.Damage }, { Kind = "channel", Time = s.Warn + s.Last })
	if c.Rage then
		c:strike({ { Kind = "wave", Pos = c:clamp(at), Radius = s.Radius * c.Scale, Speed = 24, At = s.Warn + s.Last * 0.4 } }, { Damage = s.Damage, Cap = 0.18 }) -- có thể trúng cùng lúc với cánh quét
	end
	c:wait(s.Warn + s.Last + 0.3)
end

-- Cả sân chìm trong ánh sáng trừ hai chỗ trú; chỗ trú nổ ngay sau đó, rồi hai lượt thập tự
function Kits.archon.final(c, s)
	c:centre()
	local safe, turn = {}, c:random(0, PI2)
	for i = 1, s.Safe do
		safe[i] = c:around(turn + i / s.Safe * PI2, 22)
	end
	c:strike({ { Kind = "arena", Pos = c:clamp(c.Centre), Radius = s.Radius * c.Scale, Safe = safe, SafeRadius = s.SafeRadius, At = s.Warn, Fx = "final" } }, { Damage = s.Damage, Cap = s.Cap }, { Kind = "channel", Time = s.Warn })
	c:wait(s.Warn + 0.1)
	local bursts = {}
	for i, spot in safe do
		bursts[i] = { Kind = "circle", Pos = spot, Radius = s.Burst.Radius, At = s.Burst.Warn, Fx = "holy" }
	end
	c:strike(bursts, { Damage = s.Burst.Damage }, { Kind = "slam", Time = s.Burst.Warn })
	c:wait(s.Burst.Warn + 0.1)
	local a = angleOf(c:toward())
	for i = 0, 1 do
		c:strike({ { Kind = "line", Pos = c.Enemy.Pos, Dir = dirOf(a + i * math.pi / 4), Length = s.Radius * c.Scale, Width = s.Cross.Width, Count = 4, At = s.Cross.Warn, Fx = "spear" } }, { Damage = s.Cross.Damage }, { Kind = "slam", Time = s.Cross.Warn })
		c:wait(s.Cross.Warn + 0.1)
	end
	c:wait(0.4)
end

return Kits
