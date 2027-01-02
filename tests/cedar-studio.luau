-- Run in Studio Edit. All instances and simulated cuts are private to the test.
local scripts=game.StarterPlayer.StarterPlayerScripts.PencilClient:Clone()
-- Studio Edit may still have the previous version of Balance cached.
local testCore=game.ReplicatedStorage.Pencil:Clone()
testCore.Name="TestCore"
testCore.Parent=scripts
scripts.Pencil.Source=scripts.Pencil.Source:gsub("game%.ReplicatedStorage%.Pencil","script.Parent.TestCore")
local B=require(testCore.Balance)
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
	local _,_,_,lo,hi=B.stroke(t,{Vector2.new(32,math.pi/6),Vector2.new(39,math.pi/6)},0,1)
	if lo then pencil:update(t,14,lo,hi) end
end
local depth=B.original(35,3)-B.radiusAt(t,35,3)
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
-- Inspect the real rendered triangles during the last deep, uneven cut.
-- A UV island must not stretch lacquer into cedar or lead out to the shell.
local sampled=0
local function checkRim()
	local checked=0
	for _,piece in pencil.detail do
		if piece.origin~=0 then continue end
		local em=piece.mesh
		for _,face in em:GetFaces() do
			local ids=em:GetFaceVertices(face)
			local a,b,c=em:GetPosition(ids[1]),em:GetPosition(ids[2]),em:GetPosition(ids[3])
			if (b-a):Cross(c-a).Magnitude<1e-6 then continue end
			local uv=em:GetFaceUVs(face)
			for k,id in ids do
				local p=piece.part.CFrame:PointToWorldSpace(em:GetPosition(id))
				if p.X<22.999 or p.X>24.001 then continue end
				local r=math.sqrt((p.Y-B.axis)^2+p.Z^2)
				local v=em:GetUV(uv[k]).Y
				assert(v>=.42 or r>7.72,"lacquer across cut at radius "..r)
				assert(v<.82 or r<1.90,"graphite across wood at radius "..r)
				checked+=1
			end
		end
	end
	assert(checked>100)
	sampled+=checked
end
local point=aim()
local _,w,g,lo,hi=B.stroke(t,{point,point+Vector2.new(.32,0)},0,1)
assert(lo==0 and hi==0 and w==0 and g>0)
pencil:update(t,0,lo,hi)
for x=0,B.shoulder(t)-1 do
	for k=0,300 do
		local a=k%12*math.pi/6-math.pi
		local path={Vector2.new(x,a),Vector2.new(x,a+math.pi/12),Vector2.new(x,a+math.pi/6)}
		B.stroke(t,path,5,1)
		if x==B.shoulder(t)-1 and t.front==x and k%3==0 then
			pencil:update(t,0,x,x+1)
			checkRim()
		end
		if t.front>x then break end
	end
	assert(t.front==x+1,"unfinished ring")
	pencil:update(t,0,x,x+1)
end
check(1800)
check(3590)
check(0)
-- The cap is physically present across the seam, but is no longer
-- accepted as a cut target. Its surrounding side remains selectable.
for _,r in {.1,1.3,2.4,6.6} do
	local ray={Origin=Vector3.new(t.front-8,B.axis+.01,r),Direction=Vector3.xAxis}
	local found=false
	for _,piece in pencil.detail do
		local hit=piece:ray(ray)
		if hit and math.abs(hit.X-t.front)<.001 then found=true end
	end
	assert(found and not pencil:pick(ray),"flat cap missing or still cuttable")
end
local side=pencil:pick({Origin=Vector3.new(t.front+4,B.axis+.1,18),Direction=-Vector3.zAxis})
assert(side and side.X>t.front)
assert(sampled>0)
local result={rimSamples=sampled,sideDepth=depth,front=t.front,wood=readRed(.62),graphite=readRed(.91),enamel=readRed(.25),segments=B.total/24,
	color=tostring(finish.color.Size),normal=tostring(surface.NormalMapContent.Object.Size)}
root:Destroy()
scripts:Destroy()
return result
