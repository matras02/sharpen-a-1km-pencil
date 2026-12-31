local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local starter=game:GetService("StarterGui")
local guiService=game:GetService("GuiService")
local camera=workspace.CurrentCamera
local kit=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local B=require(kit:WaitForChild("Balance"))
local C=require(kit:WaitForChild("Craft"))
local V,P,F=Vector3.new,Vector2.new,CFrame.new
local tau=math.pi*2
local scene=C.model(workspace,"Atelier")
local hub=V(-7.7,4.95,3.55)
local index,spec,turn,angle,speed,loss,reveal,done
local active,last,center,radial,key,blocked
local paper,drawing
local travel,signed=0,0
local cachedSize,oldAngle,oldReveal,oldTurn

pcall(function() starter:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
input.MouseBehavior=Enum.MouseBehavior.Default
input.MouseIconEnabled=true
camera.CameraType=Enum.CameraType.Scriptable
local function view(zoom)
	local dim=camera.ViewportSize
	local eye=V(-5.4,10.1,26):Lerp(V(-5,8,15.2),zoom)
	local look=V(.25,4.58,0):Lerp(V(1,5.25,0),zoom)
	camera.CFrame=CFrame.lookAt(eye,look)
	camera.Focus=F(look)
	local width=if zoom>0 then 32-14*zoom else 32
	local height=math.max(15.95-6*zoom,width*dim.Y/math.max(1,dim.X))
	camera.FieldOfView=math.deg(2*math.atan(height*.5/(eye-look).Magnitude))
end
view(0)
local machine=require(script.Parent.Plane)(scene)
local pencil=require(script.Parent.Pencil)(scene)
local chips=require(script.Parent.Shavings)(scene)
-- Short local cues from Studio's built-in effects. No uploaded audio.
local function cue(path,volume)
	local s=Instance.new("Sound")
	s.Name="Ratchet"
	s.SoundId="rbxasset://sounds/"..path
	s.Volume=volume
	s.Parent=scene
	return function(speed)
		s.PlaybackSpeed=speed
		s.TimePosition=0
		s:Play()
	end
end
local click=cue("action_jump_land.mp3",.16)
local setDown=cue("action_get_up.mp3",.14)
local finished=cue("volume_slider.ogg",.19)
local function quality()
	return if loss<spec.lead*.14 then 3 elseif loss<spec.lead*.53 then 2 else 1
end
local function cancel()
	if drawing then paper:release() end
	travel=0 signed=0
	active=nil last=nil key=nil
end
local hud
local function choose(i)
	if blocked or (i==index and not done) then return end
	blocked=true cancel()
	if drawing then paper:leave() drawing=false end
	if index then setDown(1.33) end
	index=if i==0 then index%#B.pencils+1 else i
	spec=B.pencils[index]
	turn,angle,speed,loss,reveal,done=0,2.38,0,0,0,false
	oldTurn=nil
	pencil:load(spec)
	chips:reset(spec)
	hud:paper(false,paper~=false)
	hud:reset(index)
	view(0)
	blocked=false
end
local function write()
	if blocked or drawing or not done or not paper then return end
	cancel()
	drawing=true
	setDown(.95)
	paper:enter(pencil.model,spec)
	hud:paper(true,true)
end
hud=require(script.Parent.Hud)(choose,write,function()
	if drawing then paper:clear() setDown(1.8) end
end)
choose(1)

local function project(point)
	local p=camera:WorldToViewportPoint(point)
	return P(p.X,p.Y)
end
local function radius(origin)
	return (project(hub+V(2.4,0,0))-origin).Magnitude
end
local function pos(i)
	return P(i.Position.X,i.Position.Y)+guiService:GetGuiInset()
end
input.InputBegan:Connect(function(i,used)
	if used or blocked or active or key or input:GetFocusedTextBox() then return end
	if i.KeyCode==Enum.KeyCode.Space or i.KeyCode==Enum.KeyCode.ButtonA then
		if done then choose(0) else key=i.KeyCode end
		return
	end
	if done and not drawing then return end
	if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
		active=i
		last=pos(i)
		if drawing then paper:move(last,true) return end
		center=project(hub)
		radial=(last-center).Magnitude<radius(center)*1.58
	end
end)
input.InputChanged:Connect(function(i)
	if drawing then
		if i==active or (i.UserInputType==Enum.UserInputType.MouseMovement and (not active or active.UserInputType==Enum.UserInputType.MouseButton1)) then
			paper:move(pos(i),active~=nil)
		end
		return
	end
	if not active or done then return end
	if i~=active and not (i.UserInputType==Enum.UserInputType.MouseMovement and active.UserInputType==Enum.UserInputType.MouseButton1) then return end
	local p=pos(i)
	local delta=0
	if radial then
		local a,b=last-center,p-center
		if math.min(a.Magnitude,b.Magnitude)>.20*radius(center) then
			delta=math.atan2(a.Y*b.X-a.X*b.Y,a:Dot(b))
		end
	else
		-- A ratcheting drive turns short swipes in either direction into feed.
		delta=-(p-last).Magnitude*8/math.max(240,math.min(camera.ViewportSize.Y,camera.ViewportSize.X*.65))
	end
	last=p
	if math.abs(delta)<.001 then return end
	travel+=math.abs(delta)/tau signed+=delta
end)
input.InputEnded:Connect(function(i)
	if i==active or (active and i.UserInputType==Enum.UserInputType.MouseButton1 and active.UserInputType==i.UserInputType) then
		if drawing then paper:release() end
		active=nil last=nil
	end
	if key==i.KeyCode then key=nil end
end)
input.WindowFocusReleased:Connect(cancel)
guiService.MenuOpened:Connect(cancel)

run:BindToRenderStep("Atelier",Enum.RenderPriority.Camera.Value+1,function(dt)
	if blocked then travel=0 signed=0 return end
	if drawing then
		if camera.ViewportSize~=cachedSize then
			cachedSize=camera.ViewportSize
			hud:resize(cachedSize)
			paper:resize()
		end
		hud:update(spec,turn,0,Vector2.zero,0,true,quality())
		return
	end
	local total=spec.wood+spec.lead
	local step=0
	if not done then
		local rate=if turn<spec.wood then .93 else .62
		local distance=if key then rate*dt else math.min(travel,math.max(.085,dt*3.2))
		step=math.min(total-turn,distance)
		angle+=(if key then -step*tau else signed)
		speed+=(step/math.max(dt,.001)-speed)*(1-math.exp(-dt*9))
		local lead=math.clamp(turn+step-spec.wood,0,step)
		if speed>B.limit then loss+=lead end
		if math.floor((turn+step)*6)>math.floor(turn*6) then
			click((if lead>0 then 1.94 else 1.28)+.11*math.min(speed,2))
		end
		turn+=step
		if turn>=total then
			done=true cancel() finished(1.34)
			if paper==nil then
				paper=require(script.Parent.Paper)(scene) or false
				hud:paper(false,paper~=false)
			end
		end
	end
	signed=0 travel=0
	if done then reveal=math.min(1,reveal+dt*.88) end
	local zoom=reveal*reveal*(3-2*reveal)
	if camera.ViewportSize~=cachedSize then
		cachedSize=camera.ViewportSize
		hud:resize(cachedSize)
		view(zoom)
	end
	if oldAngle~=angle or oldReveal~=reveal or oldTurn~=turn then
		local spin=turn*tau+zoom*math.pi/2
		machine:step(angle,spin)
		pencil:step(turn,spin,zoom,zoom*1.32)
		if oldReveal~=reveal then view(zoom) end
		oldAngle,oldReveal,oldTurn=angle,reveal,turn
		scene:SetAttribute("Grade",spec.grade)
		scene:SetAttribute("Turns",turn)
		scene:SetAttribute("PointRadius",B.radius(spec,turn))
		scene:SetAttribute("Complete",done)
		scene:SetAttribute("Stars",if done then quality() else 0)
	end
	chips:step(math.min(dt,.06),turn,step)
	local grip=project(hub+V(math.cos(angle)*2.4,math.sin(angle)*2.4,0))
	hud:update(spec,turn,speed,grip,radius(project(hub)),done,quality())
end)
