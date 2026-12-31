-- Quái thường ra chiêu (số liệu ở Config/MobSkills). Vùng trúng, hẹn giờ và gói gửi client dùng chung với trùm (BossService), nên nút AUTO cũng né được.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.MobSkills)
local WorldMap = require(Shared.WorldMap)
local BossService = require(script.Parent.BossService)

local MobSkills = {}
-- EnemyService đặt: độ cao mặt đất, và kẹp vị trí vào trong phòng riêng
MobSkills.ground = nil :: any
MobSkills.keep = nil :: any
local V = Vector3.new
local flat = V(1, 0, 1)
local rng = Random.new()

local function within(range: { number }): number
	return range[1] + rng:NextNumber() * (range[2] - range[1])
end

local function turn(dir: Vector3, a: number): Vector3
	local c, s = math.cos(a), math.sin(a)
	return V(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c)
end

-- Chỗ quái được phép nhảy, lao tới: không ra khỏi phòng, không xuống biển, không vào khu an toàn, không nhảy lên vách
local function landing(enemy, to: Vector3): Vector3
	local from = enemy.Pos
	if enemy.Group then
		return MobSkills.keep(enemy, to)
	end
	for k = 1, 0.2, -0.2 do
		local p = from:Lerp(to, k)
		if not WorldMap.isSafe(p.X, p.Z) and WorldMap.inland(p.X, p.Z) > 2 and math.abs(WorldMap.height(p.X, p.Z) - from.Y) < 7 then
			return p
		end
	end
	return from
end

-- Ra chiêu ngay vào mục tiêu ở at (test cũng gọi hàm này)
function MobSkills.cast(enemy, skill, at: Vector3, now: number)
	local ground = MobSkills.ground
	local from = V(enemy.Pos.X, ground(enemy, enemy.Pos.X, enemy.Pos.Z), enemy.Pos.Z)
	local gap = (at - from) * flat
	local dir = if gap.Magnitude > 0.5 then gap.Unit else (enemy.Part.CFrame.LookVector * flat).Unit
	local shapes, pose, busy = {}, { Kind = "slam", Time = skill.Warn } :: any, skill.Warn
	local kind = skill.Kind
	if kind == "leap" then
		local to = landing(enemy, from + dir * math.min(gap.Magnitude, skill.Reach + 4))
		to = V(to.X, ground(enemy, to.X, to.Z), to.Z)
		shapes[1] = { Kind = "circle", Pos = to, Radius = skill.Radius, At = skill.Warn, Fx = skill.Fx }
		pose = { Kind = "leap", Time = skill.Warn, High = skill.High }
		enemy.Move = { From = enemy.Pos, To = to, Start = now + skill.Warn * 0.45, Time = skill.Warn * 0.55 }
	elseif kind == "dash" then
		local to = landing(enemy, from + dir * skill.Length)
		local length = math.max(6, ((to - from) * flat).Magnitude)
		shapes[1] = { Kind = "line", Pos = from, Dir = dir, Length = length, Width = skill.Width, At = skill.Warn, Fx = skill.Fx }
		enemy.Move = { From = enemy.Pos, To = to, Start = now + skill.Warn - 0.12, Time = 0.28 }
		busy += 0.2
	elseif kind == "cone" then
		shapes[1] = { Kind = "cone", Pos = from, Dir = dir, Radius = skill.Radius + enemy.Radius, Angle = skill.Angle, At = skill.Warn, Fx = skill.Fx }
	elseif kind == "slam" then
		shapes[1] = { Kind = "circle", Pos = from, Radius = skill.Radius + enemy.Radius, At = skill.Warn, Fx = skill.Fx }
	elseif kind == "burst" then
		for i = 1, skill.Count do
			local p = from + dir * (gap.Magnitude + (i - 1) * skill.Radius * 1.3)
			shapes[i] = { Kind = "circle", Pos = V(p.X, ground(enemy, p.X, p.Z), p.Z), Radius = skill.Radius, At = skill.Warn + (i - 1) * skill.Gap, Fx = skill.Fx }
		end
		pose = { Kind = "channel", Time = skill.Warn }
	else
		for i = 1, skill.Count do
			shapes[i] = { Kind = "line", Pos = from, Dir = turn(dir, (i - (skill.Count + 1) / 2) * (skill.Step or 0)), Length = skill.Length, Width = skill.Width, At = skill.Warn, Fx = skill.Fx }
		end
		pose = { Kind = "channel", Time = skill.Warn }
	end
	enemy.Part.CFrame = CFrame.lookAt(enemy.Pos, enemy.Pos + dir)
	enemy.Casting = now + busy + Config.Rest
	enemy.NextSkill = now + skill.Cool * (0.9 + rng:NextNumber() * 0.35)
	enemy.NextAttack = math.max(enemy.NextAttack, enemy.Casting + 0.2)
	enemy.Skills = (enemy.Skills or 0) + 1
	BossService.threat(enemy, shapes, { Damage = skill.Damage, Cap = Config.Cap, Hold = skill.Hold, Slow = skill.Slow, SlowTime = skill.SlowTime }, pose, skill.Name)
end

-- EnemyService hỏi mỗi nhịp khi quái đang có mục tiêu. true = nhịp này quái đã ra chiêu
function MobSkills.act(enemy, target: Vector3, now: number): boolean
	local skill = Config.ById[enemy.Def.Id]
	if not skill or enemy.Minion then
		return false
	elseif not enemy.NextSkill then
		enemy.NextSkill = now + within(Config.First)
	end
	if now < enemy.NextSkill or ((target - enemy.Pos) * flat).Magnitude > skill.Reach + enemy.Radius or math.abs(target.Y - enemy.Pos.Y) > 14 then
		return false
	end
	MobSkills.cast(enemy, skill, target, now)
	return true
end

return MobSkills
