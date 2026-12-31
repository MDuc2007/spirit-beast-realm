--[[
	Nút AUTO: tự tìm quái, chạy tới, giữ khoảng cách theo kiểu đánh, tung chiêu đúng tầm, né đòn báo trước, tự đi nhận nhiệm vụ.
	- Chọn quái: gần nhất, ưu tiên quái của nhiệm vụ và quái sắp gục; đã chọn thì đánh tới cùng, không nhảy qua nhảy lại.
	  Trùm chỉ đánh khi vừa sức và ở gần, hoặc đang được theo dấu, hoặc người chơi tự đứng cạnh nó rồi bật AUTO (hay tự đi tới),
	  hoặc trong phòng dungeon, raid, tháp.
	- Né mọi đòn trong Controllers/Danger (vòng, dải, quạt, sóng thì nhảy). Chỗ áp sát bị phủ đòn thì vòng sang bên hông quái.
	- Đánh xa thì lùi khi bị áp sát. Sắp gục thì rút ra, hồi rồi đánh tiếp. AUTO không tự uống thuốc: bình máu để người chơi tự bấm.
	- Đang có nhiệm vụ diệt quái hoặc săn thì CHỈ đánh quái của việc đó (trừ con người chơi đang theo dấu, và trong phòng dungeon, raid, tháp).
	  Trùm của nhiệm vụ đang vắng hoặc còn quá mạnh thì làm việc săn trước. Không có việc nào thì đánh con nào cũng được.
	- Có nhiệm vụ cốt truyện chờ nhận mà đủ cấp thì tới NPC nhận luôn (nhiệm vụ người chơi vừa huỷ thì không tự nhận lại); không săn con nào
	  thì ghé NPC của đảo đang đứng nhận săn con hợp cấp nhất.
	- Có boss đang mặt và đủ cấp thì tới NPC nhận nhiệm vụ boss trước; boss vắng, hoặc gục hai lần vì nó, thì trả nhiệm vụ và săn quái hợp cấp.
	- Đủ cấp sang đảo mới mà không còn việc ở đảo cũ thì tự sang. Luôn đi bộ, đường xa thì cưỡi thú: AUTO không bao giờ tự dịch chuyển.
	- Combat.Job khác nil thì chặt cây, đào đá, câu cá thay cho đánh quái (Controllers/AutoGather); bị quái đánh thì đánh trả xong mới làm tiếp.
	- Chiêu đường thẳng, quạt, vùng: thử nhắm từng con rồi chọn hướng trúng nhiều con nhất.
	- Không có quái quanh đây thì tìm xa hơn, rồi quay về chỗ vừa đánh (kể cả sau khi hồi sinh).
	- Đi đường thì nhìn trước bằng tia (Controllers/Pilot): bậc thấp nhảy qua, tường và cây thì vòng, có hồ chắn thì đi quanh hồ.
	  Kẹt thì nhảy, nhảy hai lần, né sang bên, lùi lại, tìm đường khác tránh chỗ vừa kẹt; quanh quẩn lâu thì quay lại chỗ vừa đi qua rồi đi hướng khác.
	  Rơi xuống nước thì bơi tới bờ dễ lên nhất rồi bật lên.
	- Người chơi tự di chuyển thì AUTO chỉ lo đánh; đang giữ nút để ngắm chiêu thì AUTO không tung đòn chen vào.
]]
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Aim = require(Shared.Aim)
local Checkpoints = require(Shared.Config.Checkpoints)
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local Folk = require(Shared.Config.Folk)
local Net = require(Shared.Net)
local Quests = require(Shared.Config.Quests)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local AutoGather = require(script.Parent.AutoGather)
local Combat = require(script.Parent.Combat)
local Danger = require(script.Parent.Danger)
local EnemyRenderer = require(script.Parent.EnemyRenderer)
local Guide = require(script.Parent.Guide)
local Mounts = require(script.Parent.Mounts)
local Pilot = require(script.Parent.Pilot)
local Reticle = require(script.Parent.Reticle)
local Rooms = require(script.Parent.Rooms)
local Router = require(script.Parent.Router)
local State = require(script.Parent.State)
local Bosses = require(script.Parent.Parent.UI.Bosses)
local Toast = require(script.Parent.Parent.UI.Toast)
local Travel = require(script.Parent.Parent.UI.Travel)

local AutoFight = {
	Doing = "", -- đang làm gì, để nút AUTO hiện chữ
}
local flat = Vector3.new(1, 0, 1)
local NEAR, FAR = 90, 320 -- tìm quái quanh đây trước, không có thì tìm xa
local RED = Color3.fromRGB(255, 84, 74)

local target: any = nil -- con quái đang đánh (view của EnemyRenderer)
local since, picked = 0, 0 -- lúc bắt đầu đánh con này; lần chọn gần nhất
local chosen: any = nil -- con trùm người chơi tự đi tới: đánh dù nó mạnh hơn
local skip: { [any]: number } = {} -- con quái tạm bỏ qua tới lúc nào
local spot: Vector3? = nil -- chỗ vừa đánh gần nhất
local fleeing = false -- đang rút ra hồi máu
local nextCast = 0
local trip: any = nil -- chuyến đang đi { Goal, Path?, Leg }
local later: { [string]: number } = {} -- việc không làm được, tạm bỏ tới lúc nào
local asking = false
local mounted, hurtAt, lastHealth = 0, 0, 1 -- lần gọi thú cưỡi gần nhất; lần mất máu gần nhất
local heading: Vector3?, headingUntil = nil, 0 -- đang né sang hướng này để thoát vật cản
local side = 1
local stillAt, stillSince, trapped = Vector3.zero, 0, 0 -- canh quanh quẩn một chỗ
local rests: { [string]: number } = {} -- boss nào vừa thua: tới giờ này mới nhận lại nhiệm vụ của nó
local losses: { [string]: number } = {} -- số lần gục khi đang làm nhiệm vụ boss đó
local emptyAt = 0 -- đứng ở sân boss mà không thấy boss từ lúc nào
local gone = 0 -- boss của nhiệm vụ vắng mặt từ lúc nào
local crumbs: { Vector3 } = {} -- những chỗ vừa đi qua được, để lùi về khi bí đường
local escape: any = nil -- đang lùi về { At, Until }
local begged = 0 -- lần gần nhất nhờ người chơi gỡ giúp
local swim: any = nil -- đang bơi vào bờ { At, Since, Skip = các bờ đã thử }

-- ===== Đi lại =====
local route: { any }?, routeGoal, leg = nil, Vector3.zero, 1
local finding = false
local sent, sentAt = Vector3.zero, 0
local walking = false
local markPos, markAt, stuck = Vector3.zero, 0, 0
local best, bestAt, bestGoal = math.huge, 0, Vector3.zero -- lần gần đích nhất, để biết đang đi mà không tới gần hơn
local routeEnd = 0 -- đường dò quanh góc kẹt: hết giờ này mà chưa xong thì bỏ
local lake, lakeAt, hopAt = false, 0, 0 -- có hồ chắn đường thẳng tới đích; lần xem gần nhất; lần nhảy gần nhất

local function rest(humanoid: Humanoid, root: BasePart)
	if walking then
		walking = false
		humanoid:MoveTo(root.Position)
	end
	route, stuck, markAt, heading = nil, 0, 0, nil
end

local function findRoute(from: Vector3, goal: Vector3)
	if finding then
		return
	end
	finding = true
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 5.5, AgentCanJump = true, WaypointSpacing = 6 })
		local ok = pcall(path.ComputeAsync, path, from, goal)
		if ok and path.Status == Enum.PathStatus.Success then
			route, routeGoal, leg = path:GetWaypoints(), goal, 2
		end
		finding = false
	end)
end

-- Đường vòng quanh hồ do Router tìm, dùng chung kiểu điểm với đường của Roblox
local function skirt(from: Vector3, goal: Vector3)
	if finding then
		return
	end
	finding = true
	task.spawn(function()
		local ok, path = pcall(Guide.plan, from * flat, goal * flat)
		if ok and #path > 0 then
			local list = {}
			for i, point in path do
				list[i] = { Position = point, Action = Enum.PathWaypointAction.Walk }
			end
			route, routeGoal, leg = list, goal, 1
		end
		finding = false
	end)
end

-- Đường thoát góc kẹt do Pilot dò quanh người
local function detour(humanoid: Humanoid, root: BasePart, goal: Vector3)
	if finding then
		return
	end
	finding = true
	task.spawn(function()
		local ok, list = pcall(Pilot.detour, humanoid, root, goal)
		if ok and list then
			route, routeGoal, leg = list, goal, 1
			routeEnd = os.clock() + 4 + #list * 0.6
			heading = nil
		end
		finding = false
	end)
end

local function hop(humanoid: Humanoid, kind: string?)
	if kind then
		humanoid.Jump = true
		if kind == "flip" then
			task.delay(0.32, Combat.flip)
		end
	end
end

-- Đi về phía goal. Trả về false khi thử mọi cách vẫn kẹt
local function walk(humanoid: Humanoid, root: BasePart, goal: Vector3): boolean
	local now = os.clock()
	-- 0,5 giây mà gần như không nhúc nhích là kẹt: nhảy; rồi vừa tìm đường vòng vừa né sang bên, lùi lại, né sang bên kia; lần 8 thì bỏ
	if not walking or markAt == 0 then
		markPos, markAt = root.Position, now
	elseif now - markAt > 0.5 then
		if ((root.Position - markPos) * flat).Magnitude < 2 then
			stuck += 1
			hop(humanoid, if stuck % 2 == 0 then "flip" else "jump")
			if stuck >= 2 then
				findRoute(root.Position, goal)
				local to = (goal - root.Position) * flat
				if to.Magnitude > 0.5 then
					to = to.Unit
					local across = Vector3.new(-to.Z, 0, to.X) * side
					heading, headingUntil = (if stuck % 3 == 0 then across * 0.5 - to else across + to * 0.2), now + 0.7
					if stuck % 3 ~= 0 then
						side = -side
					end
				end
			end
		else
			stuck = math.max(0, stuck - 1)
		end
		markPos, markAt = root.Position, now
	end
	-- vẫn chạy mà 3 giây không gần đích thêm (quanh quẩn trong góc, sau tường): dò đường ra
	local left = ((goal - root.Position) * flat).Magnitude
	if ((goal - bestGoal) * flat).Magnitude > 14 or left < best - 3 or now < routeEnd and route then
		best, bestAt, bestGoal = left, now, goal
	elseif now - bestAt > 3 or stuck == 4 then
		best, bestAt = left, now
		detour(humanoid, root, goal)
	end
	if routeEnd > 0 and now > routeEnd then
		route, routeEnd = nil, 0
	end
	if stuck >= 8 then
		stuck, heading = 0, nil
		return false
	end
	local step = goal
	if route and ((goal - routeGoal) * flat).Magnitude > 14 then
		route = nil -- đích đã đi chỗ khác
	end
	-- hồ chắn giữa đường: đi vòng, không lao xuống nước
	if not route and root.Position.Y < 280 and now - lakeAt > 0.4 then
		lakeAt = now
		lake = Pilot.crosses(root.Position, goal)
		if lake then
			skirt(root.Position, goal)
		end
	end
	if route then
		while route[leg] and ((route[leg].Position - root.Position) * flat).Magnitude < 4 do
			leg += 1
		end
		if route[leg] then
			step = route[leg].Position
			if route[leg].Action == Enum.PathWaypointAction.Jump then
				humanoid.Jump = true
			end
		else
			route, routeEnd = nil, 0
		end
	elseif lake and finding then
		step = root.Position -- chờ đường vòng, đừng bước xuống
	end
	if heading then
		if now < headingUntil then
			step = root.Position + heading * 12
		else
			heading = nil
		end
	end
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		humanoid.Jump = true -- lội sông: giữ nổi để lên được bờ bên kia
	end
	-- nhìn trước: bậc thấp thì nhảy, vật cao thì vòng qua. Đang gỡ kẹt thì cứ lao theo hướng đã chọn
	local kind
	if not heading then
		step, kind = Pilot.steer(humanoid, root, step)
		if now - hopAt > 0.7 and kind then
			hopAt = now
			hop(humanoid, kind)
		end
	end
	if not walking or (step - sent).Magnitude > 1 or now - sentAt > 1 then
		walking, sent, sentAt = true, step, now
		humanoid:MoveTo(step)
	end
	return true
end

-- ===== Chọn quái =====
-- Quái của những việc đang nhận mà làm được ngay: { [id quái] = true }, và con nên tìm tới trước. Rỗng = không có việc nào
local wants: { [string]: boolean }, lead, wantsAt = {}, nil :: any, 0
local function jobs(): ({ [string]: boolean }, any)
	local now = os.clock()
	if now - wantsAt < 0.3 and now >= wantsAt then
		return wants, lead
	end
	wants, lead, wantsAt = {}, nil, now
	local data = State.Data
	local quest = Quests.active(data)
	if quest and quest.Type == "kill" then
		local def = Enemies.ById[quest.Target]
		-- trùm: phải đang có mặt và mình không quá yếu
		if if def.Boss then def.Level <= data.Level + 5 and Bosses.alive(Bosses.ById[def.Id]) else def.Level <= data.Level + 8 and Zones.ById[def.Zone].Level <= data.Level then
			wants[def.Id], lead = true, def
		end
	elseif quest and quest.Type == "killzone" and data.Level >= Zones.ById[quest.Target].Level then
		for _, def in Enemies.ByZone[quest.Target] do
			if not def.Boss and def.Level <= data.Level + 8 then
				wants[def.Id] = true
				lead = if not lead or def.Level <= data.Level + 1 then def else lead
			end
		end
	end
	local hunt = data.Bounty.Target and Enemies.ById[data.Bounty.Target]
	if hunt and Zones.ById[hunt.Zone].Level > data.Level then
		hunt = nil -- nhân vật đang dùng chưa đủ cấp của đảo đó
	end
	if hunt and hunt.Boss then
		-- nhiệm vụ boss: boss đang có mặt thì bỏ hết việc khác mà đi đánh
		if Bosses.alive(Bosses.ById[hunt.Id]) then
			wants, lead = { [hunt.Id] = true }, hunt
		end
	elseif hunt then
		wants[hunt.Id] = true
		lead = lead or hunt
	end
	return wants, lead
end

-- Boss còn vừa sức: đủ cấp của nó và chưa vượt quá BOSS_BAND cấp
local BOSS_BAND = 5
local function fits(entry): boolean
	local level = State.Data.Level
	return level >= entry.Def.Level and level <= entry.Def.Level + BOSS_BAND
end

-- Đảo nên làm việc lúc này: đảo hợp cấp nhất. Riêng khi đang đứng ở đảo ngay trước mà boss ở đó có mặt và mình chưa qua cấp của nó
-- thì nán lại (cấp boss cao hơn cấp mở đảo kế tiếp một chút), hạ xong hoặc boss vắng thì mới đi
local function base(from: Vector3): any
	local top, here = F.topZone(State.Data.Level), WorldMap.zoneAt(from.X, from.Z)
	if here and here.Index == top.Index - 1 then
		for _, entry in Bosses.List do
			if entry.Zone.Id == here.Id and State.Data.Level <= entry.Def.Level + BOSS_BAND and entry.Def.Id ~= State.Data.Bounty.Skip and os.clock() > (rests[entry.Def.Id] or 0) and Bosses.alive(entry) then
				return here
			end
		end
	end
	return top
end

-- Không có việc gì ở đây và còn đảo hợp cấp hơn để sang: đảo đó
local function onward(from: Vector3): any
	if Rooms.Inside or from.Y > 280 or os.clock() < (later.travel or 0) then
		return nil
	end
	local _, def = jobs()
	local top, here = base(from), WorldMap.zoneAt(from.X, from.Z)
	local over = here ~= nil and here.Index > top.Index -- đang ở đảo quá cấp (vừa đổi sang nhân vật yếu hơn): phải rời đi
	if Guide.Track and not over then
		return nil
	end
	return if not def and not (here and here.Index == top.Index) then top else nil
end

-- Điểm càng nhỏ càng nên đánh; nil = không đánh con này
local function score(view, from: Vector3, range: number): number?
	local def = view.Def
	local to = view.CFrame.Position - from
	local dist = (to * flat).Magnitude - view.Radius
	if view.Dying or dist > range or (skip[view] and os.clock() < skip[view]) then
		return nil
	end
	local level = State.Data.Level
	local tracked = view == chosen or (Guide.Track ~= nil and Guide.Track.Id == def.Id)
	local value = dist + math.abs(to.Y) * 0.8
	if not Rooms.Inside and not tracked then
		local list, first = jobs()
		if list[def.Id] then
			value -= 45
		elseif first then
			return nil -- đang làm nhiệm vụ: chỉ đánh quái của nhiệm vụ
		elseif onward(from) and (dist > 16 or os.clock() - hurtAt > 4) then
			return nil -- đang trên đường sang đảo mới: chỉ trả đòn con đang đánh mình
		elseif def.Mini and dist > 16 then
			return nil -- tiểu trùm ngoài đất hoang: người chơi tự chọn đánh, AUTO chỉ trả đòn
		elseif def.Boss then
			if def.Level > level + 5 or dist > 60 then
				return nil
			end
			value += 40
		elseif view.Level > level + 8 and dist > 16 then
			return nil -- quái mạnh hơn hẳn: chỉ đánh trả khi nó đã ở sát
		end
	end
	-- con cao cấp hơn mình thì để sau, còn con vừa sức thì đánh con đó trước
	if not def.Boss and not tracked and view.Level > level + 2 then
		value += (view.Level - level - 2) * 14
	end
	if tracked then
		value -= 60
	end
	-- đứng thành bầy thì đánh lợi hơn; đang đuổi theo mình thì đánh luôn, khỏi quay lưng
	if not def.Boss then
		local mates = 0
		for _, other in EnemyRenderer.List do
			if other ~= view and not other.Dying and ((other.CFrame.Position - view.CFrame.Position) * flat).Magnitude < 13 then
				mates += 1
			end
		end
		value -= math.min(mates, 3) * 5
	end
	if dist < 14 then
		value -= 10
	end
	local max = (view.Part:GetAttribute("MaxHp") or 1) :: number
	return value - 12 * (1 - math.clamp((view.Hp or max) / math.max(1, max), 0, 1))
end

local function choose(from: Vector3, range: number): any
	local best, low = nil, math.huge
	for _, view in EnemyRenderer.List do
		local value = score(view, from, range)
		if value and value < low then
			best, low = view, value
		end
	end
	return best, low
end

-- Con trùm ngay cạnh người chơi
local function beside(from: Vector3): any
	for _, view in EnemyRenderer.List do
		if view.Def.Boss and not view.Dying and ((view.CFrame.Position - from) * flat).Magnitude - view.Radius < 42 then
			return view
		end
	end
	return nil
end

local function alive(view): boolean
	return view ~= nil and not view.Dying and view.Part.Parent ~= nil
end

local function pick(from: Vector3, reach: number)
	local now = os.clock()
	if alive(target) then
		-- đánh mãi không mất máu (kẹt sau tường, khiên): bỏ một lúc
		local mine = score(target, from, FAR)
		if not mine or (now - math.max(since, target.LastHit) > 7 and ((target.CFrame.Position - from) * flat).Magnitude - target.Radius < reach) then
			skip[target] = now + 8
			target = nil
		elseif now - picked > 0.6 then
			picked = now
			local best, value = choose(from, NEAR)
			if best and best ~= target and value < mine - 22 then
				target, since = best, now
			end
		end
	else
		target = nil
	end
	if not target then
		target = choose(from, NEAR) or choose(from, FAR)
		since, picked = now, now
		for view in skip do
			if view.Dying or now > skip[view] then
				skip[view] = nil
			end
		end
	end
end

-- ===== Chiêu =====
local HOLD = { rain = true, vortex = true, zone = true, turret = true, leap = true } -- đánh cả vùng: đặt vào chỗ đông nhất

-- Số quái trong bán kính radius quanh at
local function around(at: Vector3, radius: number): number
	local n = 0
	for _, view in EnemyRenderer.List do
		if not view.Dying and ((view.CFrame.Position - at) * flat).Magnitude < radius + view.Radius then
			n += 1
		end
	end
	return n
end

-- Chỗ nên đặt chiêu vùng: con quái có nhiều quái khác quanh nó nhất, vẫn trong tầm
local function crowd(from: Vector3, reach: number, radius: number): (Vector3, number)
	local best, most = target.CFrame.Position, around(target.CFrame.Position, radius)
	for _, view in EnemyRenderer.List do
		if not view.Dying and ((view.CFrame.Position - from) * flat).Magnitude < reach then
			local n = around(view.CFrame.Position, radius)
			if n > most then
				best, most = view.CFrame.Position, n
			end
		end
	end
	return best, most
end

-- Hướng nhắm trúng nhiều quái nhất cho chiêu đường thẳng, quạt: thử nhắm từng con, con đang đánh được ưu tiên
local function sweep(from: Vector3, aim): Vector3
	local best, most = target.CFrame.Position, 0
	for _, view in EnemyRenderer.List do
		local to = (view.CFrame.Position - from) * flat
		if view.Dying or to.Magnitude > aim.Reach + view.Radius or to.Magnitude < 0.5 then
			continue
		end
		local look, n = to.Unit, if view == target then 0.5 else 0
		for _, other in EnemyRenderer.List do
			local d = (other.CFrame.Position - from) * flat
			local along = d:Dot(look)
			if other.Dying or along < 0 or d.Magnitude > aim.Reach + other.Radius then
				continue
			end
			local hit = if aim.Kind == "cone" then math.deg(math.acos(math.clamp(along / math.max(0.1, d.Magnitude), -1, 1))) <= (aim.Arc or 90) / 2 else (d - look * along).Magnitude <= aim.Width / 2 + other.Radius
			if hit then
				n += if other == target then 1.6 else 1
			end
		end
		if n > most then
			best, most = view.CFrame.Position, n
		end
	end
	return best
end

-- Có nên dùng chiêu này lúc này không; trả về điểm nhắm
local function use(skill, slot: number, root: BasePart, humanoid: Humanoid, gap: number, moving: boolean): Vector3?
	local aim = Aim.of(skill)
	local from, at = root.Position, target.CFrame.Position
	local health = humanoid.Health / math.max(1, humanoid.MaxHealth)
	local max = (target.Part:GetAttribute("MaxHp") or 1) :: number
	local left = (target.Hp or max) / math.max(1, max)
	local tough = target.Def.Boss or target.Elite
	if skill.Pattern == "heal" then
		return if health < 0.7 then at else nil
	elseif skill.Pattern == "guard" or skill.Pattern == "buff" then
		return if gap < 26 and (tough or health < 0.75 or around(from, 26) >= 2) then at else nil
	end
	-- sắp gục thì đánh thường cho xong, để dành chiêu
	if left < 0.18 and not tough and around(at, 12) < 2 then
		return nil
	end
	local crowded = around(at, 14)
	if slot == 4 and not (tough or crowded >= 2 or left > 0.55) then
		return nil -- chiêu cuối dành cho trùm, đám đông hoặc con còn nhiều máu
	end
	if aim.Kind == "self" then
		return if around(from, aim.Radius * 0.85) >= 1 then at else nil
	elseif aim.Kind == "point" then
		if gap > aim.Reach then
			return nil
		end
		return if HOLD[skill.Pattern] then (crowd(from, aim.Reach, aim.Radius)) else at
	end
	if skill.Pattern == "flurry" and moving then
		return nil
	end
	if skill.Pattern == "dash" and (moving or gap > aim.Reach * 0.9) then
		return nil
	end
	if gap > aim.Reach * 0.92 then
		return nil
	end
	return if aim.Kind == "shot" or skill.Pattern == "dash" then at else sweep(from, aim)
end

local function cast(root: BasePart, humanoid: Humanoid, gap: number, danger: boolean)
	local now = os.clock()
	if now < nextCast then
		return
	end
	for slot = 4, 1, -1 do
		local skill = Combat.ready(slot)
		-- đang phải né thì không dùng chiêu làm mình lao đi
		if skill and not (danger and (skill.Pattern == "dash" or skill.Pattern == "leap")) then
			local goal = use(skill, slot, root, humanoid, gap, danger)
			if goal and Combat.skill(slot, goal, nil, true) then
				nextCast = now + 0.55
				return
			end
		end
	end
end

-- ===== Đứng ở đâu =====
-- Chỗ này sắp trúng đòn không
local function risky(at: Vector3): boolean
	return Danger.at(at) ~= nil
end

-- Chỗ đứng đánh cách tâm quái far stud: thẳng phía mình, bị đòn phủ thì vòng dần sang hai bên. nil = quanh quái chưa chỗ nào yên
local function footing(from: Vector3, at: Vector3, far: number): Vector3?
	local to = (from - at) * flat
	local base = if to.Magnitude > 0.5 then math.atan2(to.Z, to.X) else 0
	for _, turn in { 0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6 } do
		local a = base + turn
		local spotAt = Vector3.new(at.X + math.cos(a) * far, from.Y, at.Z + math.sin(a) * far)
		if not risky(spotAt) then
			return spotAt
		end
	end
	return nil
end

-- Hướng tránh xa đám quái quanh đây, cho lúc rút lui
local function away(from: Vector3): (Vector3?, number)
	local push, near = Vector3.zero, math.huge
	for _, view in EnemyRenderer.List do
		local d = (from - view.CFrame.Position) * flat
		if not view.Dying and d.Magnitude < 60 and d.Magnitude > 0.1 then
			push += d.Unit / math.max(4, d.Magnitude)
			near = math.min(near, d.Magnitude - view.Radius)
		end
	end
	return if push.Magnitude > 1e-3 then push.Unit else nil, near
end

-- ===== Một nhịp =====
local function stop()
	local humanoid, root = Combat.parts()
	if humanoid and root then
		rest(humanoid, root)
	end
	walking, target, route, fleeing, trip = false, nil, nil, false, nil
	heading, trapped, stillSince = nil, 0, 0
	escape, swim, lake = nil, nil, false
	table.clear(crumbs)
	AutoGather.reset()
	table.clear(later)
	Reticle.mark(nil)
	AutoFight.Doing = ""
end

-- ===== Đi nhận nhiệm vụ =====
local ERRAND = 700 -- NPC săn quái ở xa hơn chừng này thì không bõ chạy tới

-- Bỏ đường đang đi: đánh dấu chỗ kẹt, lùi về chỗ vừa đi qua, rồi tìm đường khác tới goal
local function reroute(root: BasePart, goal: Vector3?, tries: number)
	local from = root.Position
	if from.Y < 280 then
		local to = if goal then (goal - from) * flat else Vector3.zero
		Router.avoid(if to.Magnitude > 1 then from + to.Unit * 12 else from)
	end
	route, heading, stuck = nil, nil, 0
	local back = nil
	for i = #crumbs, 1, -1 do
		local gap = ((crumbs[i] - from) * flat).Magnitude
		if gap > 12 + tries * 8 then
			back = crumbs[i]
			break
		end
	end
	if not back then
		local a = math.random() * math.pi * 2
		back = from + Vector3.new(math.cos(a), 0, math.sin(a)) * (16 + tries * 8)
	end
	escape = { At = back, Until = os.clock() + 2.5 + tries }
	if goal then
		local mine: any = { Goal = goal, Leg = 1, Tries = tries }
		trip = mine
		task.spawn(function()
			local ok, path = pcall(Guide.plan, (back :: Vector3) * flat, goal * flat)
			mine.Path = if ok and #path > 0 then path else { goal }
		end)
	end
end

-- Chạy tới goal theo đường của Router. Trả về "there", "going" hoặc "lost"
local function trek(humanoid: Humanoid, root: BasePart, goal: Vector3, close: number): string
	local from = root.Position
	if ((goal - from) * flat).Magnitude < close then
		trip = nil
		rest(humanoid, root)
		return "there"
	end
	if not trip or ((trip.Goal - goal) * flat).Magnitude > 10 then
		local mine: any = { Goal = goal, Leg = 1, Tries = 0 }
		trip = mine
		task.spawn(function()
			local ok, path = pcall(Guide.plan, from * flat, goal * flat)
			mine.Path = if ok and #path > 0 then path else { goal }
		end)
	end
	local path = trip.Path
	if not path then
		return "going"
	end
	while trip.Leg < #path and ((path[trip.Leg] - from) * flat).Magnitude < 7 do
		trip.Leg += 1
		route, stuck = nil, 0
	end
	if not walk(humanoid, root, if trip.Leg >= #path then goal else path[trip.Leg]) then
		-- kẹt thật: nhớ chỗ này để đường mới tránh ra, lùi lại rồi đi tiếp
		local tries = trip.Tries + 1
		trip = nil
		if tries > 4 then
			return "lost"
		end
		reroute(root, goal, tries)
	end
	-- đường còn dài và yên ổn thì lên thú cưỡi
	local now = os.clock()
	if not Mounts.Riding and now - mounted > 6 and now - hurtAt > 4 and ((goal - from) * flat).Magnitude > 150 and from.Y < 280 then
		mounted = now
		Mounts.press(nil, true)
	end
	if Combat.DashReady and stuck == 0 and not route and ((path[trip.Leg] - from) * flat).Magnitude > 30 and humanoid.MoveDirection.Magnitude > 0.5 then
		Combat.dash()
	end
	return "going"
end

-- Sang đảo khác mà cổng đảo đó đã mở thì dịch chuyển; cùng một đảo thì luôn đi bộ hoặc cưỡi thú. Trả về true nếu vừa bắt đầu dịch chuyển
local function cross(from: Vector3, id: string, goal: Vector3): boolean
	local now, here = os.clock(), WorldMap.zoneAt(from.X, from.Z)
	local point = Checkpoints.ById[id]
	if here and here.Id == id or not point or not Travel.unlocked(id) or Travel.Busy or now < (later.port or 0) or now - hurtAt < 3 then
		return false
	end
	-- đang đứng sát đảo rồi thì đi nốt, dịch chuyển không nhanh hơn
	if ((goal - from) * flat).Magnitude < ((goal - Checkpoints.arrival(point)) * flat).Magnitude + 150 then
		return false
	end
	later.port = now + 30
	asking, trip, spot, route, target = true, nil, nil, nil, nil
	Reticle.mark(nil)
	AutoFight.Doing = "Teleporting"
	task.spawn(function()
		local called, went = pcall(Travel.go, id)
		if not (called and went) then
			later.port = os.clock() + 90 -- máy chủ không cho: đi bộ
		end
		asking = false
	end)
	return true
end

-- Con nên nhận săn ở một vùng: trùng nhiệm vụ đang làm, không thì con cao cấp nhất mà mình vẫn vừa sức
local function prey(zoneId: string): any
	local data, best = State.Data, nil
	local quest = Quests.active(data)
	for _, def in Enemies.ByZone[zoneId] do
		if def.Boss or def.Id == data.Bounty.Skip then
			continue -- con vừa huỷ săn thì không nhận lại
		elseif quest and quest.Type == "kill" and quest.Target == def.Id then
			return def
		elseif def.Level <= data.Level + 1 and (not best or def.Level > best.Level) or not best then
			best = def
		end
	end
	return best
end

-- Boss nên nhận nhiệm vụ lúc này: ở đúng đảo đang đứng, đang có mặt, còn vừa cấp. Đã qua đảo khác hoặc vượt cấp thì thôi
local function throne(from: Vector3): any
	local here, now = WorldMap.zoneAt(from.X, from.Z), os.clock()
	for _, entry in Bosses.List do
		local id = entry.Def.Id
		if here and entry.Zone.Id == here.Id and fits(entry) and id ~= State.Data.Bounty.Skip and now > (rests[id] or 0) and Bosses.alive(entry) then
			return entry
		end
	end
	return nil
end

-- Đang giữ nhiệm vụ boss mà boss vắng, hoặc đã gục hai lần vì nó: trả nhiệm vụ để đi đánh quái hợp cấp
local function release(from: Vector3)
	local now = os.clock()
	local def = State.Data.Bounty.Target and Enemies.ById[State.Data.Bounty.Target]
	if not def or not def.Boss then
		gone = 0
		return
	end
	-- máy chủ báo boss có mặt mà tới sân vẫn không thấy: coi như vắng, để sau
	if AutoFight.Doing ~= "No monsters here" then
		emptyAt = 0
	elseif emptyAt == 0 then
		emptyAt = now
	end
	local weak = (losses[def.Id] or 0) >= 2 or emptyAt > 0 and now - emptyAt > 12
	local entry, here = Bosses.ById[def.Id], WorldMap.zoneAt(from.X, from.Z)
	local past = State.Data.Level > def.Level + BOSS_BAND or here ~= nil and here.Index > entry.Zone.Index -- vượt cấp, hoặc đã sang đảo cao hơn
	if Bosses.alive(entry) and not weak and not past then
		gone = 0
	elseif gone == 0 then
		gone = now
	elseif now - gone > 3 and not asking then -- chờ một chút: vừa hạ xong thì máy chủ đang trả thưởng
		gone, asking = 0, true
		if weak then
			losses[def.Id], rests[def.Id], emptyAt = 0, now + 900, 0
		end
		task.spawn(function()
			pcall(Net.call, "DropBounty")
			asking = false
		end)
	end
end

-- Việc cần tới gặp NPC lúc này: { Key, Zone, Hunt? } hoặc nil
local function errand(from: Vector3): any
	local data, now = State.Data, os.clock()
	if Rooms.Inside or from.Y > 280 or asking then
		return nil
	end
	local quest = Quests.Main[data.Quest.Index]
	if quest and now > (later.story or 0) then
		local zone = Zones.ById[if quest.Type == "talk" then quest.Target else quest.By or ""]
		if zone and data.Level >= zone.Level and (quest.Type == "talk" or not Quests.taken(data) and not data.Quest.Dropped) then
			return { Key = "story", Zone = zone }
		end
	end
	-- có boss vừa sức thì ưu tiên nhận nhiệm vụ boss, không có thì mới nhận săn quái hợp cấp
	local king = if data.Bounty.Target or now < (later.boss or 0) then nil else throne(from)
	if king then
		return { Key = "boss", Zone = king.Zone, Hunt = king.Def }
	end
	local here = WorldMap.zoneAt(from.X, from.Z)
	if not here or data.Level < here.Level then
		return nil
	end
	local camp = (here.Camp - Vector2.new(from.X, from.Z)).Magnitude
	if not Travel.unlocked(here.Id) and camp < ERRAND and now > (later.gate or 0) then
		return { Key = "gate", Zone = here } -- mở cổng của đảo này đã, để người chơi dịch chuyển tới được
	elseif not data.Bounty.Target and now > (later.hunt or 0) and camp < ERRAND and here.Index >= base(from).Index then
		local def = prey(here.Id)
		return def and { Key = "hunt", Zone = here, Hunt = def }
	end
	return nil
end

-- Đang đi làm việc đó thì trả về true (nhịp này không đánh)
local function visit(humanoid: Humanoid, root: BasePart, health: number): boolean
	local from = root.Position
	local busy = alive(target) and ((target.CFrame.Position - from) * flat).Magnitude - target.Radius < 16
	local task_ = errand(from)
	if not task_ or beside(from) or busy and not trip then
		return false -- đánh nốt con đang áp sát rồi mới đi
	end
	local _, near = away(from)
	if health < 0.5 and near < 26 then
		later[task_.Key] = os.clock() + 10 -- bị bám theo: quay lại đánh cho xong
		trip = nil
		return false
	end
	local gate = task_.Key == "gate"
	local at = if gate then Checkpoints.arrival(Checkpoints.ById[task_.Zone.Id]) else Folk.at(task_.Zone.Id, "npc")
	if not at then
		return false
	end
	target = nil
	Reticle.mark(nil)
	AutoFight.Doing = if gate then "To the portal" else "Getting quest"
	if not gate and cross(from, task_.Zone.Id, at) then
		return true
	end
	local state = trek(humanoid, root, at, 9)
	if state == "lost" then
		later[task_.Key] = os.clock() + 60
	elseif state == "there" and gate then
		later.gate = os.clock() + 20
	elseif state == "there" then
		asking, spot = true, nil
		task.spawn(function()
			local called, ok, message = pcall(function()
				if task_.Hunt then
					return Net.call("TakeHunt", task_.Zone.Id, task_.Hunt.Id)
				end
				return Net.call("TakeQuest", task_.Zone.Id)
			end)
			later[task_.Key] = os.clock() + (if called and ok then 3 else 60)
			asking = false
			if called and ok then
				Toast.show(message, "success")
			end
		end)
	end
	return true
end

-- Nên đi đâu khi quanh đây không còn gì để đánh: chỗ có quái của việc đang làm, không có việc nào thì sang đảo hợp cấp nhất
local function hunting(from: Vector3): (Vector3?, string?, string?)
	if Rooms.Inside or from.Y > 280 or asking or os.clock() < (later.travel or 0) then
		return nil
	end
	local _, def = jobs()
	if def then
		return Guide.nest(def), def.Zone, "Going to quest"
	end
	local top = base(from)
	local here = WorldMap.zoneAt(from.X, from.Z)
	local over = here ~= nil and here.Index > top.Index
	if Guide.Track and not over or here and here.Index == top.Index then
		return nil -- người chơi đang theo dấu thứ khác, hoặc đã ở đảo hợp cấp nhất
	end
	return Folk.at(top.Id, "npc"), top.Id, "Next island"
end

-- Quanh quẩn một chỗ trong lúc phải đi: bỏ đường cũ, lùi về chỗ vừa đi qua rồi đi hướng khác, mỗi lần lùi xa hơn
local function watch(root: BasePart)
	local now, from = os.clock(), root.Position
	local last = crumbs[#crumbs]
	if (not last or ((from - last) * flat).Magnitude > 14) and not swim then
		table.insert(crumbs, from)
		if #crumbs > 12 then
			table.remove(crumbs, 1)
		end
	end
	if not walking or stillSince == 0 or ((from - stillAt) * flat).Magnitude > 9 or AutoFight.Doing == "Fighting" or AutoFight.Doing == "Dodging" then
		if ((from - stillAt) * flat).Magnitude > 40 then
			trapped = 0
		end
		stillAt, stillSince = from, now
		return
	elseif now - stillSince < 6 then
		return
	end
	stillSince = now
	trapped += 1
	local goal = trip and trip.Goal
	trip, spot = nil, nil
	if target then
		skip[target] = now + 20
		target = nil
	end
	reroute(root, goal, math.min(trapped, 4))
	if trapped >= 5 and now - begged > 60 then
		begged = now
		Toast.show("AUTO can't find a way out. Move a little to help!", "info")
	end
end

-- Rơi xuống nước: bơi tới bờ dễ lên nhất, tới sát thì bật lên. Trả về true khi đang bơi
local function paddle(humanoid: Humanoid, root: BasePart): boolean
	if Rooms.Inside or root.Position.Y > 280 or not Pilot.wet(root) then
		swim = nil
		return false
	end
	local now, from = os.clock(), root.Position
	if swim and now - swim.Since > 7 then
		table.insert(swim.Skip, swim.At) -- bờ này không lên được: thử bờ khác
		swim.At = nil
	end
	if not swim or not swim.At then
		local tried = if swim then swim.Skip else {}
		local at = Pilot.shore(from, trip and trip.Goal or target and target.CFrame.Position, tried)
		if not at then
			return false
		end
		swim = { At = at, Since = now, Skip = tried }
		route, heading = nil, nil
	end
	AutoFight.Doing = "Swimming out"
	local to = swim.At
	local gap = ((to - from) * flat).Magnitude
	humanoid.Jump = true -- giữ nhảy thì nổi lên mặt nước
	walking, sent, sentAt, stuck = true, to, now, 0
	humanoid:MoveTo(to)
	-- mép bờ ở khoảng nửa ô trước tâm ô
	if gap < WorldMap.Cell * 0.5 + 7 and now - hopAt > 0.9 then
		hopAt = now
		Pilot.leap(humanoid, root, to)
	end
	return true
end

local function step()
	local humanoid, root = Combat.parts()
	if asking or not humanoid or not root or not State.Data then
		walking = false
		target, route = nil, nil
		Reticle.mark(nil)
		return
	end
	local from = root.Position
	local style, _, range = Combat.fighting()
	local steering = Combat.steering()
	if steering then
		walking, route = false, nil
		chosen = beside(from) or chosen
	end
	if chosen and (not alive(chosen) or ((chosen.CFrame.Position - from) * flat).Magnitude > 150) then
		chosen = nil
	end

	local out, left = Danger.safe(from), Danger.at(from) or 1
	local hop = Danger.hop(from)
	if hop and hop < 0.26 and not steering then
		humanoid.Jump = true -- vòng sóng tới chân
	end
	if out and not steering then
		AutoFight.Doing = "Dodging"
		walk(humanoid, root, out)
		-- không kịp chạy ra thì lướt
		if Combat.DashReady and left < ((out - from) * flat).Magnitude / math.max(8, humanoid.WalkSpeed) + 0.25 and humanoid.MoveDirection.Magnitude > 0.1 then
			Combat.dash()
		end
	end

	release(from)
	if not steering and paddle(humanoid, root) then
		target = nil
		Reticle.mark(nil)
		return
	end

	-- sắp gục, rút ra khỏi đám quái cho máu hồi. Trong phòng kín không có chỗ rút
	local health = humanoid.Health / math.max(1, humanoid.MaxHealth)
	if health < lastHealth - 0.001 then
		hurtAt = os.clock()
	end
	lastHealth = health
	if fleeing then
		fleeing = health < 0.55 and not Rooms.Inside
	elseif health < 0.28 and not Rooms.Inside then
		fleeing = true
	end
	if fleeing and not steering and not out then
		local dir, near = away(from)
		if dir and near < 48 then
			AutoFight.Doing = "Falling back"
			walk(humanoid, root, from + dir * 16)
		else
			AutoFight.Doing = "Recovering"
			rest(humanoid, root)
		end
		if near > 16 then
			target = nil
			Reticle.mark(nil)
			return
		end
		out = from -- quái bám sát: vừa lùi vừa đánh
	end

	if steering then
		escape = nil
	else
		watch(root)
	end
	if escape and not out then
		if os.clock() > escape.Until or ((escape.At - from) * flat).Magnitude < 4 or not walk(humanoid, root, escape.At) then
			escape = nil
			route, stuck = nil, 0
		else
			AutoFight.Doing = "Finding a way"
			return
		end
	end
	if Combat.Job then
		-- khai thác; vừa bị đánh thì trả đòn con ở sát mình đã
		local foe = nil
		if os.clock() - hurtAt < 5 then
			for _, view in EnemyRenderer.List do
				local gap = ((view.CFrame.Position - from) * flat).Magnitude - view.Radius
				if not view.Dying and gap < 24 and (not foe or gap < ((foe.CFrame.Position - from) * flat).Magnitude - foe.Radius) then
					foe = view
				end
			end
		end
		if not foe then
			target, chosen, spot = nil, nil, nil
			Reticle.mark(nil)
			if not steering and not out then
				AutoFight.Doing = AutoGather.step(humanoid, root, { trek = trek, walk = walk, rest = rest })
			end
			return
		end
		chosen = foe
	elseif not steering and not out and visit(humanoid, root, health) then
		return
	end
	pick(from, range)
	if target then
		trip = nil
	else
		Reticle.mark(nil)
		if steering or out then
			return
		end
		-- vừa hồi sinh thì về chỗ cũ trước; quanh đó hết quái mới đi tới chỗ của nhiệm vụ
		local back = spot and ((spot - from) * flat).Magnitude
		local nest, land, doing
		if not (back and back > 8 and back < 900) then
			nest, land, doing = hunting(from)
		end
		if nest and land and ((nest - from) * flat).Magnitude > 40 then
			AutoFight.Doing = doing :: string
			spot = nil
			if cross(from, land, nest) then
				return
			end
			if trek(humanoid, root, nest, 30) == "lost" then
				later.travel = os.clock() + 60
			end
			return
		end
		trip = nil
		local door = Rooms.next(root)
		local goal = door or spot
		if goal and ((goal - from) * flat).Magnitude > (if door then 1.5 else 8) and ((goal - from) * flat).Magnitude < 900 then
			AutoFight.Doing = if door then "Next room" else "Going back"
			if not walk(humanoid, root, goal) then
				spot = nil
			end
		else
			AutoFight.Doing = "No monsters here"
			rest(humanoid, root)
		end
		return
	end

	local at = target.CFrame.Position
	local gap = ((at - from) * flat).Magnitude - target.Radius
	Reticle.mark(at, target.Radius + 1.5, RED)
	if gap < range then
		spot = from
	end
	local waiting = out ~= nil
	if not out and not steering then
		-- giữ khoảng cách: cận chiến áp sát, đánh xa đứng ở hai phần ba tầm
		local shot = style.Kind == "shot"
		local ideal = if shot then range * 0.66 else math.max(1.5, range * 0.5)
		local limit = if walking then ideal else range * 0.88
		local stand = footing(from, at, ideal * 0.8 + target.Radius)
		if gap > limit and not stand then
			AutoFight.Doing = "Dodging" -- quanh quái đang phủ đòn: chờ nổ xong mới áp sát lại
			waiting = true
			rest(humanoid, root)
		elseif gap > limit then
			AutoFight.Doing = if gap > 60 then "Searching" else "Chasing"
			if not walk(humanoid, root, stand :: Vector3) then
				skip[target] = os.clock() + 12
				target = nil
				return
			end
			-- còn xa thì lướt cho nhanh; đánh trùm thì để dành cú lướt mà né
			if gap > 34 and stuck == 0 and not route and Combat.DashReady and not target.Def.Boss and humanoid.MoveDirection.Magnitude > 0.5 then
				Combat.dash()
			end
		elseif shot and gap < range * 0.28 and not Rooms.Inside then
			-- bị áp sát: lùi chéo ra, vẫn bắn
			local back = footing(from, at, ideal * 0.8 + target.Radius)
			AutoFight.Doing = "Fighting"
			if back then
				walk(humanoid, root, back)
			end
		else
			AutoFight.Doing = "Fighting"
			rest(humanoid, root)
		end
	end
	if Combat.Aiming then
		return -- người chơi đang tự ngắm
	end
	-- đang chạy né thì cận chiến không đánh, vì mỗi nhát kéo người về phía quái
	if gap <= range and (not waiting or style.Lunge == 0) then
		Combat.attack(at)
	end
	cast(root, humanoid, gap, waiting)
end

function AutoFight.start()
	local on, ran, acc = false, false, 0
	Players.LocalPlayer.CharacterRemoving:Connect(function(character)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local def = State.Data and State.Data.Bounty.Target and Enemies.ById[State.Data.Bounty.Target]
		if on and def and def.Boss and humanoid and humanoid.Health <= 0 then
			losses[def.Id] = (losses[def.Id] or 0) + 1
		end
	end)
	Combat.Changed:Connect(function()
		if Combat.Auto == on then
			return
		end
		on = Combat.Auto
		-- bật AUTO thì chạy nhanh luôn; tắt thì trả lại như cũ
		if on then
			ran = Combat.Sprinting
			spot = nil
			local _, root = Combat.parts()
			chosen = if root then beside(root.Position) else nil
			if not ran then
				Combat.setSprint(true)
			end
		else
			stop()
			if not ran and Combat.Sprinting then
				Combat.setSprint(false)
			end
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if on then
			if Combat.Job == "fish" then
				AutoGather.pull()
			end
			acc += dt
			if acc >= 0.1 then
				acc = 0
				step()
			end
		end
	end)
end

return AutoFight
