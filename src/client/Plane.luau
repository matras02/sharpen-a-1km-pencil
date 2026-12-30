local Mesh=require(script.Parent.Mesh)
local V,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
return function()
	local plane=Mesh.clone("Plane",workspace,cf(),.8)
	local original=plane.Size
	local start=plane:GetPivot()
	local api={}
	local push=0
	local prev=0
	function api:exit()
		return plane:GetPivot()*V(0,.27,-.17)
	end
	function api:step(dt,cam,hit,dragging,offset,visible,width,walk)
		plane.LocalTransparencyModifier=if visible then 0 else 1
		if not visible then push=0 return end
		if prev~=width then
			prev=width
			plane.Size=original*V(1+(width-3)*.14,1,1)
		end
		local t=os.clock()
		local desired
		if dragging and hit.kind=="cut" then
			local n=hit.normal
			local tangent=Vector3.xAxis-n*n.X
			if tangent.Magnitude<.01 then tangent=Vector3.zAxis-n*n.Z end
			tangent=tangent.Unit
			if tangent:Dot(cam.CFrame.RightVector)<0 then tangent=-tangent end
			local p=hit.point+n*.115+tangent*offset
			desired=CFrame.lookAt(p,p-tangent,n)
		else
			local sway=math.min(walk/15,1)
			local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
			local left=math.min(.96,.80*aspect)
			local z=math.max(2.17,2.1/math.max(.62,aspect))
			desired=cam.CFrame*cf(left+.035*math.cos(t*8)*sway,-.998+.032*math.sin(t*9)*sway-.015*math.cos(t*2.8),-z)
				*rot(-.09,.48,-.14)
		end
		if dragging or push>0 then
			local factor=if dragging then 30 else 24
			start=start:Lerp(desired,1-math.exp(-factor*dt))
			push=if dragging then .16 else math.max(0,push-dt)
		else
			start=desired
		end
		plane:PivotTo(start)
	end
	return api
end
