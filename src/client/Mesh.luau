-- Local palette meshes. Keep the original vertex IDs only for the changing tip.
local AS=game:GetService("AssetService")
local Mesh={}
local V=Vector3.new
function Mesh.build(raw,name,dynamic)
	local em=assert(AS:CreateEditableMesh(),"Mesh memory budget exhausted")
	local colors,ids,faces={},{},{}
	local groups=raw.smoothingGroups and {}
	local uv={}
	local min,max=V(1e6,1e6,1e6),-V(1e6,1e6,1e6)
	for i,n in ipairs(raw.c) do
		colors[i]=em:AddColor(Color3.fromRGB(math.floor(n/65536)%256,math.floor(n/256)%256,n%256),1)
	end
	for i=1,#raw.v,3 do
		local pt=V(raw.v[i],raw.v[i+1],raw.v[i+2])
		min=min:Min(pt) max=max:Max(pt)
	end
	local center=(min+max)*.5
	for i=1,#raw.v,3 do
		ids[#ids+1]=em:AddVertex(V(raw.v[i],raw.v[i+1],raw.v[i+2])-center)
	end
	if raw.uv then
		for i,coord in pairs(raw.uv) do uv[i]=em:AddUV(coord) end
	end
	for i=1,#raw.f,4 do
		local a,b,c,k=raw.f[i],raw.f[i+1],raw.f[i+2],raw.f[i+3]
		local face=em:AddTriangle(ids[a],ids[b],ids[c])
		faces[#faces+1]=face
		local color=colors[k]
		if raw.uv then em:SetFaceUVs(face,{uv[a],uv[b],uv[c]}) end
		em:SetFaceColors(face,{color,color,color})
		if groups then
			local group=raw.smoothingGroups[#faces]
			local function normalAt(id)
				-- Adjacent faces in one group share the auto-updated vertex normal.
				local ix=id*8+group
				local n=groups[ix]
				if not n then n=em:AddNormal() groups[ix]=n end
				return n
			end
			em:SetFaceNormals(face,{normalAt(a),normalAt(b),normalAt(c)})
		else
			local normal=em:AddNormal()
			em:SetFaceNormals(face,{normal,normal,normal})
		end
	end
	if not dynamic then
		local fixed=AS:CreateEditableMeshAsync(Content.fromObject(em),{FixedSize=true})
		if fixed then em:Destroy() em=fixed end
	end
	local part=AS:CreateMeshPartAsync(Content.fromObject(em),{CollisionFidelity=Enum.CollisionFidelity.Box})
	part.Anchored=true
	part.CanCollide=false part.CanQuery=false part.CanTouch=false
	part.Color=Color3.new(1,1,1)
	part.Material=Enum.Material.SmoothPlastic
	part.Name=name
	part.PivotOffset=CFrame.new(-center)
	return part,em,ids,center,faces,colors
end
return Mesh
