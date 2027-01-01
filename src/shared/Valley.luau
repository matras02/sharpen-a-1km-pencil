-- A playable strip of oak through open pasture. The terrain is baked once
-- by GiantPreview. Only the nearby farmsteads and groves are drawn in Play.
local Valley={}
local C=require(script.Parent.Craft)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local grass,stone=Enum.Material.Grass,Enum.Material.Rock
local wood,plaster=Enum.Material.Wood,Enum.Material.Plaster
local function height(x,z)
	local d=math.sqrt((x-math.clamp(x,0,3600))^2+z*z)
	local rise=math.clamp((d-70)/160,0,1)
	local ridge=math.clamp((d-245)/420,0,1)
	local hill=math.noise(x/128,z/145,2.4)
	local peak=math.noise(x/210,z/196,7.3)
	return -5+rise*(18+hill*22)+ridge*(73+peak*101+hill*26)
		+math.noise(x/55,z/58,7)*math.min(8,ridge*10+2)
end
function Valley.ground()
	local t=workspace.Terrain
	t:SetMaterialColor(grass,Color3.fromRGB(105,124,61))
	t:SetMaterialColor(Enum.Material.LeafyGrass,Color3.fromRGB(80,108,61))
	t:SetMaterialColor(stone,Color3.fromRGB(116,117,112))
	-- Cache entire vertical profiles at 1/4 stud intervals and share rows
	-- of air. All regions use the same height function across boundaries.
	local profiles={}
	local air=Enum.Material.Air
	local function column(h,mat)
		local ix=math.clamp(math.floor((h+16)*4+.5),9,766)
		local key=ix+mat.Value*1024
		local c=profiles[key]
		if not c then
			c={}
			for y=1,48 do
				local n=math.clamp(ix/16-y+1,0,1)
				c[y]={if n==0 then air else mat,n}
			end
			profiles[key]=c
		end
		return c
	end
	for i=-4,22 do
		for j=-4,3 do
			local a=V(i*192,-16,j*192)
			local materials,occupancy={},{}
			local top=1
			local grid={}
			for u=1,48 do
				local x=a.X+u*4-2
				local columns={}
				for v=1,48 do
					local z=a.Z+v*4-2
					local h=height(x,z)
					local mat=if h>85+math.noise(x/41,z/42)*44 then stone
						elseif h>25+math.noise(x/64,z/60)*31 then Enum.Material.LeafyGrass else grass
					-- A bare strip below the bench keeps tall grass off the tabletop.
					if x>=-48 and x<=3648 and math.abs(z)<=52 then
						h=-8 mat=Enum.Material.Ground
					end
					columns[v]=column(h,mat)
					top=math.max(top,math.ceil((h+16)/4)+1)
				end
				grid[u]=columns
			end
			top=math.min(48,top)
			for u=1,48 do
				local columns=grid[u]
				materials[u]={} occupancy[u]={}
				for y=1,top do
					local m,n=table.create(48),table.create(48)
					for v=1,48 do
						local c=columns[v][y]
						m[v]=c[1] n[v]=c[2]
					end
					materials[u][y]=m occupancy[u][y]=n
				end
			end
			t:WriteVoxels(Region3.new(a,a+V(192,top*4,192)),4,materials,occupancy)
		end
		if i%2==0 then task.wait() end
	end
end

local function cottage(parent,x,z,yaw,style)
	local m=C.model(parent,"Farmhouse")
	local base=F(x,height(x,z)-.9,z)*R(0,yaw,0)
	local roof=({"8C4531","555960","A55036","574B44"})[style]
	local body=({"EBDFBE","D0BD97","AD7251","E5E0CF"})[style]
	local trim=if style==1 or style==4 then "42564B" else "543D32"
	local function slab(name,cf,w,h,d,c,mat)
		return C.part(m,name,V(w,h,d),base*cf,c,mat or wood)
	end
	local sill=if style%2==1 then 18 else 13
	slab("Stone footing",F(0,-2,0),38.5,8,25.5,"7E7466",Enum.Material.Cobblestone)
	slab("Limewash",F(0,sill*.5+.5,0),38,sill-1,25,body,plaster)
	for _,s in {-1,1} do
		local wedge=Instance.new("WedgePart")
		wedge.Size=V(38,10,12.5)
		wedge.Anchored=true wedge.CanCollide=false wedge.CanQuery=false wedge.CanTouch=false
		wedge.CFrame=base*F(0,sill+5,s*6.25)*R(0,if s==1 then math.pi else 0,0)
		wedge.Color=Color3.fromHex(body) wedge.Material=plaster wedge.Parent=m
		slab("Tiled pitch",F(0,sill+4.78,s*7.36)*R(s*math.atan(.8),0,0),42,1.12,19.1,roof,Enum.Material.RoofShingles)
		slab("Gutter",F(0,sill-1.42,s*14.75),42,.62,.66,"493B33")
		slab("Fascia",F(0,sill-.45,12.7*s),38.8,.74,.5,"614338")
		slab("Gable beam",F(19.3*s,sill-.38,0),.66,.68,25.5,"644232")
		slab("Loft trim",F(19.08*s,sill+2.6,0),.35,4.52,4.44,"D1BD94")
		slab("Loft",F(19.31*s,sill+2.6,0),.35,3.87,3.58,"344143")
		slab("Casement",F(19.52*s,sill+2.6,0),.15,3.92,.23,"E9DABF")
		slab("Timber",F(19.25*s,sill*.52,12.54),.62,sill,.67,"785138")
		if sill>15 then
			slab("Belt course",F(19.24*s,9.86,0),.62,.45,25.3,"9F8163")
		end
		for _,k in {-1,1} do
			slab("End window",F(19.1*s,6,k*6),.42,5.9,4.2,trim)
			slab("Glass",F(19.36*s,6,k*6),.15,5,3.3,"35444C")
			slab("Shutter",F(19.25*s,6,k*8.89),.37,5.51,1.43,trim)
			slab("Shutter",F(19.25*s,6,k*3.11),.37,5.51,1.43,trim)
			slab("Transom",F(19.52*s,7.22,k*6),.24,.23,3.34,"E4D7B5")
			slab("Lintel",F(19.48*s,9,k*6),.56,.54,5.3,"BCA483")
			slab("Frame",F(19.54*s,6,k*6),.28,5.36,.24,"F6EED2")
			slab("Sill",F(19.48*s,3,k*6),.56,.54,5.3,"BCA483")
		end
	end
	slab("Ridge",F(0,sill+10.75,0),42,.8,1.16,roof,Enum.Material.Brick)
	slab("Flue",F(11,sill+7,-4),3.7,17,3.7,"825646",Enum.Material.Brick)
	slab("Chimney crown",F(11,sill+15.5,-4),4.3,.8,4.3,"584943")
	for _,k in {-1,1} do
		slab("Pot",F(11+k*.94,sill+16.9,-4),1.1,2.4,1.13,"91543B",Enum.Material.Brick)
	end
	slab("Door",F(0,5,12.6),5.2,9.9,.55,trim)
	slab("Lintel",F(0,10.03,13),6.2,.53,1.4,"EEE0BF")
	for _,u in {-13,-5,5,13} do
		for _,y in if sill>15 then {5.9,13.42} else {6.1} do
			slab("Shutters",F(u,y,12.61),5.9,5.1,.38,trim)
			slab("Reveal",F(u,y,12.87),3.64,5.42,.23,"F4EDDB")
			slab("Pane",F(u,y,13.02),2.97,4.6,.12,"35454D")
			slab("Mullion",F(u,y,13.14),.2,4.6,.14,"E9DABF")
		end
	end
	if style==1 or style==3 then
		slab("Porch",F(0,10.25,15.8)*R(.24,0,0),39,.7,7.9,roof,Enum.Material.RoofShingles)
		for _,u in {-18,-4,4,18} do slab("Post",F(u,4,19),.68,11,.68,trim) end
		slab("Deck",F(0,.35,16),38,.8,7,"79604A")
		for _,s in {-1,1} do
			slab("Balustrade",F(s*11,3.86,19),14,.38,.54,trim)
			for j=1,6 do slab("Spindle",F(s*(4+2*j),2.28,19),.29,3.2,.35,trim) end
		end
	end
end
local function fence(m,x,z,n)
	for k=0,n do
		local px=x+k*11
		local y=height(px,z)
		C.part(m,"Split post",V(.72,6.7,.76),F(px,y+1.79,z)*R(0,k*.73,.035*math.sin(k*2)),"68513B",wood)
		if k>0 then
			local left=height(px-11,z)
			for _,h in {1.8,4.15} do
				C.part(m,"Rail",V(11.13,.53,.39),F(px-5.5,(y+left)*.5+h,z+.4)*R(0,0,math.atan((y-left)/11)),"8B6C4A",wood)
			end
		end
	end
end

local Grove=require(script.Parent.Grove)
local function grove(parent,i,types)
	local rng=Random.new(15564+i*515)
	local model=C.model(parent,"Orchard "..i)
	local function tree(x,z,h,k)
		local far=math.abs(z)>289 or x< -225 or x>3810
		local kind=if far or (math.abs(z)>205 and h<44) then 4 else k
		local yaw=rng:NextNumber(0,2*math.pi)
		local width=rng:NextNumber(.8,1.28)
		local tint=rng:NextNumber(.86,1)
		local y=height(x,z)-math.min(h*.055,2.1)
		if h<17 then y-=h*.19 width*=1.48 end
		local base=F(x,y,z)*R(0,yaw,0)
		if types and types[kind] then
			local p=types[kind].part:Clone()
			local scale=V(h*width,h,h*width)/50
			p.Size=p.Size*scale
			p.CFrame=base*F(types[kind].center*scale)
			p.Color=Color3.new(tint,tint,tint*.94)
			p.Parent=model
		elseif h>30 then
			Grove.native(model,base,h,kind)
		end
	end
	local x=i*288
	for _,s in {-1,1} do
		local a=rng:NextNumber(-.49,.49)+(if s==1 then math.pi else 0)
		local hx=x+(if s<0 then 82 else 195)+rng:NextNumber(-30,30)
		local hz=s*rng:NextNumber(137,211)
		local style=(i*3+s)%4+1
		if i==0 and s<0 then hx=48 hz=-169 a=.52 style=1 end
		if i==-1 and s<0 then style=2 end
		if i%3~=2 or s<0 then
			cottage(model,hx,hz,a,style)
			tree(hx+36,hz+10,49,2)
			tree(hx-54,hz-5,51,1)
			for j=1,6 do
				tree(hx-30-j*4,hz-s*(6+math.sin(j)*4),10+j%3*3,4)
			end
		end
		if i%2==0 then fence(model,x-14,s*78,10) end
		for j=1,4 do
			local px=x+162+rng:NextNumber(-12,39)
			tree(px,s*rng:NextNumber(78,124),rng:NextNumber(39,73),if j==1 then 1 else 2)
		end
		for j=1,16 do
			local tx=x+rng:NextNumber(-5,290)
			local tz=s*rng:NextNumber(270,483)
			tree(tx,tz,rng:NextNumber(25,57),if j%4==0 then 1 else 3)
		end
		for j=1,6 do
			local tx=x+rng:NextNumber(-8,290)
			tree(tx,s*rng:NextNumber(89,135),rng:NextNumber(8,15),4)
		end
	end
	if i==-1 or i==13 then
		local ox=if i<0 then -176 else 3776
		cottage(model,ox,8,if i<0 then 1.28 else -1.92,2)
		for j=1,38 do
			local tx=ox+(if i<0 then -1 else 1)*rng:NextNumber(35,275)
			tree(tx,rng:NextNumber(-106,106),rng:NextNumber(27,65),j%3+1)
		end
		tree(ox+20,48,54,1)
		tree(ox-6,-37,60,2)
	end
	return model
end
function Valley.build(parent,preview)
	local types=if preview then nil else Grove.create()
	local loaded={}
	local last
	return function(x)
		local section=math.floor(x/288+.5)
		if last==section then return end
		last=section
		for i,node in pairs(loaded) do
			if i<section-3 or i>section+2 then node:Destroy() loaded[i]=nil end
		end
		local radius=if preview then 1 else 3
		for i=math.max(-2,section-radius),math.min(14,section+radius-1) do
			if not loaded[i] then loaded[i]=grove(parent,i,types) end
		end
	end
end
return Valley
