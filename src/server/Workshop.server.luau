local Players=game:GetService("Players")
local Core=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
require(Core.Desk)()
local B=require(Core.Balance)
local W=require(Core.Work)
local L=require(script.Parent.Ledger)(B)
local Piles=require(script.Parent.Piles)
local sessions={}
local random=Random.new()
local V=Vector3.new

local function fresh()
	return {s=L.new(),piles={},start=os.clock(),lastCut=-1,lastUse=-1,
		lastRequest=os.clock(),tokens=18,scroll=0}
end
local function send(p,run,code,amount,fx)
	local s=run.s
	if not s.done then s.elapsed=math.floor(os.clock()-run.start) end
	s.done = s.removed>=B.total
	s.loose=s.removed-s.collected
	Core.Reply:FireClient(p,s,run.piles,code,amount,fx)
end
local function spawnAt(p,char)
	local root=char:WaitForChild("HumanoidRootPart",10)
	local hum=char:WaitForChild("Humanoid",10)
	local run=sessions[p]
	if not (run and root and hum and p.Character==char) then return end
	run.stroke=nil
	run.shop=nil
	hum.WalkSpeed=15
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
	char:PivotTo(CFrame.new(W.spawn+V(W.tip(run.s,B),0,0)))
	send(p,run,"spawn")
end
local function join(p)
	sessions[p]=fresh()
	p.CharacterAdded:Connect(function(c) spawnAt(p,c) end)
	if p.Character then task.spawn(spawnAt,p,p.Character) end
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(p) sessions[p]=nil end)
for _,p in ipairs(Players:GetPlayers()) do join(p) end
local function goodView(head,o,d)
	return typeof(o)=="Vector3" and typeof(d)=="Vector3" and (o-head.Position).Magnitude<3
		and math.abs(d.Magnitude-1)<0.01
end
local function accept(p,verb,a,b,c,d)
	local run=sessions[p]
	if not run then return end
	local now=os.clock()
	run.tokens=math.min(18,run.tokens+12*(now-run.lastRequest))
	run.lastRequest=now
	if run.tokens<1 then return end
	run.tokens-=1
	local s=run.s
	if verb=="sync" then send(p,run,"sync") return end
	if s.done then
		if verb=="restart" then
			sessions[p]=fresh()
			if p.Character then spawnAt(p,p.Character) end
		end
		return
	end
	local char=p.Character
	local head=char and char:FindFirstChild("Head")
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if not head or not hum or hum.Health<=0 then return end
	local tip=W.tip(s,B)
	if verb=="cancel" then run.stroke=nil run.shop=nil return end
	if verb=="buy" then
		run.stroke=nil
		if not run.shop or (head.Position-W.shop-V(tip,0,0)).Magnitude>12 then
			send(p,run,"far") return
		end
		if now-run.lastUse<0.16 then return end
		run.lastUse=now
		send(p,run,L.buy(s,a,b))
		return
	end
	if not goodView(head,a,b) then run.stroke=nil return end
	if verb=="begin" then
		run.stroke=nil
		if run.shop or c~=s.strokes then return end
		local hit=W.valid(a,b,tip)
		if hit then run.stroke={t=now,start=hit,dir=b} end
	elseif verb=="cut" then
		local active=run.stroke
		run.stroke=nil
		if not active or run.shop or c~=s.strokes or typeof(d)~="Vector2" then return end
		local min=B.effect(s,"Speed")
		if not (math.abs(d.X)>=min-1 and math.abs(d.X)<=min*2.5 and math.abs(d.Y)<min) then return end
		local time=now-active.t
		local point=W.valid(a,b,tip)
		if not point or (active.start-point).Magnitude>3.8 or active.dir:Dot(b)<0.88 then return end
		if time<0.045 or time>8 or now-run.lastCut<B.cooldown(s)*0.88 then return end
		run.lastCut=now
		local before=s.removed
		local yield=L.cut(s,random:NextNumber(),W.material(point.X-tip))
		local pos=Piles.add(run.piles,s.strokes,W.pilePoint(tip,point),yield,W.maxPiles)
		send(p,run,if yield.Gold>0 then "gold" else "cut",s.removed-before,
			{point=point,deposit=pos,counts=yield,sign=math.sign(d.X),tip=tip})
	elseif verb=="use" and now-run.lastUse>=0.13 then
		run.stroke=nil
		run.lastUse=now
		local target=W.target(a,b,tip,run.piles)
		if target.kind~=c or target.id~=d then send(p,run,"far") return end
		if c=="pile" then
			local count=Piles.take(run.piles,d,L,s)
			send(p,run,if count>0 then "collected" else "full",count)
		elseif c=="sell" then
			local coins=L.sell(s)
			send(p,run,if coins>0 then "sold" else "empty",coins)
		elseif c=="shop" then
			run.shop=true
			send(p,run,"shop")
		end
	end
end
Core.Action.OnServerEvent:Connect(accept)
