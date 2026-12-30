local Mesh=require(script.Parent.Mesh)
local V,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local axis=V(0,5.2,0)

-- Clip each nearby triangle against the four sides of the sole. The highest
-- remaining vertex is the exact support height, including ridges between
-- corners. Test in local space and reuse the two small polygon buffers.
local function support(g,pose,w,l)
	local a,b={},{}
	local function clip(count,dir,limit)
		local prev=a[count]
		local prevD=prev:Dot(dir)-limit
		local m=0
		for i=1,count do
			local p=a[i]
			local d=p:Dot(dir)-limit
			if (d>0)~=(prevD>0) then
				m+=1 b[m]=prev:Lerp(p,prevD/(prevD-d))
			end
			if d<=0 then m+=1 b[m]=p end
			prev,prevD=p,d
		end
		a,b=b,a
		return m
	end
	local x,z=Vector3.xAxis,Vector3.zAxis
	local lift=0
	local origin=pose.Position-axis
	local localPose=pose:Inverse()*cf(axis)
	local radius=math.sqrt(w*w+l*l+2.25)
	for _,strip in ipairs(g.strips) do
		if strip.lo>origin.X+radius or strip.hi<origin.X-radius then continue end
		for i=strip.first,strip.last do
			local box=g.boxes[i]
			if (origin-origin:Max(box.lo):Min(box.hi)).Magnitude>radius then continue end
			for _,f in ipairs(box.faces) do
				for j=1,3 do a[j]=localPose*g.nodes[f[j]].pos end
				if math.max(a[1].Y,a[2].Y,a[3].Y)<=lift then continue end
				local n=clip(3,x,w)
				if n>0 then n=clip(n,-x,w) end
				if n>0 then n=clip(n,z,l) end
				if n>0 then n=clip(n,-z,l) end
				for j=1,n do lift=math.max(lift,a[j].Y) end
			end
		end
	end
	return lift
end
return function()
	local plane=Mesh.clone("Plane",workspace,cf(),.8)
	local original,pivot=plane.Size,plane.PivotOffset.Position
	local api={}
	local size,old,oldLift,revision
	function api:exit()
		return plane:GetPivot()*V(0,.27,-.17)
	end
	function api:step(g,cam,hit,dragging,visible,width,walk)
		local contact=dragging and hit.normal~=nil
		visible=visible and (not dragging or contact)
		plane.LocalTransparencyModifier=if visible then 0 else 1
		if not visible then return end
		local scale=if contact then math.min(1,hit.dist*.45) else 1
		local ratio=V(1+(width-3)*.14,1,1)*scale
		if size~=ratio then
			size=ratio
			plane.Size=original*ratio
			plane.PivotOffset=cf(pivot*ratio)
			old=nil
		end
		if contact then
			local n=hit.normal
			local tangent=(Vector3.xAxis-n*n.X).Unit
			if cam.CFrame.RightVector.X<0 then tangent=-tangent end
			-- Keep the mouth over the ray hit, without a lagging translation.
			local shoe=CFrame.lookAt(hit.point,hit.point-tangent,n)*cf(0,0,.184*.8*scale)
			if old~=shoe or revision~=g.revision then
				oldLift=support(g,shoe,.36*ratio.X,.97*scale)
				old,revision=shoe,g.revision
			end
			plane:PivotTo(shoe*cf(0,oldLift+.014*scale,0))
		else
			local t=os.clock()
			local sway=math.min(walk/15,1)
			local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
			local left=math.min(.96,.80*aspect)
			local z=math.max(2.17,2.1/math.max(.62,aspect))
			plane:PivotTo(cam.CFrame*cf(left+.035*math.cos(t*8)*sway,-.998+.032*math.sin(t*9)*sway-.015*math.cos(t*2.8),-z)
				*rot(-.09,.48,-.14))
		end
	end
	return api
end
