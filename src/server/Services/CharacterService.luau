-- Sinh nhân vật, ngoại hình anh hùng, vũ khí cầm tay, máu/tốc độ, bảng tên, dịch chuyển.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local F = require(Shared.Formulas)
local GearModels = require(Shared.Models.GearModels)
local HeroModels = require(Shared.Models.HeroModels)
local Gather = require(Shared.Config.Gather)
local Heroes = require(Shared.Config.Heroes)
local Markets = require(Shared.Config.Markets)
local Mounts = require(Shared.Config.Mounts)
local Pvp = require(Shared.Config.Pvp)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local Signal = require(Shared.Signal)
local Weapons = require(Shared.Config.Weapons)
local WorldMap = require(Shared.WorldMap)
local Quests = require(Shared.Config.Quests)
local Zones = require(Shared.Config.Zones)
local DataService = require(script.Parent.DataService)
local ProgressService = require(script.Parent.ProgressService)

local CharacterService = {
	Spawned = Signal.new(), -- (player, character): nhân vật đã tải xong, mặc đồ xong, đứng ở điểm hồi sinh
}

local RESPAWN_TIME = 4
local CALM_TIME = 4 -- vừa bị quái đánh trong ngần này giây thì nhân vật mới giữ nguyên phần trăm máu (không thì đổi nhân vật thành cách hồi máu)
local HERO_GAP = 1.5 -- hai lần đổi nhân vật cách nhau ít nhất; bấm sớm hơn thì máy chủ chờ rồi đổi, không từ chối
local SPRINT = 1.55

function CharacterService.parts(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return character, humanoid, root :: BasePart
	end
	return nil, nil, nil
end

-- Vừa đánh hoặc bị người chơi khác đánh trong 15 giây
function CharacterService.inPvp(player: Player): boolean
	local session = DataService.session(player)
	return session ~= nil and session.PvpAt ~= nil and os.clock() - session.PvpAt < Pvp.LockTime
end

-- Hệ số sát thương nhận vào khi đang bật khiên (chiêu guard)
function CharacterService.guard(player: Player): number
	local session = DataService.session(player)
	if session and session.Scene and session.Scene.Until > os.clock() then
		return 0 -- đang xem trùm ra mắt
	end
	local guard = session and session.Guard
	return if guard and guard.Until > os.clock() then 1 - guard.Reduce else 1
end

local function updateSpeed(player: Player, humanoid: Humanoid)
	local session = DataService.session(player)
	local speed = F.walkSpeed(DataService.get(player), ProgressService.bonuses(player))
	if session.Mount then
		speed = math.max(speed, Mounts.ById[session.Mount].Speed)
	elseif session.Sprint then
		speed *= SPRINT
	end
	local now = os.clock()
	if session.Rage and session.Rage.Until > now then
		speed *= 1.2
	end
	if session.Slow and session.Slow.Until > now then
		speed *= 1 - session.Slow.Power
	end
	if session.Afk or session.StunUntil and session.StunUntil > now then
		speed = 0
	end
	humanoid.WalkSpeed = speed
end

function CharacterService.refreshStats(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not humanoid then
		return
	end
	local ratio = if humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 1
	humanoid.MaxHealth = F.maxHealth(data, ProgressService.bonuses(player))
	if humanoid.Health > 0 then
		humanoid.Health = humanoid.MaxHealth * ratio
	end
	updateSpeed(player, humanoid)
end

function CharacterService.equipWeapon(player: Player)
	local data = DataService.get(player)
	local character, humanoid = CharacterService.parts(player)
	if not data or not character or not humanoid then
		return
	end
	local old = character:FindFirstChildOfClass("Tool")
	if old then
		old:Destroy()
	end
	local session = DataService.session(player)
	if session and session.Afk then
		return -- ngồi thiền ở cõi AFK thì cất vũ khí
	end
	local rig, from, to = GearModels.weapon(data.Weapon, 0.9, Heroes.ById[data.Hero].Style)
	local tool = Instance.new("Tool")
	tool.Name = "Weapon"
	tool.CanBeDropped = false
	tool.ToolTip = rig.Model.Name
	local handle = rig.Root
	handle.Name = "Handle"
	handle.Anchored = false
	handle.Massless = true
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position = Vector3.new(0, from * 0.9, 0)
	a1.Position = Vector3.new(0, to * 0.9, 0)
	a0.Parent, a1.Parent = handle, handle
	local trail = Instance.new("Trail")
	trail.Name = "Slash"
	trail.Attachment0, trail.Attachment1 = a0, a1
	-- vũ khí nâng +5, +10, +15 sáng dần: vệt chém dài và đậm màu hơn, có đèn; hạt sáng do client vẽ (Showcase)
	local def = Weapons.ById[data.Weapon]
	local glow = F.weaponGlow(F.weaponLevel(data))
	trail.Lifetime = 0.22 + glow * 0.05
	trail.LightEmission = 0.8
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), if glow > 0 then def.A else Color3.fromRGB(140, 220, 255))
	tool:SetAttribute("Glow", glow)
	tool:SetAttribute("Color", def.A)
	if glow >= 2 then
		local light = Instance.new("PointLight")
		light.Color = def.A
		light.Range = 5 + glow * 2
		light.Brightness = 0.6 + glow * 0.3
		light.Parent = handle
	end
	trail.Enabled = false
	trail.Parent = handle
	for _, part in rig.Model:GetChildren() do
		part.Parent = tool
	end
	rig.Model:Destroy()
	tool.Parent = character
	if GearModels.OffHand[Heroes.ById[data.Hero].Style] then
		CharacterService.dress(player) -- tay trái cầm cùng loại vũ khí
	end
end

-- Trang phục của nhân vật đang dùng, thay cho avatar Roblox của tài khoản
function CharacterService.dress(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	if not data or not character then
		return
	end
	local back = data.Worn.Back and data.Gear[data.Worn.Back]
	HeroModels.dress(character, data.Hero, if back then back.Set else nil, data.Weapon)
end

-- Thân người trơn, màu theo nhân vật; không có tóc, mũ, quần áo của tài khoản
local function describe(heroId: string): HumanoidDescription
	local hero = Heroes.ById[heroId]
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = hero.Skin
	desc.LeftArmColor = hero.Shirt
	desc.RightArmColor = hero.Shirt
	desc.TorsoColor = hero.Shirt
	desc.LeftLegColor = hero.Pants
	desc.RightLegColor = hero.Pants
	return desc
end

function CharacterService.applyHero(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not humanoid then
		return
	end
	local ok, err = pcall(function()
		humanoid:ApplyDescription(describe(data.Hero))
	end)
	if not ok then
		warn("[Character] ApplyDescription:", err)
	end
	if player.Character == character then
		CharacterService.dress(player)
		CharacterService.equipWeapon(player)
		CharacterService.refreshStats(player)
	end
end

-- Nhân vật có đang mang đúng trang phục không: đủ bộ, đúng nhân vật, gắn vào thân người hiện tại, không còn đồ của tài khoản
local function dressed(character: Model, heroId: string): boolean
	local costume, head = character:FindFirstChild("Costume"), character:FindFirstChild("Head") :: BasePart?
	if not costume or costume:GetAttribute("Hero") ~= heroId or not head or head.Transparency < 1 or character:FindFirstChildOfClass("Accessory") then
		return false
	end
	for _, item in costume:GetDescendants() do
		if item:IsA("WeldConstraint") and not (item.Part0 and item.Part0:IsDescendantOf(character)) then
			return false
		end
	end
	return true
end

local function nameTag(player: Player, character: Model)
	local data = DataService.get(player)
	local head = character:WaitForChild("Head", 5) :: BasePart?
	if not head or not data then
		return
	end
	local old = head:FindFirstChild("NameTag")
	if old then
		old:Destroy()
	end
	local hero = Heroes.ById[data.Hero]
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(7, 1.7)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.MaxDistance = 90
	local function line(text: string, y: number, h: number, color: Color3)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, h)
		label.Position = UDim2.fromScale(0, y)
		label.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(20, 16, 40)
		stroke.Parent = label
		label.Parent = gui
	end
	line(player.DisplayName, 0, 0.55, Color3.new(1, 1, 1))
	line(`Lv.{data.Level} • {hero.Name}`, 0.55, 0.42, Rarities[hero.Rarity].Color)
	gui.Parent = head
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end

-- Thông tin công khai để client khác vẽ pet
function CharacterService.publish(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local pets = {}
	for _, uid in data.Equipped do
		local pet = data.Pets[uid]
		if pet then
			table.insert(pets, { pet.Id, pet.Tier })
		end
	end
	player:SetAttribute("Pets", HttpService:JSONEncode(pets))
	player:SetAttribute("Level", data.Level)
	player:SetAttribute("Hero", data.Hero)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Level") :: IntValue).Value = data.Level;
		(stats:FindFirstChild("Honor") :: IntValue).Value = data.Pvp.Honor
	end
end

-- Nơi hồi sinh: đảo đang đứng có checkpoint thì ra cổng của đảo đó, còn lại (nil) về thị trấn
local function homeOf(data, character: Model): string?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local p = root.Position
	local id = if p.Y < 280 then WorldMap.landAt(p.X, p.Z) else Gather.caveAt(p) -- trong hầm mỏ: tính là đảo có hầm đó
	return if id and id ~= "hub" and Checkpoints.has(data, id) then id else nil
end

-- Mã vùng có khu trứng mà nhân vật vừa gục trên đó; nil = thị trấn, ngoài biển, đảo nhỏ, phòng riêng
local function fellIn(character: Model): string?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p = if root then root.Position else nil
	local id = if not p then nil elseif p.Y < 280 then WorldMap.landAt(p.X, p.Z) else Gather.caveAt(p)
	return if id and Markets.ById[id] then id else nil
end

-- Tạo nhân vật bằng thân người trơn của nhân vật đang dùng, nên avatar của tài khoản không hiện ra lúc nào
function CharacterService.spawn(player: Player)
	local data, session = DataService.get(player), DataService.session(player)
	if player.Parent ~= Players or not data or not session then
		return
	end
	session.Loading = true
	local ok, err = pcall(function()
		player:LoadCharacterWithHumanoidDescriptionAsync(describe(data.Hero))
	end)
	if not ok and player.Parent == Players then
		warn("[Character] LoadCharacterWithHumanoidDescription:", err)
		ok, err = pcall(function()
			player:LoadCharacterAsync()
		end)
		if not ok then
			warn("[Character] LoadCharacter:", err)
		end
	end
	session.Loading = nil
end

--[[
	Roblox chạy CharacterAdded TRƯỚC khi gắn ngoại hình, đưa nhân vật vào workspace và đặt xuống điểm hồi sinh
	(thứ tự trong tài liệu Player:LoadCharacterAsync). Mặc đồ hay dịch chuyển ngay lúc đó sẽ bị ghi đè,
	nên phải chờ spawn() xong rồi mới mặc, sau đó kiểm tra lại vài lần.
]]
local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local data, session = DataService.get(player), DataService.session(player)
	if not humanoid or not data or not session then
		return
	end
	session.SpawnedAt = os.clock()
	session.Mount = nil
	player:SetAttribute("Mount", nil)
	humanoid.MaxHealth = F.maxHealth(data, ProgressService.bonuses(player))
	humanoid.Health = humanoid.MaxHealth * (session.Wound or 1)
	session.Wound = nil
	humanoid.Died:Once(function()
		if session.Retired == character then
			return -- thân cũ bị gỡ vì đổi nhân vật, không phải gục
		end
		session.RespawnAt = homeOf(data, character)
		local zone = fellIn(character)
		session.RespawnEgg = zone ~= nil
		if zone then
			session.RespawnAt = zone -- chết trên đảo có khu trứng: về khu trứng của đảo đó, chưa mở cổng cũng được
		end
		Net.notify(player, "You were defeated! Respawning in " .. RESPAWN_TIME .. " seconds...", "error")
		task.delay(RESPAWN_TIME, function()
			if player.Character == character then -- đổi nhân vật lúc đang gục thì đã hồi sinh rồi
				CharacterService.spawn(player)
			end
		end)
	end)
	local function current(): boolean
		return player.Character == character and character.Parent ~= nil and DataService.get(player) ~= nil
	end
	local stop = os.clock() + 20
	while (session.Loading or not character.Parent) and player.Character == character and player.Parent == Players and os.clock() < stop do
		task.wait()
	end
	if not current() then
		return
	end
	if character:FindFirstChildOfClass("Accessory") then
		CharacterService.applyHero(player) -- phải dùng cách dự phòng: gỡ đồ của tài khoản trước
	else
		CharacterService.dress(player)
		CharacterService.equipWeapon(player)
		CharacterService.refreshStats(player)
	end
	nameTag(player, character)
	local id = session.RespawnAt
	if id then
		session.RespawnAt = nil
		if current() then
			session.Arriving = character -- đang chờ tải chỗ hồi sinh: chưa cho vào AFK, không thì bị kéo ra
			local yard = if session.RespawnEgg then Markets.ById[id] else nil
			if yard then
				CharacterService.teleport(player, WorldMap.ground(yard.Yard.X, yard.Yard.Y, 1), WorldMap.ground(yard.At.X * 2 - yard.Zone.Camp.X, yard.At.Y * 2 - yard.Zone.Camp.Y))
			else
				CharacterService.arrive(player, id)
			end
			if session.Arriving == character then
				session.Arriving = nil
			end
		end
	end
	session.RespawnEgg = nil
	CharacterService.Spawned:Fire(player, character)
	for _, pause in { 0.5, 1.5, 4 } do
		task.wait(pause)
		if not current() then
			return
		end
		if not dressed(character, data.Hero) then
			CharacterService.applyHero(player)
			nameTag(player, character)
		end
	end
end

-- Khoác hình nhân vật khác tại chỗ, giữ nguyên cấp (lúc chọn lối đánh khởi đầu). Không kiểm tra quyền sở hữu
function CharacterService.setHero(player: Player, heroId: string)
	DataService.set(player, "Hero", heroId)
	ProgressService.refresh(player)
	CharacterService.applyHero(player)
	if player.Character then
		nameTag(player, player.Character)
	end
end

-- Đổi nhân vật thì bỏ hết nhiệm vụ đang nhận (cốt truyện và săn), mất tiến độ; nhân vật mới nhận lại ở NPC. Phần hướng dẫn đầu game giữ nguyên
local function clearQuests(player: Player)
	local data = DataService.get(player)
	DataService.set(player, "Bounty", {})
	if not Quests.guiding(data) and Quests.Main[data.Quest.Index] then
		DataService.set(player, "Quest", { Index = data.Quest.Index, Progress = 0, Taken = false })
	end
end

-- Đổi nhân vật đang dùng: lấy cấp của nhân vật đó ra rồi hồi sinh ngay, kể cả khi đang gục. Không kiểm tra quyền sở hữu
function CharacterService.changeHero(player: Player, heroId: string)
	local session = DataService.session(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local alive = humanoid ~= nil and humanoid.Health > 0
	if alive and humanoid and os.clock() - (session.HurtAt or 0) < CALM_TIME then
		session.Wound = math.clamp(humanoid.Health / humanoid.MaxHealth, 0.05, 1)
	end
	ProgressService.swapHero(player, heroId)
	clearQuests(player)
	session.Rage, session.Guard = nil, nil
	ProgressService.refresh(player)
	if character then
		local data = DataService.get(player)
		local home = if alive then homeOf(data, character) else session.RespawnAt
		local zone = home and Zones.ById[home]
		if zone and zone.Level > data.Level then
			-- đảo này quá sức nhân vật mới: ra cổng của vùng hợp cấp, chưa mở cổng đó thì về thị trấn
			home = F.topZone(data.Level).Id
			home = if Checkpoints.has(data, home) then home else nil
			session.RespawnEgg = nil
		elseif alive then
			session.RespawnEgg = nil
		end
		session.Retired = character
		session.RespawnAt = home
		CharacterService.dismount(player)
		CharacterService.spawn(player)
	end
end

-- Vì sao chưa đổi được nhân vật; nil = đổi được
local function heroBlock(player: Player, heroId): string?
	local data, session = DataService.get(player), DataService.session(player)
	if not data or not session or type(heroId) ~= "string" or data.Heroes[heroId] == nil then
		return "You don't own this hero"
	elseif data.Hero == heroId then
		return `You are already {Heroes.ById[heroId].Name}`
	elseif session.Room and session.Room.State == "running" then
		return "Leave the room before changing heroes"
	elseif session.Afk then
		return "Leave AFK mode first"
	elseif CharacterService.inPvp(player) then
		return `You can't change heroes during a PvP fight ({math.ceil(Pvp.LockTime - (os.clock() - session.PvpAt))}s)`
	end
	return nil
end

-- Lên yên: người chơi được nâng lên bằng chiều cao yên, thuộc tính Mount cho mọi máy biết mà vẽ con thú
function CharacterService.mount(player: Player, id: string): boolean
	local session = DataService.session(player)
	local _, humanoid = CharacterService.parts(player)
	if not session or not humanoid then
		return false
	end
	CharacterService.dismount(player)
	session.Mount, session.Hip = id, humanoid.HipHeight
	humanoid.HipHeight += Mounts.ById[id].Saddle
	player:SetAttribute("Mount", id)
	updateSpeed(player, humanoid)
	return true
end

-- Xuống yên (không cưỡi thì thôi)
function CharacterService.dismount(player: Player)
	local session = DataService.session(player)
	if not session or not session.Mount then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	session.Mount = nil
	player:SetAttribute("Mount", nil)
	if humanoid then
		humanoid.HipHeight = session.Hip
		updateSpeed(player, humanoid)
	end
end

local moves: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- lượt dịch chuyển mới nhất của từng người

-- look: điểm quay mặt về khi tới nơi. Đang chờ tải mà có lượt dịch chuyển khác thì bỏ lượt này
function CharacterService.teleport(player: Player, position: Vector3, look: Vector3?)
	local character = CharacterService.parts(player)
	if character then
		local turn = (moves[player] or 0) + 1
		moves[player] = turn
		pcall(function()
			player:RequestStreamAroundAsync(position, 5)
		end)
		if moves[player] ~= turn then
			return
		end
		CharacterService.dismount(player)
		local at = position + Vector3.new(0, 4, 0)
		character:PivotTo(if look then CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)) else CFrame.new(at))
	end
end

-- Bước ra khỏi cổng dịch chuyển của một đảo
function CharacterService.arrive(player: Player, id: string)
	local point = Checkpoints.ById[id]
	local at = Checkpoints.arrival(point)
	CharacterService.teleport(player, at, at + Vector3.new(point.Dir.X, 0, point.Dir.Y))
end

function CharacterService.start()
	DataService.Loaded:Connect(function(player, data)
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		for _, name in { "Level", "Honor" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = stats
		end
		stats.Parent = player
		CharacterService.publish(player)
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		CharacterService.spawn(player)
		if F.topLevel(data) == 1 then
			task.delay(4, Net.notify, player, "Welcome to " .. "Spirit Beast Realm! Follow the road to 🌿 Green Meadow to hunt monsters.", "info")
		end
	end)

	ProgressService.Changed:Connect(function(player)
		CharacterService.refreshStats(player)
		CharacterService.publish(player)
	end)
	ProgressService.LeveledUp:Connect(function(player)
		local character, humanoid = CharacterService.parts(player)
		if character and humanoid then
			humanoid.Health = humanoid.MaxHealth
			nameTag(player, character)
		end
	end)

	Net.onServer("Sprint", 10, function(player, on)
		local session = DataService.session(player)
		local _, humanoid = CharacterService.parts(player)
		if session and humanoid then
			session.Sprint = on == true
			updateSpeed(player, humanoid)
		end
	end)

	Net.action("Teleport", function(player, id)
		local data = DataService.get(player)
		if not data then
			return false
		end
		local session = DataService.session(player)
		if session.Room and session.Room.State == "running" then
			return false, "Leave the room first"
		end
		if session.Afk then
			return false, "Leave AFK mode first"
		end
		if CharacterService.inPvp(player) then
			return false, "You can't teleport during a PvP fight"
		end
		if session.TeleportAt and os.clock() - session.TeleportAt < 3 then
			return false, "Wait a moment before teleporting again"
		end
		local point = if type(id) == "string" then Checkpoints.ById[id] else nil
		if not point then
			return false
		end
		if not Checkpoints.has(data, id) then
			return false, `Find the {point.Name} checkpoint first`
		end
		session.TeleportAt = os.clock()
		CharacterService.arrive(player, id)
		return true
	end)

	-- Client hỏi trước khi phủ màn hình, để không có cảnh chuyển mà nhân vật vẫn như cũ
	Net.action("CanEquipHero", function(player, heroId)
		local why = heroBlock(player, heroId)
		return why == nil, why
	end)

	Net.action("EquipHero", function(player, heroId)
		local why = heroBlock(player, heroId)
		if why then
			return false, why
		end
		local session = DataService.session(player)
		if session.HeroBusy then
			return false, "Already changing heroes"
		end
		session.HeroBusy = true
		local stop = os.clock() + 6
		while (session.Loading or os.clock() - (session.HeroAt or 0) < HERO_GAP) and os.clock() < stop and player.Parent == Players do
			task.wait(0.05)
		end
		why = heroBlock(player, heroId) -- trong lúc chờ có thể đã vào phòng hoặc bị người chơi khác đánh
		if why then
			session.HeroBusy = nil
			return false, why
		end
		local data = DataService.get(player)
		session.HeroAt = os.clock()
		local first = data.HeroLv[heroId] == nil
		local ok, err = pcall(CharacterService.changeHero, player, heroId)
		session.HeroBusy = nil
		if not ok then
			error(err, 0)
		end
		Net.fireAll("Showcase", player, "hero", heroId)
		return true, `You are now {Heroes.ById[heroId].Name}, Lv.{data.Level}{if first then ". Every hero levels up separately!" else ""}`
	end)

	-- Hồi máu: chậm khi giao tranh, nhanh trong khu an toàn
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local session = DataService.session(player)
				local _, humanoid, root = CharacterService.parts(player)
				if session and humanoid and root and humanoid.Health < humanoid.MaxHealth then
					local calm = os.clock() - (session.HurtAt or 0) > 6
					local rate = if WorldMap.isSafe(root.Position.X, root.Position.Z) then 0.1 elseif calm then 0.03 else 0.005
					humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * rate)
				end
			end
		end
	end)
end

return CharacterService
