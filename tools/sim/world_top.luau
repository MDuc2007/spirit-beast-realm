-- Tổng số khối theo tên model ở mọi tầng trong bản đồ, lớn nhất trước: tìm chỗ tốn khối
local T=require("./common");local E=T.E;T.boot({})
local function n(x) local k=E.isA(E.D[x].class,"BasePart") and 1 or 0; for _,y in x:GetDescendants() do if E.isA(E.D[y].class,"BasePart") then k+=1 end end return k end
local sum,num={},{}
local function walk(x,path,deep) for _,y in x:GetChildren() do if #y:GetChildren()>0 and not E.isA(E.D[y].class,"BasePart") then local k=path..">"..y.Name:gsub("%d+$",""); sum[k]=(sum[k] or 0)+n(y); num[k]=(num[k] or 0)+1; if deep<3 then walk(y,k,deep+1) end end end end
local W=E.workspace:FindFirstChild("World")
for _,c in W:GetChildren() do walk(c,if c.Name:match("^%l") and c:FindFirstChild("Camp") then "zone" else c.Name,1) end
local o={}; for k,v in sum do table.insert(o,{k,v,num[k]}) end; table.sort(o,function(a,b) return a[2]>b[2] end)
for i=1,75 do if o[i] then print(o[i][2],"x"..o[i][3],o[i][1]) end end
require("@lune/process").exit(0)
