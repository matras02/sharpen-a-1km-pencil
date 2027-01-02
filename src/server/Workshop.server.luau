-- The server owns the shared stock, individual piles and all transactions.
local players=game:GetService("Players")
local core=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
require(core.Desk)()
local B=require(core.Balance)

local E=require(core.Economy)(B)
local L=require(script.Parent.Ledger)(E)
local Piles=require(script.Parent.Piles)(E,L)
local saves=require(script.Parent.Saves)(B,E)
local state,owner,stockOK,closing
local rng=Random.new()
local function random() return rng:NextNumber() end
local spawn=workspace.DrawingDesk:FindFirstChildOfClass("SpawnLocation")
local origin=Vector3.new(-2.5,.07,14)
spawn.CFrame=CFrame.lookAt(origin,origin+Vector3.new(.78,0,-1))
local sessions={}


local function wallet(p,r,message)
	core.Reply:FireClient(p,"wallet",r.data,message)
end
local function sync(p,r)
	local warning
	if not stockOK or not r.loaded then
		warning="Ошибка загрузки. Часть прогресса не сохранится"
	end
	core.Reply:FireClient(p,"init",state,r.data,r.piles,warning)
end
-- Never commit an automatic relocation caused by a failed stock load.
local function durable(r)
	if not r.savedPositions then return r.data end
	local copy=table.clone(r.data)
	copy.stations=r.savedPositions
	return copy
end
local pending=0
local function store(kind,id,d,final)
	pending+=1
	task.spawn(function()
		local fn=if final then saves.release else saves.save
		local ok,reason=fn(saves,kind,id,d)
		pending-=1
		if not ok and reason~="pending" then
			warn("Save failed",kind,reason)
			for p,r in pairs(sessions) do
				if r.data and (kind=="pencil" or p.UserId==id) then
					core.Reply:FireClient(p,"warning","Ошибка сохранения. Проверь подключение")
				end
			end
		end
	end)
end
local function spawnAt(p,char)
	local root=char:WaitForChild("HumanoidRootPart",8)
	local h=char:WaitForChild("Humanoid",8)
	local r=sessions[p]
	if not (root and h and char==p.Character and r) then return end
	h.WalkSpeed=14
	h.UseJumpPower=true
	h.JumpPower=48
	local pos=Vector3.new(r.lastX or origin.X,4,14*r.side)
	char:PivotTo(CFrame.lookAt(pos,pos+Vector3.new(.78,0,-r.side)))
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
	core.Reply:FireClient(p,"spawn")
end

local function join(p)
	if sessions[p] or closing then return end
	local r={piles={},carry=E.empty(),side=1,tokens=12,budget=26,refill=os.clock(),lastSync=-10}
	sessions[p]=r
	p.CharacterAdded:Connect(function(c) spawnAt(p,c) end)
	if p.Character then task.spawn(spawnAt,p,p.Character) end
	if not owner then
		owner=if game.PrivateServerOwnerId>0 then game.PrivateServerOwnerId else p.UserId
		pending+=1
		task.spawn(function()
			local stock,ok=saves:load("pencil",owner)
			state,stockOK=stock or B.fresh(),ok
			if closing and ok then store("pencil",owner,nil,true) end
			pending-=1
		end)
	end
	pending+=1
	task.spawn(function()
		local d,ok=saves:load("player",p.UserId)
		while not state and not closing and sessions[p]==r do task.wait(.05) end
		if closing or sessions[p]~=r then
			if ok then store("player",p.UserId,nil,true) end
		else
			r.data,r.loaded=d or E.new(),ok
			if not stockOK then r.savedPositions=table.clone(r.data.stations) end
			E.repair(state,r.data.stations,r.piles)
			sync(p,r)
		end
		pending-=1
	end)
end
players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(p)
	local r=sessions[p]
	sessions[p]=nil
	if closing or not r then return end
	if r.loaded then store("player",p.UserId,durable(r),true) end
	if stockOK then store("pencil",owner,state,false) end
end)
for _,p in ipairs(players:GetPlayers()) do join(p) end
game:BindToClose(function()
	closing=true
	for p,r in pairs(sessions) do if r.loaded then store("player",p.UserId,durable(r),true) end end
	if stockOK then store("pencil",owner,state,true) end
	local deadline=os.clock()+27
	while pending>0 and os.clock()<deadline do task.wait(.05) end
end)
task.spawn(function()
	local saved=os.clock()
	while not closing do
		task.wait(.22)
		if closing then break end
		local now=os.clock()
		local auto=now-saved>=60
		if auto then
			saved=now
			if stockOK then store("pencil",owner,state,false) end
		end
		for p,r in pairs(sessions) do
			local data=r.data
			if not data then continue end
			if auto and r.loaded then store("player",p.UserId,data,false) end
			local char=p.Character
			local root=char and char:FindFirstChild("HumanoidRootPart")
			local h=char and char:FindFirstChildOfClass("Humanoid")
			if root and h and h.Health>0 and #r.piles>0 then
				local n,near=Piles.pickup(r.piles,data,root.Position,now)
				if n>0 then
					r.dirty=true
					wallet(p,r,if E.count(data.inventory)>=E.effect(data,"Bag") then "Сумка полна • продай стружку" else "В сумку  +"..n)
				elseif near and now>(r.full or 0) then
					r.full=now+3
					core.Reply:FireClient(p,"note","Сумка полна • продай стружку")
				end
			end
			if r.dirty then
				r.dirty=false
				core.Reply:FireClient(p,"piles",r.piles)
			end
		end
	end
end)

-- Vector2 components round to single precision, including the seam at pi.
local angleLimit=math.pi+1e-6
local function validate(path,pos)
	if type(path)~="table" then return end
	local n=#path
	if n<2 or n>12 then return end
	for k in pairs(path) do
		if type(k)~="number" or k%1~=0 or k<1 or k>n then return end
	end
	local distance=0
	for i=1,n do
		local v=path[i]
		if typeof(v)~="Vector2" or not (v.X>=0 and v.X<=B.total and math.abs(v.Y)<=angleLimit) then return end
		local surface=B.contact(state,v)
		if not surface or not ((pos-surface).Magnitude<=B.reach) then return nil,"far" end
		if i>1 then
			local step=B.travel(path[i-1],v,state)
			if not (step>=0 and step<=12) then return end
			distance+=step
			if distance>26 then return end
		end
	end
	if distance>.01 then return distance end
end


core.Action.OnServerEvent:Connect(function(p,verb,path,expected)
	local r=sessions[p]
	if not r or not r.data or closing then return end
	local data=r.data
	local now=os.clock()
	local elapsed=now-r.refill
	r.tokens=math.min(12,r.tokens+elapsed*20)
	r.budget=math.min(26,r.budget+elapsed*100)
	r.refill=now
	if r.tokens<1 then return end
	r.tokens-=1
	if verb=="sync" then
		if now-r.lastSync>=2 then r.lastSync=now sync(p,r) end
		return
	end

	if verb=="again" and state.meters>=B.length then
		state=B.fresh()
		for pl,s in pairs(sessions) do
			if not s.data then continue end
			E.repair(state,s.data.stations,s.piles)
			s.lastX=nil s.side=1 s.budget=26
			sync(pl,s)
			if pl.Character then task.spawn(spawnAt,pl,pl.Character) end
		end
		return
	end
	local char=p.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local h=char and char:FindFirstChildOfClass("Humanoid")
	if not root or not h or h.Health<=0 then return end

	if verb=="move" then
		if typeof(expected)~="Vector2" then return end
		local valid,why=E.valid(state,data.stations,path,expected.X,expected.Y,r.piles)
		if valid then
			data.stations[path]={x=expected.X,z=expected.Y}
			if r.savedPositions then r.savedPositions[path]=data.stations[path] end
			wallet(p,r)
		end
		core.Reply:FireClient(p,"placed",valid,why)
		return
	end
	if verb=="sell" or verb=="buy" then
		local station=if verb=="sell" then "Sell" else "Shop"
		if not E.near(root.Position,data.stations[station]) then
			wallet(p,r,"Подойди к прилавку") return
		end
		if verb=="sell" then
			local money=L.sell(data)
			wallet(p,r,if money>0 then "Продано   +"..money.." монет" else "Сумка пуста")
		else
			local status=L.buy(data,path,expected)
			local msg={bought="Улучшение куплено",poor="Не хватает монет",max="Максимальный уровень"}
			wallet(p,r,msg[status])
		end
		return
	end
	if state.meters>=B.length then return end
	if verb~="stroke" or r.budget<=0 then return end
	local distance,reason=validate(path,root.Position)
	if not distance then
		if reason=="far" then core.Reply:FireClient(p,"far") end
		return
	end
	-- Apply the available depth along the entire swipe, including its end.
	local scale=math.min(1,r.budget/distance)
	r.budget=math.max(0,r.budget-distance)
	local previous=math.floor(state.meters/B.milestone)

	local level=data.levels.Plane
	local gain,wood,graphite,first,_,paint=B.stroke(state,path,level,scale)
	if not first then return end
	local point=path[math.ceil(#path*.5)]
	r.lastX=path[#path].X
	r.side=if root.Position.Z<0 then -1 else 1
	local drops=L.cut(r.carry,gain,wood,graphite,paint,random)
	local destination={}
	for _,key in ipairs(E.pickupOrder) do
		if drops[key]>0 then
			local pile=Piles.add(r.piles,data.stations,point.X,r.side,key,drops[key],now)
			destination[key]=Vector3.new(pile.x,.3,pile.z)
			r.dirty=true
		end
	end
	for mark=previous+1,math.floor(state.meters/B.milestone) do
		for pl,s in pairs(sessions) do
			if not s.data then continue end
			s.data.coins+=60
			core.Reply:FireClient(pl,"prize",s.data.coins,mark*B.milestone)
		end
	end
	core.Reply:FireAllClients("stroke",p.UserId,path,level,scale,destination,drops,state.meters)
end)
