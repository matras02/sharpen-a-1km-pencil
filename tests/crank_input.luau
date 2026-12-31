-- Run in Studio Play, Client command bar with a desktop viewport.
-- Exercises the actual inputs. No direct writes into the gameplay state.
local camera=workspace.CurrentCamera
local gui=game.Players.LocalPlayer.PlayerGui.Atelier
local vi=game:GetService("UserInputService"):CreateVirtualInput()
local m=workspace.Atelier
local function move(p)
	vi:SendMousePosition(p)
	game.RunService.RenderStepped:Wait()
end
local function button(p,down)
	vi:SendMouseButton(p,Enum.UserInputType.MouseButton1,down)
	task.wait(.06)
end
local function choose(grade)
	for _,o in gui.Blanks:GetDescendants() do
		if o:IsA("TextButton") and o.Text==grade then
			local p=o.AbsolutePosition+o.AbsoluteSize/2+game.GuiService:GetGuiInset()
			move(p)
			button(p,true)
			button(p,false)
			local start=os.clock()
			repeat task.wait() until m:GetAttribute("Grade")==grade or os.clock()-start>3
			assert(m:GetAttribute("Grade")==grade and m:GetAttribute("Turns")==0,grade)
			assert(#m["Catch tray"]:GetChildren()==0)
			return
		end
	end
	error("Grade selector missing")
end
local function grip(turns)
	local a=2.38-math.pi*2*turns
	local p=camera:WorldToViewportPoint(Vector3.new(-7.7+2.4*math.cos(a),4.95+2.4*math.sin(a),3.55))
	return Vector2.new(p.X,p.Y)
end
for _=1,5 do
	for _,grade in {"2B","4B","HB"} do choose(grade) end
end
local p=grip(0)
move(p)
button(p,true)
task.wait(.55)
assert(m:GetAttribute("Turns")==0,"A stationary handle cut the pencil")
local t=os.clock()
local maxDt=0
for i=1,385 do
	p=grip(i/56)
	vi:SendMousePosition(p)
	maxDt=math.max(maxDt,game.RunService.RenderStepped:Wait())
	if i==126 or i==321 then
		local r=m:GetAttribute("PointRadius")
		if i==126 then assert(r>.52 and r<1.31) else assert(r<.52 and r>.026) end
	end
end
local fps=385/(os.clock()-t)
button(p,false)
task.wait(1.3)
assert(m:GetAttribute("Complete") and m:GetAttribute("Turns")==6.75)
assert(#m["Catch tray"]:GetChildren()==64)
return {changes=15,turns=m:GetAttribute("Turns"),radius=m:GetAttribute("PointRadius"),stars=m:GetAttribute("Stars"),fps=fps,peak=maxDt}
