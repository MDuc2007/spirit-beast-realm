-- In vị trí các bến ra data/docks.json để đặt góc máy
local T=require("../sim/common"); T.E.load(require("@lune/process").env.RBXL)
local WM=T.mod("ReplicatedStorage.Shared.WorldMap") local t={}
for _,d in WM.Docks do table.insert(t,string.format('"%s":[%.1f,%.1f,%.3f,%.3f,%d]',d.Land,d.A.X,d.A.Y,d.Dir.X,d.Dir.Y,d.Length)) end
require("@lune/fs").writeFile("data/docks.json","{"..table.concat(t,",").."}") require("@lune/process").exit(0)
