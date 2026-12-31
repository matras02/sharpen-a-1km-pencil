-- One shared stock. Only the server accepts paths, removes material and
-- awards coins. Clients replay accepted paths between full snapshots.
local players=game:GetService("Players")
local core=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
require(core.Desk)()
local B=require(core.Balance)
local state=B.fresh()
local spawn=workspace.DrawingDesk:FindFirstChildOfClass("SpawnLocation")
local origin=Vector3.new(-2.5,.07,14)
spawn.CFrame=CFrame.lookAt(origin,origin+Vector3.new(.78,0,-1))
local sessions={}

local function sync(p,r)
	r.lastSync=os.clock()
	core.Reply:FireClient(p,"init",state,r.coins,r.level)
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
	if sessions[p] then return end
	sessions[p]={coins=0,fraction=0,level=0,side=1,tokens=12,budget=26,refill=os.clock(),lastSync=-10}
	p.CharacterAdded:Connect(function(c) spawnAt(p,c) end)
	if p.Character then task.spawn(spawnAt,p,p.Character) end
end
players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(p) sessions[p]=nil end)
for _,p in ipairs(players:GetPlayers()) do join(p) end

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
			local step=B.travel(path[i-1],v)
			if not (step>=0 and step<=12) then return end
			distance+=step
			if distance>26 then return end
		end
	end
	if distance>.01 then return distance end
end

core.Action.OnServerEvent:Connect(function(p,verb,path)
	local r=sessions[p]
	if not r then return end
	local now=os.clock()
	local elapsed=now-r.refill
	r.tokens=math.min(12,r.tokens+elapsed*20)
	r.budget=math.min(26,r.budget+elapsed*100)
	r.refill=now
	if r.tokens<1 then return end
	r.tokens-=1
	if verb=="sync" then
		if now-r.lastSync>=2 then sync(p,r) end
		return
	end
	if state.meters>=B.length then
		if verb=="again" then
			state=B.fresh()
			for pl,s in pairs(sessions) do
				s.coins=0 s.level=0 s.fraction=0
				s.lastX=nil s.side=1 s.budget=26
				sync(pl,s)
				if pl.Character then task.spawn(spawnAt,pl,pl.Character) end
			end
		end
		return
	end
	local char=p.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local h=char and char:FindFirstChildOfClass("Humanoid")
	if not root or not h or h.Health<=0 then return end
	if verb=="upgrade" then
		local cost=B.costs[r.level+1]
		if cost and r.coins>=cost then
			r.coins-=cost
			r.level+=1
			core.Reply:FireClient(p,"level",r.coins,r.level)
		end
		return
	end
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
	local gain,wood,graphite,first=B.stroke(state,path,r.level,scale)
	if not first then return end
	r.lastX=path[#path].X
	r.side=if root.Position.Z<0 then -1 else 1
	local earned=r.fraction+42*gain+.35*(wood+2*graphite)
	local award=math.floor(earned)
	r.fraction=earned-award
	r.coins+=award
	for mark=previous+1,math.floor(state.meters/B.milestone) do
		for pl,s in pairs(sessions) do
			s.coins+=60
			core.Reply:FireClient(pl,"prize",s.coins,mark*B.milestone)
		end
	end
	core.Reply:FireAllClients("stroke",p.UserId,path,r.level,scale,r.coins,award,state.meters)
end)
