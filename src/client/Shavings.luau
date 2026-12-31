-- Paper-thin curled strips with a stripe of lacquer. Recycle a finite pool;
-- only airborne debris is stepped. No contacts or physics replication.
local Mesh=require(script.Parent.Mesh)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local function curl()
	local data={v={},f={},c={0xAE7540,0xDDB587,0xF4D6A9,0xA45816}}
	for i=0,15 do
		local t=i*.53
		local radius=.11+.34*i/15
		for j,w in ipairs({-.29,.17,.28}) do
			local p=V(w+.018*i-.14,radius*math.cos(t),radius*math.sin(t))
			table.insert(data.v,p.X) table.insert(data.v,p.Y) table.insert(data.v,p.Z)
			if i>0 and j>1 then
				local n=i*3+j
				local k=if j==3 then 4 elseif i%4==0 then 3 else 2
				for _,ix in ipairs({n-4,n-3,n,k,n-4,n,n-1,k,n,n-3,n-4,1,n-1,n,n-4,1}) do
					table.insert(data.f,ix)
				end
			end
		end
	end
	return Mesh.build(data,"Wood curl",true)
end

return function(parent)
	local proto,em=curl()
	local api={mesh=em}
	local folder=Instance.new("Folder")
	folder.Name="Shavings"
	folder.Parent=parent
	local pool={}
	local rng=Random.new()
	local function range(a,b) return rng:NextNumber(a,b) end
	for i=1,48 do
		local p
		if i<=32 then
			p=proto:Clone()
			p.Size=proto.Size*range(1.02,1.76)
		else
			p=Instance.new("WedgePart")
			p.Color=if i%3==0 then Color3.fromHex("41394B") else Color3.fromHex("201F2D")
			p.Size=V(range(.25,.55),range(.23,.58),range(.55,1.03))
			p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
		end
		p.CastShadow=false
		pool[i]={p=p,size=p.Size}
	end
	proto:Destroy()
	local w,g=0,0
	function api:burst(pose,black)
		for _=1,(if black then 4 else 5) do
			local i
			if black then g=g%16+1 i=32+g else w=w%32+1 i=w end
			local d=pool[i]
			d.pos=pose*V(-.6,.6,range(-1.3,1.3))
			d.velocity=pose:VectorToWorldSpace(V(range(-11,-3),range(6,14),range(-1,5)))
			d.rot=R(range(0,6),range(0,6),range(0,6))
			d.spin=range(3,10)
			d.time=0
			d.p.Size=d.size
			d.p.CFrame=F(d.pos)*d.rot
			d.p.Parent=folder
		end
	end
	function api:step(dt,root)
		for _,d in ipairs(pool) do
			if not d.time then continue end
			d.time+=dt
			d.rot*=R(dt*d.spin,dt*4,dt)
			if d.time<.79 then
				d.velocity-=V(0,39*dt,0)
				d.pos+=d.velocity*dt
				if d.pos.Y<.44 then
					d.pos=V(d.pos.X,.44,d.pos.Z)
					d.velocity=V(d.velocity.X*.52,math.abs(d.velocity.Y)*.23,d.velocity.Z*.55)
				end
				d.start=d.pos
			else
				local u=math.min(1,(d.time-.79)/.45)
				if u==1 or not d.start then
					d.p.Parent=nil d.time=nil d.start=nil
					continue
				end
				d.pos=d.start:Lerp(root,u*u)+V(0,math.sin(u*math.pi)*2,0)
				d.p.Size=d.size*(1-u*.86)
			end
			d.p.CFrame=F(d.pos)*d.rot
		end
	end
	return api
end
