-- Chỗ kiếm một món đồ: chữ ngắn để ghi lên nút và hành động mở đúng cửa sổ hoặc chỉ đường tới khu chợ bán nó.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local Folk = require(Shared.Config.Folk)
local Markets = require(Shared.Config.Markets)
local Quests = require(Shared.Config.Quests)
local Raids = require(Shared.Config.Raids)
local Guide = require(script.Parent.Parent.Controllers.Guide)
local Manager = require(script.Parent.Manager)
local Toast = require(script.Parent.Toast)

local Source = {}
local WAY = Color3.fromRGB(46, 150, 190)

local function where(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position else nil
end
-- Khu chợ đang đứng, nil = không ở chợ nào
function Source.here()
	return Markets.near(where())
end
function Source.inTown(): boolean
	return Markets.inTown(where())
end

-- Theo dấu đúng một NPC: đóng cửa sổ và báo tên người cần tìm
function Source.person(place: string, key: string)
	local name = Guide.person(place, key)
	if name then
		Toast.show(`Follow the red dot to {name}`, "info")
		Manager.close()
	end
end

-- Người câu cá gần nhất
function Source.angler()
	local at = where()
	local land = if at then Folk.angler(at) else nil
	if land then
		Source.person(land, "fish")
	end
end

-- Chỉ đường tới khu chợ, bám đúng người bán: "weapon" | "item" | "egg" | "forge" | "craft"
function Source.market(id: string, key: string): (string, Color3, () -> ())
	return "📍 " .. Markets.ById[id].Name, WAY, function()
		Source.person(id, key)
	end
end

-- Vũ khí chưa có: trả về chữ, màu, hàm mở cửa sổ. nil = đang đứng đúng khu chợ bán nó, mua được ngay
function Source.weapon(def): (string?, Color3?, (() -> ())?)
	if def.Craft then
		return "🔨 Craft from ores", Color3.fromRGB(222, 118, 40), function()
			Manager.open("Craft", { Zone = def.Craft, Id = def.Id })
		end
	end
	if def.Boss then
		return "👑 " .. Enemies.ById[def.Boss].Name, Color3.fromRGB(146, 92, 255), function()
			Manager.open("Events", "boss")
		end
	elseif def.Raid then
		return "🐲 " .. Raids.ById[def.Raid].Name .. " raid", Color3.fromRGB(214, 64, 108), function()
			Manager.open("Modes", { Mode = "raid", Raid = def.Raid })
		end
	elseif def.Floor then
		return `🗼 Tower floor {def.Floor}`, Color3.fromRGB(58, 140, 214), function()
			Manager.open("Modes", { Mode = "tower" })
		end
	elseif def.Quest then
		return "📜 " .. Quests.Main[Quests.ByWeapon[def.Id]].Name, Color3.fromRGB(214, 140, 40), function()
			Manager.open("Quests", "quest")
		end
	elseif def.Merchant then
		return "🧿 Travelling Market", Color3.fromRGB(196, 74, 96), function()
			Manager.open("Merchant")
		end
	end
	local market = Source.here()
	if not market or market.Id ~= def.Zone then
		return Source.market(def.Zone, "weapon")
	end
	return nil
end

return Source
