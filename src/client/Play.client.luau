local players=game:GetService("Players")
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local run=game:GetService("RunService")
local core=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local player=players.LocalPlayer
local B=require(core:WaitForChild("Balance"))
local C=require(core:WaitForChild("Craft"))
local materials=require(script.Parent.Materials)()
local V,P,F,R=Vector3.new,Vector2.new,CFrame.new,CFrame.Angles
local cam=workspace.CurrentCamera
local function send(...) core.Action:FireServer(...) end
local scene=C.model(workspace,"Workshop")
local ok,finish=pcall(require(script.Parent.Finish))
local toolModel=C.model(scene,"Bench plane")
local plane=require(script.Parent.Plane)(toolModel,materials.grain)
local sole=require(script.Parent.Sole)(B)
local chips=require(script.Parent.Shavings)(scene)
local pencil=require(script.Parent.Pencil)(scene,if ok then finish else nil)
local E=require(core.Economy)(B)
local account=E.new()
local state,held,aim,hud,market
local level,coins=0,0
local cameraUntil=0
local sprint=false
local root,human,hand
local path,previousPoint,pixelAnchor={},nil,nil
local pathLength,lastSend=0,0
local contact,frame,depth,black,paint,tooFar
local lastPose,lastSound=nil,0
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
local touchView,touchFocus,oldMouse,oldCursor
local function flush()
	if #path>1 then
		send("stroke",path)
		lastSend=os.clock()
	end
	path={} pathLength=0
end
local function resetTrace()
	flush()
	previousPoint=nil pixelAnchor=nil
end
local function cancel()
	resetTrace()
	held=nil aim=nil contact=nil frame=nil lastPose=nil tooFar=nil
	if touchView then
		touchView=nil touchFocus=nil
		if cam.CameraType==Enum.CameraType.Scriptable then cam.CameraType=Enum.CameraType.Custom end
		if oldMouse then
			input.MouseBehavior=oldMouse input.MouseIconEnabled=oldCursor
			oldMouse=nil oldCursor=nil
		end
	end
end

local function cameraStart()
	if not human or not root then return end
	local focus=root.Position+V(0,2.35,0)
	cameraUntil=os.clock()+.8
	player.CameraMinZoomDistance=15
	player.CameraMaxZoomDistance=15
	cam.CameraType=Enum.CameraType.Custom
	cam.CameraSubject=human
	cam.FieldOfView=60
	cam.CFrame=CFrame.lookAt(focus+V(-10.14,1.95,10.9),focus)
	cam.Focus=F(focus)
	task.delay(.86,function()
		player.CameraMaxZoomDistance=55
		player.CameraMinZoomDistance=.5
	end)
end
-- The default camera finishes its initial orientation after the character
-- spawns. Seed the view for a few frames, then leave orbit and zoom to Roblox.
run:BindToRenderStep("Opening view",Enum.RenderPriority.Camera.Value+1,function()
	if root and touchView then
		cam.CFrame=touchView+root.Position
		cam.Focus=touchFocus+root.Position
	elseif root and os.clock()<cameraUntil then
		local focus=root.Position+V(0,2.35,0)
		cam.CFrame=CFrame.lookAt(focus+V(-10.14,1.95,10.9),focus)
		cam.Focus=F(focus)
	end
end)
local function character(c)
	cancel()
	local h=c:WaitForChild("Humanoid",10)
	local r=c:WaitForChild("HumanoidRootPart",10)
	if not (r and h and c==player.Character) then return end
	root,human=r,h
	hand=c:FindFirstChild("RightHand") or c:FindFirstChild("Right Arm")
	human.CameraOffset=V(0,.85,0)
	cameraStart()
	send("sync")
end
player.CharacterAdded:Connect(character)
player.CharacterRemoving:Connect(function()
	cancel() if market then market:close() end root=nil human=nil hand=nil sprint=false
end)

hud=require(script.Parent.Hud)(function(verb)
	if verb=="again" then cancel() send(verb)
	elseif verb=="market" and market then market:open() end
end)
market=require(script.Parent.Market)(scene,E,send,cancel,hud)
local desk=require(core:WaitForChild("Desk"))()
local function updateHud()
	if not state or not root then return end
	local pos=root.Position
	local x=math.clamp(math.round(pos.X),0,B.total)
	if B.progress(state,x)>=1 and state.meters<B.length then
		for i=1,B.total do
			if x+i<=B.total and B.progress(state,x+i)<1 then x+=i break end
			if x-i>=0 and B.progress(state,x-i)<1 then x-=i break end
		end
	end
	local near=V(x,B.axisAt(state,x),0)
	local d=(pos-near).Magnitude
	local far=d>B.reach+6 or math.abs(pos.X-x)>22 or tooFar~=nil
	local distance=math.max(.1,(d-B.reach)/B.unit)
	if tooFar then distance=math.max(.1,(tooFar-B.reach+.3)/B.unit) end
	local direction=""
	if far then
		local rel=cam.CFrame:VectorToObjectSpace(near-pos)
		direction=if math.abs(rel.X)>math.abs(rel.Z) then (if rel.X>0 then "→" else "←")
			else (if rel.Z>0 then "↓" else "↑")
	end
	hud:update({direction=direction,meters=state.meters,layer=depth or 0,coins=coins,level=level,
		used=E.count(account.inventory),capacity=E.effect(account,"Bag"),distance=distance,graphite=black,paint=paint,
		capped=contact~=nil and B.atLimit(state,contact),done=state.meters>=B.length},far,frame~=nil and held~=nil)
end
-- The .105-stud graphite disk can be narrower than a pixel. Map short
-- drags around its projection onto the very first half stud. Keep the
-- blade on the actual graphite. A nearer body hit always takes priority.
local function aimPoint(pixel,touch)
	local x=state.front
	if x>=B.shoulder(state) then return end
	local center=V(x,B.axisAt(state,x),0)
	local eye=cam.CFrame.Position-center
	if eye.Magnitude>146 then return end
	local v,visible=cam:WorldToViewportPoint(center)
	if not visible then return end
	local offset=(pixel-P(v.X,v.Y))/(if touch then 22 else 12)
	if offset.Magnitude>1 then return end
	local side=V(0,eye.Y,eye.Z)
	local angle=if side.Magnitude>.15 then math.atan2(eye.Y,eye.Z) else math.pi/2
	local tangent=V(0,math.cos(angle),-math.sin(angle))
	local delta=cam.CFrame.RightVector*offset.X-cam.CFrame.UpVector*offset.Y
	-- With the end facing the viewer the pointer can reach all
	-- sides of the small disk, including the underside of the lead.
	local turn=if eye.X< -side.Magnitude and offset.Magnitude>.08
		then math.atan2(delta.Y,delta.Z) else angle+.65*delta:Dot(tangent)
	local theta=math.atan2(math.sin(turn),math.cos(turn))
	-- A blunt rim may still have one pencil-thin ridge. Only assist
	-- the selected sector, never teleport across the exposed face.
	if B.sample(state,x,theta)>.55 then return end
	local p=P(x+.46*offset.Magnitude,theta)
	local pos=B.contact(state,p)
	local slope=B.sample(state,x+1,theta)-B.sample(state,x,theta)
	local up=V(-slope,math.sin(theta),math.cos(theta)).Unit
	local forward=(V(1,0,0)-up*up.X).Unit
	return p,CFrame.fromMatrix(pos,forward,up),B.sample(state,p.X,theta)
end
local function sample(pixel,touch)
	local ray=cam:ViewportPointToRay(pixel.X,pixel.Y)
	local p,pose,r=pencil:pick(ray)
	if not p or p.X<=state.front+.55 then
		local point,cf,radius=aimPoint(pixel,touch or (held and held.UserInputType==Enum.UserInputType.Touch))
		if point then p,pose,r=point,cf,radius end
	end
	tooFar=nil
	if not p then return end
	local gap=(root.Position-pose.Position).Magnitude
	if gap>B.reach-.18 then tooFar=gap return end
	return p,pose,r
end
local function put(p,pose,r)
	contact=p frame=pose
	if not p then return end
	local original=B.blank(state,p.X,math.round(p.Y/B.pitch))
	local allowed=if p.X<state.front+1 or p.X<B.shoulder(state) then original else math.min(B.sideDepth,original*.25)
	depth=math.clamp((original-r)/allowed,0,1)
	black=r<=B.core+.02
	paint=not black and original>=7.78 and original-r<B.paintThickness
end
local function moveTo(px)
	if not root or not state or not held then return end
	local from=aim or px
	aim=px
	local spacing=if math.abs(root.Position.X-state.front)<B.reach then 9 else 18
	local count=math.clamp(math.ceil((from-px).Magnitude/spacing),1,48)
	for i=1,count do
		local pixel=from:Lerp(px,i/count)
		local p,pose,r=sample(pixel)
		put(p,pose,r)
		if not p then
			resetTrace()
			continue
		end
		if not previousPoint then
			previousPoint=p pixelAnchor=pixel
			continue
		end
		if (pixel-pixelAnchor).Magnitude<1.6 then continue end
		local step=B.travel(previousPoint,p,state)
		if step<.04 then continue end
		local atPoint=math.max(previousPoint.X,p.X)<state.front+1
		if step>11.8 or (not atPoint and math.abs(math.atan2(math.sin(p.Y-previousPoint.Y),math.cos(p.Y-previousPoint.Y)))>1.3) then
			resetTrace()
		else
			if #path>=12 or pathLength+step>25.5 then flush() end
			if #path==0 then path[1]=previousPoint end
			path[#path+1]=p
			pathLength+=step
		end
		previousPoint=p pixelAnchor=pixel
	end
end
local function pixel(i)
	if i.UserInputType==Enum.UserInputType.Touch then
		return P(i.Position.X,i.Position.Y)+gui:GetGuiInset()
	end
	return input:GetMouseLocation()
end
input.InputBegan:Connect(function(i,used)
	if used or input:GetFocusedTextBox() or not state or not root then return end
	if i.KeyCode==Enum.KeyCode.LeftShift or i.KeyCode==Enum.KeyCode.RightShift then sprint=true return end
	if held then return end
	local touch=i.UserInputType==Enum.UserInputType.Touch
	if not touch and i.UserInputType~=Enum.UserInputType.MouseButton1 and i.KeyCode~=Enum.KeyCode.E then return end
	local pos=pixel(i)
	if touch and pos.X<cam.ViewportSize.X*.42 and pos.Y>cam.ViewportSize.Y*.57 then return end
	if market:input(pos,pencil) or state.meters>=B.length then return end
	if not sample(pos,touch) then
		if tooFar then hud:notice("Подойди ближе к месту среза") tooFar=nil end
		if touch then return end
	end
	held=i
	if touch or input.MouseBehavior==Enum.MouseBehavior.LockCenter then
		if not touch then
			oldMouse=input.MouseBehavior oldCursor=input.MouseIconEnabled
			input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
		end
		touchView=cam.CFrame-root.Position
		touchFocus=cam.Focus-root.Position
		cam.CameraType=Enum.CameraType.Scriptable
	end
	moveTo(pos)
end)
input.InputChanged:Connect(function(i)
	if not held then return end
	if i==held or (i.UserInputType==Enum.UserInputType.MouseMovement and held.UserInputType~=Enum.UserInputType.Touch) then
		moveTo(pixel(i))
	end
end)
input.InputEnded:Connect(function(i)
	if i.KeyCode==Enum.KeyCode.LeftShift or i.KeyCode==Enum.KeyCode.RightShift then sprint=false end
	if held and (held==i or (i.UserInputType==Enum.UserInputType.MouseButton1 and held.UserInputType==i.UserInputType) or
		(i.KeyCode==Enum.KeyCode.E and held.KeyCode==i.KeyCode)) then
		if held.UserInputType~=Enum.UserInputType.Touch then moveTo(input:GetMouseLocation()) end
		cancel()
	end
end)
local function release() sprint=false cancel() end
input.WindowFocusReleased:Connect(release)
gui.MenuOpened:Connect(release)
local startX=0
core.Reply.OnClientEvent:Connect(function(verb,a,b,c,d,e,f,g)
	if verb=="init" then
		cancel()
		state,account=a,b
		coins,level=account.coins,account.levels.Plane
		market:close()
		market:refresh(account,state)
		market:warning(d)
		chips:piles(c) market:setPiles(c)
		B.prepare(state)
		startX=state.front
		sole:dirty()
		pencil:update(state,if root then root.Position.X else 0)
		toolModel.Parent=scene
	elseif verb=="spawn" then
		cancel() cameraStart()
	elseif verb=="wallet" then
		local prior=coins
		account=a coins=a.coins level=a.levels.Plane
		market:refresh(account,state,b)
		if coins>prior then hud:reward(coins-prior,false,true) end
		if coins~=prior then bell(1.43) end
	elseif verb=="note" then
		hud:notice(a)
	elseif verb=="warning" then
		market:warning(a)
	elseif verb=="placed" then
		market:placed(a,b)
	elseif verb=="piles" then
		chips:piles(a) market:setPiles(a)
	elseif verb=="far" then
		cancel() hud:notice("Подойди ближе к месту среза")
	elseif verb=="prize" then
		coins=a account.coins=a market:refresh(account,state) hud:milestone(b) bell(1.22)
	elseif verb=="stroke" and state then
		local _,wood,graphite,lo,hi,paintLoss=B.stroke(state,b,c,d)
		state.meters=g
		if not lo then return end
		local dark=graphite>wood+paintLoss
		startX=state.front
		sole:dirty()
		pencil:update(state,if root then root.Position.X else 0,lo,hi)
		local point=b[math.ceil(#b*.5)]
		local spot=B.contact(state,point)
		if root and (root.Position-spot).Magnitude<B.reach+2 then
			local pose=F(spot)*R(math.pi/2-point.Y,0,0)
			local target=if a==player.UserId then e else {}
			if wood>0 then chips:burst(pose,"Wood",target.Wood) end
			if paintLoss>0 then chips:burst(pose,"Paint",target.Paint) end
			if graphite>0 then chips:burst(pose,"Graphite",target.Graphite) end
			if f.Gold>0 then chips:burst(pose,"Gold",target.Gold) end
			if os.clock()-lastSound>.165 then
				lastSound=os.clock()
				if dark then chip(1.81) else rasp(1.55+math.random()*.25) end
			end
		end
		if state.meters>=B.length then
			path={} cancel() toolModel.Parent=nil bell(1.12)
		end
	end
	updateHud()
end)
if player.Character then task.spawn(character,player.Character) end
send("sync")
local lastHud,lastDesk=0,0
run:BindToRenderStep("Sharpen",Enum.RenderPriority.Camera.Value+2,function(dt)
	if not root or not human or not state then return end
	local now=os.clock()
	local pos=root.Position
	market:step(pos)
	local speed=if sprint then 23 else 14
	if human.WalkSpeed~=speed then human.WalkSpeed=speed end
	if now-lastDesk>.12 then
		lastDesk=now desk(pos.X) materials:update(pos.X)
		pencil:update(state,pos.X)
	end
	if #path>1 and now-lastSend>=.075 then flush() end
	if now-lastHud>.08 then lastHud=now updateHud() end
	if state.meters<B.length then
		materials:shadow(startX,nil,pos)
		if held and aim then
			local p,pose,r=sample(aim)
			put(p,pose,r)
			if not p then resetTrace() end
			-- A moving camera or changing surface must never create a stroke.
			if previousPoint and p then
				if pixelAnchor==aim then previousPoint=p
				else
					local anchor=sample(pixelAnchor)
					if anchor then previousPoint=anchor else resetTrace() end
				end
			end
		end
		if frame and held then
			local pose=frame
			if lastPose and (lastPose.Position-pose.Position).Magnitude<4 then
				local turn=lastPose.Rotation:Lerp(pose.Rotation,1-math.exp(-dt*30))
				pose=turn+pose.Position
			end
			lastPose=pose
			-- Solve last. Interpolating two safe poses can cut through a lip.
			local placed,lift,support=sole:resolve(state,pose,level)
			local capped=B.atLimit(state,contact)
			local tip=if capped then B.contact(state,P(state.front+.15,contact.Y)) else nil
			hud:edge(if capped then tip elseif lift>.45 then support else nil,capped)
			plane:step(placed,0,level,false)
		else
			lastPose=nil hud:edge(nil)
			if not hand or hand.Parent~=root.Parent then
				hand=root.Parent:FindFirstChild("RightHand") or root.Parent:FindFirstChild("Right Arm")
			end
			local grip=if hand then hand.CFrame else root.CFrame*F(1.48,-.87,0)
			local drop=if hand and hand.Name=="Right Arm" then .8 else 0
			plane:step(grip*F(0,-drop,0)*R(0,math.pi/2,0),0,level,true)
		end
	else
		hud:edge(nil) materials:shadow(nil)
	end
	chips:step(math.min(dt,.065),pos)
end)
