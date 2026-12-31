-- Paper-thin curled strips with a stripe of lacquer. Recycle a finite pool;
-- only airborne debris is stepped. No contacts or physics replication.
local Mesh=require(script.Parent.Mesh)
local B=require(game.ReplicatedStorage.Pencil.Balance)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local function curl()
	local data={v={},f={},c={0xE99B4B,0xFBD589,0xFFE5AD,0xFFFFFF}}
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
	local proto,em,_,_,_,colors=curl()
	proto.CastShadow=false
	local folder=Instance.new("Folder")
	folder.Name="Catch tray"
	folder.Parent=parent
	local api={pool={},count=0,wood=0,lead=0}
	local rand=Random.new()
	local function range(a,b) return rand:NextNumber(a,b) end
	for i=1,64 do
		local p
		if i<=36 then
			p=proto:Clone()
			p.Size=proto.Size*range(.56,1.08)
		else
			p=Instance.new("WedgePart")
			p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
			p.CastShadow=false
			p.Color=if i%3==0 then Color3.fromHex("45404B") else Color3.fromHex("1D1926")
			p.Size=V(range(.13,.25),range(.12,.22),range(.22,.46))
		end
		api.pool[i]={part=p}
	end
	proto:Destroy()
	function api:reset(spec)
		for _,d in ipairs(self.pool) do d.part.Parent=nil d.flying=false end
		self.count=0 self.wood=0 self.lead=0 self.spec=spec
		em:SetColor(colors[4],Color3.fromRGB(math.floor(spec.body/65536)%256,math.floor(spec.body/256)%256,spec.body%256))
	end
	function api:emit(turn)
		local black=turn>=self.spec.wood
		local r=B.radius(self.spec,turn)
		local ix
		if black then self.lead=self.lead%28+1 ix=36+self.lead
		else self.wood=self.wood%36+1 ix=self.wood end
		local d=self.pool[ix]
		local x=if black then range(.05,math.max(.15,(self.spec.core-r)/B.slope)) else range(.25,(1.59-r)/B.slope)
		d.pos=V(B.tip+x,B.axis+r+x*B.slope,.48)
		d.vel=V(range(-1.5,4.2),range(.65,3.8),range(3.35,5.25))
		d.rot=R(range(0,6),range(0,6),range(0,6))
		d.twist=range(3,10)
		d.floor=if black then range(1.43,1.67) else range(1.59,1.92)
		d.bounce=1 d.flying=true
		d.part.CFrame=F(d.pos)*d.rot
		d.part.Parent=folder
	end
	function api:step(dt,turn,delta)
		self.count+=delta*(if turn>=self.spec.wood then 18 else 11)
		while self.count>=1 do self.count-=1 self:emit(turn) end
		for _,d in ipairs(self.pool) do
			if not d.flying then continue end
			d.vel-=V(0,33*dt,0)
			local pos=d.pos+d.vel*dt
			if pos.Z>1.99 then d.vel=V(d.vel.X,d.vel.Y,-2.8) end
			if pos.Y<=d.floor then
				pos=V(pos.X,d.floor,pos.Z)
				if d.bounce==1 then
					d.bounce=0 d.vel=V(d.vel.X*.4,range(1.4,3.2),range(-4,-1.5))
				else d.flying=false end
			end
			d.pos=V(math.clamp(pos.X,-3.6,4.56),pos.Y,math.clamp(pos.Z,-1.83,2.1))
			d.rot*=R(dt*d.twist,dt*3,dt)
			d.part.CFrame=F(d.pos)*d.rot
		end
	end
	return api
end
