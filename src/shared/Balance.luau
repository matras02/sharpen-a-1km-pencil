-- Shared cutting surface. X is measured in studs. The second coordinate is
-- the angle around the shaft, measured from +Z towards +Y. No global rotation.
local B = {
	length=1000, unit=3.6, total=3600, axis=7.8, radius=9, core=1.84, reach=29,
	milestone=50, costs={100,580,1720,4110,7950}, power={1,1.20,1.44,1.72,2.06,2.45},
	sides=36, pitch=math.pi/18, paintThickness=.038, tableTop=.03, sideDepth=.8,
}
local N=B.sides
local min,max,abs,sqrt=math.min,math.max,math.abs,math.sqrt
local floor,ceil,clamp=math.floor,math.ceil,math.clamp
local tau=math.pi*2
local unit=4096
local V=if Vector3 then Vector3.new else vector.create
local stock={}
for j=0,N-1 do
	local a=(j%6-3)*B.pitch
	stock[j]=min(8.92,B.radius*math.cos(math.pi/6)/math.cos(a))
end
-- The twelve long knife facets remain inscribed in the six lacquered
-- flats. The graphite meets the timber on a common circular shoulder.
local bevel={}
for j=0,N-1 do
	bevel[j]=math.cos(math.pi/12)/math.cos((j%3-1.5)*B.pitch)
end
function B.cone(x,j)
	if x<=5 then return .105+x*(B.core-.105)/5 end
	return B.core+(x-5)*.374*bevel[j%N]
end
function B.original(x,j)
	return if x>=26 then stock[j%N] else min(stock[j%N],B.cone(x,j))
end
-- The shoulder is fixed in stock coordinates. Only the first live
-- ring changes as material is removed. Never slide the mould along X.
local shoulder=0
for j=0,N-1 do
	while B.cone(shoulder,j)<stock[j] do shoulder+=1 end
end
function B.shoulder(t)
	return min(B.total,(t.origin or 0)+shoulder)
end
function B.blank(t,x,j)
	return B.original(math.max(0,x-(t.origin or 0)),j)
end
function B.fresh()
	-- Unsigned radius removed (in 1/4096 stud). One additional channel
	-- records credit per section, including partially carved cone faces.
	return {depth=buffer.create((B.total+1)*(N+1)*2),meters=0,front=0,origin=0}
end
function B.progress(t,x)
	return buffer.readu16(t.depth,2*(N+1)*x+2*N)/65535
end
-- Only the first live slice can be spent. Recompute the front on load.
local function advance(t)
	local x=t.front
	while x<=B.total and B.progress(t,x)>=1 do x+=1 end
	t.front=x
end
function B.radiusAt(t,x,j)
	local stride=2*(N+1)*x
	if buffer.readu16(t.depth,stride+2*N)==65535 then return 0 end
	j=j%N
	return max(0,min(B.blank(t,x,j),B.original(x,j)-buffer.readu16(t.depth,stride+2*j)/unit))
end
-- Only the tail is supported by its fixed ferrule. Recompute the support
-- lines locally on load, without adding anything to the save or the wire.
local heights=setmetatable({},{__mode="k"})
local down={}
for j=N/2+1,N-1 do down[j]=-math.sin(j*B.pitch) end
function B.axisAt(t,x)
	local levels=heights[t]
	if not levels or x<t.front-.5 then return B.axis end
	local tip=levels.tip
	-- Interpolate the axis at the ray hit, not the nearest whole ring.
	if tip and x<tip.last+.5 then
		return tip.y+tip.slope*clamp(x-tip.first,0,tip.last-tip.first)
	end
	return levels[floor(x+.5)] or B.axis
end
function B.incline(t,x)
	local levels=heights[t]
	local tip=levels and levels.tip
	if tip and x>=tip.first-.5 and x<tip.last+.5 then
		return tip.slope,tip.first,tip.last
	end
	return 0,0,B.total
end
function B.axisCeiling(t)
	local levels=heights[t]
	local tip=levels and levels.tip
	return if tip then max(B.axis,tip.y+tip.slope*(tip.last-tip.first)) else B.axis
end

-- A cone standing on its widest ring has no support under its centre of
-- mass. Fit one straight axis against the lower profile. The upper hull of
-- the required ring heights gives supporting pairs. Choose the pair that
-- straddles the centroid of the remaining cross sections. Keep the original
-- axial coordinates so cuts, grain, hit tests and the progress grid agree.
local tipLimit=36 -- beyond the bevel and a full supporting length of shaft
local function tipSupport(t)
	local first,last=t.front,t.front
	while last<=B.total and B.progress(t,last)<1 do
		if last-first>tipLimit then return nil end
		last+=1
	end
	if last>B.total or last-first<2 then return nil end
	last-=1
	local bottom,hull={},{}
	local mass,moment,count=0,0,0
	for x=first,last do
		local h,area,prev=0,0,B.radiusAt(t,x,N-1)
		for j=0,N-1 do
			local r=B.radiusAt(t,x,j)
			if down[j] then h=max(h,r*down[j]) end
			area+=r*prev
			prev=r
		end
		if x==first or x==last then area*=.5 end
		mass+=area moment+=(x-first)*area
		bottom[x]=B.tableTop+h
		while count>=2 do
			local a,b=hull[count-1],hull[count]
			if (bottom[b]-bottom[a])*(x-b)>(bottom[x]-bottom[b])*(b-a) then break end
			count-=1
		end
		count+=1 hull[count]=x
	end
	for i=2,count do
		local a,b=hull[i-1],hull[i]
		if (b-first)*mass>=moment then
			local slope=(bottom[b]-bottom[a])/(b-a)
			if slope<=0 then return nil end
			return {first=first,last=last,y=bottom[a]-(a-first)*slope,slope=slope}
		end
	end
	return nil
end
local function grounded(t,x)
	-- A single intact bottom flat supports the whole connected component.
	return x==B.total or B.radiusAt(t,x,N*3/4)>=B.axis-B.tableTop
end
local function settle(t,lo,hi)
	-- Include both new ends after a through-cut. Stop searching as soon
	-- as an uncut flat supports the rest, even on a kilometre-long piece.
	local x,stop=max(t.front,lo-1),min(B.total,hi+1)
	local levels=heights[t]
	if levels and lo<=t.front+tipLimit+1 then
		local old=levels.tip
		local tip=tipSupport(t)
		if old then lo=min(lo,old.first) hi=max(hi,old.last) end
		if tip then lo=min(lo,tip.first) hi=max(hi,tip.last) end
		levels.tip=tip
	end
	while x>t.front and B.progress(t,x)<1 and not grounded(t,x) and B.progress(t,x-1)<1 do
		x-=1
	end
	while x<=stop do
		if B.progress(t,x)==1 then
			if levels then levels[x]=nil end
			x+=1
			continue
		end
		local first,y=x,B.tableTop
		while x<=B.total and B.progress(t,x)<1 do
			if grounded(t,x) or y>=B.axis then
				y=B.axis
				while x<=stop and B.progress(t,x)<1 do x+=1 end
				break
			end
			for j=N/2+1,N-1 do
				y=max(y,B.tableTop+B.radiusAt(t,x,j)*down[j])
			end
			x+=1
		end
		if y<B.axis then
			if not levels then levels={} heights[t]=levels end
			for i=first,x-1 do
				if levels[i]~=y then
					levels[i]=y
					lo=min(lo,i) hi=max(hi,i)
				end
			end
		end
	end
	return lo,hi
end
function B.prepare(t)
	t.front=0
	advance(t)
	-- Older saves stored a receding cone. Freeze its last visible profile
	-- once on load, including the worn tip and any surviving side cuts.
	if t.origin==nil then t.origin=min(t.front,B.total) end
	heights[t]={}
	settle(t,t.front,B.total)
end

function B.sample(t,x,a)
	local i=floor(x)
	local u=x-i
	local h=min(B.total,i+1)
	local v=a/B.pitch
	local j=floor(v)
	v-=j
	local f=B.radiusAt
	return (1-u)*(f(t,i,j)*(1-v)+f(t,i,j+1)*v)+u*(f(t,h,j)*(1-v)+f(t,h,j+1)*v)
end
function B.contact(t,p)
	local r=B.sample(t,p.X,p.Y)
	return V(p.X,B.axisAt(t,p.X)+math.sin(p.Y)*r,math.cos(p.Y)*r)
end
local function wrap(a)
	return (a+math.pi)%tau-math.pi
end
function B.travel(a,b,t)
	local x=b.X-a.X
	local radius=if t then B.sample(t,a.X,a.Y) else B.original(floor((a.X+b.X)*.5),0)
	local arc=wrap(b.Y-a.Y)*clamp(radius,.75,8)
	return sqrt(x*x+arc*arc)
end

-- A straight cutting edge in the local cross-section. Neighbour rays
-- meet a single plane, then two sloping shoulders outside the blade.
-- The depth limit keeps a high lip from disappearing in a single pass.
local sin,cos=math.sin,math.cos
local graphiteRate=.69
local function work(radius)
	return radius+(1/graphiteRate-1)*min(radius,B.core)
end
-- A non-leading cone ring retains a continuous graphite spine until
-- exposed. The parallel body keeps its original shallow side limit.
local function sideCap(stockRadius,blank,cone)
	local keep=if cone then min(.36,blank*.5) else blank-min(B.sideDepth,blank*.25)
	return floor((stockRadius-keep)*unit)
end
local function capped(t,x,j)
	if x<=t.front or x>B.total then return false end
	j=j%N
	return buffer.readu16(t.depth,2*((N+1)*x+j))>=sideCap(B.original(x,j),B.blank(t,x,j),x<B.shoulder(t))
end
function B.atLimit(t,p)
	local ring=if p.X<B.shoulder(t) then min(B.shoulder(t)-1,floor(p.X+.5)) else floor(p.X+.5)
	return p.X>=t.front+1 and capped(t,ring,floor(p.Y/B.pitch+.5))
end

-- The end disk and the lateral edge can share a vertex. Reserve the
-- exact cap plane for the disk, including single-precision ray noise.
function B.blocked(t,x)
	return t.front>=B.shoulder(t) and x<=t.front+.001
end

function B.stroke(t,path,level,scale)
	if scale<=0 then return 0,0,0,nil,nil,0 end
	local d=t.depth
	local w,g,steps,paint=0,0,0,0
	local lo,hi=B.total+1,-1
	local endX=B.shoulder(t)
	local strength=.064*B.power[level+1]*scale
	for n=2,#path do
		local a,b=path[n-1],path[n]
		if B.blocked(t,a.X) or B.blocked(t,b.X) then continue end
		local dx,da=b.X-a.X,wrap(b.Y-a.Y)
		local length=B.travel(a,b,t)
		if length<.008 then continue end
		local count=max(1,ceil(length/.73))
		local bite=strength*length/count
		-- Include both ends when the cursor crosses an angular boundary.
		local across=math.abs(da)>.01
		for k=if across then 0 else 1,count do
			local f=if across then k/count else (k-.5)/count
			local step=if across and (k==0 or k==count) then bite*.5 else bite
			local cx,angle=a.X+dx*f,a.Y+da*f
			local j0=floor(angle/B.pitch+.5)
			-- A stopped blade cannot farm the fringes of the same dent.
			local ring=if cx<endX then min(endX-1,floor(cx+.5)) else floor(cx+.5)
			if cx<t.front or (cx>=t.front+1 and capped(t,ring,j0)) then continue end
			-- Do not cut through the shoulder with the back of the blade.
			local last=if cx<endX then (if cx<t.front+.5 then t.front else endX-1) else B.total
			for x=max(t.front,ceil(cx-2.14)),min(last,floor(cx+2.14)) do
				local row=x*(N+1)*2
				local old=buffer.readu16(d,row+N*2)
				if old==65535 then continue end
				local high=old
				local tip=x==t.front
				local cone=x<endX
				local falloff=if tip then min(1,(1-(cx-x))*2) else min(1,(2.14-abs(x-cx))/1.85)
				if falloff<=0 then continue end
				local ref=B.radiusAt(t,x,j0)
				local stockRadius=B.original(x,j0)
				local base=B.blank(t,x,j0)
				if not tip and buffer.readu16(d,row+2*(j0%N))>=sideCap(stockRadius,base,cone) then continue end
				local depth=step*falloff*work(base)/work(max(1.28,stockRadius))
				if ref<=B.core+.001 then depth*=graphiteRate end
				-- Keep the existing effort for the narrow point and the
				-- exposed leading edge after the cone is exhausted.
				if tip then depth=step*falloff*1.78*base end
				local plane=max(0,ref*cos(j0*B.pitch-angle)-depth)
				local half=clamp(ceil(3.2/(max(1,ref)*B.pitch)),2,7)
				for s=-half,half do
					local j=(j0+s)%N
					local addr=row+j*2
					local r=B.original(x,j)
					local limit=B.blank(t,x,j)
					local now=min(limit,r-buffer.readu16(d,addr)/unit)
					local delta=(j0+s)*B.pitch-angle
					local edge=max(0,abs(sin(delta))*now-1.5)
					-- The exposed end has no supporting wood in front of it.
					-- Its deep cuts must stay within the blade, even when
					-- the centre ray is already down to graphite. Interior
					-- side strokes retain the original feathered shoulders.
					if tip and edge>0 then continue end
					local target=(plane+edge*.85)/cos(delta)
					local amount=min(depth*1.5,now-target)
					if amount<.5/unit then continue end
					local new=min(ceil(unit*r),floor((r-now+amount)*unit+.5))
					if not tip then new=min(new,sideCap(r,limit,cone))
					elseif cone then
						-- Keep a nondegenerate rim for picking until the last
						-- sector is spent. Never erase the opposite side.
						new=min(new,floor((r-.002)*unit))
					end
					if new<=buffer.readu16(d,addr) then continue end
					buffer.writeu16(d,addr,new)
					local after=max(0,r-new/unit)
					-- Match the .038-stud coating rendered on the six flats.
					-- The conical blank has no paint, even after the tip moves.
					local layer=if limit==stock[j] then stock[j]-B.paintThickness else limit
					paint+=max(0,now-max(after,layer))
					w+=max(0,min(now,layer)-max(after,B.core))
					g+=max(0,min(now,B.core)-after)
					lo=min(lo,x) hi=max(hi,x)
					if not cone then
						high=max(high,if tip and after<=.001 then 65535 else min(65534,floor(65535*(1-after/limit))))
					end
				end
				if high~=old then
					buffer.writeu16(d,row+2*N,high)
					steps+=(high-old)*(if x==0 or x==B.total then .5 else 1)
				end
			end
		end
	end
	-- Score each touched cone ring once per packet. Do not equate
	-- one deep notch with the loss of the opposite side.
	for x=lo,min(hi,endX-1) do
		local addr=2*(x*(N+1)+N)
		local old=buffer.readu16(d,addr)
		local sum,empty=0,x==t.front
		for j=0,N-1 do
			local r=B.radiusAt(t,x,j)
			if r>.00225 then empty=false end
			sum+=r/B.blank(t,x,j)
		end
		local high=if empty then 65535 else max(old,min(65534,floor(65535*(1-sum/N))))
		if high~=old then
			buffer.writeu16(d,addr,high)
			steps+=(high-old)*(if x==0 or x==B.total then .5 else 1)
		end
	end
	if hi>=0 and t.front<=B.total and B.progress(t,t.front)==1 then
		local previous=t.front
		-- The last boundary has no length of its own. It leaves with the
		-- last actual span, never with a distant cut by the eraser.
		if previous==B.total-1 then
			local addr=2*(B.total*(N+1)+N)
			steps+=(65535-buffer.readu16(d,addr))*.5
			buffer.writeu16(d,addr,65535)
		end
		advance(t)
		lo=min(lo,previous)
		hi=min(B.total,max(hi,t.front))
	end
	if hi>=0 and heights[t] then lo,hi=settle(t,lo,hi) end
	local gain=steps/(65535*B.unit)
	t.meters=min(B.length,t.meters+gain)
	if t.meters>B.length-.000001 then t.meters=B.length end
	return gain,w,g,if hi>=0 then lo else nil,if hi>=0 then hi else nil,paint
end
return B
