-- Render the exact triangle topology used for server-side contact and volume.
local Core=game:GetService("ReplicatedStorage").Pencil
local C=require(Core.Craft)
local G=require(Core.Surface)
local Mesh=require(script.Parent.Mesh)
local Pencil={}
local V,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local half=5.2
local function vertex(raw,pt)
	table.insert(raw.v,pt.X) table.insert(raw.v,pt.Y) table.insert(raw.v,pt.Z)
	return #raw.v/3
end
local function face(raw,a,b,c,k)
	table.insert(raw.f,a) table.insert(raw.f,b) table.insert(raw.f,c) table.insert(raw.f,k)
end

function Pencil.new(g)
	local model=C.model(workspace,"Sharpen • 01")
	local raw={v={},f={},c={
		0x313347,0x494958,0x242638,0x53566A,0x3B3D51,
		0xDD9451,0xEAA466,0xF9BF7F,0xEFAE70,0xFFCE8D,0xF5B371,
		0xFFBB10,0xF6A709,0xFFD254,0xCB7737,0xFFE0A0,0x151720,0x292B36}}
	local rn=Random.new(870)
	local grain,original={},{}
	for j=0,G.lanes-1 do grain[j]=rn:NextInteger(1,6) end
	for _,n in ipairs(g.nodes) do vertex(raw,n.pos) end
	for _,f in ipairs(g.faces) do
		local j,x=f.j,f.x
		local k=grain[j]+5
		if x<=3.38 then k=1+grain[j]%5
		elseif x==3.55 then k=15
		elseif x==14.82 then k=16
		elseif x>14.82 then k=if j%12==0 then 14 elseif j%12==11 then 13 else 12
		elseif grain[j]==1 and g.nodes[f[3]].row%4==0 then k=7 end
		original[f.index]=k
		face(raw,f[1],f[2],f[3],k)
	end
	local cap=vertex(raw,Vector3.zero)
	local first=g.rows[1]
	for j=0,G.lanes-1 do face(raw,cap,first[j],first[(j+1)%G.lanes],3) end
	local part,em,ids,center,triangles,colors=Mesh.build(raw,"Cut surface")
	part:PivotTo(cf(0,half,0))
	part.Parent=model
	local tail=Mesh.clone("Tail",model,cf(0,half,0))
	-- A fixed stamp, beyond the limit of the manual stage.
	local stamp=C.part(model,"Grade",V(12,1.3,.018),cf(71.3,half+1.5,5.15)*rot(-math.pi/6,0,0),"FFB914")
	stamp.Transparency=1
	C.label(stamp,"✦   01      /      HB     ✦","714027")
	-- Invisible player colliders follow the two sides independently. Contact
	-- with the blade always uses the triangles, even inside a narrow groove.
	local function solid()
		local p=C.part(model,"Solid cedar",V(1,1,1),cf(),"FFFFFF",nil,true)
		p.Transparency=1
		return p
	end
	local function fit(p,a,b,back,front,height)
		p.Size=V(b-a,height,front-back)
		p.CFrame=cf((a+b)*.5,half,(back+front)*.5)
	end
	local boundary=g.B.sectionStart+g.B.studs
	fit(solid(),0,g.B.sectionStart,-.55,.55,1)
	if boundary<15.7 then
		for i=boundary,15.69,1 do
			local r=(i+.5)*.4
			fit(solid(),i,math.min(i+1,15.7),-r,r,r*1.65)
		end
	end
	fit(solid(),math.max(15.7,boundary),96,-5.65,5.65,9.9)
	local stops={}
	local function refit(row)
		local back,front,height=0,0,0
		for j=0,G.lanes-1 do
			local p=g.nodes[row[j]].pos
			back=math.min(back,p.Z)
			front=math.max(front,p.Z)
			height=math.max(height,math.abs(p.Y))
		end
		local i=row.index
		fit(stops[i],(g.rows[i-1].x+row.x)*.5,(row.x+g.rows[i+1].x)*.5,back,front,height*1.9)
	end
	for i,row in ipairs(g.rows) do
		if row.section>0 then stops[i]=solid() refit(row) end
	end
	local function shade(f)
		local a,b,c=g.nodes[f[1]],g.nodes[f[2]],g.nodes[f[3]]
		if a.r==a.rest and b.r==b.rest and c.r==c.rest then return original[f.index] end
		local r=(a.r+b.r+c.r)/3
		if r<=a.floor+.001 then return 17 end
		if r<=g.B.coreRadius+.001 then return 18 end
		if a.lacquer and b.lacquer and (a.rest+b.rest+c.rest)/3-r<g.B.paintThickness-.001 then
			return 13
		end
		return grain[f.j]+5
	end
	local api={keep={em,tail}}
	function api:apply(patch,sections,reset)
		if reset then
			-- A full snapshot omits untouched samples. Restore any old edits,
			-- including those left over from a completed stage.
			local all=G.snapshot(g)
			for i=1,#all,2 do all[i+1]=g.nodes[all[i]].rest end
			table.move(patch,1,#patch,#all+1,all)
			patch=all
		end
		for k,pct in ipairs(sections) do g.sections[k].pct=pct end
		if #patch==0 then return end
		G.apply(g,patch)
		local dirty,rows={},{}
		for i=1,#patch,2 do
			local n=g.nodes[patch[i]]
			em:SetPosition(ids[n.id],n.pos-center)
			rows[n.row]=true
			for _,f in ipairs(n.faces) do dirty[f]=true end
		end
		for f in pairs(dirty) do
			local color=colors[shade(f)]
			em:SetFaceColors(triangles[f.index],{color,color,color})
		end
		for i in pairs(rows) do refit(g.rows[i]) end
	end
	return api
end
return Pencil
