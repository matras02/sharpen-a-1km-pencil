-- Build a native, saveable Studio view. The server discards it on Play.
local core=game.ReplicatedStorage.Pencil
-- Studio-only settings are persisted in the saved place.
game.Lighting.LightingStyle=Enum.LightingStyle.Realistic
game.Lighting.PrioritizeLightingQuality=true
workspace.Terrain.Decoration=true
workspace.Terrain.GrassLength=.55
local C,B=require(core.Craft),require(core.Balance)
local old=workspace:FindFirstChild("EditorPreview")
if old then old:Destroy() end
local root=C.model(workspace,"EditorPreview")
local desk=core.Desk:Clone()
desk.Parent=core
require(desk)(true)
desk:Destroy()
local pencilModel=C.model(root,"HB")
local v,at,rot=Vector3.new,CFrame.new,CFrame.Angles
local height,width=B.radius*math.cos(math.pi/6),B.radius*.5
local origin=at(0,B.axis,0)
local tipX,endX=0,21.5
local function bevel(face, start, finish, color, name)
	local delta = finish - start
	local run = endX - tipX
	local length = math.sqrt(run*run + height*height)*delta
	local center = (start+finish) * 0.5
	local plane = face * at(tipX + run*center, 0, height*center)
		* rot(0, -math.atan(height/run), 0) * at(0, 0, -0.012)
	if start > 0 then
		C.part(pencilModel, name, v(length, width*2*start, 0.024), plane, color)
	end
	for _, sign in {-1, 1} do
		local wedge = Instance.new("WedgePart")
		wedge.Name = name
		wedge.Size = v(0.024, width*delta, length)
		wedge.CFrame = plane * at(0, sign*width*center, 0)
			* rot(0, math.pi/2, 0) * rot(0, 0, if sign == 1 then 0 else math.pi)
		wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = true, false, false, false
		wedge.Color = Color3.fromHex(color)
		wedge.Material = Enum.Material.SmoothPlastic
		wedge.Parent = pencilModel
	end
end
local ratio=B.core/height
local cedar={"EFC292","D69868","D8A777","C68458","D8AA75","DEA673"}
for j=0,5 do
	local face=origin*rot(-math.pi/6+j*math.pi/3,0,0)
	bevel(face,0,ratio,if j%2==0 then "2C2B3D" else "3D3C4B","Graphite")
	bevel(face,ratio,1,cedar[j+1],"Cedar")
	for k=1,3 do
		local x0=if k==1 then endX else (k-1)*1200
		local length=1200*k-x0
		local x=x0+length*.5
		C.part(pencilModel,"Green lacquer",v(length,2*width,.12),face*at(x,0,height-.06),"235443")
		for _,s in {-1,1} do
			C.part(pencilModel,"Stripe",v(length,.52,.06),face*at(x,s*(width-.26),height),if s==1 then "386855" else "1D463A")
		end
	end
end
local mark=C.part(pencilModel,"Mark",v(19,3.8,.015),origin*rot(-math.pi/6,0,0)*at(37,0,height+.04),"FFFFFF")
mark.Transparency=1
C.label(mark,"—   C E D A R    •    HB     2    —","FFDB95",Enum.NormalId.Back,28)
C.round(pencilModel,v(7.5,15.7,15.7),origin*at(B.total+3.75,0,0),"E0AD62",Enum.Material.Metal)
C.round(pencilModel,v(8,14,14),origin*at(B.total+11.5,0,0),"A65646")
local stand=at(3,0,12.6)*rot(0,-.52,0)
for _,i in {-1,1} do C.part(root,"Leg",v(.45,3,.43),stand*at(i*4.85,1.5,0),"A45C2F",Enum.Material.Wood) end
C.part(root,"Edge",v(14.55,3.58,.65),stand*at(0,3.74,0),"744F36")
local panel=C.part(root,"Play",v(14,3.01,.71),stand*at(0,3.74,0),"202321")
C.label(panel,"F5    /    НАЧАТЬ","E0D3B7",Enum.NormalId.Back,42)
local cam=workspace.CurrentCamera
cam.FieldOfView=55
cam.CFrame=CFrame.lookAt(v(-21,14,31),v(10,6,3))
cam.Focus=at(10,6,3)
return {#workspace.DrawingDesk:GetDescendants(),#root:GetDescendants()}
