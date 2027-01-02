-- Local cuts never reshape an untouched sector or re-seed the cone.
local B=require("../src/shared/Balance")
local sweep=require("./rim")
local a=math.pi/6
local maxLevel=#B.power-1
local function swipe(t,x,y,level,angle)
	angle=angle or a
	return B.stroke(t,{vector.create(x,angle,0),vector.create(y,angle,0)},level or 0,1)
end
local t=B.fresh()
local stride=(B.sides+1)*2
local function remainder(t,x) return buffer.readstring(t.depth,stride*x,buffer.len(t.depth)-stride*x) end
local intact=remainder(t,1)
for _=1,36 do swipe(t,0,.4) end
assert(t.front==0 and B.radiusAt(t,0,3)<.01 and B.radiusAt(t,0,21)==B.original(0,21))
assert(remainder(t,1)==intact,"shaving the end wore another ring")
local _,w,g=swipe(t,9,13)
assert(w>0 and g==0 and B.radiusAt(t,11,3)<B.original(11,3))
assert(B.radiusAt(t,11,21)==B.original(11,21))
for _=1,80 do swipe(t,8,14,maxLevel) end
assert(B.radiusAt(t,11,3)<B.core and B.radiusAt(t,11,21)==B.original(11,21))
assert(t.front==0 and B.progress(t,11)<1)
local stop=B.shoulder(t)
local shaft=remainder(t,stop)
for x=0,stop-1 do
	local tail=remainder(t,x+1)
	local nextRadius=B.radiusAt(t,x+1,3)
	for i=0,300 do
		local _,_,_,lo,hi=sweep(t,maxLevel,i)
		if lo then assert(lo==x and hi<=x+1) end
		if t.front~=x then break end
	end
	assert(t.front==x+1 and B.progress(t,x)==1,"stalled at "..x)
	assert(remainder(t,x+1)==tail and B.radiusAt(t,x+1,3)==nextRadius,"regenerated cone")
	assert(B.axisAt(t,x+1)==B.axis)
end
assert(remainder(t,stop)==shaft)
for j=0,B.sides-1 do assert(B.radiusAt(t,stop,j)==B.original(30,j)) end
for i=0,23 do
	local gain,w,g,lo,hi,paint=B.stroke(t,{vector.create(stop,i*.1,0),vector.create(stop,i*.1+.16,0)},maxLevel,1)
	assert(gain==0 and w==0 and g==0 and paint==0 and not lo and not hi)
end
assert(remainder(t,stop)==shaft)
local _,wood,_,_,_,paint=swipe(t,stop+6,stop+12)
assert(wood>0 and paint>0 and t.front==stop)
-- Even when the middle of a pass reaches graphite, the deep leading
-- edge must not catch wood beyond the actual three-stud blade.
for _=1,5 do swipe(t,stop+.1,stop+.85) end
assert(t.front==stop and B.radiusAt(t,stop,3)<B.original(stop,3))
assert(B.radiusAt(t,stop,5)==B.original(stop,5),"wide cut at the rim")
print("Local graphite, asymmetric cedar, blunt face, flat end and side strokes OK",stop)

-- Legacy state matching the reported defect: first eight slices are gone,
-- radius on one side at x=8 just .16, the opposite side still ~3.
local damaged=B.fresh()
for x=0,7 do
	buffer.writeu16(damaged.depth,2*(x*(B.sides+1)+B.sides),65535)
end
buffer.writeu16(damaged.depth,2*(8*(B.sides+1)+3),math.round((B.original(8,3)-.16)*4096))
damaged.origin=nil
B.prepare(damaged)
assert(damaged.front==8 and damaged.meters==0)
assert(math.abs(B.radiusAt(damaged,8,3)-B.radiusAt(damaged,8,21))<1e-6)
assert(B.radiusAt(damaged,8,21)<.106 and B.radiusAt(damaged,13,21)==B.core)

local body=B.fresh()
for i=1,2 do swipe(body,35,45) end
local floor=B.radiusAt(body,40,3)
-- Only the inner three rays lie under the blade in a shallow groove.
for j=2,4 do
	local height=B.radiusAt(body,40,j)*math.cos((j-3)*B.pitch)
	assert(math.abs(floor-height)<.004,"curved groove floor")
end
assert(floor<B.original(40,3) and floor>B.core)

-- Reproduce the photo at the paint line, then try the same trick on thin
-- graphite, cedar, the shaft and the very last ring next to the ferrule.
assert(B.sideDepth==.8)
local function checkSide(state,first,last)
	for x=first,last do
		assert(B.progress(state,x)<1,"through-cut at "..x)
		assert(B.axisAt(state,x)==B.axis and B.incline(state,x)==0,"detached tip")
		for j=0,B.sides-1 do
			local r=B.blank(state,x,j)
			local depth=r-B.radiusAt(state,x,j)
			assert(depth>=0 and (if x<B.shoulder(state) then r-depth>=math.min(.36,r*.5)-1e-6 else depth<=math.min(B.sideDepth,.25*r)+1e-6),
				string.format("side cut too deep at x=%d j=%d, depth=%g",x,j,depth))
		end
	end
end
for _,level in {0,maxLevel} do
	local stock=B.fresh()
	for _,span in {{21,28},{3,5},{7,15},{35,45},{B.total-7,B.total}} do
		local x,y=span[1],span[2]
		for j=0,B.sides-1 do
			local angle=j*B.pitch
			for _=1,38 do
				swipe(stock,x,y,level,angle)
				swipe(stock,y,x,level,angle)
			end
		end
		assert(stock.front==0 and B.radiusAt(stock,0,3)==.105,"side cut consumed the tip")
		local centre=math.floor((x+y)/2)
		assert(B.atLimit(stock,vector.create(centre,a,0)),"did not signal the depth limit")
		assert(B.radiusAt(stock,centre,3)<B.original(centre,3),"missing shallow groove")
		checkSide(stock,math.max(1,x-2),math.min(B.total,y+2))
	end
	-- Further passes at the limit give neither progress nor more shavings.
	local meters=stock.meters
	local gain,w,g,lo,hi,paint=swipe(stock,21,28,level)
	assert(gain==0 and w==0 and g==0 and paint==0 and not lo and not hi)
	assert(stock.meters==meters)
	B.prepare(stock)
	assert(stock.front==0 and B.axisAt(stock,0)==B.axis)
	checkSide(stock,1,48)
	print("Intact pencil after repeated cuts from all sides, level",level)
end

-- Legacy saves can contain detached pieces. Construct them explicitly:
-- the new tool cannot create these gaps.
local function sever(state,x)
	buffer.writeu16(state.depth,2*(x*(B.sides+1)+B.sides),65535)
end
local floorY=B.tableTop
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
local fallen=B.fresh()
sever(fallen,6)
B.prepare(fallen)
checkContact(fallen,0,5)
assert(B.axisAt(fallen,15)==B.axis)
local gain,w,g=swipe(fallen,0,2)
assert(gain>0 and w==0 and g>0,"legacy point cannot be sharpened")

local cone=B.fresh()
sever(cone,23)
B.prepare(cone)
checkContact(cone,0,22)
assert(B.axisAt(cone,0)<B.tableTop+.11 and B.axisAt(cone,20)>7)
assert(B.axisAt(cone,30)==B.axis)
sever(cone,6)
B.prepare(cone)
assert(B.axisAt(cone,15)==B.axis and B.incline(cone,15)==0)
local copy=B.fresh()
buffer.copy(copy.depth,0,cone.depth)
B.prepare(copy)
for x=0,30,.25 do assert(B.axisAt(copy,x)==B.axisAt(cone,x)) end

-- A long detached piece can bridge multiple mesh tiles. Its bottom
-- must match after reload, without shifting unrelated sections.
local long=B.fresh()
for _,x in {14,82} do sever(long,x) end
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
print("PASS: bevel, monotonic radii, planar floor, shallow cuts, dirty bounds and legacy pieces")
