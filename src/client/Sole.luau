-- Position the complete rigid casting against the rendered triangular shell.
-- Local +X is the toe and +Y is the direction in which the tool can lift.
-- Footprint extents, the protruding iron and scale match Plane.luau.
local abs,max,min=math.abs,math.max,math.min
local V,dot,unit=vector.create,vector.dot,vector.normalize
local axis=V(1,0,0)

-- A triangle clipped to a rectangle has at most seven corners. Heights are
-- affine on it, so testing the resulting vertices also covers steep lips
-- which miss all of the sole's corners, its centre, and the original vertices.
local function clip(src,dst,count,alongX,sign,bound)
	if count==0 then return 0 end
	local a=src[count]
	local u=(if alongX then a.X else a.Z)*sign-bound
	local n=0
	for i=1,count do
		local b=src[i]
		local v=(if alongX then b.X else b.Z)*sign-bound
		if (u>0)~=(v>0) then
			n+=1 dst[n]=a+(b-a)*(u/(u-v))
		end
		if v<=0 then n+=1 dst[n]=b end
		a,u=b,v
	end
	return n
end

return function(B)
	local N,total=B.sides,B.total
	local directions,projected={},{}
	for j=0,N-1 do
		directions[j]=V(0,math.sin(B.pitch*j),math.cos(B.pitch*j))
	end
	local previous,current={},{}
	local src,dst=table.create(8),table.create(8)
	local heel,toe,half,best,peak,support
	local cachedState,cachedFrame,cachedLevel,placed,raise
	local api={}
	local function triangle(a,b,c)
		if a.Y<=best and b.Y<=best and c.Y<=best then return end
		if a.X<heel and b.X<heel and c.X<heel then return end
		if a.X>toe and b.X>toe and c.X>toe then return end
		if a.Z< -half and b.Z< -half and c.Z< -half then return end
		if a.Z>half and b.Z>half and c.Z>half then return end
		src[1],src[2],src[3]=a,b,c
		local n=clip(src,dst,3,true,-1,-heel)
		n=clip(dst,src,n,true,1,toe)
		n=clip(src,dst,n,false,-1,half)
		n=clip(dst,src,n,false,1,half)
		for i=1,n do
			if src[i].Y>best then peak=src[i] best=peak.Y end
		end
	end
	local function band(a,b)
		for j=0,N-1 do
			local h=(j+1)%N
			if max(a[j].Y,b[j].Y,a[h].Y,b[h].Y)>best then
				triangle(a[j],b[j],b[h])
				triangle(a[j],b[h],a[h])
			end
		end
	end
	local function cap(row,centre)
		for j=0,N-1 do triangle(centre,row[j],row[(j+1)%N]) end
	end

	-- A steep single facet on one side of a hollow is a poor guide to
	-- pitch. Blend towards the chord between heel/toe and opposite cheeks
	-- when the local normal diverges from the full footprint.
	local function stabilize(state,frame)
		local p=frame.Position
		local radial=V(0,p.Y-B.axisAt(state,p.X),p.Z)
		local r=vector.magnitude(radial)
		if r<.001 then
			local v=frame.UpVector
			radial=if abs(v.X)<.999 then V(0,v.Y,v.Z) else V(0,0,1)
		end
		radial=unit(radial)
		local angle=math.atan2(radial.Y,radial.Z)
		local x=math.clamp(p.X,0,total)
		local incline,first,last=B.incline(state,x)
		local l,h=max(first,x+heel),min(last,x+toe)
		local atHeel,atToe=B.sample(state,l,angle),B.sample(state,h,angle)
		local pitch=(atToe-atHeel)/(h-l)
		local w=math.asin(min(.75,half/max(r,.1)))
		local a,b=B.sample(state,x,angle-w),B.sample(state,x,angle+w)
		local bank=(b-a)/(max(.05,a+b)*math.tan(w))
		local tangent=V(0,radial.Z,-radial.Y)
		local side=radial-tangent*math.clamp(bank,-.65,.65)
		local chord=unit(side-axis*math.clamp(pitch+incline*side.Y,-.74,.74))
		local factor=math.clamp((.995-dot(frame.UpVector,chord))/.19,0,1)
		-- A narrow, deep notch is bridged by the sole. Lifting along the
		-- steep side wall would send the blade sideways across the work.
		local bridge=math.clamp((max((atHeel+atToe)*.5,(a+b)*.5)-r-.1)/1.1,0,1)
		if factor==0 and bridge==0 then return frame end
		local guide=unit(frame.UpVector*(1-factor)+chord*factor)
		local up=unit(guide*(1-bridge)+radial*bridge)
		return CFrame.fromMatrix(p,unit(axis-up*up.X),up)
	end

	function api:dirty()
		cachedState=nil
	end
	function api:resolve(state,frame,level)
		if cachedState==state and cachedFrame==frame and cachedLevel==level then
			return placed,raise,support
		end
		local scale=1+.018*math.clamp(level or 0,0,5)
		heel,toe,half=-2.94*scale-.002,2.73*scale+.002,1.0125*scale+.002
		best,peak=0,nil
		local pose=stabilize(state,frame)
		local p=pose.Position
		local right,up,back=pose.RightVector,pose.UpVector,-pose.LookVector
		-- Bound the entire upward prism by intersecting it with the outer
		-- cylinder's support plane. This also covers inclined and banked poses.
		local q=unit(V(0,up.Y,up.Z))
		local toAxis=V(0,B.axis-p.Y,-p.Z)
		-- The point can drop a radius but the opposite rim can rise.
		local margin=if q.Y<0 then -q.Y*(B.axis-B.tableTop) else q.Y*(B.axisCeiling(state)-B.axis)
		local height=(B.radius+margin+dot(q,toAxis)-min(heel*dot(q,right),toe*dot(q,right))
			+half*abs(dot(q,back)))/dot(q,up)
		local shift=max(0,height)*up.X
		local lo=p.X+min(heel*right.X,toe*right.X)-half*abs(back.X)+min(0,shift)
		local hi=p.X+max(heel*right.X,toe*right.X)+half*abs(back.X)+max(0,shift)
		local first=max(0,math.floor(lo-.002))
		local last=min(total,math.ceil(hi+.002))
		-- Work relative to the hit to keep sub-millistud accuracy at 1 km.
		local base=V(dot(toAxis,right),dot(toAxis,up),dot(toAxis,back))
		local along=V(right.X,up.X,back.X)
		local vertical=V(right.Y,up.Y,back.Y)
		for j=0,N-1 do
			local d=directions[j]
			projected[j]=V(dot(d,right),dot(d,up),dot(d,back))
		end
		local live=false
		local centre
		for x=first,last do
			local c=base+along*(x-p.X)+vertical*(B.axisAt(state,x)-B.axis)
			if B.progress(state,x)<1 then
				for j=0,N-1 do
					current[j]=c+projected[j]*B.radiusAt(state,x,j)
				end
				if live then band(previous,current)
				elseif x>first or x==0 then cap(current,c) end
				if x==total then cap(current,c) end
				previous,current=current,previous
				live=true
			else
				if live then cap(previous,centre) end
				live=false
			end
			centre=c
		end
		if hi>=total then
			-- The fixed ferrule also supports the toe at the far end.
			local start=base+along*(total-p.X)
			for j=0,N-1 do previous[j]=start+projected[j]*B.original(total,j) end
			cap(previous,start)
			for _,dx in ipairs({.38,.63,7.6,14.5}) do
				local c=start+along*dx
				for j=0,N-1 do
					current[j]=c+projected[j]*(if dx==.38 then B.original(total,j) else 8.11)
				end
				band(previous,current)
				previous,current=current,previous
			end
		end
		-- The edge protrudes .021 studs below the ground sole. Keep a small
		-- margin for the render transform and shared material boundaries.
		raise=best+.022*scale+.003
		placed=pose+up*raise
		-- World-space point on the lip that keeps the blade off the floor.
		support=if peak then p+right*peak.X+up*peak.Y+back*peak.Z else nil
		cachedState,cachedFrame,cachedLevel=state,frame,level
		return placed,raise,support
	end
	return api
end
