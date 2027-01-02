-- Shared cylindrical sample grid. Three full-detail tiles follow the player.
-- Every neighbouring pair reads the very same ring at their join.
local core=game.ReplicatedStorage.Pencil
local B,C=require(core.Balance),require(core.Craft)
local Mesh=require(script.Parent.Mesh)
local V,F,R,P=Vector3.new,CFrame.new,CFrame.Angles,Vector2.new
local N,L=B.sides,24
local last=B.total/L-1
local flat=B.radius*math.cos(math.pi/6)
local normal={}
for j=0,N do normal[j]=V(0,math.sin(B.pitch*j),math.cos(B.pitch*j)) end
normal[N]=normal[0]
local function metalTail(model)
	local raw={v={},f={},c={0xC59851,0xF5D997,0x765633,0xBDC1B8,0x242E2A,0xA65646,0xCC7766,0x914534,0xD5B777}}
	local rings={{0,nil,5},{.38,nil,5},{.63,8.06,2},{.81,8.07,1},{1,7.88,3},{1.19,7.83,9},
		{1.36,8.04,2},{1.53,8.05,9},{1.76,7.8,3},{2.36,7.79,1},{2.47,7.92,2},
		{5.29,7.92,0},{5.4,7.8,3},{6.29,7.8,9},{6.4,8.04,2},{6.59,8.04,1},
		{6.69,7.83,3},{6.98,7.83,1},{7.12,8.1,2},{7.31,8.1,1},{7.5,7.94,3},{7.6,7.03,5}}
	local function band(ring,count,handle)
		local base=#raw.v/3
		for i,s in ipairs(ring) do
			for j=0,count-1 do
				local a=2*math.pi*j/count
				local r=s[2] or B.original(30,j*N/count)
				table.insert(raw.v,s[1]) table.insert(raw.v,math.sin(a)*r) table.insert(raw.v,math.cos(a)*r)
				if i>1 then
					local m=(i-2)*count+base
					local u,v=m+j+1,m+(j+1)%count+1
					local tint=if s[3]==0 then (if j%3==0 then 3 elseif j%3==1 then 9 else 1) else s[3]
					for _,k in {u,u+count,v+count,tint,u,v+count,v,tint} do table.insert(raw.f,k) end
				end
			end
		end
		if not handle then return end
		local obj,mesh=Mesh.build(raw,"Crimped brass and rubber")
		obj.Material=Enum.Material.Metal
		obj:PivotTo(F(B.total,B.axis,0)) obj.Parent=model
		return mesh
	end
	band(rings,N,false)
	local rubber=band({{7.36,6.97,8},{7.98,6.98,8},{13.6,6.98,6},{14.04,6.95,6},{14.32,6.78,7},{14.46,6.5,6},{14.5,.005,6}},N,true)
	return {rubber}
end

local function surface(finish,editable)
	local image=finish and finish.color
	local raw={v={},f={},c=if image then {0xFFFFFF,0xF7F1EB,0xE2DFD9,0xC6BDA8,0xFFF9E8} else
		{0x225C4B,0xE5B47F,0x343338,0xB0875A,0x245E4B}}
	local stride=if editable then 1 else L
	for x=0,L,stride do
		for j=0,N-1 do
			local p=normal[j]*B.original(30,j)
			table.insert(raw.v,x) table.insert(raw.v,p.Y) table.insert(raw.v,p.Z)
			if x>0 then
				local m=(x/stride-1)*N+1
				local a,b=m+j,m+(j+1)%N
				for _,k in {a,a+N,b+N,1,a,b+N,b,1} do table.insert(raw.f,k) end
			end
		end
	end
	local part,em,ids,center,faces,colors=Mesh.build(raw,"Lacquered cedar",true)
	part.Reflectance=0
	-- Scope the finish to the wood, paint and graphite. Brass and rubber
	-- have their own mesh. Retain the atlas on lower graphics settings.
	part.Material=Enum.Material.Wood
	if image then part.TextureContent=Content.fromObject(image) end
	if finish and finish.appearance then finish.appearance:Clone().Parent=part end
	-- Distinct UV islands per material, shared positions at every boundary.
	local uvs,kind,radii,offsets={},{},{},{}
	-- Grain is cut from the solid. Project the same timber coordinate
	-- across both sides of a groove instead of compressing an entire strip
	-- of the atlas towards a disappearing radius.
	local function coord(x,j,k)
		if k==1 then return P(x/L,.021+.378*j/N) end
		local p=normal[j]*(radii[x*N+j%N] or 0)
		local slice=.91*p.Y+.41*p.Z
		return P(x/L,if k==3 then .91+.036*slice else .62+.019*slice)
	end
	local function uv(x,j,k)
		local ix=(k*(L+1)+x)*(N+1)+j
		local id=uvs[ix]
		if not id then
			id=em:AddUV(coord(x,j,k)) uvs[ix]=id
		end
		return id
	end
	local slot={part=part,mesh=em,origin=nil}
	local function paint(x,j,k)
		local i=x/stride*N+j
		if kind[i]==k then return end
		kind[i]=k
		local f,g=faces[2*i+1],faces[2*i+2]
		local a,b,c,d=uv(x,j,k),uv(x+stride,j,k),uv(x+stride,j+1,k),uv(x,j+1,k)
		em:SetFaceUVs(f,{a,b,c}) em:SetFaceUVs(g,{a,c,d})
		local col=colors[if k==1 and j%6==0 then 5 else k]
		em:SetFaceColors(f,{col,col,col}) em:SetFaceColors(g,{col,col,col})
	end
	for x=0,L-stride,stride do
		for j=0,N-1 do paint(x,j,1) end
	end
	-- Split mixed triangles exactly at the finish/wood and wood/lead
	-- contours. Both halves meet at the same two 3D vertices, with separate
	-- UVs. Recycle the small set of extra triangles as the cut advances.
	local pool,split,loss,margin,tints={},{},{},{},{}
	for i=0,14 do
		local c=1-.016*i
		tints[i]=em:AddColor(Color3.new(c,c,c),1)
	end
	local function reserve()
		local item=table.remove(pool)
		if item then return item end
		local a,b,c=em:AddVertex(V()),em:AddVertex(V()),em:AddVertex(V())
		local f,g=em:AddTriangle(a,b,c),em:AddTriangle(a,c,b)
		return {a=a,b=b,c=c,f=f,g=g,uv={em:AddUV(P()),em:AddUV(P()),em:AddUV(P()),em:AddUV(P())}}
	end
	local function tint(k,i)
		if not image or k~=2 then return colors[k] end
		return tints[math.clamp(math.floor(loss[i]*2.8+.5),0,14)]
	end
	local function corner(i,j)
		return {i=i,id=ids[i+1],x=math.floor(i/N),j=j}
	end
	local function material(i)
		return if radii[i]<=B.core+.0001 then 3 elseif margin[i]<0 then 2 else 1
	end
	local function restore(ix)
		local old=split[ix]
		if not old then return end
		em:SetFaceNormals(faces[ix],old.normals)
		em:SetPosition(old.a,V()) em:SetPosition(old.b,V())
		em:SetFaceVertices(old.f,{old.a,old.b,old.c})
		em:SetFaceVertices(old.g,{old.a,old.c,old.b})
		split[ix]=nil table.insert(pool,old)
	end
	-- A cut cell is one blade mark. Its two render triangles share the
	-- normal of their diagonals, without softening the adjoining edge.
	local normals={}
	local function shadeCell(i,h,ix)
		if not normals[i] and loss[i]+loss[h]+loss[i+N]+loss[h+N]<.001 then return end
		local p=em:GetPosition(ids[h+N+1])-em:GetPosition(ids[i+1])
		local q=em:GetPosition(ids[h+1])-em:GetPosition(ids[i+N+1])
		local n=p:Cross(q)
		if n.Magnitude<1e-7 then return end
		if not normals[i] then
			normals[i]={}
			for k=ix,ix+1 do
				local id=if split[k] then split[k].normals[1] else em:GetFaceNormals(faces[k])[1]
				table.insert(normals[i],id)
			end
		end
		em:SetNormal(normals[i][1],n.Unit)
		em:SetNormal(normals[i][2],n.Unit)
	end
	local function shader(ix,x,j,a,b,c,upper)
		local k1,k2,k3=material(a),material(b),material(c)
		-- A deep cut can run from the core straight out to an intact
		-- painted vertex. The exposed face between them is cedar, with
		-- graphite only inside the core. Leave lacquer on the adjoining
		-- outside faces. Never interpolate a paint/lead pair as one seam.
		if k1==3 or k2==3 or k3==3 then
			if k1==1 then k1=2 end
			if k2==1 then k2=2 end
			if k3==1 then k3=2 end
		end
		local face=faces[ix]
		if k1==k2 and k2==k3 then
			if kind[ix]==k1 and k1~=2 then return end
			if split[ix] or kind[ix]==-1 then
				restore(ix)
				em:SetFaceVertices(face,{ids[a+1],ids[b+1],ids[c+1]})
			end
			if kind[ix]~=k1 then
				local u=uv(x,j,k1)
				local v=uv(x+1,j+1,k1)
				em:SetFaceUVs(face,if upper then {u,uv(x+1,j,k1),v} else {u,v,uv(x,j+1,k1)})
			end
			em:SetFaceColors(face,{tint(k1,a),tint(k1,b),tint(k1,c)})
			kind[ix]=k1
			return
		end
		local data=split[ix]
		if not data then
			data=reserve() data.normals=em:GetFaceNormals(face)
			split[ix]=data
		end
		kind[ix]=0
		local u,v,w=corner(a,j),corner(b,if upper then j else j+1),corner(c,j+1)
		local na,nb,nc=table.unpack(data.normals)
		if k1==k2 then
			u,v,w=w,u,v k1,k2=k3,k1 na,nb,nc=nc,na,nb
		elseif k1==k3 then
			u,v,w=v,w,u k1,k2=k2,k3 na,nb,nc=nb,nc,na
		end
		local lacquer=k1==1 or k2==1
		local function cross(o,id,k)
			local d1=if lacquer then margin[u.i] else radii[u.i]-B.core
			local d2=if lacquer then margin[o.i] else radii[o.i]-B.core
			-- A cut exposes cedar immediately below the thin coating.
			-- Uncut edges instead meet on the factory bevel.
			if lacquer and (loss[u.i]>0 or loss[o.i]>0) then
				d1=math.min(d1,B.paintThickness) d2=math.min(d2,B.paintThickness)
			end
			local t=math.clamp(d1/(d1-d2),.001,.999)
			em:SetPosition(id,em:GetPosition(u.id):Lerp(em:GetPosition(o.id),t))
			for l=0,1 do
				local mat=if l==0 then k1 else k2
				em:SetUV(data.uv[k+2*l],coord(u.x,u.j,mat):Lerp(coord(o.x,o.j,mat),t))
			end
		end
		cross(v,data.a,1) cross(w,data.b,2)
		local q=data.uv
		em:SetFaceVertices(face,{u.id,data.a,data.b})
		em:SetFaceVertices(data.f,{data.a,v.id,w.id})
		em:SetFaceVertices(data.g,{data.a,w.id,data.b})
		em:SetFaceNormals(face,{na,nb,nc})
		em:SetFaceNormals(data.f,{nb,nb,nc})
		em:SetFaceNormals(data.g,{nb,nc,nc})
		em:SetFaceUVs(face,{uv(u.x,u.j,k1),q[1],q[2]})
		em:SetFaceUVs(data.f,{q[3],uv(v.x,v.j,k2),uv(w.x,w.j,k2)})
		em:SetFaceUVs(data.g,{q[3],uv(w.x,w.j,k2),q[4]})
		local edge=if k1==2 and image then tints[2] else colors[k1]
		local edge2=if k2==2 and image then tints[2] else colors[k2]
		em:SetFaceColors(face,{tint(k1,u.i),edge,edge})
		em:SetFaceColors(data.f,{edge2,tint(k2,v.i),tint(k2,w.i)})
		em:SetFaceColors(data.g,{edge2,tint(k2,w.i),edge2})
	end
	if not editable then return slot end
	table.clear(kind)
	-- Reuse the same EditableMesh allocation for a decimated patch at
	-- medium distance. A separate mesh for each patch exhausts the mobile
	-- instance budget. The patch collapses to zero area when not needed.
	local farV,farF,farKind,farUVs={},{},{},{}
	local function farUV(x,j,mat)
		if mat==1 then return uv(x,j,mat) end
		local index=(mat*(L+1)+x)*(N+1)+j
		if not farUVs[index] then
			local base,span=if mat==2 then .441 else .841,if mat==2 then .358 else .138
			farUVs[index]=em:AddUV(P(x/L,base+span*j/N))
		end
		return farUVs[index]
	end
	-- The coarse mesh also breaks at cut faces. Otherwise its six-stud
	-- stride could connect a fallen fragment back up to the main body.
	-- Share a band pool across visits. Four bands suffice on intact stock.
	local endFace
	local used=0
	local function profileBand(t,x0,x1,k)
		used+=1
		local first=used*N
		local ax=k*L
		local p0=V(ax+x0-slot.origin,B.axisAt(t,ax+x0)-B.axis,0)-center
		local p1=V(ax+x1-slot.origin,B.axisAt(t,ax+x1)-B.axis,0)-center
		local mid=ax+math.floor((x0+x1)*.5)
		for j=0,N-1 do
			local i=first+j
			if not farV[i] then farV[i]={em:AddVertex(V()),em:AddVertex(V())} end
			em:SetPosition(farV[i][1],p0+normal[j]*B.radiusAt(t,ax+x0,j))
			em:SetPosition(farV[i][2],p1+normal[j]*B.radiusAt(t,ax+x1,j))
		end
		for j=0,N-1 do
			local i=first+j
			if not farF[i] then
				local a,b=table.unpack(farV[i])
				local d,c=table.unpack(farV[first+(j+1)%N])
				farF[i]={em:AddTriangle(a,b,c),em:AddTriangle(a,c,d)}
			end
			local r=B.radiusAt(t,mid,j)
			local mat=if r<=B.core+.015 then 3 elseif r<B.original(30,j)-.018 then 2 else 1
			local key=(x0*(L+1)+x1)*4+mat
			if farKind[i]~=key then
				farKind[i]=key
				local f,g=table.unpack(farF[i])
				local a,b,c,d=farUV(x0,j,mat),farUV(x1,j,mat),farUV(x1,j+1,mat),farUV(x0,j+1,mat)
				em:SetFaceUVs(f,{a,b,c}) em:SetFaceUVs(g,{a,c,d})
				local col=colors[mat]
				em:SetFaceColors(f,{col,col,col}) em:SetFaceColors(g,{col,col,col})
			end
		end
	end
	function slot:profile(t,k)
		if not k and not self.proxy then return end
		self.proxy=k
		-- Keep both sawn ends visible even at lower detail.
		for x=-1,L-1 do
			local ax=if k then k*L+x else -1
			local a=k and x>=0 and B.progress(t,ax)<1
			local b=k and (x>=0 or k==0) and B.progress(t,ax+1)<1
			local edge=if a then ax else ax+1
			endFace(x+L+1,edge-self.origin,if a==b then nil elseif a then 1 else -1,t,edge)
		end
		local previous=used
		used=0
		if k then
			local start=nil
			for x=0,L do
				local ax=k*L+x
				if B.progress(t,ax)==1 then
					start=nil
				elseif not start then
					start=x
				elseif x-start==6 or x==L or B.progress(t,ax+1)==1 then
					profileBand(t,start,x,k)
					start=x
				end
			end
		end
		for i=(used+1)*N,(previous+1)*N-1 do
			em:SetPosition(farV[i][1],V()) em:SetPosition(farV[i][2],V())
		end
	end
	-- A missing ring is empty space, not a vertex at radius zero.
	-- Close the surviving cross-section in its own plane. Cedar forms
	-- an annulus around a separate graphite disk sharing the inner rim.
	local caps,spare={},{[1]={},[-1]={}}
	local hidden={em:AddVertex(V()),em:AddVertex(V()),em:AddVertex(V())}
	local function makeCap(sign)
		local cap={sign=sign,verts={},maps={}}
		local n=em:AddNormal(V(sign,0,0))
		local function face(a,b,c,mat)
			if sign==1 then b,c=c,b end
			local f=em:AddTriangle(cap.verts[a],cap.verts[b],cap.verts[c])
			local tint=colors[if mat==3 then 3 else 4]
			local maps=cap.maps[mat]
			em:SetFaceNormals(f,{n,n,n})
			em:SetFaceColors(f,{tint,tint,tint})
			em:SetFaceUVs(f,{maps[a],maps[b],maps[c]})
		end
		cap.maps[2],cap.maps[3]={},{}
		for j=0,2*N do
			cap.verts[j]=em:AddVertex(V())
			if j<2*N then cap.maps[2][j]=em:AddUV(P()) end
			if j<N or j==2*N then cap.maps[3][j]=em:AddUV(P(.5,.91)) end
		end
		for j=0,N-1 do
			local h=(j+1)%N
			face(2*N,j,h,3)
			face(j,j+N,h+N,2)
			face(j,h+N,h,2)
		end
		return cap
	end
	endFace=function(key,x,sign,t,ax)
		local cap=caps[key]
		if cap and cap.sign~=sign then
			for _,id in pairs(cap.verts) do em:SetPosition(id,V()) end
			table.insert(spare[cap.sign],cap) caps[key]=nil cap=nil
		end
		if not sign then return end
		if not cap then
			cap=table.remove(spare[sign]) or makeCap(sign)
			caps[key]=cap
		end
		local offset=if t then B.axisAt(t,ax)-B.axis else offsets[x]
		local p=V(x,offset,0)-center
		em:SetPosition(cap.verts[2*N],p)
		for j=0,2*N-1 do
			local r=if t then B.radiusAt(t,ax,j%N) else radii[x*N+j%N]
			if j<N then r=math.min(r,B.core) end
			local d=normal[j%N]*r
			em:SetPosition(cap.verts[j],p+d)
			em:SetUV(cap.maps[2][j],P(.5+d.Z*.052,.62+d.Y*.019))
			if j<N then em:SetUV(cap.maps[3][j],P(.5+d.Z*.18,.91+d.Y*.036)) end
		end
	end
	function slot:update(t,origin,lo,hi)
		local reset=self.origin~=origin
		if reset then
			self.origin=origin self.part:PivotTo(F(origin,B.axis,0))
			lo,hi=0,L
		else
			lo=math.max(0,lo-origin) hi=math.min(L,hi-origin)
		end
		for x=lo,hi do
			local ax=origin+x
			local offset=B.axisAt(t,ax)-B.axis
			local moved=offsets[x]~=offset
			offsets[x]=offset
			for j=0,N-1 do
				local i=x*N+j
				local r=B.radiusAt(t,ax,j)
				local full=B.original(30,j)
				loss[i]=B.blank(t,ax,j)-r
				local coating=B.paintThickness-loss[i]
				local sharp=B.cone(ax-t.origin,j)-full
				margin[i]=if loss[i]==0 then sharp else math.min(sharp,coating)
				if moved or radii[i]~=r then
					radii[i]=r
					for k=2,3 do
						local key=(k*(L+1)+x)*(N+1)+j
						if uvs[key] then em:SetUV(uvs[key],coord(x,j,k)) end
						if j==0 and uvs[key+N] then em:SetUV(uvs[key+N],coord(x,0,k)) end
					end
					em:SetPosition(ids[i+1],V(x,offset,0)+normal[j]*r-center)
				end
			end
		end
		if lo==0 then endFace(-1,0,if origin==0 and radii[0]>0 then -1 else nil) end
		for x=math.max(0,lo-1),math.min(L-1,hi) do
			local a,b=radii[x*N]>0,radii[(x+1)*N]>0
			endFace(x,if a then x else x+1,if a==b then nil elseif a then 1 else -1)
			if not a or not b then
				for ix=2*x*N+1,2*(x+1)*N do
					if kind[ix]~=-1 then
						restore(ix)
						em:SetFaceVertices(faces[ix],hidden)
						kind[ix]=-1
					end
				end
				continue
			end
			for j=0,N-1 do
				local i,h=x*N+j,x*N+(j+1)%N
				local ix=2*i+1
				shadeCell(i,h,ix)
				shader(ix,x,j,i,i+N,h+N,true)
				shader(ix+1,x,j,i,h+N,h,false)
			end
		end
	end
	function slot:ray(ray)
		local cf=part.CFrame
		local localOrigin=cf:PointToObjectSpace(ray.Origin)
		local dir=cf:VectorToObjectSpace(ray.Direction)
		local face,pt,_,a,b,c=em:RaycastLocal(localOrigin,dir*145)
		if not face then return end
		local pos=cf:PointToWorldSpace(pt)
		if pos.X<self.origin-.001 or pos.X>self.origin+L+.001 then return end
		local p=em:GetPosition(a)
		local n=(em:GetPosition(b)-p):Cross(em:GetPosition(c)-p)
		if n.Magnitude<1e-6 then return end
		return pos,n.Unit
	end
	return slot
end

return function(parent,finish)
	local model=C.model(parent,"One kilometre")
	local api={model=model,tail=metalTail(model)}
	local distant=surface(finish,false)
	api.coarse=distant
	local blocks={}
	for i=0,last do
		local m=distant.part:Clone()
		m:PivotTo(F(i*L,B.axis,0))
		m.Parent=model blocks[i]=m
	end
	local detail={}
	for i=1,3 do
		local piece=surface(finish,true)
		piece.part.Name="Working surface "..i
		local colliders={}
		for j=1,L/3 do
			local p=C.part(model,"Pencil collision",V(3,10,10),F(),"FFFFFF",nil,true,Enum.PartType.Cylinder)
			p.Transparency=1 p.CastShadow=false
			colliders[j]=p
		end
		piece.colliders=colliders
		detail[i]=piece
	end
	api.detail=detail
	local stamps={}
	for i=1,8 do
		local s=C.part(model,"Hot foil",V(20,1.52,.012),F(),"FFFFFF")
		s.Transparency=1
		local label=C.label(s,"—   C E D A R    •    HB     2    —","FFDB95",Enum.NormalId.Back,38)
		label.Font=Enum.Font.Garamond
		label.Parent.MaxDistance=98 label.Parent.LightInfluence=.55 label.Parent.Active=false
		stamps[i]=s
	end
	local function refresh(t,piece,origin,lo,hi)
		piece:update(t,origin,lo,hi)
		piece.part.Parent=model
		for j,p in ipairs(piece.colliders) do
			local x=origin+j*3-1.5
			local r=math.min(flat,B.blank(t,x,3))
			if x<t.front or B.progress(t,x-.5)>.02 then
				local largest=0
				for q=0,N-1,3 do largest=math.max(largest,B.radiusAt(t,x-.5,q)) end
				r=math.min(r,largest)
			end
			p.CanCollide=r>.05
			p.Size=V(3,math.max(.02,2*r),math.max(.02,2*r))
			local slope=B.incline(t,x)
			p.CFrame=F(x,B.axisAt(t,x-.5),0)
			if slope~=0 then p.CFrame=F(x,B.axisAt(t,x),0)*R(0,0,math.atan(slope)) end
		end
	end
	-- The detail grid is bounded. Keep a second lower-density ring for
	-- recently visited cuts and never restore completely severed sections.
	local simplified=detail
	local function distantView(t,middle)
		local wanted={}
		local function consider(k)
			if k<0 or k>last or math.abs(k-middle)<2 then return end
			local any,all=k*L<B.shoulder(t) and (k+1)*L>=t.front,true
			for x=k*L,(k+1)*L do
				local q=B.progress(t,x)
				if q>0 then any=true end
				if q<1 then all=false end
			end
			blocks[k].Parent=if all then nil else model
			if any and not all and #wanted<#simplified then table.insert(wanted,k) end
		end
		for i=2,math.max(middle,last-middle) do
			consider(middle-i) consider(middle+i)
		end
		for i,piece in ipairs(simplified) do
			local k=wanted[i]
			piece:profile(t,k)
			if k then blocks[k].Parent=nil end
		end
	end
	local previous,initial
	function api:update(t,viewer,lo,hi)
		local middle=math.clamp(math.floor(viewer/L),1,last-1)
		local reset=initial~=t
		if reset then initial=t end
		if not reset and middle==previous and not lo then return end
		for k=middle-1,middle+1 do
			local origin=k*L
			local piece=detail[k%3+1]
			if reset or piece.origin~=origin then
				refresh(t,piece,origin,origin,origin+L)
				blocks[k].Parent=nil
			elseif lo and hi>=origin and lo<=origin+L then
				refresh(t,piece,origin,lo,hi)
			end
		end
		if reset or middle~=previous or (lo and (lo<(middle-1)*L or hi>(middle+2)*L)) then
			distantView(t,middle)
		end
		-- A foil inscription can never hover above a carved hollow.
		for i,s in ipairs(stamps) do
			local x=math.floor((middle-1)*L/60)*60+34+math.floor((i-1)/2)*60
			local show=x+11<B.total and x-11>=math.max(t.front,t.origin+22)
			if show then
				for q=x-11,x+11 do if B.progress(t,q)>0 or B.axisAt(t,q)~=B.axis then show=false break end end
			end
			if show then
				local a=if i%2==1 then -math.pi/6 else -5*math.pi/6
				s.CFrame=F(x,B.axis,0)*R(a,0,0)*F(0,0,flat+.038)
			end
			s.Parent=if show then model else nil
		end
		model.Parent=if t.meters>=B.length then nil else parent
		previous=middle
	end
	function api:pick(ray)
		if not previous then return end
		local hit,n,best=nil,nil,math.huge
		for _,tile in ipairs(detail) do
			local pos,up=tile:ray(ray)
			if pos then
				local d=(pos-ray.Origin).Magnitude
				if d<best then best=d hit=pos n=up end
			end
		end
		if not hit then return end
		local x=math.clamp(hit.X,math.min(initial.front,B.total),B.total)
		if B.blocked(initial,x) then return end
		local y=hit.Y-B.axisAt(initial,x)
		local theta=math.atan2(y,hit.Z)
		local p=P(x,theta)
		if B.progress(initial,math.round(x))>=1 then return end
		local radial=V(0,math.sin(theta),math.cos(theta))
		if n:Dot(radial)<0 then n=-n end
		-- Blend away the discontinuity of tiny facets while retaining the
		-- longitudinal slope of the actual cut, including inside hollows.
		local across=V(0,math.cos(theta),-math.sin(theta))
		local r=B.sample(initial,x,theta)
		-- An interior disk hit cannot carve the distant outside rim.
		if x<=initial.front+.001 and y*y+hit.Z*hit.Z<math.max(0,r-.45)^2 then return end
		local incline,first,finish=B.incline(initial,x)
		local left,right=math.max(initial.front,first,x-.62),math.min(finish,x+.62)
		local slope=if right>left then (B.sample(initial,right,theta)-B.sample(initial,left,theta))/(right-left) else 0
		local cross=(B.sample(initial,x,theta+.12)-B.sample(initial,x,theta-.12))/(.24*math.max(.9,r))
		local side=radial-across*cross
		local smooth=(side-V(slope+incline*side.Y,0,0)).Unit
		local up=smooth:Lerp(n,.14).Unit
		local forward=(V(1,0,0)-up*up.X).Unit
		return p,CFrame.fromMatrix(hit,forward,up),r
	end
	return api
end
