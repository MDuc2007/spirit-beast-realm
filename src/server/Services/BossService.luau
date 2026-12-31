--[[
	Bộ não của các trùm vùng: chọn chiêu, chạy chiêu (BossKits), chấm trúng đòn, nổi giận dưới nửa máu, tay sai, hồi đầy khi không còn ai đánh,
	và luật diễn màn ra mắt khi người chơi bước vào sân.
	Không có vòng lặp riêng: EnemyService gọi BossService.tick mỗi 0,1 giây trong vòng lặp sẵn có.
	Vùng trúng đòn tính bằng Shared.Hazard, đúng hình client vẽ. Client nhận mọi chiêu qua một sự kiện "BossSkill" (xem send).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BossSkills = require(Shared.Config.BossSkills)
local Enemies = require(Shared.Config.Enemies)
local Hazard = require(Shared.Hazard)
local Net = require(Shared.Net)
local Zones = require(Shared.Config.Zones)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local BossKits = require(script.Parent.BossKits)

local BossService = {
	Hazards = {} :: { any }, -- đòn đang chờ nổ hoặc đang cháy
	SceneTime = 4.2, -- giây tối đa một màn ra mắt giữ người chơi ngoài trận
	SceneAgain = 150, -- giây, vào lại sân sau chừng này mà trận chưa làm lại từ đầu thì mới diễn lại
}
local V = Vector3.new
local flat = V(1, 0, 1)
local HEAR = 330 -- người đứng xa hơn thì không nhận hình chiêu
local GRACE = 0.35 -- vừa trúng một đòn nổ thì đòn nổ khác của trùm chưa tính ngay
local TALL = 15 -- người đứng cao hơn, thấp hơn chừng này thì không trúng
local rng = Random.new()
local infos: { any } = {} -- người chơi ở nhịp này (EnemyService dựng)
local Mobs: any = nil -- EnemyService
local castId = 0

function BossService.bind(service)
	Mobs = service
end

-- ===== Gửi cho người ở gần =====
--[[
	Gói "BossSkill": { Boss = mã quái, Id = mã lượt, Skill = "slimeking.stomp"?, Color, Shapes = { Hazard.Shape }?, Force = { Pos, Radius, Speed, At, Last }?,
	Pose = { Kind, Time, ... }?, Say = tên chiêu?, Rage = true?, Heal = { Vector3 }?, Cancel = true? }
]]
local function send(enemy, pack)
	pack.Boss = enemy.Id
	pack.Color = enemy.Def.C
	for _, info in infos do
		if (info.Pos - enemy.Pos).Magnitude < HEAR then
			Net.fire(info.Player, "BossSkill", pack)
			-- vòng tròn thì gửi thêm qua kênh cũ (tham số cuối: hình đã vẽ rồi, đừng vẽ lại) để nút AUTO né được
			if pack.Shapes then
				for _, s in pack.Shapes do
					if s.Kind == "circle" and not s.Still then
						Net.fire(info.Player, "Telegraph", s.Pos, s.Radius, s.At, enemy.Def.C, true)
					end
				end
			end
		end
	end
end

local function alive(info): boolean
	return info.Humanoid.Health > 0 and not info.Scene
end

-- ===== Trúng đòn =====
local function strikePlayer(h, info)
	local enemy, skill = h.Enemy, h.Hit
	local data = DataService.get(info.Player)
	local cap = if data and data.Level >= enemy.Def.Level - BossSkills.CapBelow then skill.Cap or BossSkills.Cap else nil
	Mobs.hurt(enemy, info, enemy.Damage * skill.Damage, cap, true)
	local session = DataService.session(info.Player)
	if not session or info.Humanoid.Health <= 0 or not (skill.Hold or skill.Slow) then
		return
	end
	local now, time, kind = os.clock(), skill.Hold or skill.SlowTime or 1, if skill.Hold then "stun" else "slow"
	if skill.Hold then
		session.StunUntil = math.max(session.StunUntil or 0, now + time)
	else
		session.Slow = { Until = now + time, Power = skill.Slow }
	end
	CharacterService.refreshStats(info.Player)
	task.delay(time + 0.05, CharacterService.refreshStats, info.Player)
	session.Shown = session.Shown or {}
	Mobs.showStatus(info.Player, info.Pos, session.Shown, kind, time)
end

-- Máy người chơi thấy vòng đỏ muộn hơn máy chủ, và máy chủ thấy người chơi muộn hơn thật: tổng hai đoạn là một vòng ping.
-- Chấm từng người theo đúng lúc họ thấy đòn nổ, để đứng trong vòng thì trúng, ra kịp thì thoát
local LAG = 0.35 -- giây, bù nhiều nhất
function BossService.lag(player: Player): number
	local ok, ping = pcall(player.GetNetworkPing, player)
	return if ok and type(ping) == "number" and ping == ping then math.clamp(ping, 0, LAG) else 0
end

-- true = đòn đã xong, bỏ khỏi danh sách
local function resolve(h, now: number): boolean
	local s, late = h.Shape, now - h.Start
	if h.Enemy.Dead then
		return true
	elseif late < s.At then
		return false
	end
	local last, waiting = s.Last or 0, false
	for _, info in infos do
		local p, player = info.Pos, info.Player
		local t = late - (info.Lag or 0)
		if t < s.At then
			waiting = true -- người này chưa thấy đòn nổ
			continue
		elseif last == 0 and h.Judged[player] then
			continue
		elseif last > 0 and t > s.At + last + 0.1 then
			continue
		elseif last == 0 then
			h.Judged[player] = true -- đòn một nhịp: mỗi người xét đúng một lần
		end
		if not alive(info) or math.abs(p.Y - s.Pos.Y) > TALL then
			continue
		elseif s.Kind == "wave" then
			-- mỗi người bị xét một lần khi mào sóng đi qua chân; chạm đất cả hai nhịp liền mới tính là trúng
			local d = ((p - s.Pos) * flat).Magnitude
			local front = Hazard.front(s, t)
			if h.Judged[player] or d > s.Radius or front < d - Hazard.WaveWidth / 2 then
				continue
			elseif Hazard.above(s, p) then
				h.Judged[player] = true
			elseif h.Touched[player] or front > d + Hazard.WaveWidth / 2 then
				h.Judged[player] = true
				strikePlayer(h, info)
			else
				h.Touched[player] = true
			end
		elseif Hazard.covers(s, p, t) then
			if last > 0 then
				if now >= (h.Judged[player] or 0) then
					h.Judged[player] = now + (s.Every or 0.5)
					strikePlayer(h, info)
				end
			elseif now >= (h.Grace[player] or 0) then
				h.Grace[player] = now + GRACE
				strikePlayer(h, info)
			end
		end
	end
	if last > 0 and not waiting then
		for _, info in infos do
			waiting = waiting or late - (info.Lag or 0) <= last + s.At
		end
	end
	return not waiting
end

-- ===== Bộ đồ nghề cho từng chiêu (BossKits) =====
local Cast = {}
Cast.__index = Cast

function Cast.wait(_, time: number)
	task.wait(time)
end

-- Số của giai đoạn đang dùng
function Cast:pick(value: any): any
	return BossSkills.pick(value, self.Rage)
end

function Cast.random(_, from: number, to: number): number
	return from + rng:NextNumber() * (to - from)
end

-- Điểm nằm trong bán kính reach quanh tâm sân, áp xuống mặt đất
function Cast:clamp(p: Vector3, reach: number?): Vector3
	local home, limit = self.Centre, math.min(reach or 40, 40) * self.Scale
	local d = (p - home) * flat
	if d.Magnitude > limit then
		d = d.Unit * limit
	end
	return V(home.X + d.X, Mobs.ground(self.Enemy, home.X + d.X, home.Z + d.Z), home.Z + d.Z)
end

function Cast:around(angle: number, r: number): Vector3
	return self:clamp(self.Centre + V(math.cos(angle), 0, math.sin(angle)) * r * self.Scale, 46)
end

-- Người đang đánh trong sân, gần trùm nhất trước
function Cast:fighters(): { any }
	local list = {}
	for _, info in infos do
		if alive(info) and ((info.Pos - self.Centre) * flat).Magnitude < (BossSkills.Field + 14) * self.Scale and math.abs(info.Pos.Y - self.Enemy.Pos.Y) < 40 then
			table.insert(list, info)
		end
	end
	table.sort(list, function(a, b)
		return (a.Pos - self.Enemy.Pos).Magnitude < (b.Pos - self.Enemy.Pos).Magnitude
	end)
	return list
end

-- Chỗ mục tiêu đang đứng; không còn ai thì giữa sân
function Cast:aim(): Vector3
	local list = self:fighters()
	for _, info in list do
		if info.Player == self.Enemy.Target then
			return self:clamp(info.Pos, 46)
		end
	end
	return if list[1] then self:clamp(list[1].Pos, 46) else self:clamp(self.Centre)
end

-- Hướng phẳng từ from (mặc định: trùm) tới mục tiêu
function Cast:toward(from: Vector3?): Vector3
	local d = (self:aim() - (from or self.Enemy.Pos)) * flat
	return if d.Magnitude > 0.5 then d.Unit else (self.Enemy.Part.CFrame.LookVector * flat).Unit
end

function Cast:face(dir: Vector3)
	local enemy = self.Enemy
	enemy.Part.CFrame = CFrame.lookAt(enemy.Pos, enemy.Pos + dir)
end

-- Báo đòn và hẹn giờ trúng. hit = { Damage, Cap?, Hold?, Slow?, SlowTime? }
function Cast:strike(shapes: { any }, hit, pose)
	local now = os.clock()
	for _, s in shapes do
		if s.Kind == "wave" then
			s.Last = s.Radius / s.Speed
		end
		table.insert(BossService.Hazards, { Shape = s, Hit = hit, Enemy = self.Enemy, Grace = self.Enemy.Brain.Grace, Start = now, Judged = {}, Touched = {} })
	end
	self:show({ Shapes = shapes, Pose = pose })
end

function Cast:show(pack)
	pack.Id, pack.Skill = self.Id, `{self.Enemy.Def.Id}.{self.Skill.Id}`
	if not self.Said then
		self.Said = true
		pack.Say = self.Skill.Name
	end
	send(self.Enemy, pack)
end

-- Kéo (Speed > 0) hoặc đẩy (Speed < 0) người chơi: nhân vật do máy người chơi điều khiển nên máy đó tự dời
function Cast:force(pos: Vector3, radius: number, speed: number, at: number, last: number)
	self:show({ Force = { Pos = pos, Radius = radius, Speed = speed, At = at, Last = last } })
end

-- Dời trùm tới to trong time giây, bắt đầu sau delay giây
function Cast:move(to: Vector3, time: number, delay: number?)
	local now = os.clock() + (delay or 0)
	self.Enemy.Move = { From = self.Enemy.Pos, To = to, Start = now, Time = math.max(time, 0.05) }
end

-- Về giữa sân trước khi ra chiêu cả sân
function Cast:centre()
	local enemy = self.Enemy
	local gap = ((enemy.Pos - self.Centre) * flat).Magnitude
	if gap > 3 then
		local time = math.clamp(gap / 40, 0.3, 0.9)
		self:face((self.Centre - enemy.Pos) * flat)
		self:move(self:clamp(self.Centre), time)
		task.wait(time)
	end
end

-- Gọi tay sai. done(minion, còn sống) khi nó gục hoặc hết giờ
function Cast:minion(id: string, at: Vector3, hp: number, time: number, extra)
	local boss = self.Enemy
	local def = table.clone(Enemies.ById[id])
	def.Level = boss.Def.Level
	local minion = Mobs.spawn(def, at, { Hp = hp, FloorY = boss.FloorY, Group = boss.Group, Loot = 0 })
	minion.Minion = boss
	minion.Leash = boss.Home
	for key, value in extra or {} do
		minion[key] = value
	end
	table.insert(boss.Brain.Minions, { Mob = minion, Until = os.clock() + time, Beat = os.clock() + 1 })
	return minion
end

-- Vòng đòn đã báo bằng kênh "Telegraph" cũ (cú dậm của trùm): chỉ hẹn giờ trúng, không báo thêm
function BossService.pending(enemy, shape, hit)
	enemy.Grace = enemy.Grace or setmetatable({}, { __mode = "k" })
	table.insert(BossService.Hazards, { Shape = shape, Hit = hit, Enemy = enemy, Grace = enemy.Grace, Start = os.clock(), Judged = {}, Touched = {} })
end

-- Quái thường ra chiêu (MobSkills): cùng cách báo, cùng cách chấm trúng. Đang choáng hay chết thì đòn chưa nổ bị huỷ
function BossService.threat(enemy, shapes: { any }, hit, pose, name: string)
	local now = os.clock()
	enemy.Grace = enemy.Grace or setmetatable({}, { __mode = "k" })
	for _, s in shapes do
		table.insert(BossService.Hazards, { Shape = s, Hit = hit, Enemy = enemy, Grace = enemy.Grace, Start = now, Judged = {}, Touched = {} })
	end
	castId += 1
	send(enemy, { Id = castId, Skill = enemy.Def.Id, Shapes = shapes, Pose = pose, Say = name, Mild = true })
end

-- Gỡ chiêu đang chờ của một con quái thường
function BossService.hush(enemy)
	local had = false
	for i = #BossService.Hazards, 1, -1 do
		if BossService.Hazards[i].Enemy == enemy then
			table.remove(BossService.Hazards, i)
			had = true
		end
	end
	enemy.Move = nil
	if had then
		enemy.Casting = nil
		send(enemy, { Id = 0, Cancel = true })
	end
end

-- ===== Trùm =====
function BossService.attach(enemy)
	local kit = BossSkills.Kits[enemy.Def.Id]
	if not kit then
		return
	end
	enemy.Brain = {
		Kit = kit, Rage = false, Next = math.huge, Minions = {}, Grace = setmetatable({}, { __mode = "k" }), Used = {},
	}
	-- trùm thường trực của sân riêng: có màn ra mắt
	if not enemy.Group and not enemy.Event then
		enemy.Lair = Zones.ById[enemy.Def.Zone]
		enemy.Met = setmetatable({}, { __mode = "k" }) -- [người chơi] = lúc diễn màn ra mắt gần nhất
		enemy.Inside = setmetatable({}, { __mode = "k" }) -- [người chơi] = đang ở trong sân
		enemy.Fresh = true
	end
end

-- Ngừng chiêu đang chạy và gỡ mọi đòn đang chờ
local function cancel(enemy)
	local brain = enemy.Brain
	if brain.Thread then
		pcall(task.cancel, brain.Thread)
		brain.Thread = nil
	end
	enemy.Casting, enemy.Move = nil, nil
	for i = #BossService.Hazards, 1, -1 do
		if BossService.Hazards[i].Enemy == enemy then
			table.remove(BossService.Hazards, i)
		end
	end
	for _, item in brain.Minions do
		Mobs.remove(item.Mob)
	end
	table.clear(brain.Minions)
	send(enemy, { Id = 0, Cancel = true })
end

-- Trận làm lại từ đầu: đầy máu, hết giận, ai bước vào sau đó lại được xem màn ra mắt
function BossService.reset(enemy)
	local brain = enemy.Brain
	table.clear(enemy.Damagers)
	enemy.Target, enemy.HitAt, enemy.EngagedAt = nil, nil, nil
	if brain then
		cancel(enemy)
		if brain.Rage then
			enemy.Speed /= 1.15
		end
		brain.Rage, brain.Next = false, math.huge
		table.clear(brain.Used)
		enemy.Part:SetAttribute("Rage", nil)
		if enemy.Met then
			table.clear(enemy.Met)
		end
	end
end

function BossService.died(enemy)
	if enemy.Brain then
		cancel(enemy)
	elseif enemy.Skills then
		BossService.hush(enemy)
	end
end

local function rage(enemy, now: number)
	local brain = enemy.Brain
	brain.Rage = true
	brain.Next = now + BossSkills.RageTime + 0.4
	enemy.Casting = now + BossSkills.RageTime
	enemy.Speed *= 1.15
	enemy.Part:SetAttribute("Rage", true)
	send(enemy, { Id = 0, Rage = true, Pose = { Kind = "rage", Time = BossSkills.RageTime } })
end

-- Chiêu lâu nhất chưa dùng trong số đã hồi; chiêu nổi giận chưa dùng lần nào thì ra trước
local function choose(enemy, now: number): any
	local brain, best, low = enemy.Brain, nil, math.huge
	for i, skill in brain.Kit.Skills do
		local used = brain.Used[skill.Id]
		if (skill.Phase ~= 2 or brain.Rage) and not (skill.Open and enemy.Group) and not (used and now - used < skill.Cool) then
			local value = if used then used elseif skill.Phase == 2 then -1000 else i - 1000 + 1
			if value < low then
				best, low = skill, value
			end
		end
	end
	return best
end

-- Cho trùm dùng một chiêu ngay (test và công cụ chụp hình cũng gọi hàm này)
function BossService.cast(enemy, skill)
	local brain, room = enemy.Brain, enemy.Group
	local field = if room then (if room.Area then room.Area.Half else room.Radius or 62) - 3 else BossSkills.Field
	castId += 1
	if brain.Thread then
		pcall(task.cancel, brain.Thread)
	end
	local cast = setmetatable({
		Id = castId, Enemy = enemy, Skill = skill, Rage = brain.Rage, Centre = if room and room.Area then V(room.Area.Center.X, enemy.Home.Y, room.Area.Center.Z) else enemy.Home,
		Scale = math.min(1, field / BossSkills.Field),
	}, Cast)
	brain.Used[skill.Id] = os.clock()
	enemy.Casting = math.huge
	brain.Thread = task.spawn(function()
		local ok, err = pcall(BossKits[enemy.Def.Id][skill.Id], cast, skill)
		if not ok then
			warn(`[Boss] {enemy.Def.Id}.{skill.Id}: {err}`)
		end
		local now = os.clock()
		brain.Thread, enemy.Casting = nil, nil
		brain.Next = now + BossSkills.pick(brain.Kit.Rest, brain.Rage)
		enemy.NextAttack = math.max(enemy.NextAttack, now + 0.5)
	end)
	if enemy.Casting == nil then
		brain.Thread = nil -- chiêu xong ngay trong nhịp này
	end
end

-- EnemyService hỏi mỗi nhịp khi trùm đang có mục tiêu. true = nhịp này trùm đã bận
function BossService.act(enemy, now: number): boolean
	local brain = enemy.Brain
	enemy.EngagedAt = now
	if not brain then
		return false
	elseif brain.Next == math.huge then
		brain.Next = now + BossSkills.First
	end
	if not brain.Rage and enemy.Hp <= enemy.MaxHp * BossSkills.Rage then
		rage(enemy, now)
		return true
	elseif now < brain.Next or enemy.Shield then
		return false
	end
	local skill = choose(enemy, now)
	if not skill then
		return false
	end
	BossService.cast(enemy, skill)
	return true
end

-- ===== Mỗi nhịp =====
local function moveStep(enemy, now: number)
	local move = enemy.Move
	if not move or now < move.Start then
		return
	end
	local k = math.min(1, (now - move.Start) / move.Time)
	local p = move.From:Lerp(move.To, k)
	enemy.Pos = V(p.X, Mobs.ground(enemy, p.X, p.Z), p.Z)
	local dir = (move.To - move.From) * flat
	enemy.Part.CFrame = if dir.Magnitude > 1 then CFrame.lookAt(enemy.Pos, enemy.Pos + dir) else CFrame.new(enemy.Pos) * enemy.Part.CFrame.Rotation
	if k >= 1 then
		enemy.Move = nil
	end
end

local function minionStep(enemy, now: number)
	local brain = enemy.Brain
	local home = {}
	for i = #brain.Minions, 1, -1 do
		local item = brain.Minions[i]
		local mob = item.Mob
		if mob.Dead then
			table.remove(brain.Minions, i)
		elseif now >= item.Until then
			table.remove(brain.Minions, i)
			if mob.Rejoin then
				table.insert(home, mob.Pos) -- nhập lại vào trùm, trả máu cho trùm
				Mobs.heal(enemy, enemy.MaxHp * mob.Rejoin)
			end
			Mobs.remove(mob)
		elseif mob.Heal and now >= item.Beat then
			item.Beat = now + 1
			Mobs.heal(enemy, enemy.MaxHp * mob.Heal)
		end
	end
	if #home > 0 then
		send(enemy, { Id = 0, Heal = home })
	end
end

-- ===== Màn ra mắt =====
function BossService.inScene(player: Player): boolean
	local session = DataService.session(player)
	return session ~= nil and session.Scene ~= nil and os.clock() < session.Scene.Until
end

function BossService.endScene(player: Player)
	local session = DataService.session(player)
	if session then
		session.Scene = nil
	end
end

-- Trận đang diễn ra: trùm đã mất máu, hoặc vừa có người đánh, vừa đuổi ai đó
local function fought(enemy, now: number): boolean
	return enemy.Hp < enemy.MaxHp or next(enemy.Damagers) ~= nil or enemy.EngagedAt ~= nil and now - enemy.EngagedAt < 2.5 or enemy.Returning == true
end

local function doorStep(enemy, now: number)
	local arena, radius = enemy.Lair.Arena, enemy.Lair.Lair.Radius
	for _, info in infos do
		local player, p = info.Player, info.Pos
		local was = enemy.Inside[player]
		local inside = p.Y < 280 and info.Humanoid.Health > 0 and (Vector2.new(p.X, p.Z) - arena).Magnitude < radius + (if was then 8 else 0)
		enemy.Inside[player] = inside or nil
		if info.Scene then
			enemy.WanderTo, enemy.NextWander = nil, now + 1.5 -- có người đang xem: đứng yên
		end
		if not inside or was then
			continue
		elseif enemy.Fresh then
			enemy.Met[player] = now -- trùm trồi lên ngay trước mặt: cảnh trồi lên của client đã lo
		elseif not fought(enemy, now) and now - (enemy.Met[player] or -math.huge) > BossService.SceneAgain then
			local session = DataService.session(player)
			if session and not session.Room and not session.Afk then
				enemy.Met[player] = now
				session.Scene = { Until = now + BossService.SceneTime, Boss = enemy }
				info.Scene = true
				Net.fire(player, "BossScene", enemy.Id, BossService.SceneTime)
			end
		end
	end
	enemy.Fresh = false
end

function BossService.tick(list: { any }, now: number)
	infos = list
	for _, enemy in Mobs.List do
		if enemy.Brain then
			if enemy.Lair then
				doorStep(enemy, now)
			end
			moveStep(enemy, now)
			if #enemy.Brain.Minions > 0 then
				minionStep(enemy, now)
			end
		elseif enemy.Move then
			moveStep(enemy, now)
		end
	end
	for i = #BossService.Hazards, 1, -1 do
		local h = BossService.Hazards[i]
		if h and resolve(h, now) then
			local at = table.find(BossService.Hazards, h) -- một đòn có thể làm trận kết thúc và danh sách đổi giữa chừng
			if at then
				table.remove(BossService.Hazards, at)
			end
		end
	end
end

-- Client báo đã xem xong (hoặc bấm bỏ qua)
Net.action("BossSceneDone", function(player)
	BossService.endScene(player)
	return true
end)

return BossService
