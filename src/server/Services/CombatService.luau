--[[
	Đòn đánh và kỹ năng: server tự kiểm tra tốc độ đánh, tầm đánh, hồi chiêu. Client chỉ gửi ý định.
	Kiểu đánh thường: Config/Styles. Chiêu: Config/Skills. Hệ và hiệu ứng: Config/Elements.
	Mục tiêu (hit) là quái { Enemy, Dist } hoặc người chơi { Player, Pos, Dist } khi hai bên bật PvP.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Aim = require(Shared.Aim)
local Elements = require(Shared.Config.Elements)
local F = require(Shared.Formulas)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local Styles = require(Shared.Config.Styles)
local Weapons = require(Shared.Config.Weapons)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local ProgressService = require(script.Parent.ProgressService)
local PvpService = require(script.Parent.PvpService)

local CombatService = {}
local rng = Random.new()
local SHOT_SPEED = 120 -- stud/giây của đạn đuổi
local WAVE_SPEED = 100
local LEAP_TIME = 0.55

local function heroOf(player: Player)
	return Heroes.ById[DataService.get(player).Hero]
end

local function heal(player: Player, amount: number)
	local _, humanoid = CharacterService.parts(player)
	if humanoid and amount > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
	end
end

-- Một lần ra đòn. skill = false với đòn thường; status = hiệu ứng hệ kèm theo (nil = không có)
local function newCast(player: Player, skill: boolean, status)
	return { Player = player, Skill = skill, Element = heroOf(player).Element, Status = status, Taken = {}, Pushed = {}, Drain = 0 }
end

local function statusOf(player: Player)
	return Elements.ById[heroOf(player).Element].Status
end

-- ===== Tìm mục tiêu =====
local function within(player: Player, position: Vector3, radius: number, dir: Vector3?, minDot: number?)
	local found = EnemyService.inRadius(position, radius, dir, minDot)
	local foes = PvpService.inRadius(player, position, radius, dir, minDot)
	if #foes > 0 then
		table.move(foes, 1, #foes, #found + 1, found)
		table.sort(found, function(a, b)
			return a.Dist < b.Dist
		end)
	end
	return found
end

local function placeOf(hit): Vector3
	return if hit.Enemy then hit.Enemy.Pos else hit.Pos
end

local function inLine(player: Player, origin: Vector3, look: Vector3, length: number, width: number)
	local out = {}
	for _, hit in within(player, origin, length) do
		local rel, r = placeOf(hit) - origin, if hit.Enemy then hit.Enemy.Radius else 2
		local along = rel.X * look.X + rel.Z * look.Z
		local across = math.abs(rel.X * look.Z - rel.Z * look.X)
		if along > -3 - r and across <= width / 2 + r then
			table.insert(out, hit)
		end
	end
	return out
end

local function alive(hit): boolean
	if hit.Enemy then
		return not hit.Enemy.Dead
	end
	local _, _, root = CharacterService.parts(hit.Player)
	if root then
		hit.Pos = root.Position
	end
	return root ~= nil
end

-- Danh sách mã gửi cho client: số = quái, Player = người chơi
local function idOf(hit): any
	return if hit.Enemy then hit.Enemy.Id else hit.Player
end

-- ===== Gây sát thương =====
local function strike(cast, hits, mult: number, limit: number?)
	local player = cast.Player
	local data, session = DataService.get(player), DataService.session(player)
	local _, humanoid, root = CharacterService.parts(player)
	if not data or not humanoid or not root or #hits == 0 then
		return
	end
	local bonus = ProgressService.bonuses(player)
	local fair = cast.Fair or 1 -- đánh người chơi chỉ hưởng một nửa phần cộng từ cấp chiêu
	if session.Rage and session.Rage.Until > os.clock() then
		mult *= 1 + session.Rage.Bonus
		fair *= (1 + session.Rage.Fair) / (1 + session.Rage.Bonus)
	end
	local base = F.damage(data, os.time(), bonus) * mult
	local critChance, critMult = F.critChance(data, bonus), F.critMult(bonus)
	local status = cast.Status
	local report, total = {}, 0
	for i, hit in hits do
		if limit and i > limit then
			break
		end
		local crit = rng:NextNumber() < critChance
		local enemy, foe = hit.Enemy, hit.Player
		local factor = Elements.multiplier(cast.Element, if enemy then Elements.ofEnemy(enemy.Def) else heroOf(foe).Element)
		local relation = if factor > 1 then 1 elseif factor < 1 then -1 else 0
		local dealt, share = 0, 0
		if enemy then
			dealt = EnemyService.damage(enemy, player, base * factor * (0.9 + rng:NextNumber() * 0.2) * (if crit then critMult else 1))
			if dealt > 0 then
				table.insert(report, { enemy.Id, dealt, crit, relation })
			end
		else
			dealt, share = PvpService.strike(player, foe, mult * factor * fair, crit, cast, relation)
		end
		if dealt > 0 then
			total += dealt
			local key = enemy or foe
			-- mỗi lần dùng chiêu chỉ đẩy lùi một lần; hố hút thì không đẩy
			if status and (status.Kind ~= "push" or not cast.Pushed[key] and not cast.Pull) then
				cast.Pushed[key] = true
				local from = cast.Center or root.Position
				if enemy then
					EnemyService.afflict(enemy, player, status, dealt, from)
				elseif alive(hit) then
					PvpService.afflict(player, foe, status, share, cast, from)
				end
			end
		end
	end
	if #report > 0 then
		Net.fire(player, "Hits", report)
	end
	if total > 0 then
		local steal = bonus.Lifesteal / 100 + cast.Drain + (if status and status.Kind == "drain" then status.Power else 0)
		heal(player, math.min(total * steal, humanoid.MaxHealth * 0.08))
		if status and status.Kind == "bless" and not cast.Blessed then
			cast.Blessed = true
			heal(player, humanoid.MaxHealth * status.Power)
		end
	end
end

local function flatLook(root: BasePart, dir): Vector3
	if typeof(dir) == "Vector3" and dir.X == dir.X and dir.Z == dir.Z then
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.1 and flat.Magnitude < 1e4 then
			return flat.Unit
		end
	end
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
end

local function stunned(session): boolean
	return session.StunUntil ~= nil and session.StunUntil > os.clock()
end

-- ===== Đòn thường =====
-- Mục tiêu của đạn: chỉ những ai nằm trong làn ngắm (Shared/Aim), gần đường ngắm nhất đứng đầu
local function aimed(player: Player, root: BasePart, look: Vector3, range: number)
	local found = {}
	for _, hit in within(player, root.Position, range) do
		local off = Aim.lane(root.Position, look, placeOf(hit), if hit.Enemy then hit.Enemy.Radius else 2, hit.Enemy == nil)
		if off then
			hit.Off = off + hit.Dist * 0.3
			table.insert(found, hit)
		end
	end
	table.sort(found, function(a, b)
		return a.Off < b.Off
	end)
	return found
end

-- Bắn count viên đuổi theo mục tiêu, trả về danh sách mã theo thứ tự viên
local function missiles(cast, found, count: number, gap: number, origin: Vector3, land)
	local ids = {}
	if #found == 0 then
		return ids
	end
	for i = 1, count do
		local hit = found[(i - 1) % math.min(#found, count) + 1]
		table.insert(ids, idOf(hit))
		task.delay((i - 1) * gap + (placeOf(hit) - origin).Magnitude / SHOT_SPEED, function()
			local still = alive(hit)
			land(hit, still, placeOf(hit))
		end)
	end
	return ids
end

local function onAttack(player: Player, dir)
	local data, session = DataService.get(player), DataService.session(player)
	local _, humanoid, root = CharacterService.parts(player)
	if not data or not humanoid or not root or stunned(session) then
		return
	end
	local weapon, style = Weapons.ById[data.Weapon], Styles.ById[heroOf(player).Style]
	local now = os.clock()
	if now < (session.NextSwing or 0) then
		return
	end
	-- nới 12% để bù độ trễ mạng
	CharacterService.dismount(player)
	session.NextSwing = now + 0.88 / (weapon.Speed * style.Speed)
	session.Combo = if now - (session.LastSwing or 0) < 1.2 then (session.Combo or 0) % #style.Combo + 1 else 1
	session.LastSwing = now
	local step = session.Combo
	local mult = style.Combo[step]
	local look = flatLook(root, dir)
	local cast = newCast(player, false, if step == #style.Combo then statusOf(player) else nil)
	cast.Drain = style.Drain or 0
	local range, limit = weapon.Range * style.Reach, math.max(1, weapon.Targets + style.Targets)
	local targets
	if style.Kind == "shot" then
		targets = missiles(cast, aimed(player, root, look, style.Range), style.Shots, 0, root.Position, function(hit, still, place)
			if style.Splash > 0 then
				strike(cast, within(player, place, style.Splash), mult, limit)
			elseif still then
				strike(cast, { hit }, mult)
			end
		end)
	elseif style.Kind == "line" then
		strike(cast, inLine(player, root.Position, look, range, style.Width), mult, limit)
	elseif style.Kind == "sweep" then
		strike(cast, within(player, root.Position, range), mult, limit)
	else
		strike(cast, within(player, root.Position, range, look, style.Arc), mult, limit)
	end
	for _, other in Players:GetPlayers() do
		if other ~= player or targets then
			Net.fire(other, "Swing", player, step, style.Id, targets)
		end
	end
end

-- ===== Chiêu =====
-- Mỗi mẫu nhận (cast, skill, root, look), có thể trả về danh sách mục tiêu cho client vẽ
local Patterns = {}

local function repeated(count: number, first: number, gap: number, action)
	for i = 1, count do
		task.delay(first + (i - 1) * gap, action, i)
	end
end

-- Hồi máu bản thân và người không đối địch ở quanh điểm
local function mend(player: Player, center: Vector3, range: number, share: number, notify: boolean?)
	for _, ally in Players:GetPlayers() do
		local _, humanoid, root = CharacterService.parts(ally)
		if humanoid and root and (root.Position - center).Magnitude <= range and not PvpService.hostile(player, ally) then
			heal(ally, humanoid.MaxHealth * share)
			if notify and ally ~= player then
				Net.notify(ally, player.DisplayName .. " healed you!", "success")
			end
		end
	end
end

function Patterns.beam(cast, skill, root, look)
	repeated(skill.Hits, 0, 0.16, function()
		strike(cast, inLine(cast.Player, root.Position, look, skill.Range, skill.Width), skill.Mult)
	end)
end

function Patterns.nova(cast, skill, root)
	repeated(skill.Hits, 0.15, 0.22, function()
		strike(cast, within(cast.Player, root.Position, skill.Range), skill.Mult)
	end)
end

function Patterns.rain(cast, skill, root, look)
	cast.Center = root.Position + look * cast.Reach
	repeated(skill.Hits, 0.35, 0.3, function()
		strike(cast, within(cast.Player, cast.Center, skill.Range), skill.Mult)
	end)
end

function Patterns.buff(cast, skill)
	local player = cast.Player
	DataService.session(player).Rage = { Until = os.clock() + skill.Duration, Bonus = skill.Bonus, Fair = skill.FairBonus }
	player:SetAttribute("RageUntil", workspace:GetServerTimeNow() + skill.Duration)
	CharacterService.refreshStats(player)
	task.delay(skill.Duration + 0.1, CharacterService.refreshStats, player)
end

function Patterns.heal(cast, skill, root, look)
	mend(cast.Player, root.Position, skill.Range, skill.Heal, true)
	if skill.Mult then
		Patterns.nova(cast, skill, root)
	end
end

function Patterns.wave(cast, skill, root, look)
	local origin = root.Position
	repeated(skill.Hits, 0, 0.3, function()
		local passed, length = {}, 0
		while length < skill.Range do
			length = math.min(skill.Range, length + WAVE_SPEED * 0.1)
			local fresh = {}
			for _, hit in inLine(cast.Player, origin, look, length, skill.Width) do
				local key = hit.Enemy or hit.Player
				if not passed[key] then
					passed[key] = true
					table.insert(fresh, hit)
				end
			end
			strike(cast, fresh, skill.Mult)
			task.wait(0.1)
		end
	end)
end

function Patterns.dash(cast, skill, root, look)
	local origin = root.Position
	cast.Center = origin
	repeated(skill.Hits, 0.12, 0.16, function()
		strike(cast, inLine(cast.Player, origin, look, skill.Range + 4, skill.Width), skill.Mult)
	end)
end

function Patterns.leap(cast, skill, root, look)
	-- đáp xuống điểm đã ngắm
	local origin, distance = root.Position, cast.Reach
	cast.Range = distance
	repeated(skill.Hits, LEAP_TIME, 0.2, function()
		-- lấy chỗ đáp thật của nhân vật nếu hợp lý, không thì dùng điểm đáp dự kiến
		local real = root.Position - origin
		local moved = Vector3.new(real.X, 0, real.Z).Magnitude
		cast.Center = if moved > 4 and moved < skill.Range + 10 then root.Position else origin + look * distance
		strike(cast, within(cast.Player, cast.Center, skill.Radius), skill.Mult)
	end)
end

function Patterns.vortex(cast, skill, root, look)
	local center = root.Position + look * cast.Reach
	cast.Range = cast.Reach
	local gap = skill.Duration / skill.Hits
	cast.Center, cast.Pull = center, true
	repeated(skill.Hits, gap * 0.5, gap, function()
		local found = within(cast.Player, center, skill.Radius)
		strike(cast, found, skill.Mult)
		for _, hit in found do
			if hit.Enemy then
				local to = Vector3.new(center.X - hit.Enemy.Pos.X, 0, center.Z - hit.Enemy.Pos.Z)
				if to.Magnitude > 3 then
					EnemyService.shove(hit.Enemy, to.Unit * math.min(7, to.Magnitude - 2))
				end
			end
		end
	end)
	task.delay(skill.Duration + 0.1, function()
		cast.Pull = nil
		strike(cast, within(cast.Player, center, skill.Radius), skill.Burst or skill.Mult)
	end)
end

function Patterns.zone(cast, skill, root)
	local center = root.Position
	cast.Center = center
	repeated(skill.Hits, 0.25, skill.Duration / skill.Hits, function()
		strike(cast, within(cast.Player, center, skill.Radius), skill.Mult)
		if skill.Heal then
			mend(cast.Player, center, skill.Radius, skill.Heal)
		end
	end)
end

function Patterns.volley(cast, skill, root, look)
	local found = aimed(cast.Player, root, look, skill.Range)
	return missiles(cast, found, skill.Hits, 0.07, root.Position, function(hit, still, place)
		if not still then
			hit = within(cast.Player, place, 20)[1] -- mục tiêu đã gục: đổi sang con gần đó
		end
		strike(cast, { hit }, skill.Mult)
	end)
end

function Patterns.chain(cast, skill, root, look)
	local player, ids = cast.Player, {}
	local current = aimed(player, root, look, skill.Range)[1]
	local visits = {}
	for i = 1, skill.Hits do
		if not current then
			break
		end
		local hit = current
		local key = hit.Enemy or hit.Player
		visits[key] = (visits[key] or 0) + 1
		table.insert(ids, idOf(hit))
		task.delay((i - 1) * 0.12, function()
			if alive(hit) then
				strike(cast, { hit }, skill.Mult)
			end
			if skill.Heal then
				mend(player, root.Position, 4, skill.Heal)
			end
		end)
		-- nảy sang con ít bị đánh nhất ở gần; chỉ còn một con thì đánh lại chính nó
		local best, score
		for _, other in within(player, placeOf(hit), 28) do
			local id = other.Enemy or other.Player
			local s = (visits[id] or 0) * 1000 + other.Dist + (if id == key then 500 else 0)
			if not score or s < score then
				best, score = other, s
			end
		end
		current = best
	end
	return ids
end

-- Quạt trước mặt, đi theo người
function Patterns.cone(cast, skill, root, look)
	repeated(skill.Hits, 0.08, 0.2, function()
		local cos, found = math.cos(math.rad(skill.Arc / 2)), {}
		for _, hit in within(cast.Player, root.Position, skill.Range) do
			local rel, r = placeOf(hit) - root.Position, if hit.Enemy then hit.Enemy.Radius else 2
			local flat = Vector3.new(rel.X, 0, rel.Z)
			-- sát người thì luôn trúng; con to được nới góc theo thân
			if flat.Magnitude < r + 3 or flat.Unit:Dot(look) >= cos - r / flat.Magnitude then
				table.insert(found, hit)
			end
		end
		strike(cast, found, skill.Mult)
	end)
end

-- Chuỗi nổ chạy dọc đường ngắm. Mỗi mục tiêu chỉ trúng nhịp đầu tiên chạm tới nó
function Patterns.fissure(cast, skill, root, look)
	local origin, passed = root.Position, {}
	cast.Center = origin
	repeated(skill.Hits, 0.12, 0.07, function(i)
		local fresh = {}
		for _, hit in inLine(cast.Player, origin, look, skill.Range * i / skill.Hits, skill.Width) do
			local key = hit.Enemy or hit.Player
			if not passed[key] then
				passed[key] = true
				table.insert(fresh, hit)
			end
		end
		strike(cast, fresh, skill.Mult)
	end)
end

-- Phi luân: quét lúc bay ra rồi quét lần nữa lúc bay về
function Patterns.boomerang(cast, skill, root, look)
	local origin = root.Position
	local time = skill.Range / WAVE_SPEED
	for way = 0, 1 do
		local passed = {}
		repeated(4, way * time + time / 8, time / 4, function(i)
			local fresh = {}
			local near = if way == 0 then 0 else skill.Range * (1 - i / 4)
			for _, hit in inLine(cast.Player, origin, look, if way == 0 then skill.Range * i / 4 else skill.Range, skill.Width) do
				local key, rel = hit.Enemy or hit.Player, placeOf(hit) - origin
				if not passed[key] and rel.X * look.X + rel.Z * look.Z >= near - 4 then
					passed[key] = true
					table.insert(fresh, hit)
				end
			end
			strike(cast, fresh, skill.Mult)
		end)
	end
end

-- Loạt chém rất nhanh trước mặt, đi theo người
function Patterns.flurry(cast, skill, root, look)
	repeated(skill.Hits, 0.05, 0.08, function()
		strike(cast, inLine(cast.Player, root.Position, look, skill.Range, skill.Width), skill.Mult)
	end)
end

-- Cây hoa mọc ở điểm đã ngắm, bắn gai ra quanh nó
function Patterns.turret(cast, skill, root, look)
	local center = root.Position + look * cast.Reach
	cast.Center = center
	repeated(skill.Hits, 0.3, skill.Duration / skill.Hits, function()
		strike(cast, within(cast.Player, center, skill.Radius), skill.Mult)
	end)
end

function Patterns.orbit(cast, skill, root)
	repeated(skill.Hits, 0.2, skill.Duration / skill.Hits, function()
		strike(cast, within(cast.Player, root.Position, skill.Radius), skill.Mult)
	end)
end

function Patterns.guard(cast, skill, root)
	local player = cast.Player
	DataService.session(player).Guard = { Until = os.clock() + skill.Duration, Reduce = skill.Reduce }
	player:SetAttribute("GuardUntil", workspace:GetServerTimeNow() + skill.Duration)
	if skill.Heal then
		mend(player, root.Position, 4, skill.Heal)
	end
	if skill.Mult then
		repeated(skill.Hits or 1, 0.1, 0.2, function()
			strike(cast, within(player, root.Position, skill.Radius), skill.Mult)
		end)
	end
end

-- dir: hướng ngắm. asked: số stud tới điểm ngắm, chỉ dùng cho chiêu chọn điểm (thiếu thì lấy hết tầm)
local function onSkill(player: Player, slot, dir, asked)
	local data, session = DataService.get(player), DataService.session(player)
	local _, _, root = CharacterService.parts(player)
	if not data or not root or type(slot) ~= "number" or stunned(session) then
		return
	end
	local skill = F.skills(data)[slot]
	if not skill or data.Level < skill.Level then
		return
	end
	session.Skills = session.Skills or {}
	local now = os.clock()
	if now < (session.Skills[slot] or 0) then
		return
	end
	CharacterService.dismount(player)
	session.Skills[slot] = now + F.cooldown(skill.Cooldown, ProgressService.bonuses(player)) * 0.95
	local look, origin = flatLook(root, dir), root.Position
	local cast: any = newCast(player, true, statusOf(player))
	cast.Reach, cast.Fair = Aim.distance(skill, asked), skill.Fair
	local targets = Patterns[skill.Pattern](cast, skill, root, look)
	Net.fireAll("Skill", player, {
		Pattern = skill.Pattern, Name = skill.Name, Element = cast.Element, Color = skill.Color or Elements.ById[cast.Element].Color,
		Range = cast.Range or skill.Range, Cast = cast.Reach, Width = skill.Width, Radius = skill.Radius, Hits = skill.Hits, Duration = skill.Duration, Arc = skill.Arc, Ammo = skill.Ammo, Targets = targets, Lv = skill.Lv,
	}, origin, look)
end

function CombatService.start()
	Net.onServer("Attack", 8, onAttack)
	Net.onServer("UseSkill", 6, onSkill)
end

return CombatService
