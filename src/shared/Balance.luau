-- Shared cutting surface. X is measured in studs. The second coordinate is
-- the angle around the shaft, measured from +Z towards +Y. No global rotation.
local B = {
	length=1000, unit=3.6, total=3600, axis=7.8, radius=9, core=1.84, reach=29,
	milestone=50, costs={100,580,1720,4110,7950}, power={1,1.20,1.44,1.72,2.06,2.45},
	sides=36, pitch=math.pi/18,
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
function B.original(x,j)
	-- A turned graphite point, conical cedar cut, six lightly eased edges.
	if x<=5 then return .105+x*(B.core-.105)/5 end
	return min(stock[j%N],B.core+(x-5)*.374)
end
function B.fresh()
	-- Unsigned radius removed (in 1/4096 stud). One additional channel
	-- records the deepest penetration of each cross-section, up to 100%.
	return {depth=buffer.create((B.total+1)*(N+1)*2),meters=0}
end
function B.progress(t,x)
	return buffer.readu16(t.depth,2*(N+1)*x+2*N)/65535
end
function B.radiusAt(t,x,j)
	local stride=2*(N+1)*x
	if buffer.readu16(t.depth,stride+2*N)==65535 then return 0 end
	j=j%N
	return max(0,B.original(x,j)-buffer.readu16(t.depth,stride+2*j)/unit)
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
	return V(p.X,B.axis+math.sin(p.Y)*r,math.cos(p.Y)*r)
end
local function wrap(a)
	return (a+math.pi)%tau-math.pi
end
function B.travel(a,b)
	local x=b.X-a.X
	local arc=wrap(b.Y-a.Y)*min(8,B.original(floor((a.X+b.X)*.5),0))
	return sqrt(x*x+arc*arc)
end

-- Sweep the iron in short intervals, even when a frame covers several
-- metres. The cosine-like falloff feathers each pass into its neighbours.
-- Each column is independent. A slice only breaks after reaching the axis.
function B.stroke(t,path,level,scale)
	local d=t.depth
	local w,g,steps=0,0,0
	local lo,hi=B.total+1,-1
	local strength=.064*B.power[level+1]*scale
	for n=2,#path do
		local a,b=path[n-1],path[n]
		local dx,da=b.X-a.X,wrap(b.Y-a.Y)
		local arc=da*max(.75,B.sample(t,a.X,a.Y))
		local length=sqrt(dx*dx+arc*arc)
		if length<.008 then continue end
		local count=max(1,ceil(length/.73))
		local bite=strength*length/count
		for k=1,count do
			local f=(k-.5)/count
			local cx,angle=a.X+dx*f,a.Y+da*f
			local j0=floor(angle/B.pitch+.5)
			for x=max(0,ceil(cx-2.28)),min(B.total,floor(cx+2.28)) do
				local row=x*(N+1)*2
				local old=buffer.readu16(d,row+N*2)
				if old==65535 then continue end
				local high=old
				local falloff=1-((x-cx)/2.28)^2
				local width=clamp(2.64/max(2.9,B.original(x,j0)),.355,.9)
				local half=ceil(width/B.pitch)
				for s=-half,half do
					local j=(j0+s)%N
					local m=falloff-(((j0+s)*B.pitch-angle)/width)^2
					if m<=0 then continue end
					local addr=row+j*2
					local r=B.original(x,j)
					local removed=buffer.readu16(d,addr)
					local now=r-removed/unit
					local amount=bite*m*m
					if now<=B.core+.001 then amount*=.69 end
					-- The fine point still takes several real passes.
					amount*=min(1,r/1.28)
					if x==0 or x==B.total then amount*=2 end
					local new=min(ceil(unit*r),removed+floor(amount*unit+.5))
					if new<=removed then continue end
					buffer.writeu16(d,addr,new)
					local after=max(0,r-new/unit)
					w+=max(0,now-max(after,B.core))
					g+=max(0,min(now,B.core)-after)
					lo=min(lo,x) hi=max(hi,x)
					high=max(high,if after<=.001 then 65535 else floor(65535*new/(r*unit)))
				end
				if high~=old then
					buffer.writeu16(d,row+2*N,high)
					steps+=(high-old)*(if x==0 or x==B.total then .5 else 1)
				end
			end
		end
	end
	-- A wafer with both neighbours gone falls away. This includes the tiny
	-- splinter at either end and avoids an unselectable last sliver.
	if hi>=0 then
		for x=max(0,lo-1),min(B.total,hi+1) do
			if (x==0 or B.progress(t,x-1)>=1) and (x==B.total or B.progress(t,x+1)>=1) then
				local addr=2*(x*(N+1)+N)
				local old=buffer.readu16(d,addr)
				if old<65535 then
					buffer.writeu16(d,addr,65535)
					steps+=(65535-old)*(if x==0 or x==B.total then .5 else 1)
					lo=min(lo,x) hi=max(hi,x)
				end
			end
		end
	end
	local gain=steps/(65535*B.unit)
	t.meters=min(B.length,t.meters+gain)
	if t.meters>B.length-.000001 then t.meters=B.length end
	return gain,w,g,if hi>=0 then lo else nil,if hi>=0 then hi else nil
end
return B
