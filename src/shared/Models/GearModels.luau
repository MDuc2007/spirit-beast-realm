-- Vũ khí, trang bị, phụ kiện: dùng cho Tool, trang phục nhân vật và ViewportFrame.
local Config = script.Parent.Parent.Config
local Gear = require(Config.Gear)
local Weapons = require(Config.Weapons)
local Armory = require(script.Parent.Armory)
local Forge = require(script.Parent.Forge)
local Rig = require(script.Parent.Rig)

local GearModels = {}

-- ===== Vũ khí: hình vẽ ở Forge =====
-- Hình dạng vũ khí theo kiểu đánh của nhân vật; kiểu không có trong bảng dùng hình gốc của vũ khí
local FORM = { samurai = "katana", dual = "dagger", caster = "staff", archer = "bow", brawler = "axe", lancer = "spear", dancer = "fan", reaper = "scythe", commander = "greatsword" }
GearModels.OffHand = { dual = true, dancer = true } -- cầm thêm một vũ khí ở tay trái

function GearModels.weapon(id: string, scale: number?, style: string?)
	local def = Weapons.ById[id]
	local form = style and FORM[style] or def.Type
	local r = Rig.new(def.Name, scale)
	local from, to = Forge.draw(r, def, form)
	r:build(Forge.PX, `weapon/{id}/{form}`)
	return r, from, to
end

-- Đôi cánh sau lưng nhân vật (y, z tính bằng pixel). kind: mã bộ trang bị, xem Armory.wings
function GearModels.addWings(pen, y: number, z: number, a: Color3, glow: Color3, kind: string?, b: Color3?)
	Armory.wings(pen, y, z, a, glow, kind, b)
end

-- Trang bị, phụ kiện: hình vẽ ở Armory
function GearModels.gear(setId: string, slotId: string, scale: number?)
	local set = Gear.SetById[setId]
	local r = Rig.new(set.Name, scale)
	Armory.draw(r, set, slotId)
	return r:build(Armory.PX, `gear/{setId}/{slotId}`)
end

return GearModels
