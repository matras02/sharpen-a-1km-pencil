-- Run in Studio Edit. All instances and simulated cuts are private to the test.
local scripts=game.StarterPlayer.StarterPlayerScripts.PencilClient:Clone()
local B=require(game.ReplicatedStorage.Pencil.Balance)
local finish=require(scripts.Finish)()
assert(finish and finish.appearance,"No roughness map")
local surface=finish.appearance
local rough=surface.RoughnessMapContent.Object
local function readRed(v)
	local p=Vector2.new(1,math.floor(v*rough.Size.Y))
	return buffer.readu8(rough:ReadPixelsBuffer(p,Vector2.one),0)
end
assert(readRed(.62)>=245 and readRed(.91)>=240,"Glassy wood or graphite")
assert(readRed(.25)<readRed(.62),"Paint should have a different finish")
local root=Instance.new("Folder")
local pencil=require(scripts.Pencil)(root,finish)
local t=B.fresh()
local function check(x)
	pencil:update(t,x)
	local count=0
	for _,p in pencil.model:GetChildren() do
		if p:IsA("MeshPart") and (p.Name=="Lacquered cedar" or p.Name:find("Working surface")) then
			local a=assert(p:FindFirstChildOfClass("SurfaceAppearance"))
			assert(a.RoughnessMapContent.Object==rough and a.ColorMapContent.Object==finish.color)
			assert(p.Reflectance==0 and p.Material==Enum.Material.Wood)
			count+=1
		end
	end
	-- Distant cuts share a mesh with a nearby section.
	for _,piece in pencil.detail do if piece.proxy~=nil then count+=1 end end
	assert(count==B.total/24,"Uncovered section")
end
check(0)
for i=1,57 do
	local _,_,_,lo,hi=B.stroke(t,{Vector2.new(21,math.pi/6),Vector2.new(28,math.pi/6)},0,1)
	if lo then pencil:update(t,14,lo,hi) end
end
assert(B.progress(t,23)==1)
check(14)
check(1800)
check(3590)
check(0)
local result={wood=readRed(.62),graphite=readRed(.91),enamel=readRed(.25),segments=B.total/24,
	color=tostring(finish.color.Size),normal=tostring(surface.NormalMapContent.Object.Size)}
root:Destroy()
scripts:Destroy()
return result
