-- Shape regression for a worn point, the edge of a long hollow, and a
-- through-cut far away from the point. No Studio objects or remotes needed.
local B=require("../src/shared/Balance")
local a=math.pi/6
local function swipe(t,x,y)
	return B.stroke(t,{vector.create(x,a,0),vector.create(y,a,0)},0,1)
end
local function radii(t)
	local values={}
	for x=0,38 do
		for j=0,B.sides-1 do values[x*B.sides+j]=B.radiusAt(t,x,j) end
	end
	return values
end

local t=B.fresh()
local last=radii(t)
for i=1,100 do
	local before=t.front
	local _,w,g,lo,hi=swipe(t,0,9)
	assert(w>=0 and g>=0)
	local current=radii(t)
	for k,r in pairs(current) do
		assert(r<=last[k]+1e-6,"material grew back")
		if r~=last[k] then
			local x=math.floor(k/B.sides)
			assert(lo<=x and hi>=x,"dirty range missed the bevel")
		end
	end
	last=current
	if t.front>before then
		local x=t.front
		for j=0,B.sides-1 do
			assert(B.radiusAt(t,x,j)<=.106,"swollen point")
			assert(B.radiusAt(t,x+5,j)<=B.core+.0001,"exposed lead lost")
			assert(B.radiusAt(t,x+26,j)==B.original(x+26,j))
		end
	end
	if t.front>=8 then break end
end
assert(t.front==8)
print("Receded point",t.front,"remaining tip radius",B.radiusAt(t,8,3))

-- Legacy state matching the reported defect: first eight slices are gone,
-- radius on one side at x=8 just .16, the opposite side still ~3.
local damaged=B.fresh()
for x=0,7 do
	buffer.writeu16(damaged.depth,2*(x*(B.sides+1)+B.sides),65535)
end
buffer.writeu16(damaged.depth,2*(8*(B.sides+1)+3),math.round((B.original(8,3)-.16)*4096))
B.prepare(damaged)
assert(damaged.front==8 and damaged.meters==0)
assert(math.abs(B.radiusAt(damaged,8,3)-B.radiusAt(damaged,8,21))<1e-6)
assert(B.radiusAt(damaged,8,21)<.106 and B.radiusAt(damaged,13,21)==B.core)

local body=B.fresh()
for i=1,30 do swipe(body,35,45) end
local floor=B.radiusAt(body,40,3)
for j=1,5 do
	local height=B.radiusAt(body,40,j)*math.cos((j-3)*B.pitch)
	assert(math.abs(floor-height)<.004,"curved groove floor")
end
assert(floor<3.3 and floor>B.core)
for i=1,50 do
	swipe(body,35,45)
	if B.progress(body,40)==1 then break end
end
assert(B.progress(body,40)==1 and body.front==0 and B.radiusAt(body,0,3)==.105)
assert(B.radiusAt(body,31,3)==B.original(31,3))
-- A through-cut right behind the lead used to leave the nose floating.
-- Check an actual cut, then independently reconstruct the resting height
-- using every bottom vertex of the surviving piece.
local fallen=B.fresh()
local floorY=B.tableTop
local previous=B.axis
local function checkContact(state,start,finish)
	local y=B.axisAt(state,start)
	local slope=(B.axisAt(state,finish)-y)/(finish-start)
	local lowest=math.huge
	local near,far=math.huge,-math.huge
	for x=start,finish do
		assert(math.abs(B.axisAt(state,x)-(y+(x-start)*slope))<1e-6,"the axis bent")
		if x<finish then
			local half=(B.axisAt(state,x)+B.axisAt(state,x+1))*.5
			assert(math.abs(B.axisAt(state,x+.5)-half)<1e-6,"discontinuous fractional hit")
		end
		for j=0,B.sides-1 do
			local p=B.contact(state,vector.create(x,j*B.pitch,0))
			lowest=math.min(lowest,p.Y)
			if p.Y-floorY<.00001 then
				near=math.min(near,x)
				far=math.max(far,x)
			end
		end
	end
	assert(math.abs(lowest-floorY)<.00001,"piece missed the table")
	if start==state.front then
		assert(near==start and far>=(start+finish)*.5,"point unsupported at one end")
	end
	return y
end
for n=1,130 do
	local _,_,_,lo,hi=swipe(fallen,6,14)
	local y=B.axisAt(fallen,0)
	if y~=previous then
		assert(lo==0 and hi>=6 and y<previous,"moved vertex outside dirty range")
		local last=0
		while B.progress(fallen,last+1)<1 do last+=1 end
		assert(last>=2)
		checkContact(fallen,0,last)
		assert(B.axisAt(fallen,15)==B.axis)
		local restored=B.fresh()
		buffer.copy(restored.depth,0,fallen.depth)
		B.prepare(restored)
		assert(B.axisAt(restored,0)==y,"restored fragment moved")
		local gain,w,g=swipe(fallen,0,2)
		assert(gain>0 and w==0 and g>0,"fallen piece cannot be sharpened")
		print("Fallen nose after",n,"swipes, Y axis",y,"lower face",floorY)
		break
	end
end
assert(B.axisAt(fallen,0)<B.axis)

-- A break at the paint line leaves a nearly full-size cone. Its widest
-- bottom flat used to hold the point seven studs above the writing desk.
local cone=B.fresh()
for n=1,130 do
	local _,_,_,lo,hi=swipe(cone,21,28)
	local gap=0
	while gap<=30 and B.progress(cone,gap)<1 do gap+=1 end
	if gap<=30 then
		assert(gap>=21 and lo==0 and hi>=gap)
		checkContact(cone,0,gap-1)
		local y=B.axisAt(cone,0)
		assert(y<B.tableTop+.11 and B.axisAt(cone,20)>7)
		assert(B.axisAt(cone,30)==B.axis)
		local copy=B.fresh()
		buffer.copy(copy.depth,0,cone.depth)
		B.prepare(copy)
		for x=0,30,.25 do assert(B.axisAt(copy,x)==B.axisAt(cone,x)) end
		print("Full cone after",n,"swipes, gap",gap,"tip Y",y,"base Y",B.axisAt(cone,gap-1))
		break
	end
end
assert(B.axisAt(cone,0)<B.axis)
-- If the tip is subdivided, the remainder must lose its former incline.
for _=1,70 do
	swipe(cone,5,11)
	if B.progress(cone,6)==1 then break end
end
assert(B.axisAt(cone,15)==B.axis and B.incline(cone,15)==0)
local copy=B.fresh()
buffer.copy(copy.depth,0,cone.depth)
B.prepare(copy)
for x=0,30,.25 do assert(B.axisAt(copy,x)==B.axisAt(cone,x)) end

-- A long detached piece can bridge multiple mesh tiles. Its bottom
-- must match after reload, without shifting unrelated sections.
local long=B.fresh()
for _,x in {14,82} do
	buffer.writeu16(long.depth,2*(x*(B.sides+1)+B.sides),65535)
end
for x=15,81 do
	for j=19,35 do buffer.writeu16(long.depth,2*(x*(B.sides+1)+j),3*4096) end
end
B.prepare(long)
checkContact(long,0,13)
checkContact(long,15,81)
assert(B.axisAt(long,82.99)==B.axis)
assert(math.abs(B.axisAt(long,23.99)-B.axisAt(long,24.01))<1e-6)
buffer.fill(long.depth,0,0)
B.prepare(long)
assert(B.axisAt(long,24)==B.axis and B.axisAt(long,0)==B.axis and long.front==0)
print("PASS: bevel, monotonic radii, planar floor, cross-cut, dirty bounds, settled pieces")
