-- Bản sao dữ liệu người chơi ở client. Chỉ đọc; mọi thay đổi tới từ server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)

local State = {
	Data = nil :: any,
	Changed = Signal.new(), -- (tập khoá gốc đã đổi)
}

function State.load()
	local pending = {}
	Net.on("State", function(changes)
		if not State.Data then
			table.insert(pending, changes)
			return
		end
		State.apply(changes)
	end)
	while not State.Data do
		local ok, success, data = pcall(Net.call, "Ready")
		if ok and success then
			State.Data = data
		else
			task.wait(1)
		end
	end
	for _, changes in pending do
		State.apply(changes)
	end
end

function State.apply(changes)
	local roots = {}
	for _, change in changes do
		local path, value = change[1], change[2]
		local node = State.Data
		for i = 1, #path - 1 do
			node = node and node[path[i]]
		end
		if node then
			node[path[#path]] = value
		end
		roots[path[1]] = true
	end
	State.Changed:Fire(roots)
end

-- Gọi fn ngay và mỗi khi một trong các khoá thay đổi
function State.watch(keys: { string }, fn)
	fn(State.Data)
	return State.Changed:Connect(function(roots)
		for _, key in keys do
			if roots[key] then
				fn(State.Data)
				return
			end
		end
	end)
end

return State
