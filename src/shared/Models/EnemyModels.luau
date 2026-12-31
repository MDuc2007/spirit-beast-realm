--[[
	Quái dựng ở client. Mặt hướng -Z, chân ở y = 0. Mỗi con có bản thiết kế riêng theo Id trong thư mục Enemies:
	Size (1 = pixel 0.2 stud, chưa nhân Scale), Height (đỉnh đầu, stud), Draw(pen, def),
	Parents (khớp con đi theo khớp cha) và Moves (cách cử động riêng, xem animate trong EnemyRenderer).
]]
local Enemies = script.Parent.Enemies
local Brush = require(Enemies.Brush)
local Rig = require(script.Parent.Rig)

local EnemyModels = {}

local Designs: { [string]: any } = {}
for _, group in {
	require(Enemies.Meadow) :: any, require(Enemies.Forest), require(Enemies.Desert), require(Enemies.Snow), require(Enemies.Volcano), require(Enemies.Crystal), require(Enemies.Raid),
	require(Enemies.Swamp), require(Enemies.Sakura), require(Enemies.Thunder), require(Enemies.Sky),
} do
	for id, design in group do
		Designs[id] = design
	end
end

-- Quái mới chưa có bản thiết kế thì mượn dáng của con cùng Shape
local STAND_IN = {
	slime = "slime", mushroom = "mushroom", flyer = "bee", beast = "wolf", humanoid = "goblin", golem = "treant",
	crab = "beetle", spirit = "icespirit", eye = "voideye", dragon = "dragon", crystal = "raidcrystal",
}

local function designOf(def)
	return Designs[def.Look or def.Id] or Designs[STAND_IN[def.Shape]] or Designs.slime
end

function EnemyModels.rig(def, elite: boolean?)
	local design = designOf(def)
	local r = Rig.new(def.Name, def.Scale * (if elite then 1.45 else 1) * design.Size)
	design.Draw(Brush.new(r), def)
	r.Parents, r.Moves = design.Parents or {}, design.Moves or {}
	return r:build(Brush.PX, "enemy/" .. def.Id, nil, true)
end

-- Chiều cao thật của từng con (stud, chưa nhân Scale): chỗ đặt thanh máu
function EnemyModels.heightOf(def): number
	return designOf(def).Height
end

-- Theo kiểu dáng (stud, chưa nhân Scale). Radius là hitbox của máy chủ
EnemyModels.Height = { slime = 3.4, mushroom = 4, flyer = 4.8, beast = 4.2, humanoid = 6, golem = 7, crab = 3.4, spirit = 6.6, eye = 5.4, dragon = 7.8, crystal = 7 }
EnemyModels.Radius = { slime = 1.8, mushroom = 1.6, flyer = 1.6, beast = 1.9, humanoid = 1.4, golem = 2, crab = 2, spirit = 1.4, eye = 1.8, dragon = 3, crystal = 2 }

return EnemyModels
