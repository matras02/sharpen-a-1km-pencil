-- The original wood and vista are packaged with the place, without HTTP,
-- asset uploads or a post-processing plug-in. All boards share one texture.
local AS=game:GetService("AssetService")
local codec=game:GetService("EncodingService")
local core=game.ReplicatedStorage.Pencil
local C=require(core.Craft)
local V,F,P=Vector3.new,CFrame.new,Vector2.new

local function bitmap(name,w,h)
	local folder=core:WaitForChild(name)
	local bytes=buffer.create(w*h*4)
	local cursor,i=0,0
	while cursor<buffer.len(bytes) do
		local data=folder:WaitForChild(tostring(i),8)
		if not data then return end
		local chunk=codec:Base64Decode(buffer.fromstring(data.Value))
		buffer.copy(bytes,cursor,chunk)
		cursor+=buffer.len(chunk) i+=1
	end
	-- The distant view is seen through small panes. Leave the editable
	-- memory budget for the full-resolution geometry near the blade.
	if name=="Harbour" then
		local out=buffer.create(768*384*4)
		for y=0,383 do
			local src=math.floor(4*y/3)*w
			for x=0,767 do
				buffer.writeu32(out,4*(768*y+x),buffer.readu32(bytes,4*(src+math.floor(4*x/3))))
			end
			if y%96==95 then task.wait() end
		end
		bytes=out w=768 h=384
	end
	local image=AS:CreateEditableImage({Size=P(w,h)})
	if image then image:WritePixelsBuffer(Vector2.zero,P(w,h),bytes) end
	return image
end
local function background(parent,image,i)
	local p=C.part(parent,"Afternoon",V(180,90,.16),F(i*180+32,23,-81),"A9BAC0")
	p.CastShadow=false
	if image then
		local g=Instance.new("SurfaceGui")
		g.Face=Enum.NormalId.Back
		g.Active=false
		g.LightInfluence=0
		g.Brightness=1.5
		g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize=P(1024,512)
		local l=Instance.new("ImageLabel")
		l.BackgroundTransparency=1
		l.Size=UDim2.fromScale(1,1)
		l.ImageContent=Content.fromObject(image)
		l.Parent=g
		g.Parent=p
	end
	return p
end
-- Lower contrast grain for the dark walnut grip.
local function grainMap(source)
	local image=AS:CreateEditableImage({Size=P(192,192)})
	if not image then return end
	local src=source:ReadPixelsBuffer(Vector2.zero,P(768,768))
	local dst=buffer.create(192*192*4)
	for y=0,191 do
		for x=0,191 do
			local i=(y*3072+4*x)*4
			local c=math.clamp(144+(buffer.readu8(src,i+1)+buffer.readu8(src,i+5))*.46,170,255)
			if x<12 and y<12 then c=255 end
			buffer.writeu32(dst,(192*y+x)*4,4278190080+math.floor(c)*65793)
		end
	end
	image:WritePixelsBuffer(Vector2.zero,P(192,192),dst)
	return image
end
local function plankMesh(parent,image)
	local mesh=assert(AS:CreateEditableMesh())
	local normal=mesh:AddNormal(V(0,1,0))
	for j=-3,3 do
		local a,b=14*j-6.965,14*j+6.965
		local v0=((j+3)*.131)% .67
		local v1=v0+.32
		local id={
			mesh:AddVertex(V(-48,0,a)),mesh:AddVertex(V(-48,0,b)),
			mesh:AddVertex(V(48,0,b)),mesh:AddVertex(V(48,0,a)),
		}
		local uv={
			mesh:AddUV(P(0,v0)),mesh:AddUV(P(0,v1)),mesh:AddUV(P(1,v1)),mesh:AddUV(P(1,v0)),
		}
		local color=mesh:AddColor(Color3.fromRGB(228-(j%3)*9,234-(j%3)*8,244-(j%3)*8),1)
		for _,k in {2,3} do
			local f=mesh:AddTriangle(id[1],id[k],id[k+1])
			mesh:SetFaceUVs(f,{uv[1],uv[k],uv[k+1]})
			mesh:SetFaceColors(f,{color,color,color})
			mesh:SetFaceNormals(f,{normal,normal,normal})
		end
	end
	local fixed=AS:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true})
	if fixed then mesh:Destroy() mesh=fixed end
	local p=AS:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	p.Color=Color3.new(1,1,1)
	p.TextureContent=Content.fromObject(image)
	p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
	p.Name="Oiled oak" p.CastShadow=false
	p.Parent=parent
	return p,mesh
end

-- Soft contact occlusion is independent of the quality of the engine's
-- shadow maps. Geometry of this strip follows the remaining material.
local function contact(parent)
	local em=assert(AS:CreateEditableMesh())
	local rows={}
	local stops={{-10,0},{-7,.18},{-4.8,.58},{0,.74},{4.8,.65},{7,.35},{10,.14},{15,0}}
	for i,x in {0,7,17,28,45,230} do
		local row={}
		for j,b in ipairs(stops) do
			local width=math.min(1,.17+x/27)
			local f=if i==1 then 0 elseif i==2 then .19 elseif i==3 then .47 else 1
			row[j]={em:AddVertex(V(x-115,0,b[1]*width-2.5)),em:AddColor(Color3.fromRGB(30,18,12),b[2]*f)}
			if i>1 and j>1 then
				local a,b,c,d=rows[i-1][j-1],rows[i-1][j],row[j],row[j-1]
				for _,tri in {{a,b,c},{a,c,d}} do
					local u,v,w=tri[1],tri[2],tri[3]
					local face=em:AddTriangle(u[1],v[1],w[1])
					em:SetFaceColors(face,{u[2],v[2],w[2]})
				end
			end
		end
		rows[i]=row
	end
	local fixed=AS:CreateEditableMeshAsync(Content.fromObject(em),{FixedSize=true})
	if fixed then em:Destroy() em=fixed end
	local part=AS:CreateMeshPartAsync(Content.fromObject(em),{CollisionFidelity=Enum.CollisionFidelity.Box})
	part.Name="Pencil occlusion"
	part.Anchored=true part.CanCollide=false part.CanTouch=false part.CanQuery=false
	part.CastShadow=false part.Transparency=.02 part.Color=Color3.new(1,1,1)
	part.Parent=parent
	return part,em
end
return function()
	local m=C.model(workspace,"Workshop surfaces")
	local api={images={},meshes={}}
	local boards,skies={},{}
	local base=0
	local lastTile,lastSky
	local success,shade,shadowMesh=pcall(contact,m)
	if success then api.meshes[1]=shadowMesh else shade=nil end
	local foot=C.round(m,V(.014,1.92,1.92),F(0,.06,0)*CFrame.Angles(0,0,math.pi/2),"281D17")
	foot.Transparency=.76 foot.CastShadow=false
	local function setup()
		local sky=bitmap("Harbour",1024,512)
		api.images[1]=sky
		for i=1,3 do skies[i]=background(m,sky,i-1) end
		local oak=bitmap("Oak",768,768)
		if oak then
			api.images[2]=oak
			api.grain=grainMap(oak)
			local plank,mesh=plankMesh(m,oak)
			api.meshes[2]=mesh
			for i=1,5 do
				boards[i]=if i==1 then plank else plank:Clone()
				boards[i].Parent=m
			end
		end
		lastTile=nil lastSky=nil
	end
	local ok,err=pcall(setup)
	if not ok then warn("Fallback timber: "..tostring(err)) end
	function api:update(x)
		local tile=math.clamp(math.floor(x/96),1,36)
		if tile~=lastTile then
			for i,p in ipairs(boards) do
				local n=tile+i-3
				p.CFrame=F(96*n,.028,0)*CFrame.Angles(0,(n%2)*math.pi,0)
			end
			lastTile=tile
		end
		local index=math.clamp(math.floor((x+44)/180),1,19)
		if index~=lastSky then
			for i,p in ipairs(skies) do p.CFrame=F((index+i-2)*180+32,23,-81) end
			lastSky=index
		end
		base=x
	end
	function api:shadow(point,offsets,pos)
		if not point then
			if shade then shade.Parent=nil end
			foot.Parent=nil
			return
		end
		foot.Parent=m
		foot.CFrame=F(pos.X,.062,pos.Z)*CFrame.Angles(0,0,math.pi/2)
		foot.Transparency=math.clamp(.74+(pos.Y-3.4)*.1,.68,1)
		if not shade then return end
		shade.Parent=m
		local x=math.max(point,base-85)
		local newSize=math.min(230,3615-x)
		if math.abs(shade.Size.X-newSize)>.005 then shade.Size=V(newSize,shade.Size.Y,shade.Size.Z) end
		shade.CFrame=F(x+newSize/2,.055,2.5)
	end
	api:update(0)
	return api
end
