-- The camera, contact animation and gestures are local. Replies are the only
-- source of persistent changes to the pencil, collected shavings or balance.
local players=game:GetService("Players")
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local core=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local player=players.LocalPlayer
local gui=player:WaitForChild("PlayerGui")
local B=require(core:WaitForChild("Balance"))
local W=require(core:WaitForChild("Work"))
local Hud=require(script.Parent.Hud)
local v,cf=Vector3.new,CFrame.new
local state,piles,hud,focus=nil,{},nil,{kind="aim"}
local mobile=input.TouchEnabled and input.PreferredInput==Enum.PreferredInput.Touch
local feedback=require(script.Parent.Feedback)()
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end)
local Surface=require(core:WaitForChild("Surface"))
local grid=Surface.new(B)
local pencil=require(script.Parent.Pencil).new(grid)
local carts=require(script.Parent.Carts)()
local chips=require(script.Parent.Shavings)()
local plane=require(script.Parent.Plane)()
local hold,pending,armed
local queue={}
local lastSend,ticket=-1,0
local inset=game:GetService("GuiService")
local cartPose
local opening=true
local function send(...)
	core.Action:FireServer(...)
end
local function view()
	local pose=workspace.CurrentCamera.CFrame
	return pose.Position,pose.LookVector
end
local function ray(pixel)
	return workspace.CurrentCamera:ViewportPointToRay(pixel.X,pixel.Y).Direction.Unit
end
local function cursorAt(pixel)
	-- The reticle covers the whole display, while ViewportPointToRay uses
	-- the device-safe area. Convert both to the same GUI coordinates.
	local pos=pixel-inset:GetGuiInset()-hud.reticle.Parent.AbsolutePosition
	hud.reticle.Position=UDim2.fromOffset(pos.X,pos.Y)
end
local function touchPixel(i)
	return Vector2.new(i.Position.X,i.Position.Y)+inset:GetGuiInset()
end
local function finish(cancel)
	if hold then
		workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
		if hold.batch then hold.batch.closed=true end
	end
	hold=nil
	if cancel then
		table.clear(queue)
		if armed then send("cancel") end
		armed=nil
	end
end
local function activate(touch,button)
	if not state or state.done or hud:isModal() or hold then return end
	local cam=workspace.CurrentCamera
	local pixel=if touch then touchPixel(touch) else cam.ViewportSize*.5
	local d=ray(pixel)
	if touch then
		local hit=Surface.contact(grid,cam.CFrame.Position,d)
		if not hit or hit.section==0 then return end
	end
	local char=player.Character
	local head=char and char:FindFirstChild("Head")
	if not head then return end
	hold={touch=touch,lastMouse=button and button.Position,pixel=pixel,dir=d,rotation=cam.CFrame.Rotation,
		offset=cam.CFrame.Position-head.Position}
	cam.CameraType=Enum.CameraType.Scriptable
	if not touch then input.MouseBehavior=Enum.MouseBehavior.LockCenter end
end

-- Keep drawing during network round trips. Split long moves and keep turns
-- (including a fast out-and-back between two frames) in the server polyline.
local function addPoint(dir)
	local prev=hold.dir
	local dist=(dir-prev).Magnitude
	if dist<1e-6 then return end
	local batch=hold.batch
	if not batch or batch.closed or (batch.origin-view()).Magnitude>1.8 or batch.travel+dist>B.maxTravel-.01 or #batch.dirs>=B.maxSamples+1 then
		if batch then batch.closed=true end
		if #queue>=6 then return end
		batch={start=prev,dirs={},travel=0,origin=view()}
		table.insert(queue,batch)
		hold.batch=batch
	end
	local path=batch.dirs
	local base=path[#path-1] or batch.start
	if #path>0 and (dir-base).Magnitude<.35 and (dir-prev).Unit:Dot((prev-base).Unit)>.985 then
		batch.travel-=(prev-base).Magnitude
		path[#path]=dir
		batch.travel+=(dir-base).Magnitude
	else
		table.insert(path,dir)
		batch.travel+=dist
	end
	batch.eye=view()
	hold.dir=dir
end
local function move(pixel)
	local size=workspace.CurrentCamera.ViewportSize
	pixel=Vector2.new(math.clamp(pixel.X,0,size.X),math.clamp(pixel.Y,0,size.Y))
	if pixel==hold.pixel then return end
	local from=hold.pixel
	hold.pixel=pixel
	local steps=math.ceil((pixel-from).Magnitude/math.max(1,size.Y*.24))
	for i=1,steps do addPoint(ray(from:Lerp(pixel,i/steps))) end
end
local function flush()
	local now=os.clock()
	if pending then
		if now-pending.time>3 then
			pending=nil
			finish(true)
			send("sync")
		end
		return
	end
	local batch=queue[1]
	if not batch then return end
	if batch.travel<B.minTravel then
		if batch.closed then table.remove(queue,1) end
		return
	end
	local p=view()
	if not armed then
		if (batch.origin-p).Magnitude>2 then
			-- A queued sample can outlive a long walk or a respawn.
			table.remove(queue,1)
			batch.closed=true
			return
		end
		send("begin",batch.origin,batch.start,state.strokes)
		armed=now
		return
	end
	if now-armed<.095 or now-lastSend<B.cooldown(state) then return end
	table.remove(queue,1)
	batch.closed=true
	armed=nil
	local dir=table.remove(batch.dirs)
	ticket+=1
	lastSend=now
	pending={time=now,ticket=ticket,exit=plane:exit()}
	send("cut",p,dir,state.strokes,batch.dirs,ticket,batch.eye)
end
local function interact()
	if not state or state.done or hud:isModal() then return end
	local kind=focus.kind
	if kind=="pile" or kind=="shop" or kind=="sell" then
		finish(true)
		local p,d=view()
		send("use",p,d,kind,focus.id)
	end
end
hud=Hud.new(gui,B,mobile,{
	interact=interact,
	buy=function(key,level) send("buy",key,level) end,
	restart=function() send("restart") end,
	language=carts.language,
	modal=function(open)
		finish(true)
		if not open or hud.page~="shop" then send("cancel") end
		input.MouseIconEnabled=open
	end,
})
carts.language(hud.language)
input:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	local new=input.TouchEnabled and input.PreferredInput==Enum.PreferredInput.Touch
	if new==mobile then return end
	finish(true)
	mobile=new
	hud.touch=new
	hud:mount()
end)
local function character(c)
	finish(true)
	local hum=c:WaitForChild("Humanoid",10)
	if not hum then return end
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
	player.CameraMode=Enum.CameraMode.LockFirstPerson
	local cam=workspace.CurrentCamera
	cam.CameraType=Enum.CameraType.Custom
	cam.CameraSubject=hum
	cam.FieldOfView=73
	opening=true
end
player.CharacterAdded:Connect(character)
if player.Character then task.spawn(character,player.Character) end
core.Reply.OnClientEvent:Connect(function(s,list,code,n,fx,patch,reply)
	local last
	if pending and pending.ticket==reply then
		last=pending.exit
		pending=nil
	end
	if code=="reject" then return end
	state,piles=s,list
	if patch then pencil:apply(patch,s.sections,code=="spawn" or code=="sync") end
	if code=="spawn" then
		finish(true)
		pending=nil
		if hud:isModal() then hud:show(nil) end
		opening=true
	end
	hud:update(s)
	local pose=W.cart(s)
	if pose~=cartPose then carts.model:PivotTo(pose) cartPose=pose end
	chips:sync(list)
	if fx then
		local from=if last and (last-fx.point).Magnitude<3 then last else fx.point+v(0,.35,if fx.point.Z<0 then -.3 else .3)
		chips:burst(fx,from)
		if s.done then finish(true) end
	end
	if code=="shop" then hud:openShop()
	elseif code~="spawn" and code~="sync" then
		feedback(code)
		if fx and fx.collapse then hud:notify("collapse",fx.collapse.section or fx.section) else hud:notify(code,n) end
	end
end)
input.InputBegan:Connect(function(i,handled)
	if handled or input:GetFocusedTextBox() or hud:isModal() then return end
	if i.UserInputType==Enum.UserInputType.MouseButton1 and not (mobile and input.PreferredInput==Enum.PreferredInput.Touch) then activate(nil,i)
	elseif i.UserInputType==Enum.UserInputType.Touch then activate(i)
	elseif i.KeyCode==Enum.KeyCode.E then interact() end
end)
input.InputChanged:Connect(function(i)
	if not hold then return end
	if i==hold.touch then move(touchPixel(i))
	elseif not hold.touch and i.UserInputType==Enum.UserInputType.MouseMovement then
		-- A locked pointer reports relative deltas. A platform may instead
		-- supply successive absolute positions with zero Delta. Never sum both.
		local delta=i.Delta
		if delta==Vector3.zero and hold.lastMouse then delta=i.Position-hold.lastMouse end
		hold.lastMouse=i.Position
		move(hold.pixel+Vector2.new(delta.X,delta.Y))
	end
end)
input.InputEnded:Connect(function(i)
	if not hold then return end
	if i==hold.touch or (not hold.touch and i.UserInputType==Enum.UserInputType.MouseButton1) then
		finish(false)
	end
end)
input.WindowFocusReleased:Connect(function() finish(true) end)
run:BindToRenderStep("Pencil.Contact",Enum.RenderPriority.Camera.Value+2,function(dt)
	local cam=workspace.CurrentCamera
	local char=player.Character
	local head=char and char:FindFirstChild("Head")
	if not state or not head then return end
	local modal=hud:isModal()
	input.MouseIconEnabled=modal
	if opening then
		cam.CFrame=CFrame.lookAt(head.Position,v(W.spawnPoint(state).X-.75,4.6,0))
		opening=false
	end
	if hold then
		if not hold.touch then input.MouseBehavior=Enum.MouseBehavior.LockCenter end
		cam.CFrame=cf(head.Position+hold.offset)*hold.rotation
	end
	local p,d=view()
	if hold then
		local pixel=hold.pixel
		cursorAt(pixel)
		focus=Surface.hit(grid,p,ray(pixel),B.effect(state,"Blade"),B.effect(state,"Width")) or {kind="aim"}
	else
		cursorAt(cam.ViewportSize*.5)
		focus=W.target(p,d,grid,piles,state)
	end
	local progress=if hold and queue[1] then math.min(1,queue[1].travel/.2) else 0
	pencil:guide(focus,not modal and not state.done)
	hud:target(focus.kind,math.abs(progress),focus.material,focus.section,focus.depth,focus.edgeHidden)
	chips:target(if focus.kind=="pile" and not modal then focus.id else nil)
	chips:step(dt)
	plane:step(grid,cam,focus,hold~=nil,not modal and not state.done,B.effect(state,"Width"),head.AssemblyLinearVelocity.Magnitude)
	flush()
end)
send("sync")
task.spawn(function()
	while not state do task.wait(1) if not state then send("sync") end end
end)
