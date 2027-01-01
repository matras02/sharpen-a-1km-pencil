-- Only in tests/LocalPair.rbxlx. Exercise the normal gameplay remotes.
local service=game:GetService("StudioTestService")
local core=game.ReplicatedStorage:WaitForChild("Pencil")
local wire=game.ReplicatedStorage:WaitForChild("TestWire")
local me=game.Players.LocalPlayer
local B=require(core.Balance)
local E=require(core.Economy)(B)
local state,data,acks,list=nil,nil,0,{}
core.Reply.OnClientEvent:Connect(function(verb,id,path,lvl,scale,dst,drops,m)
	if verb=="init" then
		state,data,list=id,path,lvl
		B.prepare(state)
	elseif verb=="stroke" and state then
		B.stroke(state,path,lvl,scale)
		acks+=1
	elseif verb=="wallet" then data=id
	elseif verb=="piles" then list=id end
end)
local function result()
	return {id=me.UserId,acks=acks,meters=state.meters,bag=E.count(data.inventory),piles=#list,
		x=data.stations.Sell.x,coins=data.coins,level=data.levels.Plane,
		pivot=workspace.Workshop.Sell:GetPivot().X}
end
wire.OnClientEvent:Connect(function(op)
	if op=="start" then
		core.Action:FireServer("move","Sell",Vector2.new(-11,15))
		for _=1,19 do
			core.Action:FireServer("stroke",{Vector2.new(3,.52),Vector2.new(10,.52)})
			task.wait(.135)
		end
		task.wait(1.2)
		core.Action:FireServer("sell")
		task.wait(.25)
		core.Action:FireServer("buy","Plane",0)
		task.wait(.3)
		core.Action:FireServer("stroke",{Vector2.new(1,.52),Vector2.new(5,.52)})
		task.wait(1.1)
		wire:FireServer("done",result())
	elseif op=="check" then wire:FireServer("check",result())
	elseif op=="exit" then
		if service:CanLeaveTest() then service:LeaveTest() end
	end
end)
repeat task.wait(.25) until me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	and workspace:FindFirstChild("Workshop") and workspace.Workshop:FindFirstChild("Sell")
while not state do core.Action:FireServer("sync") task.wait(.5) end
wire:FireServer("ready",result())
