-- Đếm số khối theo khu vực và theo loại vật
local T=require("./common");local E=T.E
local t=os.clock(); T.boot({}); print("boot",os.clock()-t)
for _,l in E.log do if l:find("World") or l:find("lỗi") or l:find("rror") then print(l) end end
local W=E.workspace:FindFirstChild("World")
local tot=0
for _,c in W:GetChildren() do local n=0; for _,x in c:GetDescendants() do if E.isA(E.D[x].class,"BasePart") then n+=1 end end; print(c.Name,n); tot+=n end
print("tổng",tot)
-- số khối nằm trong tầm tải của máy người chơi (StreamingTargetRadius 1024) khi đứng ở từng vùng
do local WM=T.WM; local most=0; for _,l in WM.Lands do local n=0; for _,x in W:GetDescendants() do if E.isA(E.D[x].class,"BasePart") then local p,s=x.Position,x.Size/2; local dx,dz=math.max(0,math.abs(p.X-l.X)-s.X),math.max(0,math.abs(p.Z-l.Z)-s.Z); if dx*dx+dz*dz<1024^2 then n+=1 end end end; most=math.max(most,n); print("  tầm tải ở",l.Id,n) end; print("tải nhiều nhất",most) end
local by={}
for _,z in T.cfg("Zones").List do for _,x in W[z.Id]:GetChildren() do local n=0; for _,y in x:GetDescendants() do if E.isA(E.D[y].class,"BasePart") then n+=1 end end; by[x.Name]=(by[x.Name] or 0)+n end
 for _,x in W[z.Id].Decor:GetChildren() do local n=#x:GetChildren(); by["d_"..x.Name]=by["d_"..x.Name] or {0,0}; by["d_"..x.Name][1]+=n; by["d_"..x.Name][2]+=1 end end
local g={}; for _,x in W.Ground:GetChildren() do local k=x.Name=="Fall" and "thác" or (x.Size.Y<0.3 and "tấm mỏng" or x.Material.Name); g[k]=(g[k] or 0)+1 end; local o={}; for k,v in g do table.insert(o,k.."="..v) end; print("đất:",table.concat(o," "))
for k,v in by do if type(v)=="table" then print(k,v[2].." cái",math.floor(v[1]/v[2]).." khối") else print(k,v) end end
require("@lune/process").exit(0)
