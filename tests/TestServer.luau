-- Never loaded in the production place. EndTest also tears down the clients.
local service=game:GetService("StudioTestService")
local players=game:GetService("Players")
local core=game.ReplicatedStorage.Pencil
local B=require(core.Balance)
local E=require(core.Economy)(B)
local saves=require(game.ServerScriptService.Game.Saves)(B,E)
local wire=game.ReplicatedStorage.TestWire
local clients={}
local out={mode=saves.mode}
local ended=false
local function finish(note)
	if ended then return end
	ended=true
	out.status=note
	local json=game.HttpService:JSONEncode(out)
	print("TEST_RESULT",json)
	service:EndTest(json)
end
task.delay(65,function() finish("timeout") end)
wire.OnServerEvent:Connect(function(p,op,report)
	if op=="ready" then
		table.insert(clients,p)
		out.count=#clients
		if #clients==2 then
			local first=clients[1]
			first.Character:PivotTo(CFrame.new(2,4,13))
			task.wait(.65)
			wire:FireClient(first,"start")
		elseif #clients==3 then
			out.newClient=report
			task.wait(.5)
			finish("complete")
		end
	elseif op=="done" then
		out.first=report
		wire:FireClient(clients[2],"check")
	elseif op=="check" then
		out.second=report
		wire:FireClient(clients[1],"exit")
	end
end)
players.PlayerRemoving:Connect(function(p)
	if p~=clients[1] or ended then return end
	out.left=p.UserId
	task.wait(1)
	if saves.mode=="memory" then
		local data,ok=saves:load("player",p.UserId)
		if ok and data then
			out.reloaded={bag=E.count(data.inventory),coins=data.coins,level=data.levels.Plane,x=data.stations.Sell.x}
			saves:release("player",p.UserId,data)
		end
	end
	service:AddPlayers(1)
end)
