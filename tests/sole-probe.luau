-- Play client only. Prepend to a Studio input test and call probe() after
-- the tool has settled for a render frame. Reject a sample with contacts==0.
-- Reads the live iron and rendered triangles, independent of the cutting
-- kernel, the collision proxies, and the tool's support calculation.
local function probe()
	local workshop=workspace.Workshop
	local iron=workshop["Bench plane"]["Bench plane · iron"]
	local scale=iron.Size.Z/2.025
	local stats={minGap=0,penetration=0,contacts=0,points=0,near=0,
		bladeGap=0,bladeHits=0,centerGap=0,centerHit=false,scale=scale}
	if scale<.5 then return stats end -- carried in the hand
	local pose=iron:GetPivot()
	local surfaces={}
	for i=1,3 do
		local tile=workshop["One kilometre"]["Working surface "..i]
		-- Active tiles use the original mesh scale even as vertices move.
		local localPose=tile.CFrame:ToObjectSpace(pose)
		surfaces[i]={mesh=tile.MeshContent.Object,pose=localPose,down=-localPose.UpVector*32}
	end
	-- The lowest corner of the ground iron is slightly below Y=0.
	-- Transform the end of the inclined plate from the bed in Plane.luau.
	local edge=CFrame.Angles(0,0,-.96)*Vector3.new(-1.09+2.157/2,-.053,0)
	local function sample(x,z,blade)
		stats.points+=1
		local lowest=math.huge
		for _,s in ipairs(surfaces) do
			local origin=s.pose*Vector3.new(x*scale,16,z*scale)
			local id,hit=s.mesh:RaycastLocal(origin,s.down)
			if id then
				local gap=(origin-hit):Dot(s.pose.UpVector)-16
				lowest=math.min(lowest,gap)
			end
		end
		if lowest==math.huge then return end
		if blade then
			lowest+=edge.Y*scale
			if stats.bladeHits==0 or lowest<stats.bladeGap then stats.bladeGap=lowest end
			stats.bladeHits+=1
		end
		if x==0 and z==0 then stats.centerGap=lowest stats.centerHit=true end
		if stats.contacts==0 or lowest<stats.minGap then
			stats.minGap=lowest
			stats.worstX=x*scale stats.worstZ=z*scale
		end
		stats.contacts+=1
		if math.abs(lowest)<=.05 then stats.near+=1 end
	end
	-- Full rectangular envelope, including the corners outside the small
	-- machining radii, both sides of the mouth and the origin of the tool.
	for j=-4,4 do
		local z=1.0125*j/4
		for i=0,7 do sample(-2.94+(2.94-.038)*i/7,z,false) end
		sample(0,z,false)
		for i=0,6 do sample(.225+(2.73-.225)*i/6,z,false) end
		sample(edge.X,(1.576/2-.066)*j/4,true)
	end
	stats.penetration=math.max(0,-stats.minGap)
	return stats
end
