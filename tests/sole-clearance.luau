-- Run tools/luau.exe tests/sole-clearance.luau from the project root.
-- Exercise the production support solver. Only the CFrame operations
-- used by the module need a stand-in outside Studio.
local B=require("../src/shared/Balance")
local build=require("../src/client/Sole")
local V,dot,unit,cross=vector.create,vector.dot,vector.normalize,vector.cross
local min,max,abs=math.min,math.max,math.abs
local N=B.sides
local frame={}
local function matrix(p,x,y)
	return setmetatable({Position=p,RightVector=x,UpVector=y,LookVector=-cross(x,y)},frame)
end
function frame.__add(f,delta)
	return matrix(f.Position+delta,f.RightVector,f.UpVector)
end
getfenv(build).CFrame={fromMatrix=matrix}
local sole=build(B)

-- Independent of polygon clipping. Extremes over a triangle's projection
-- occur on its three segments inside the footprint, or at a footprint
-- corner strictly inside the triangle (test via barycentric coordinates).
local function ceiling(t,pose,scale)
	local left,right,half=-2.94*scale,2.73*scale,1.0125*scale
	local high=-math.huge
	local function edge(a,b)
		local d=b-a
		local u,v=0,1
		if d.X==0 then
			if a.X<left or a.X>right then return end
		else
			local i,j=(left-a.X)/d.X,(right-a.X)/d.X
			u,v=max(u,min(i,j)),min(v,max(i,j))
		end
		if d.Z==0 then
			if abs(a.Z)>half then return end
		else
			local i,j=(-half-a.Z)/d.Z,(half-a.Z)/d.Z
			u,v=max(u,min(i,j)),min(v,max(i,j))
		end
		if u<=v then high=max(high,a.Y+d.Y*(if d.Y>0 then v else u)) end
	end
	local function triangle(a,b,c)
		if max(a.X,b.X,c.X)<left or min(a.X,b.X,c.X)>right then return end
		if max(a.Z,b.Z,c.Z)<-half or min(a.Z,b.Z,c.Z)>half then return end
		edge(a,b) edge(b,c) edge(c,a)
		local d,e=b-a,c-a
		local det=d.X*e.Z-d.Z*e.X
		if abs(det)<1e-10 then return end
		for i=0,1 do
			local dx=(if i==0 then left else right)-a.X
			for j=-1,1,2 do
				local dz=half*j-a.Z
				local u,v=(dx*e.Z-dz*e.X)/det,(dz*d.X-dx*d.Z)/det
				if u>=0 and v>=0 and u+v<=1 then high=max(high,a.Y+u*d.Y+v*e.Y) end
			end
		end
	end
	local function project(p)
		local d=p-pose.Position
		return V(dot(d,pose.RightVector),dot(d,pose.UpVector),-dot(d,pose.LookVector))
	end
	-- A 40-stud window, deliberately much larger than the solver's search.
	local previous,row=nil,{}
	local function ring(x,radius)
		local centre=V(x,B.axisAt(t,x),0)
		for j=0,N-1 do
			local a=j*B.pitch
			local r=if x>B.total then radius or B.original(B.total,j) else B.radiusAt(t,x,j)
			row[j]=project(centre+V(0,r*math.sin(a),r*math.cos(a)))
		end
		for j=0,N-1 do
			local h=(j+1)%N
			if previous then
				triangle(previous[j],row[j],row[h])
				triangle(previous[j],row[h],previous[h])
			end
			if x<=B.total and (x==0 or x==B.total or B.progress(t,x-1)>=1 or B.progress(t,x+1)>=1) then
				triangle(row[j],row[h],project(centre))
			end
		end
		previous,row=row,previous or {}
	end
	local at=math.floor(pose.Position.X)
	for x=max(0,at-20),min(B.total,at+20) do
		if B.progress(t,x)<1 then ring(x) else previous=nil end
	end
	if at+20>=B.total then
		-- Adjacent raised bands on the brass ferrule.
		ring(B.total+.38,nil)
		for _,p in {{.63,8.06},{.81,8.07},{1,7.88},{1.19,7.83},{1.36,8.04},{1.53,8.05},{1.76,7.8},{2.36,7.79},{2.47,7.92},{5.29,7.92}} do
			ring(B.total+p[1],p[2])
		end
	end
	return high
end

local tested,lowest,maxLift=0,math.huge,0
local function run(t,x,j,level,bank)
	local angle=B.pitch*j
	local radial=V(0,math.sin(angle),math.cos(angle))
	local p=V(x,B.axisAt(t,x),0)+radial*B.sample(t,x,angle)
	local axis=V(1,0,0)
	local incline,first,last=B.incline(t,x)
	local left,right=max(first,x-.5),min(last,x+.5)
	local slope=(B.sample(t,right,angle)-B.sample(t,left,angle))/(right-left)
	local side=radial+cross(axis,radial)*bank
	local up=unit(side-(slope+incline*side.Y)*axis)
	local raw=matrix(p,unit(axis-dot(axis,up)*up),up)
	local pose,lift,peak=sole:resolve(t,raw,level)
	local again,rise,cached=sole:resolve(t,raw,level)
	assert(again==pose and rise==lift and peak==cached)
	if lift>.45 then
		assert(peak and abs(dot(peak-pose.Position,pose.UpVector)+.022*(1+.018*level)+.003)<.001,
			"hint must point to the true supporting lip")
	end
	-- Conservatively use the lowest point of the inclined blade everywhere.
	local scale=1+.018*level
	local gap=-ceiling(t,pose,scale)-.021*scale
	assert(gap>=0 and gap<math.huge,string.format("x=%g j=%g level=%d clearance=%g lift=%g",x,j,level,gap,lift))
	tested+=1 lowest=min(lowest,gap) maxLift=max(maxLift,lift)
	return lift,raw,pose
end

local flat=B.fresh()
for level=0,#B.power-1 do
	for _,x in {0,.75,3,5,12,23.98,24.01,48,3599.8} do
		for _,j in {0,3,9,19,35.8} do run(flat,x,j,level,0) end
	end
	assert(run(flat,48,3,level,0)<.04,"tool floats above flat stock")
end

-- A receding point must also support the rear of the sole where the
-- first eight slices have been removed from the original mesh.
local worn=B.fresh()
for i=0,7 do buffer.writeu16(worn.depth,2*(i*(N+1)+N),65535) end
B.prepare(worn)
assert(worn.front==8)
for _,x in {8,8.1,10,12.95,13,16,24,29} do
	for _,j in {0,3,9,19,35.8} do
		run(worn,x,j,0,0)
		run(worn,x,j,5,0)
	end
end

-- Old saves can contain a detached graphite point. A tilted plane
-- reaching across its gap must still clear the *higher* adjacent piece.
for _,endX in {4,9,16,21,25} do
	local offcut=B.fresh()
	buffer.writeu16(offcut.depth,2*((endX+1)*(N+1)+N),65535)
	B.prepare(offcut)
	assert(B.axisAt(offcut,0)<.15 and B.axisAt(offcut,endX)<=B.axisCeiling(offcut))
	for _,x in {0,endX*.5+.25,endX-.75,endX,endX+2,endX+2.25} do
		for j=0,N-1,2 do
			for _,level in {0,5} do run(offcut,x,j,level,0) end
		end
	end
end

-- Sweep through a tile join. Keep reusing an unchanged raw frame across
-- successive swipes to catch stale support on a freshly recut surface.
local realLift,peak,drift=0,"",0
for _,j in {3,18} do
	local t=B.fresh()
	local a,b=V(43,j*B.pitch,0),V(53,j*B.pitch,0)
	local _,raw,old=run(t,48,j,0,0)
	local stopped=false
	for pass=1,100 do
		local gain,w,g,lo,hi,paint=B.stroke(t,{a,b},0,1)
		if not lo then
			assert(gain==0 and w==0 and g==0 and paint==0 and not hi)
			stopped=true
			break
		end
		a,b=b,a
		sole:dirty()
		local replaced=sole:resolve(t,raw,0)
		assert(replaced~=old,"stale support after surface changed")
		old=replaced
		assert(B.progress(t,48)<1,"shaft split at the mesh seam")
		for _,x in {42.5,44,47.9,48,50,53.5} do
			local lift,_,result=run(t,x,j,pass%6,0)
			drift=max(drift,abs(result.Position.X-x))
			if lift>realLift then
				realLift=lift
				peak=string.format("pass %d, angle %d, x %.2f => %.2f",pass,j,x,result.Position.X)
			end
		end
	end
	local depth=B.original(48,j)-B.radiusAt(t,48,j)
	assert(stopped and depth>0 and depth<=B.sideDepth+1/4096,"side limit did not stop the blade")
	for _,level in {0,#B.power-1} do run(t,48,j,level,0) end
end
print(string.format("Actual strokes: maximum lift %.3f studs (%s), worst axial drift %.3f",realLift,peak,drift))
assert(drift<1.5,"the plane slid sideways past the target groove")

-- Put abrupt and oblique hollows across a tile seam and the wrap at j=0.
-- The neighbouring lip can pass between the toe, centre and corner samples.
for _,centre in {24,3552} do
	for _,depth in {.4,3.8,7.6} do
		for _,face in {0,3,17,27} do
			local t=B.fresh()
			for dx=-6,6 do
				for dj=-3,3 do
					local x,j=centre+dx,(face+dj)%N
					local amt=depth*math.clamp(2.4-abs(dx-.45*dj),0,1)*math.clamp(1.7-abs(dj),0,1)
					buffer.writeu16(t.depth,2*(x*(N+1)+j),math.floor(amt*4096))
				end
			end
			for _,dx in {-2.15,-1,0,.3,1.2,2} do
				for _,bank in {-.6,0,.5} do
					for _,level in {0,2,5} do run(t,centre+dx,face+.25*bank,level,bank) end
				end
			end
			-- Remove one full cross section, leaving two sharp end caps.
			buffer.writeu16(t.depth,2*(centre*(N+1)+N),65535)
			sole:dirty()
			for _,dx in {-1,1} do run(t,centre+dx,face,5,0) end
		end
	end
end
assert(maxLift>5,"stress cases did not exercise deep support")
assert(maxLift<10,"a tilted wall launched the tool past the lip")
print(string.format("PASS: %d poses, minimum conservative blade clearance %.5f studs, maximum lift %.3f studs",tested,lowest,maxLift))
