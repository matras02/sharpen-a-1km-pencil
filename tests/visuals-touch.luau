-- Client command bar in a fresh, local Studio Play with a phone selected.
-- Run "swipe" once, then "pile", "sell", "shop" in that same session.
-- Each test aims the camera and positions the character, then sends virtual touches.
local kind = "swipe"
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsClient())
local u=game:GetService("UserInputService")
local vi=u:CreateVirtualInput()
local v2=Vector2.new
local function tap(p)
 vi:SendTouch(1,Enum.UserInputState.Begin,p)
 task.wait(.095)
 vi:SendTouch(1,Enum.UserInputState.End,p)
 task.wait(.27)
end
tap(workspace.CurrentCamera.ViewportSize*.5)
local pg=game.Players.LocalPlayer.PlayerGui.PencilWorkshop
local a=pg:FindFirstChild("Action",true)
if kind=="swipe" then
	local p=game.Players.LocalPlayer
	local ch=p.Character
	local r=game.ReplicatedStorage.Pencil
	local cam=workspace.CurrentCamera
	local pos=Vector3.new(58.8,3.55,-8.6)
	ch:PivotTo(CFrame.new(pos))
	task.wait(.55)
	cam.CFrame=CFrame.lookAt(ch.Head.Position,Vector3.new(58.8,5.2,0))
	task.wait(.4)
	local replies,frames={},{}
	local conn=r.Reply.OnClientEvent:Connect(function(s,p,c,n) table.insert(replies,{s.strokes,c,n,s.active,s.side}) end)
	local center=a.AbsolutePosition+a.AbsoluteSize*.5+game.GuiService:GetGuiInset()
	local samples=game:GetService("RunService").PreRender:Connect(function(dt) table.insert(frames,dt) end)
	for j=1,5 do
	 local start=center-v2(70,0)
	 vi:SendTouch(1,Enum.UserInputState.Begin,start)
	 task.wait(.095)
	 for k=1,12 do
	  vi:SendTouch(1,Enum.UserInputState.Change,start+v2(12*k,0))
	  task.wait(.029)
	 end
	 vi:SendTouch(1,Enum.UserInputState.End,start+v2(144,0))
	 task.wait(.31)
	end
	samples:Disconnect()
	conn:Disconnect()
	table.sort(frames)
	local elapsed=0
	for _,dt in frames do elapsed+=dt end
	return {u.PreferredInput,replies,workspace["Supply carts"]:GetPivot().Position,string.format("%d frames, %.2fs, %.1f FPS, p95 %.2f ms worst %.2f ms",#frames,elapsed,#frames/elapsed,1000*frames[math.ceil(#frames*.95)],frames[#frames]*1000)}
end
local r=game.ReplicatedStorage.Pencil
local w=require(r.Work)
local player=game.Players.LocalPlayer
local ch=player.Character
local cam=workspace.CurrentCamera
local log={}
local pile
local conn=r.Reply.OnClientEvent:Connect(function(s,p,c,n)
 if p[1] then pile=p[1].pos end
 table.insert(log,string.format("%s: %d loose %d in bag %d sold %d coins",c,s.loose,s.used,s.sold,s.coins))
end)
r.Action:FireServer("sync")
task.wait(.4)
local target
if kind=="pile" then target=pile else target=w.cart({active=10,side=-1})*w[kind] end
local pos=Vector3.new(if kind=="pile" then 63.1 elseif kind=="sell" then 62 else 61,3.55,-8.13)
ch:PivotTo(CFrame.lookAt(pos,Vector3.new(target.X,3.55,target.Z)))
task.wait(.55)
cam.CFrame=CFrame.lookAt(ch.Head.Position,target)
task.wait(.43)
tap(a.AbsolutePosition+a.AbsoluteSize*.5+game:GetService("GuiService"):GetGuiInset())
task.wait(.31)
conn:Disconnect()
table.insert(log,"overlay="..tostring(pg:FindFirstChild("Overlay",true)~=nil))
return table.concat(log,"\n")
