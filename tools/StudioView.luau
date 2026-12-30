-- Optional editor-only view. Run in Edit on a newly built file before Save.
-- Live MeshParts are generated from the Blender data in each client on Play.
local Core=game:GetService("ReplicatedStorage").Pencil
local C=require(Core.Craft)
require(Core.Desk)()
if workspace:FindFirstChild("EditorPreview") then workspace.EditorPreview:Destroy() end
local m=C.model(workspace,"EditorPreview")
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local function tri(a,b,c,hex)
	local ab,ac,bc=b-a,c-a,c-b
	if ab.Magnitude>ac.Magnitude and ab.Magnitude>bc.Magnitude then a,c=c,a
	elseif ac.Magnitude>ab.Magnitude and ac.Magnitude>bc.Magnitude then a,b=b,a end
	ab,ac,bc=b-a,c-a,c-b
	local right=ac:Cross(ab).Unit
	local up=bc:Cross(right).Unit
	local back=bc.Unit
	local h=math.abs(ab:Dot(up))
	for _,e in ipairs({{b,ab,1},{c,ac,-1}}) do
		local l=math.abs(e[2]:Dot(back))
		if l>.002 and h>.002 then
			local p=Instance.new("WedgePart")
			p.Size=v(.025,h,l)
			p.CFrame=CFrame.fromMatrix((a+e[1])/2,right*e[3],up,back*e[3])
			p.Color=Color3.fromHex(hex)
			p.Anchored=true p.CanCollide=false
			p.Parent=m
		end
	end
end
local center=v(0,5.2,0)
local function point(j,x)
	local a=math.pi*j/6
	local r=math.min(6,x*.4)*(if j%2==1 then .8660254 else 1)
	return center+v(x,math.sin(a)*r,math.cos(a)*r)
end
for j=0,11 do
	local a,b=point(j,3.55),point(j+1,3.55)
	local c,d=point(j,15),point(j+1,15)
	local e,f=point(j,79),point(j+1,79)
	tri(center,a,b,if j%2==0 then "343B52" else "424A60")
	tri(a,b,c,"ECAF6D") tri(b,c,d,if j%2==1 then "FFC87D" else "F1B878")
	tri(c,d,e,"FFBC14") tri(d,e,f,"FFBC14")
end
for _,t in ipairs({{84,10.3,12,"B0C7CA"},{92.5,7,11.8,"F78E87"},{80,.5,12.3,"62788E"},{81,.5,12.3,"62788E"},{87,.5,12.3,"62788E"},{88,.5,12.3,"62788E"}}) do
	C.round(m,v(t[2],t[3],t[3]),cf(t[1],5.2,0),t[4],Enum.Material.Metal)
end
local carts=require(game.StarterPlayer.StarterPlayerScripts.PencilClient.Carts)()
carts.language("ru")
carts.model.Parent=m
for _,p in ipairs(carts.model:GetDescendants()) do
	if p:IsA("MeshPart") then p:Destroy() end
end
workspace.CurrentCamera.CFrame=CFrame.lookAt(v(13,13,25),v(9,4,0))
game:GetService("ChangeHistoryService"):SetWaypoint("Manual stage")
return #workspace.DrawingDesk:GetChildren()
