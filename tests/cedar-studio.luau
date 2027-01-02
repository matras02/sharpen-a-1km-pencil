-- Run in Studio Edit. All instances and simulated cuts are private to the test.
local scripts=game.StarterPlayer.StarterPlayerScripts.PencilClient:Clone()
-- Studio Edit may still have the previous version of Balance cached.
local B=require(game.ReplicatedStorage.Pencil.Balance:Clone())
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
local depth=B.original(23,3)-B.radiusAt(t,23,3)
assert(depth>0 and depth<=B.sideDepth+1/4096,"side groove exceeds the cap")
assert(t.front==0 and B.axisAt(t,0)==B.axis)
for x=19,30 do assert(B.progress(t,x)<1,"cone split off the pencil") end
check(14)
-- Aim just off the shared centre vertex, inside the small graphite disk.
local function aim()
	local p=pencil:pick({Origin=Vector3.new(t.front-8,B.axis+.01,.03),Direction=Vector3.xAxis})
	assert(p and math.abs(p.X-t.front)<.001,"ray missed the exposed end")
	return p
end
local point=aim()
for i=1,100 do
	local _,w,g,lo,hi=B.stroke(t,{point,point+Vector2.new(3,0)},0,1)
	assert(lo==0 and w==0 and g>0,"point missed the cutting edge")
	pencil:update(t,0,lo,hi)
	if t.front>0 then break end
end
assert(t.front==1 and B.progress(t,0)==1,"graphite point did not recede")
check(1800)
check(3590)
check(0)
aim()
local result={sideDepth=depth,front=t.front,wood=readRed(.62),graphite=readRed(.91),enamel=readRed(.25),segments=B.total/24,
	color=tostring(finish.color.Size),normal=tostring(surface.NormalMapContent.Object.Size)}
root:Destroy()
scripts:Destroy()
return result
