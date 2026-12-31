-- A single local sketchbook for all three pencils. The page faces the
-- camera directly, so the viewport and paper differ by an affine map.
local assets=game:GetService("AssetService")
local kit=game:GetService("ReplicatedStorage").Pencil
local C,B=require(kit.Craft),require(kit.Balance)
local V,P,F,R=Vector3.new,Vector2.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local width,height,z=24,12,95
local size=P(1024,512)
local scale=.54
local writingAngle=R(0,0,.61)*R(0,-.59,0)
local overwrite,blend=Enum.ImageCombineType.Overwrite,Enum.ImageCombineType.BlendSourceOver
local leads={
	HB={radius=1,color=hex("656369")},
	["2B"]={radius=2,color=hex("49464F")},
	["4B"]={radius=3,color=hex("2F2C36")},
}

local function makeDesk(image)
	local desk=C.model(nil,"Drawing pad")
	local function block(name,pose,w,h,d,color,material)
		return C.part(desk,name,V(w,h,d),F(0,0,z)*pose,color,material)
	end

	-- Recessed seams keep the maple boards distinct even at a shallow zoom.
	local wood,metal=Enum.Material.Wood,Enum.Material.Metal
	local oak={"B5794F","C58B5B","BB8052","B97A4C"}
	block("Walnut",F(0,0,-1.12),180,120,.5,"704635",wood)
	for n=-10,10 do
		block("Maple",F(0,5.6*n,-.69),180,5.568,.39,oak[n%4+1],wood)
	end

	-- Stationery around the pad stays outside the drawable area.
	local rule=F(-9,8.15,-.34)*R(0,0,.112)
	block("Boxwood rule",rule,13.8,1.56,.29,"E5AD5D",wood)
	block("Inlay",rule*F(0,.29,.15),13.75,.08,.024,"A46432")
	for i=-18,18 do
		local h=if i%3==0 then .55 else .28
		block("Graduation",rule*F(i*.34,-.78+h*.5,.15),.049,h,.023,"5A4131")
	end
	for _,s in ipairs({-1,1}) do
		block("End cap",rule*F(s*6.79,0,0),.24,1.59,.316,"BE853F",metal)
	end

	local eraser=F(14.55,-3.39,-.06)*R(0,0,-.37)
	block("Rubber",eraser,1.78,4.27,.85,"EF876C")
	block("Sleeve",eraser,1.82,2.77,.91,"FFF0CB")
	block("Vermilion band",eraser*F(0,.3,.46),1.82,1.52,.04,"AC3632")
	for _,y in ipairs({-.96,-.73,.78}) do
		block("Stripe",eraser*F(0,y,.49),1.82,.078,.032,"E2A439")
	end

	-- Cloth spine, slightly staggered leaves and colour-coded dividers.
	block("Book cloth",F(-.25,0,-.396),25.4,12.77,.19,"16464D")
	block("Spine",F(-12.86,0,-.26),.31,12.75,.38,"153038")
	for i,color in ipairs({"CA4950","E9A236","299488"}) do
		local tab=F(12.33,5.95-i*1.94,-.25)
		block("Index",tab,1.04,1.42,.09,color)
		block("Tab line",tab*F(.26,0,.057),.063,.82,.022,"FFEAB0")
	end
	block("Lower pages",F(-.23,-.025,-.237),24.98,12.43,.137,"D5B987")
	block("Deckle edge",F(-.234,0,-.119),24.86,12.33,.107,"E9D1A8")
	block("Binding margin",F(-.334,0,-.048),24.79,12.14,.074,"FDF2D9")
	for i=-4,4 do
		local ring=F(-12.39,i*1.33,0)
		C.round(desk,V(.034,.32,.32),F(0,0,z)*ring*R(0,math.pi/2,0),"594539")
		block("Wire loop",ring*F(-.37,0,.087),.88,.153,.17,"CB8C43",metal)
		block("Glint",ring*F(-.42,.035,.178),.67,.045,.02,"FFE8AD")
	end

	local page=block("Graph paper",F(0,0,-.03),width,height,.06,"FFFAE9")
	local surface=Instance.new("SurfaceGui")
	surface.Active=false
	surface.Face=Enum.NormalId.Back
	surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize=size
	surface.LightInfluence=.07
	surface.Parent=page
	local label=Instance.new("ImageLabel")
	label.Name="Pencil marks"
	label.BackgroundTransparency=1
	label.Size=UDim2.fromScale(1,1)
	label.ImageContent=Content.fromObject(image)
	label.Parent=surface
	return desk
end

local function rulePage(image)
	image:DrawRectangle(Vector2.zero,size,hex("FFFAEB"),0,overwrite)
	local thin,bold=hex("D4E1DD"),hex("BED2D5")
	for x=16,size.X-1,32 do
		image:DrawRectangle(P(x,0),P(2,size.Y),if (x-16)%160==0 then bold else thin,0,overwrite)
	end
	for y=16,size.Y-1,32 do
		image:DrawRectangle(P(0,y),P(size.X,2),if (y-16)%160==0 then bold else thin,0,overwrite)
	end
	image:DrawRectangle(P(47,0),P(2,size.Y),hex("EBA79C"),0,overwrite)
end

-- Sweep overlapping lines across the short axis of a segment, then round
-- the join. Cost per input sample is bounded even on a full-page flick.
local function stroke(image,lead,a,b)
	local r=lead.radius
	if a then
		local d=b-a
		local dx,dy=math.abs(d.X),math.abs(d.Y)
		if dx==0 and dy==0 then return end
		local across=if dx>dy then P(0,1) else P(1,0)
		local extent=math.round(r*d.Magnitude/math.max(dx,dy))
		for i=-extent,extent do
			local offset=across*i
			image:DrawLine(a+offset,b+offset,lead.color,0,blend)
		end
	end
	image:DrawCircle(b,r,lead.color,0,blend)
end

return function(scene)
	local ok,image=pcall(function()
		return assets:CreateEditableImage({Size=size})
	end)
	if not ok or not image then return nil end

	rulePage(image)
	local desk=makeDesk(image)
	local paper={}
	local model,lead,last
	local origin,span,distance
	local u,v=.34,.70

	-- Lift along the view ray on release, keeping the tip precisely over
	-- its last contact point. The model pivot is on the pencil axis.
	local function aim(down)
		local lift=if down then .018 else .39
		local factor=1-lift/distance
		local tip=F((u-.5)*width*factor,(.5-v)*height*factor,z+lift)
		model:PivotTo(tip*writingAngle*F(-B.tip*scale,0,0))
	end

	function paper:resize()
		if not model then return end
		local camera=workspace.CurrentCamera
		local viewport=camera.ViewportSize
		local aspect=math.max(viewport.X,1)/math.max(viewport.Y,1)
		local viewHeight=math.max(height/(if viewport.Y<425 then .595 else .64),27.8/aspect)
		distance=math.max(25,viewHeight*.65)
		camera.CameraType=Enum.CameraType.Scriptable
		camera.CFrame=F(0,0,z+distance)
		camera.Focus=F(0,0,z)
		camera.FieldOfView=math.deg(2*math.atan(viewHeight*.5/distance))
		local a=camera:WorldToViewportPoint(V(-width*.5,height*.5,z))
		local b=camera:WorldToViewportPoint(V(width*.5,-height*.5,z))
		origin=P(a.X,a.Y)
		span=P(b.X-a.X,b.Y-a.Y)
		last=nil
		aim(false)
	end

	function paper:enter(pencil,spec)
		if model and model~=pencil then model:ScaleTo(1) end
		model,lead=pencil,leads[spec.grade]
		desk.Parent=scene
		model:ScaleTo(scale)
		u,v=.34,.70
		self:resize()
	end

	function paper:move(point,down)
		if not model or span.X<=0 or span.Y<=0 then return end
		local pos=(point-origin)/span
		u=math.clamp(pos.X,0,1)
		v=math.clamp(pos.Y,0,1)
		local contact=down and u==pos.X and v==pos.Y
		aim(contact)
		if not contact then last=nil return end
		local margin=math.ceil(lead.radius*math.sqrt(2))
		local pixel=P(math.clamp(math.floor(u*size.X),margin,size.X-1-margin),
			math.clamp(math.floor(v*size.Y),margin,size.Y-1-margin))
		stroke(image,lead,last,pixel)
		last=pixel
	end

	function paper:release()
		last=nil
		if model then aim(false) end
	end
	function paper:clear()
		self:release()
		rulePage(image)
	end
	function paper:leave()
		if model then model:ScaleTo(1) end
		desk.Parent=nil
		model,lead,last=nil,nil,nil
	end
	return paper
end
