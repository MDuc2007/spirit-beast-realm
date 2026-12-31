-- Lớp mạng mỏng: RemoteEvent theo tên + một RemoteFunction "Call" có giới hạn tần suất.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENTS = {
	-- server -> client
	"State", "Notify", "Loot", "Hits", "Swing", "Skill", "Telegraph", "OpenWindow",
	"TradeState", "TradeRequest", "Announce", "LevelUp", "BossLoot", "ModeState", "Afk", "Discover",
	"PvpHit", "PvpKill", "Hurt", "Status", "Showcase", "Checkpoint", "Blast", "QuestDone", "OreDrop",
	"BossSkill", "BossScene", "AdminLines",
	"Gather", "Fish",
	-- client -> server
	"Attack", "UseSkill", "Sprint",
}

local Net = {}
local folder: Folder
local call: RemoteFunction
local handlers = {}

if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in EVENTS do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	call = Instance.new("RemoteFunction")
	call.Name = "Call"
	call.Parent = folder
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
	call = folder:WaitForChild("Call") :: RemoteFunction
end

local function event(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

-- ===== Giới hạn tần suất (token bucket) =====
local buckets = {}
local function allow(player: Player, key: string, rate: number, burst: number): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local b = mine[key]
	if not b then
		b = { tokens = burst, at = now }
		mine[key] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.at) * rate)
	b.at = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

-- ===== Server =====
function Net.fire(player: Player, name: string, ...)
	event(name):FireClient(player, ...)
end

function Net.fireAll(name: string, ...)
	event(name):FireAllClients(...)
end

function Net.notify(player: Player, text: string, kind: string?)
	event("Notify"):FireClient(player, text, kind or "info")
end

function Net.onServer(name: string, rate: number, handler)
	event(name).OnServerEvent:Connect(function(player, ...)
		if allow(player, "e:" .. name, rate, math.max(2, rate)) then
			handler(player, ...)
		end
	end)
end

-- handler(player, ...) -> ok: boolean, result: any
function Net.action(name: string, handler)
	handlers[name] = handler
end

if RunService:IsServer() then
	call.OnServerInvoke = function(player, name, ...)
		local handler = type(name) == "string" and handlers[name]
		if not handler then
			return false, "Invalid request"
		end
		if not allow(player, "call", 12, 20) then
			return false, "Too fast, try again in a moment"
		end
		local results = table.pack(pcall(handler, player, ...))
		if not results[1] then
			warn(`[Net] {name} error: {results[2]}`)
			return false, "Something went wrong, try again later"
		end
		return table.unpack(results, 2, results.n)
	end
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

-- ===== Client =====
function Net.on(name: string, handler)
	return event(name).OnClientEvent:Connect(handler)
end

function Net.send(name: string, ...)
	event(name):FireServer(...)
end

function Net.call(name: string, ...)
	return call:InvokeServer(name, ...)
end

return Net
