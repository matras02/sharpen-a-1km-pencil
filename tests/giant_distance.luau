-- Local deterministic geometry and progression tests, using the same module
-- as both peers. The CLI vector's X,Y stand in for the wire Vector2.
local B = require("../src/shared/Balance")
local pi, abs = math.pi, math.abs
local maxLevel = #B.power - 1
local front = pi / 6 -- centre of a flat, away from the rounded corners
local function pt(x, angle)
	return vector.create(x, angle or front, 0)
end
local function near(a,b,epsilon)
	assert(abs(a-b) <= (epsilon or 1e-6), string.format("expected %.10g, got %.10g",b,a))
end
local function noChange(state,path,level,scale)
	local saved,meters = buffer.tostring(state.depth),state.meters
	local gain,w,g,lo,hi,paint = B.stroke(state,path,level or 0,scale or 1)
	assert(gain==0 and w==0 and g==0 and paint==0 and not lo and not hi)
	assert(meters==state.meters and saved==buffer.tostring(state.depth))
end

-- Sweep across a lacquered flat. Only the first thin layer is paint,
-- followed by cedar. Run the independent sum across every changed ray.
do
	local t=B.fresh()
	local function totals()
		local lacquer,wood,lead=0,0,0
		for x=55,70 do
			for j=0,B.sides-1 do
				local r=B.radiusAt(t,x,j)
				local base=B.original(x,j)-B.paintThickness
				lacquer+=math.max(0,r-base)
				wood+=math.max(0,math.min(base,r)-B.core)
				lead+=math.min(B.core,r)
			end
		end
		return lacquer,wood,lead
	end
	local a,b,c=totals()
	for i=1,36 do
		local _,w,g,_,_,paint=B.stroke(t,{pt(59),pt(66)},0,if i==1 then .08 else 1)
		local u,v,z=totals()
		near(paint,a-u) near(w,b-v) near(g,c-z)
		if i==1 then assert(paint>0 and w==0 and g==0) end
		if i==2 then assert(paint>0 and w>0) end
		a,b,c=u,v,z
	end
	local _,w,g,_,_,paint=B.stroke(t,{pt(9),pt(15)},0,1)
	assert(w>0 and g==0 and paint==0)
end

-- A click, stationary hold, sub-threshold jitter or zero cutting budget
-- does not alter even one radius or the measured distance.
do
	local t = B.fresh()
	assert(t.meters==0)
	noChange(t,{pt(10)})
	noChange(t,{pt(10),pt(10),pt(10)},maxLevel)
	noChange(t,{pt(90),pt(90.001)})
	noChange(t,{pt(90),pt(100)},maxLevel,0)
	near(B.radiusAt(t,0,0),B.original(0,0))
	near(B.sample(t,5,0),B.core)
	near(B.sample(t,240,front),B.radius*math.cos(front))
	near(B.travel(pt(20),pt(30)),10)
end

-- Visit a distant section directly. Only the swept band and a narrow
-- feather can move, and even the opposite face of that section is intact.
do
	local t = B.fresh()
	local x = B.total - 50
	local p = pt(x+.5)
	local a = B.contact(t,p)
	local gain,w,g,lo,hi = B.stroke(t,{pt(x-5),pt(x+5)},0,1)
	assert(gain>0 and w>0 and g==0 and lo>=x-7 and hi<=x+7)
	assert(B.contact(t,p).Y<a.Y and B.contact(t,p).Z<a.Z)
	for j=0,B.sides-1 do
		for _,i in {0, 2, x-8, x+8, B.total} do near(B.radiusAt(t,i,j),B.original(i,j)) end
	end
	local notch = B.sample(t,x,front)
	local rear = front-pi
	near(B.sample(t,x,rear),B.original(x,21))
	local _,w2,g2 = B.stroke(t,{pt(x-5,rear),pt(x+5,rear)},0,1)
	assert(w2>0 and g2==0 and B.sample(t,x,rear)<B.original(x,21))
	near(B.sample(t,x,front),notch)
	B.stroke(t,{pt(6),pt(11)},0,1)
	assert(B.progress(t,8)>0 and B.progress(t,0)==0)
	near(B.sample(t,x,front),notch)
end

-- The seam at +/- pi is a short arc, not a cut through the front face.
do
	local t = B.fresh()
	local a,b = pt(65,pi-.11),pt(65,-pi+.11)
	near(B.travel(a,b),.22*8,1e-5)
	local gain,w,g = B.stroke(t,{a,b},0,1)
	assert(gain>0 and w>0 and g==0)
	for j=17,19 do assert(B.radiusAt(t,65,j)<B.original(65,j)) end
	for j=-4,4 do near(B.radiusAt(t,65,j),B.original(65,j)) end
	near(B.sample(t,65.3,pi+.23),B.sample(t,65.3,-pi+.23))
end

-- Compare sparse and dense inputs. A fast sweep must cover all columns,
-- including the first and last. Different quadrature allows slight error.
do
	local fast,slow = B.fresh(),B.fresh()
	local path = {}
	for i=0,10 do path[i+1]=pt(105+i) end
	B.stroke(fast,{path[1],path[#path]},0,1)
	B.stroke(slow,path,0,1)
	for i=105,115 do
		assert(B.progress(fast,i)>0 and B.progress(slow,i)>0)
		near(B.sample(fast,i,front),B.sample(slow,i,front),.008)
	end
	near(fast.meters,slow.meters,.001)
end

-- Simulate exact replay on a second peer with variable levels and budget.
do
	local a,b = B.fresh(),B.fresh()
	for k=1,110 do
		local x = 70+k%9
		local path = {pt(x,front),pt(x+4,front+.18),pt(x+7,front-.10)}
		local level,scale = k%(maxLevel+1), (k%4+1)*.25
		local a1,a2,a3,a4,a5,a6 = B.stroke(a,path,level,scale)
		local b1,b2,b3,b4,b5,b6 = B.stroke(b,path,level,scale)
		assert(a1==b1 and a2==b2 and a3==b3 and a4==b4 and a5==b5 and a6==b6)
	end
	assert(buffer.tostring(a.depth)==buffer.tostring(b.depth) and a.meters==b.meters)
end

-- Alternating ten-stud strokes, one counted swipe per direction. Compare
-- the centre of a body pass with x=2 at the point, at three swipes/sec.
local function through(x,start,level)
	local t = B.fresh()
	local a,b = pt(start),pt(start+10)
	local last = B.sample(t,x,front)
	local firstLead
	for pass=1,300 do
		local previous = t.meters
		local gain,w,g = B.stroke(t,{a,b},level,1)
		assert(gain>0 and t.meters>previous and t.meters<=B.length)
		if pass==1 and x>22 then assert(w>0 and g==0) end
		local r=B.sample(t,x,front)
		if r<=B.core and not firstLead then firstLead=pass end
		assert(r<last and r>=0)
		if B.progress(t,x)==1 then
			assert(g>0 and firstLead and (x<=5 or firstLead<pass))
			for j=0,B.sides-1 do assert(B.radiusAt(t,x,j)==0) end
			B.stroke(t,{pt(x-.2),pt(x+.2)},level,1)
			assert(B.progress(t,x)==1 and B.sample(t,x,front)==0)
			print(string.format("x=%d level=%d: graphite by pass %d, severed on %d (%.2f s at 3/s)",
				x,level,firstLead,pass,pass/3))
			return pass
		end
		last=r
		a,b=b,a
	end
	error("unreachable centre")
end
local base,top = through(200,195,0),through(200,195,maxLevel)
local fine,fastFine = through(2,0,0),through(2,0,maxLevel)
assert(base>top and fine>fastFine and fine<base)

-- The actual first few studs have graphite only. Even the tiny end takes
-- several passes. The range is clamped at zero without wrapping to the tail.
do
	local t=B.fresh()
	for n=1,200 do
		local _,w,g,lo,_,paint = B.stroke(t,{pt(0),pt(3)},0,1)
		assert(w==0 and paint==0 and g>0 and lo>=0)
		if B.progress(t,0)==1 then
			assert(n>1)
			print("x=0 tip removed after",n,"short swipes")
			break
		end
	end
	assert(B.progress(t,0)==1 and B.progress(t,B.total)==0)
end

-- Cover the whole kilometre through the public stroke operation. Complete
-- a section at a time; each next section overlaps its predecessor's edge.
do
	local t=B.fresh()
	local count,marks=0,0
	for x=0,B.total-10,10 do
		local a,b=pt(x),pt(x+10)
		for _=1,300 do
			local old=t.meters
			local gain,w,g=B.stroke(t,{a,b},maxLevel,1)
			assert(t.meters>=old and t.meters<=B.length and w>=0 and g>=0)
			near(t.meters-old,gain,.000002)
			local passed=math.floor(t.meters/B.milestone)
			assert(passed==marks or passed==marks+1)
			marks=passed
			count+=1
			local done=true
			for i=x,x+10 do
				if B.progress(t,i)<1 then done=false break end
			end
			if done then break end
			a,b=b,a
		end
		for i=x,x+10 do assert(B.progress(t,i)==1) end
	end
	assert(t.meters==B.length and marks==B.length/B.milestone)
	noChange(t,{pt(0),pt(10)})
	noChange(t,{pt(B.total-10),pt(B.total)},maxLevel)
	print("Complete stock:",t.meters,"m,",count,"swipes,",marks,"milestones")
end
print("PASS: localized strokes, graphite, replay and full stock")
