local players=game:GetService("Players")
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local run=game:GetService("RunService")
local core=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local player=players.LocalPlayer
local B=require(core:WaitForChild("Balance"))
local C=require(core:WaitForChild("Craft"))
local desk=require(core:WaitForChild("Desk"))()
local V,P,F,R=Vector3.new,Vector2.new,CFrame.new,CFrame.Angles
local cam=workspace.CurrentCamera
local function send(...) core.Action:FireServer(...) end
local scene=C.model(workspace,"Workshop")
local pencil=require(script.Parent.Pencil)(scene)
local toolModel=C.model(scene,"Power planer")
local plane=require(script.Parent.Plane)(toolModel)
local chips=require(script.Parent.Shavings)(scene)
local tau=math.pi*2
local pitch=tau/6
local state,held,aim,hud
local far,level,coins=false,0,0
local nextCut,strokeTime,toolAngle=0,-5,0
local hitBlack,hitFace=false,1
local roll,rollTo,side=0,0,1
local cameraUntil,focusOffset=0,V(10,2.1,-2.4)
local previous,previousPoint,blend,offsets={},0,1,{}
local base,point=0,0
local root,human
local dirty=true
local function effect(name,loudness)
	local s=Instance.new("Sound")
	s.Name="Cut"
	s.SoundId="rbxasset://sounds/"..name
	s.Volume=loudness
	s.Parent=scene
	return function(speed)
		s.PlaybackSpeed=speed s.TimePosition=0 s:Play()
	end
end
local rasp=effect("action_get_up.mp3",.16)
local chip=effect("action_jump_land.mp3",.23)
local bell=effect("volume_slider.ogg",.23)
pcall(function()
	local start=game:GetService("StarterGui")
	for _,name in ipairs({"PlayerList","Backpack","Health","Chat"}) do
		start:SetCoreGuiEnabled(Enum.CoreGuiType[name],false)
	end
end)
local function cancel()
	held=nil aim=nil
end

local function cameraStart()
	if not human or not root then return end
	local focus=root.Position+V(10,3.6,-2.4)
	cameraUntil=os.clock()+.8
	player.CameraMinZoomDistance=30
	player.CameraMaxZoomDistance=30
	cam.CameraType=Enum.CameraType.Custom
	cam.CameraSubject=human
	cam.FieldOfView=63
	cam.CFrame=CFrame.lookAt(focus+V(-19.5,8,21.5),focus)
	cam.Focus=F(focus)
	task.delay(.86,function()
		player.CameraMaxZoomDistance=55
		player.CameraMinZoomDistance=8
	end)
end
-- The default camera finishes its initial orientation after the character
-- spawns. Seed the view for a few frames, then leave orbit and zoom to Roblox.
run:BindToRenderStep("Opening view",Enum.RenderPriority.Camera.Value+1,function()
	if root and os.clock()<cameraUntil then
		local focus=root.Position+V(10,3.6,-2.4)
		cam.CFrame=CFrame.lookAt(focus+V(-19.5,8,21.5),focus)
		cam.Focus=F(focus)
	end
end)
local function character(c)
	cancel()
	local h=c:WaitForChild("Humanoid",10)
	local r=c:WaitForChild("HumanoidRootPart",10)
	if not (r and h and c==player.Character) then return end
	root,human=r,h
	cameraStart()
	send("sync")
end
player.CharacterAdded:Connect(character)
player.CharacterRemoving:Connect(function()
	cancel() root=nil human=nil
end)

local function begin(key,pixel)
	if held or not state or state.section>=B.sections or far then return end
	held=key aim=pixel
end
hud=require(script.Parent.Hud)(function(verb)
	if verb=="press" then begin("button")
	elseif verb=="release" then
		if held=="button" then cancel() end
	elseif verb=="back" or verb=="again" then cancel() send(verb)
	elseif verb=="upgrade" then send(verb) end
end)

local function updateHud()
	if not state then return end
	local meters,layer=B.measure(state)
	hud:update({meters=meters,layer=layer,coins=coins,level=level,cost=B.costs[level+1],
		graphite=state.wood==B.jacket,done=state.section==B.sections},far,held~=nil)
end

-- Map the pointer to a generator of the cone in view space, using the
-- projected axis for longitudinal motion and its perpendicular for height.
local function project(point3)
	local v=cam:WorldToViewportPoint(point3)
	return P(v.X,v.Y),v.Z
end
local function locate(pixel)
	local a=V(point,B.axis,0)
	local p,z=project(a)
	local q=project(a+V(23,0,0))
	local span=q-p
	local ray=cam:ViewportPointToRay(pixel.X,pixel.Y)
	local origin,d=ray.Origin,ray.Direction
	local t=math.max(0,((B.axis-origin.Y)*d.Y-origin.Z*d.Z)/math.max(.00001,d.Y*d.Y+d.Z*d.Z))
	local h=origin+d*t
	local radius=math.clamp((h.X-point)*.4,1.8,9)
	local overlap=(h.Y-B.axis)^2+h.Z^2<(radius+1.7)^2 and h.X>=point-1.6 and h.X<=B.total+16
	if span.Magnitude<5 or z<.1 then return overlap,.45,.5 end
	local u=(pixel-p):Dot(span.Unit)/span.Magnitude
	local rise=(pixel-p):Dot(P(span.Unit.Y,-span.Unit.X))
	local height=(project(a+V(0,7,0))-p).Magnitude
	return overlap or (u>=-.05 and u<1.6 and math.abs(rise)<height*math.clamp(u*2,.24,1.28)),
		math.clamp(u,.18,.91),math.clamp(rise/math.max(height,1),-.8,1)
end
local function pixel(i) return P(i.Position.X,i.Position.Y)+gui:GetGuiInset() end
input.InputBegan:Connect(function(i,used)
	if used or input:GetFocusedTextBox() or not state then return end
	if i.KeyCode==Enum.KeyCode.E or i.KeyCode==Enum.KeyCode.ButtonR2 then
		if far then send("back") else begin(i) end
	elseif (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) and not held then
		local p=pixel(i)
		if locate(p) then begin(i,p) end
	end
end)
input.InputChanged:Connect(function(i)
	if not held or held=="button" or not aim then return end
	if i==held or (i.UserInputType==Enum.UserInputType.MouseMovement and held.UserInputType==Enum.UserInputType.MouseButton1) then aim=pixel(i) end
end)
input.InputEnded:Connect(function(i)
	if held and held~="button" and (held==i or (i.UserInputType==Enum.UserInputType.MouseButton1 and held.UserInputType==i.UserInputType)) then cancel() end
end)
input.WindowFocusReleased:Connect(cancel)
gui.MenuOpened:Connect(cancel)

local function target(t,j)
	return (t.section+t.faces[j]/B.wood)*B.run
end
local function snapshot(t)
	state=t base=t.section*B.run
	point=B.position(t)
	for j=1,6 do offsets[j]=target(t,j) previous[j]=offsets[j] end
	previousPoint=point blend=1
	hitBlack=t.wood==B.jacket
	hitFace=math.min(6,math.floor(t.wood/B.wood)+1)
	roll=(hitFace-1)*pitch rollTo=roll dirty=true
	toolModel.Parent=if t.section==B.sections then nil else scene
end
local eject=false
core.Reply.OnClientEvent:Connect(function(verb,t,a,b,c,d,e,boost)
	if verb=="init" then
		coins,level=a,b
		snapshot(t)
	elseif verb=="spawn" then
		cancel() cameraStart()
	elseif verb=="level" then
		coins,level=t,a
		hud:notice("Уровень рубанка  "..level.."  ↑")
		bell(1.43)
	elseif verb=="far" then
		cancel() far=true
	elseif verb=="prize" then
		coins=t hud:milestone(a) bell(1.22)
	elseif verb=="cut" then
		if not state then snapshot(t) end
		previousPoint=point
		for j=1,6 do previous[j]=offsets[j] end
		blend=0
		state=t
		if a==player.UserId then
			coins=e
			hud:reward(b,c,boost)
		end
		hitBlack=c hitFace=d
		local goal=(d-1)*pitch
		rollTo+=math.atan2(math.sin(goal-rollTo),math.cos(goal-rollTo))
		strokeTime=os.clock()
		if not far then
			eject=true
			if c then chip(1.86) else rasp(1.65+math.random()*.25) end
		end
		if t.section>=B.sections then
			eject=false
			cancel() toolModel.Parent=nil bell(1.12)
		end
	end
	updateHud()
end)
if player.Character then task.spawn(character,player.Character) end
send("sync")
local lastHud,lastDesk,lastCheck=0,0,0
local previousView=0
local currentAim=0

local function updatePose(dt,now)
	local age=now-strokeTime
	local phase=math.clamp(age/B.delay[level+1],0,1)
	local x=.48
	local rise=.33
	if aim then
		local _,u,v=locate(aim)
		x=math.clamp((u-.22)*1.24,.15,.86)
		rise=v
	end
	currentAim+=(rise-currentAim)*(1-math.exp(-dt*12))
	local angle=.65+.35*currentAim
	if side==-1 then angle=math.pi-angle end
	local u=if age<.65 then .10+math.sin(phase*math.pi*.88)*.78 else .49
	u=math.clamp(if aim then x+.23*(u-.5) else u,.055,.95)
	local start=offsets[hitFace]
	local woodStart=start+math.min(5.6,(B.total-start)*.21)
	local offset,r,slope
	if hitBlack and age<.48 then
		local span=math.min(5.6,(B.total-point)*.21)
		local nose=B.nose(point,start)
		offset=point+.52*span+u*math.max(0,woodStart-point-.52*span)
		r=nose+(B.core-nose)*math.min(1,(offset-point)/math.max(.02,span))
		slope=if offset>point+span then 0 else (B.core-nose)/math.max(.55,span)
	else
		local endR=B.radius*math.cos(math.pi/6)/math.cos((angle+roll)%pitch-pitch/2)
		local span=math.min((endR-B.core)/.35,(B.total-woodStart)*.94)
		offset=woodStart+span*u
		r=B.core+(endR-B.core)*u
		slope=(endR-B.core)/math.max(.55,span)
	end
	local pose=F(offset,B.axis,0)*R(math.pi/2-angle,0,0)*F(0,r+.04,0)*R(0,0,math.atan(slope))
	if age<.11 then toolAngle+=dt*28 end
	plane:step(pose,toolAngle,level)
	if eject then chips:burst(pose,hitBlack) eject=false end

end
run:BindToRenderStep("Sharpen",Enum.RenderPriority.Camera.Value-1,function(dt)
	if not root or not human or not state then return end
	local now=os.clock()
	local pos=root.Position
	local axis=B.position(state)
	local delta=axis-pos.X
	if now-lastCheck>.08 then
		lastCheck=now
		far=(pos-V(axis+7,4,0)).Magnitude>B.reach-.15
		if far then cancel() end
		if math.abs(pos.Z)>4 then side=if pos.Z>=0 then 1 else -1 end
	end
	local goal=V(0,1.35,0)
	if not far and state.section<B.sections then
		local focus=V(math.clamp(delta+7,-9,10),2.1,-math.clamp(pos.Z*.17,-5,5))
		goal=focus
	end
	focusOffset=focusOffset:Lerp(goal,1-math.exp(-dt*10))
	human.CameraOffset=root.CFrame:VectorToObjectSpace(focusOffset)
	if held and not far and state.section<B.sections then
		-- Keep pace with the receding point. Manual movement always wins.
		if human.MoveDirection.Magnitude<.01 and math.abs(pos.Z)>9.7 and delta>3.5 then
			human:Move(V(math.min(1,(delta-3.5)*.24),0,0),false)
		end
		if now>=nextCut then
			local face=math.min(6,math.floor(state.wood/B.wood)+1)
			local swipe=nil
			if aim then
				local over,u=locate(aim)
				if over then swipe=math.clamp(u,0,1) end
			end
			send("cut",face,swipe)
			nextCut=now+B.delay[level+1]
		end
	end
	if now-lastHud>.1 then lastHud=now updateHud() end
	if now-lastDesk>.25 then
		lastDesk=now desk(pos.X)
		if math.abs(previousView-pos.X)>12 then previousView=pos.X dirty=true end
	end
	if blend<1 or math.abs(roll-rollTo)>.0001 or dirty then
		dirty=false
		blend=math.min(1,blend+dt/.128)
		local t=1-(1-blend)^2
		for j=1,6 do offsets[j]=previous[j]+(target(state,j)-previous[j])*t end
		point=previousPoint+(axis-previousPoint)*t
		if blend==1 then base=state.section*B.run end
		roll+=(rollTo-roll)*math.min(1,dt*21)
		if math.abs(roll-rollTo)<.001 then roll=rollTo end
		pencil:shape(base,point,offsets,roll,state.section>=B.sections,pos.X)
	end
	if not far and state.section<B.sections then updatePose(dt,now) end
	chips:step(math.min(dt,.065),pos)
end)
