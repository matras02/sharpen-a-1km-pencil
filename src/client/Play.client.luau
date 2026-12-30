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
local grid=require(core:WaitForChild("Surface")).new(B)
local pencil=require(script.Parent.Pencil).new(grid)
local carts=require(script.Parent.Carts)()
local chips=require(script.Parent.Shavings)()
local plane=require(script.Parent.Plane)()
local lastSend,hold,last,requested= -1,nil,nil,nil
local cartPose
local opening=true
local function send(...)
	core.Action:FireServer(...)
end
local function view()
	local pose=workspace.CurrentCamera.CFrame
	return pose.Position,pose.LookVector
end
local function finish(cancel)
	if hold and hold.mouse then
		workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
	end
	if hold and cancel then send("cancel") end
	hold=nil
end
local function startPass()
	if not hold or requested then return end
	local p,d=view()
	hold.t=os.clock()
	hold.dx,hold.dy=0,0
	hold.origin=focus.point
	send("begin",p,d,state.strokes)
end
local function activate(mouse,x,y)
	if not state or state.done or hud:isModal() or hold or requested or focus.kind~="cut" then return end
	local cam=workspace.CurrentCamera
	hold={mouse=mouse,x=x,y=y,dx=0,dy=0,t=os.clock(),origin=focus.point,rotation=cam.CFrame.Rotation}
	if mouse then
		cam.CameraType=Enum.CameraType.Scriptable
		input.MouseBehavior=Enum.MouseBehavior.LockCenter
	end
	startPass()
end
local function move(dx,dy)
	if not hold or requested then return end
	local m=B.effect(state,"Speed")
	local scale=if hold.mouse then 1 else math.max(1,780/workspace.CurrentCamera.ViewportSize.X)
	hold.dx=math.clamp(hold.dx+dx*scale,-m*1.35,m*1.35)
	hold.dy+=dy*scale
	if math.abs(hold.dy)>m then finish(true) end
end
local function swipe()
	if not hold or requested or not state then return end
	local t=os.clock()
	local m=B.effect(state,"Speed")
	if focus.kind~="cut" or (hold.origin-focus.point).Magnitude>3.7 then finish(true) return end
	if t-hold.t>7.5 then finish(true) return end
	if math.abs(hold.dx)>=m and t-hold.t>=.085 and t-lastSend>=B.cooldown(state) then
		local p,d=view()
		lastSend=t
		requested=t
		last=plane:exit()
		send("cut",p,d,state.strokes,Vector2.new(hold.dx,hold.dy))
		hold.dx,hold.dy=0,0
	end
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
		finish(false)
		if not open or hud.page~="shop" then send("cancel") end
		input.MouseIconEnabled=open
	end,
	drag=function(phase,x,y)
		if phase=="begin" then activate(false,x,y)
		elseif phase=="move" and hold and not hold.mouse then
			local dx,dy=x-hold.x,y-hold.y
			hold.x,hold.y=x,y
			move(dx,dy)
		elseif phase=="end" then swipe() finish(false) end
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
	finish(false)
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
core.Reply.OnClientEvent:Connect(function(s,list,code,n,fx,patch)
	state,piles=s,list
	if patch then pencil:apply(patch,s.sections,code=="spawn" or code=="sync") end
	if code=="spawn" then
		finish(false)
		requested=nil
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
		last,requested=nil,nil
		if s.done then finish(false)
		elseif hold then
			local p,d=view()
			focus=W.target(p,d,grid,piles,s)
			if focus.kind=="cut" then startPass() else finish(false) end
		end
	end
	if code=="shop" then hud:openShop()
	elseif code~="spawn" and code~="sync" then
		feedback(code)
		if fx and fx.collapse then hud:notify("collapse",fx.collapse.section or fx.section) else hud:notify(code,n) end
	end
end)
input.InputBegan:Connect(function(i,handled)
	if handled or input:GetFocusedTextBox() or hud:isModal() then return end
	if i.UserInputType==Enum.UserInputType.MouseButton1 and not (mobile and input.PreferredInput==Enum.PreferredInput.Touch) then activate(true)
	elseif i.KeyCode==Enum.KeyCode.E then interact() end
end)
input.InputChanged:Connect(function(i)
	if hold and hold.mouse and i.UserInputType==Enum.UserInputType.MouseMovement then
		move(i.Delta.X,i.Delta.Y)
	end
end)
input.InputEnded:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 and hold and hold.mouse then swipe() finish(false) end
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
	if hold and hold.mouse then
		input.MouseBehavior=Enum.MouseBehavior.LockCenter
		cam.CFrame=cf(head.Position)*hold.rotation
	end
	local p,d=view()
	focus=W.target(p,d,grid,piles,state)
	if requested and os.clock()-requested>1 then
		requested=nil
		finish(true)
		send("sync")
	end
	local progress=if hold then math.clamp(hold.dx/B.effect(state,"Speed"),-1,1) else 0
	pencil:guide(focus,not modal and not state.done)
	hud:target(focus.kind,math.abs(progress),focus.material,focus.section,focus.depth,focus.edgeHidden)
	chips:target(if focus.kind=="pile" and not modal then focus.id else nil)
	chips:step(dt)
	plane:step(dt,cam,focus,hold~=nil,progress*1.1,not modal and not state.done,B.effect(state,"Width"),head.AssemblyLinearVelocity.Magnitude)
	swipe()
end)
send("sync")
task.spawn(function()
	while not state do task.wait(1) if not state then send("sync") end end
end)
