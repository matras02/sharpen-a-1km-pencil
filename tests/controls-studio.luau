-- Client Command Bar / Studio MCP, Play in a fresh 50 m session.
-- Select "desktop", "video" or "phone" (Galaxy A06, landscape).
-- Only initial positioning is scripted. Input goes through VirtualInput.
local step="desktop"
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsClient())
local pl=game.Players.LocalPlayer
local ch=pl.Character
local cam=workspace.CurrentCamera
local ui=game:GetService("UserInputService")
local pencil=game.ReplicatedStorage.Pencil
local V=Vector3.new
local vi=ui:CreateVirtualInput()
local dot=pl.PlayerGui.PencilTarget.Reticle
local button=Enum.UserInputType.MouseButton1
local plane=workspace:FindFirstChild("Plane")
local center=cam.ViewportSize/2
local out={}
local function note(...)
	local t={}
	for _,x in ipairs({...}) do table.insert(t,tostring(x)) end
	table.insert(out,table.concat(t," "))
end
local on=pencil.Reply.OnClientEvent:Connect(function(s,p,c,n,f,patch,id) note(c,n or "",s and s.strokes or "-",id or "-") end)
local function look(x,z,tx,ty,tz)
	ch:PivotTo(CFrame.new(x,3.35,z))
	task.wait(.55)
	cam.CFrame=CFrame.lookAt(ch.Head.Position,V(tx,ty,tz))
	task.wait(.18)
end
local function press(v) vi:SendMouseButton(center,button,v) task.wait(.11) end
local mousePos=center
local function sendDelta(x,y)
	local ok,err=pcall(function() vi:SendMouseDelta(Vector2.new(x,y)) end)
	if not ok then
		mousePos+=Vector2.new(x,y)
		ok,err=pcall(function() vi:SendMousePosition(mousePos) end)
		if not ok then note(err) end
	end
	return ok
end
local function drag(n,x,y,t)
	for i=1,n do sendDelta(x,y) task.wait(t or .025) end
end
local function done()
	task.wait(.4)
	on:Disconnect()
	return table.concat(out,"\n")
end

if step=="desktop" then
	look(20,10.5,20,5.25,4.7)
	task.wait(.75)
	local pos=ch.Head.Position
	local look0=cam.CFrame.LookVector
	local seq={}
	local hook=ui.InputChanged:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseMovement then table.insert(seq,i.Delta) end end)
	press(true)
	note(cam.CameraType,ui.MouseBehavior)
	vi:SendKey(true,Enum.KeyCode.D)
	task.wait(.21)
	vi:SendKey(false,Enum.KeyCode.D)
	task.wait(.5)
	note("idle walk", (ch.Head.Position-pos).Magnitude,"drift",(cam.CFrame.LookVector-look0).Magnitude)
	pencil.Action:FireServer("sync")
	task.wait(.3)
	for i=1,28 do if not sendDelta(14,3) then break end task.wait(.02) end
	task.wait(.6)
	note("events",#seq,"cursor",dot.Position,"drift",(cam.CFrame.LookVector-look0).Magnitude,"pivot",plane:GetPivot().Position)
	press(false)
	note("restored",cam.CameraType)
	hook:Disconnect()
	return done()
elseif step=="video" then
	look(39,9.7,35.6,5.25,4.9)
	task.wait(.6)
	task.wait(.25)
	press(true)
	local start=cam.CFrame.LookVector
	local pos=ch.Head.Position
	task.wait(.55)
	drag(27,12,-2,.018)
	drag(44,-14,0,.019)
	drag(38,13,3,.019)
	drag(15,1,-12,.019)
	drag(40,-13,1,.019)
	drag(17,11,6,.019)
	task.wait(.52)
	note("drift",(cam.CFrame.LookVector-start).Magnitude)
	press(false)
	note("camera",cam.CameraType)
	return done()
elseif step=="phone" then
	local function finger(s,pt)
		vi:SendTouch(1,Enum.UserInputState[s],pt)
		task.wait(.035)
	end
	local function swipe(p,step,count)
		finger("Begin",p)
		note("start",cam.CameraType,"cursor",dot.Position)
		for i=1,count do finger("Change",p+step*i) end
		note("end",cam.CameraType,"cursor",dot.Position)
		finger("End",p+step*count)
		task.wait(.45)
	end
	look(3,10,3,7,1)
	task.wait(.45)
	local start=cam.CFrame.LookVector
	swipe(Vector2.new(430,115),Vector2.new(-6,1),12)
	note("off-pencil look dot",start:Dot(cam.CFrame.LookVector),ui.PreferredInput)
	look(43,9.3,40.5,5.25,4.7)
	task.wait(.95)
	local a=cam.CFrame.LookVector
	local p=Vector2.new(400,170)
	local dt={}
	local sample=game:GetService("RunService").PreRender:Connect(function(t) table.insert(dt,t) end)
	finger("Begin",p)
	task.wait(.65)
	pencil.Action:FireServer("sync")
	task.wait(.22)
	note("on pencil",cam.CameraType)
	local maxError=0
	for i=1,177 do
		local px=p+Vector2.new(117*math.sin(i*.115),38*math.sin(i*.21))
		finger("Change",px)
		maxError=math.max(maxError,(dot.AbsolutePosition+dot.AbsoluteSize*.5-dot.Parent.AbsolutePosition-px).Magnitude)
	end
	note("look drift",(cam.CFrame.LookVector-a).Magnitude,"max cursor error px",maxError)
	finger("End",p)
	sample:Disconnect()
	task.wait(.65)
	note("released",cam.CameraType)
	local sum=0
	table.sort(dt)
	for _,t in ipairs(dt) do sum+=t end
	note(string.format("frames %d seconds %.2f fps %.1f p95 %.1f ms worst %.1f ms",#dt,sum,#dt/sum,1000*dt[math.ceil(#dt*.95)],1000*dt[#dt]))
	return done()
else
	on:Disconnect()
	error("Unknown test")
end
