-- Run on the client in a fresh unpublished Studio Play session. This
-- drives real input handlers, including the camera and local picking.
assert(game:GetService("RunService"):IsStudio() and game.GameId==0)
local player=game.Players.LocalPlayer
local root=player.Character.HumanoidRootPart
local cam=workspace.CurrentCamera
local input=game.UserInputService
local vi=input:CreateVirtualInput()
local touch=input.TouchEnabled
local V,P=Vector3.new,Vector2.new
if touch then vi.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets end
local core=game.ReplicatedStorage.Pencil
local B=require(core.Balance)
local state
local strokes,graphite,wood=0,0,0
local sub=core.Reply.OnClientEvent:Connect(function(verb,id,path,level,scale,_,drops)
	if verb=="init" then
		state=id
		B.prepare(state)
	elseif verb=="stroke" and state then
		B.stroke(state,path,level,scale)
		strokes+=1
		graphite+=drops.Graphite
		wood+=drops.Wood
	end
end)
local function view(eye,target)
	cam.CameraType=Enum.CameraType.Scriptable
	cam.CFrame=CFrame.lookAt(eye,target)
	cam.Focus=CFrame.new(target)
	cam.FieldOfView=51
	task.wait(.18)
end
local function project(point)
	local v=cam:WorldToViewportPoint(point)
	return P(v.X,v.Y)
end
local function send(stage,p)
	if touch then vi:SendTouch(61,stage,p)
	elseif stage==Enum.UserInputState.Change then vi:SendMousePosition(p)
	else
		if stage==Enum.UserInputState.Begin then vi:SendMousePosition(p) task.wait(.06) end
		vi:SendMouseButton(p,Enum.UserInputType.MouseButton1,stage==Enum.UserInputState.Begin)
	end
end
local function begin(p) send(Enum.UserInputState.Begin,p) task.wait(.27) end
local function move(p) send(Enum.UserInputState.Change,p) task.wait(.038) end
local function finish(p) send(Enum.UserInputState.End,p) task.wait(.30) end
local function check()
	core.Action:FireServer("sync")
	for _=1,100 do if state then break end task.wait() end
	assert(state,"No reply to sync")
	if state.front==B.shoulder(state) then
		local x=state.front
		root.CFrame=CFrame.new(x+5,4,13)
		task.wait(.6)
		view(V(x-22,B.axis,0),V(x,B.axis,0))
		local function face(z) return project(V(x,B.axis+1,z)) end
		local z=if face(5).X>face(-5).X then 5 else -5
		begin(face(z))
		for j=1,20 do move(face(z*(1-j/10))) end
		finish(face(-z))
		assert(strokes==0,"flat face cut through")
		view(V(x+4,15,28),V(x+5,9,6))
		local function side(dx) return project(B.contact(state,P(x+dx,math.pi/6))) end
		begin(side(3))
		for j=1,3 do
			for i=1,12 do move(side(if j%2==1 then 3+i*.5 else 9-i*.5)) end
		end
		finish(side(9))
		assert(state.front==x and strokes>0 and wood>0,"side blocked after flat")
		return {touch=touch,sidePackets=strokes,wood=wood,front=state.front}
	end
	assert(state.front==0 and state.meters==0,"Start a fresh local Play test")
	local report={touch=touch,viewport=tostring(cam.ViewportSize)}
	view(V(-3,10,14),V(1,B.axis,0))
	local center=project(V(0,B.axis,0))
	begin(center)
	assert(strokes==0,"stationary start")
	local s=if touch then 18 else 10
	for j=1,18 do
		for i=1,4 do
			move(center+P(0,math.sin(math.pi*i/4)*(if j%2==0 then -s else s)))
		end
		if state.front>0 then break end
	end
	task.wait(.32)
	local count=strokes
	task.wait(.35)
	finish(center)
	assert(count==strokes and count>0,"stationary end")
	assert(state.front==0 and B.progress(state,0)>0 and wood==0,"local graphite stroke failed")
	report.worn=B.progress(state,0)
	assert(B.radiusAt(state,0,18)==B.original(0,18),"opposite graphite moved")
	report.front=state.front
	report.graphite=graphite
	report.tipStrokes=count
	root.CFrame=CFrame.new(19,4,14)
	task.wait(.55)
	view(V(15,14,22),V(15,9,4))
	local function point(x) return project(B.contact(state,P(x,math.pi/6))) end
	local function sweep(x,width,n)
		local pos=point(x)
		begin(pos)
		for j=1,n do
			for i=1,width do
				pos=point(x+(if j%2==0 then width-i else i))
				move(pos)
			end
		end
		finish(pos)
	end
	sweep(12,7,3)
	report.groove=B.blank(state,15,3)-B.radiusAt(state,15,3)
	assert(report.groove>0 and B.radiusAt(state,15,21)==B.original(15,21))
	assert(wood>0 and state.front==0)
	root.CFrame=CFrame.new(40,4,14)
	task.wait(.55)
	view(V(40,14,22),V(40,9,4))
	sweep(37,7,24)
	report.depth=B.blank(state,40,3)-B.radiusAt(state,40,3)
	assert(report.depth>.79 and report.depth<=B.sideDepth and state.front==0)
	for x=1,25 do assert(B.progress(state,x)<1,"through cut") end
	local old=state.meters
	local before=strokes
	sweep(39,3,8)
	report.extra=strokes-before
	assert(report.extra==0 and state.meters==old,"cut on a capped floor")
	assert(B.atLimit(state,P(40,math.pi/6)))
	-- Come back to the point and finish the other sectors end-on.
	root.CFrame=CFrame.new(5,4,14)
	task.wait(.55)
	view(V(-12,B.axis,0),V(0,B.axis,0))
	center=project(V(0,B.axis,0))
	local function around(angle)
		return center+P(math.cos(angle),math.sin(angle))*(if touch then 6 else 9)
	end
	local v=around(0)
	begin(v)
	for j=1,225 do
		v=around(j*math.pi/9)
		move(v)
		if state.front>0 then break end
	end
	finish(v)
	assert(state.front==1 and graphite>0)
	report.endGraphite=graphite
	return report
end
local ok,result=pcall(check)
sub:Disconnect()
cam.CameraType=Enum.CameraType.Custom
assert(ok,result)
return result
