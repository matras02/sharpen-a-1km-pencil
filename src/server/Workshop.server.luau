-- One physical pencil per server. The server alone advances the end,
-- pays the contributor and decides when a facet or a lead is exhausted.
local players=game:GetService("Players")
local core=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
require(core.Desk)()
local B=require(core.Balance)
local state=B.fresh()
-- Roblox can apply its spawn transform after CharacterAdded. Keep the actual
-- SpawnLocation at the point too, including for players joining midway.
local spawn=workspace.DrawingDesk:FindFirstChildOfClass("SpawnLocation")
local function moveSpawn()
	local pos=Vector3.new(B.position(state)-2.5,.07,14)
	spawn.CFrame=CFrame.lookAt(pos,pos+Vector3.new(.78,0,-1))
end
moveSpawn()
local sessions={}

local function sync(p)
	local run=sessions[p]
	core.Reply:FireClient(p,"init",state,run.coins,run.level)
end
local function spawnAt(p,char)
	local root=char:WaitForChild("HumanoidRootPart",8)
	local h=char:WaitForChild("Humanoid",8)
	if not (root and h and char==p.Character and sessions[p]) then return end
	h.WalkSpeed=23
	h.UseJumpPower=true
	h.JumpPower=48
	local pos=Vector3.new(B.position(state)-2.5,4,14)
	char:PivotTo(CFrame.lookAt(pos,pos+Vector3.new(.78,0,-1)))
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
	sessions[p].back=os.clock()
	sync(p)
	core.Reply:FireClient(p,"spawn")
end
local function join(p)
	sessions[p]={coins=0,level=0,tokens=18,refill=os.clock(),last=-10,back=-10}
	p.CharacterAdded:Connect(function(c) spawnAt(p,c) end)
	if p.Character then task.spawn(spawnAt,p,p.Character) end
end
players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(p) sessions[p]=nil end)
for _,p in ipairs(players:GetPlayers()) do join(p) end
core.Action.OnServerEvent:Connect(function(p,verb,face,swipe)
	local r=sessions[p]
	if not r then return end
	local now=os.clock()
	r.tokens=math.min(18,r.tokens+(now-r.refill)*13)
	r.refill=now
	if r.tokens<1 then return end
	r.tokens-=1
	if verb=="sync" then sync(p) return end
	if state.section==B.sections then
		if verb=="again" then
			state=B.fresh()
			moveSpawn()
			for pl,s in pairs(sessions) do
				s.coins=0 s.level=0
				sync(pl)
				if pl.Character then task.spawn(spawnAt,pl,pl.Character) end
			end
		end
		return
	end
	local char=p.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local h=char and char:FindFirstChildOfClass("Humanoid")
	if not root or not h or h.Health<=0 then return end
	if verb=="back" then
		if now-r.back>.8 then spawnAt(p,char) end
		return
	end
	if verb=="upgrade" then
		local cost=B.costs[r.level+1]
		if cost and r.coins>=cost then
			r.coins-=cost
			r.level+=1
			core.Reply:FireClient(p,"level",r.coins,r.level)
		end
		return
	end
	if verb~="cut" or type(face)~="number" or face%1~=0 or face<1 or face>6 then return end
	local dist=(root.Position-Vector3.new(B.position(state)+7,4,0)).Magnitude
	if not (dist<=B.reach) then core.Reply:FireClient(p,"far") return end
	local delay=B.delay[r.level+1]
	if now-r.last<delay-.035 then return end
	r.last=math.max(now-.018,r.last+delay)
	-- A long stroke between two accepted cuts peels another shaving. This
	-- bonus is bounded by the same server cooldown, reach and stock limits.
	if type(swipe)~="number" or not (swipe>=0 and swipe<=1) then swipe=nil end
	local boost=swipe and r.swipe and now-r.swipeTime<.6 and math.abs(swipe-r.swipe)>.26
	r.swipe=swipe r.swipeTime=now
	local award,black,f,milestone=B.cut(state,r.level,face,boost)
	if black then moveSpawn() end
	r.coins+=award
	if milestone then
		for pl,s in pairs(sessions) do
			s.coins+=60
			core.Reply:FireClient(pl,"prize",s.coins,state.section*B.step)
		end
	end
	core.Reply:FireAllClients("cut",state,p.UserId,award,black,f,r.coins,boost)
end)
