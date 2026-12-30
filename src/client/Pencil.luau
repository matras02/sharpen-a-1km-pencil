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
	local raw={v={},f={},smoothingGroups={},c={
		0x353744,0x393B48,0x2F3241,0x383B48,0x343643,
		0xEBAB71,0xEEB175,0xF1B379,0xF1B578,0xF4B779,0xEFB177,
		0xFFBB10,0xF6A709,0xFFD254,0xDD975A,0xFFE0A0,0x151720,0x292B36}}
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
		elseif x>14.82 then k=12
		end
		raw.smoothingGroups[f.index]=0
		original[f.index]=k
		face(raw,f[1],f[2],f[3],k)
	end
	local cap=vertex(raw,Vector3.zero)
	local first=g.rows[1]
	for j=0,G.lanes-1 do
		face(raw,cap,first[j],first[(j+1)%G.lanes],3)
		table.insert(raw.smoothingGroups,7)
	end
	local part,em,ids,center,triangles,colors=Mesh.build(raw,"Cut surface")
	part:PivotTo(cf(0,half,0))
	part.Parent=model
	-- Turned ferrule and eraser. Matching the last body ring exactly keeps
	-- the end closed without an intersecting cap.
	local trim={v={},f={},smoothingGroups={},c={0x55606B,0xDFE6EF,0x9CA8B5,0xEE7879,0xF6807F,0xFA8D8B}}
	local prev={}
	for j=0,G.lanes-1 do prev[j]=vertex(trim,g.nodes[g.rows[#g.rows][j]].pos) end
	local function band(x,r,color,group)
		local row={}
		for j=0,G.lanes-1 do
			local a=j*2*math.pi/G.lanes
			row[j]=vertex(trim,V(x,r*math.sin(a),r*math.cos(a)))
		end
		for j=0,G.lanes-1 do
			local k=(j+1)%G.lanes
			face(trim,prev[j],row[j],row[k],color)
			face(trim,prev[j],row[k],prev[k],color)
			table.insert(trim.smoothingGroups,group)
			table.insert(trim.smoothingGroups,group)
		end
		prev=row
	end
	band(78.94,5.51,1,1)
	band(79.17,5.57,2,1)
	for _,x in ipairs({80.53,81.29,84.931,85.69}) do
		band(x-.31,5.57,3,2)
		band(x-.13,5.71,2,2)
		band(x+.13,5.71,3,2)
		band(x+.29,5.57,1,2)
	end
	band(86.6,5.57,3,2)
	band(86.86,5.61,2,2)
	band(87.04,5.3,1,2)
	band(94.51,5.3,4,3)
	band(95.27,5.12,5,3)
	band(95.79,4.74,5,3)
	band(96,4.04,6,3)
	local endCap=vertex(trim,V(96,0,0))
	for j=0,G.lanes-1 do
		face(trim,prev[j],endCap,prev[(j+1)%G.lanes],6)
		table.insert(trim.smoothingGroups,4)
	end
	local tail,keepTail=Mesh.build(trim,"Tail")
	tail:PivotTo(cf(0,half,0))
	tail.Parent=model
	-- A fixed stamp, beyond the limit of the manual stage.
	local stamp=C.part(model,"Grade",V(12,1.3,.018),cf(71.3,half+1.5,5.01)*rot(-.293,0,0),"FFB914")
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
	-- The material belongs to the outward face. In particular a tip vertex
	-- shared with cedar must not turn its cedar neighbour black after a cut.
	local function exposed(id)
		local n=g.nodes[id]
		return not n.tip and n.r<=g.guard+.0001
	end
	local function shade(f,id)
		local n=g.nodes[id]
		if f.x<=3.38 then return colors[original[f.index]] end
		if exposed(f[1]) and exposed(f[2]) and exposed(f[3]) then return colors[17] end
		if n.r==n.rest or n.tip then return colors[original[f.index]] end
		if n.lacquer and n.r>n.rest-g.B.paintThickness+.0001 then return colors[12] end
		return colors[grain[n.j]+5]
	end
	-- One reusable world-space guide, with no collision or input target. It
	-- lingers as the player turns from the blocked centre to the marked lip.
	local anchor=C.part(model,"Rim guide",V(.03,.03,.03),cf(),"FFFFFF")
	anchor.Transparency=1
	anchor.CanCollide=false anchor.CanTouch=false anchor.CanQuery=false
	local sign=Instance.new("BillboardGui")
	sign.Name="Widen here"
	sign.Size=UDim2.fromOffset(23,23)
	sign.AlwaysOnTop=false sign.LightInfluence=0 sign.Enabled=false
	sign.Parent=anchor
	local dot=Instance.new("Frame")
	dot.Size=UDim2.fromScale(.8,.8) dot.Position=UDim2.fromScale(.1,.1)
	dot.BackgroundColor3=Color3.fromRGB(255,176,47) dot.BackgroundTransparency=.55
	dot.BorderSizePixel=0 dot.Parent=sign
	local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(1,0) corner.Parent=dot
	local outline=Instance.new("UIStroke")
	outline.Color=Color3.fromRGB(255,238,140) outline.Thickness=2.5 outline.Parent=dot
	local api={keep={em,keepTail},guideUntil=0}
	function api:guide(focus,enabled)
		if not enabled then self.guideUntil=0
		elseif focus.kind=="widen" and focus.edgeId then
			local n=g.nodes[focus.edgeId]
			sign.AlwaysOnTop=focus.edgeHidden==true
			outline.Color=if focus.edgeHidden then Color3.fromRGB(142,213,255) else Color3.fromRGB(255,238,140)
			anchor.Position=n.pos+V(0,half,0)+n.dir*.065
			self.guideUntil=os.clock()+1.35
		end
		sign.Enabled=enabled and os.clock()<self.guideUntil
	end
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
			em:SetFaceColors(triangles[f.index],{shade(f,f[1]),shade(f,f[2]),shade(f,f[3])})
		end
		for i in pairs(rows) do refit(g.rows[i]) end
	end
	return api
end
return Pencil
