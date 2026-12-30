local Players=game:GetService("Players")
local Core=game:GetService("ReplicatedStorage"):WaitForChild("Pencil")
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
require(Core.Desk)()
local B=require(Core.Balance)
local W=require(Core.Work)
local Surface=require(Core.Surface)
local L=require(script.Parent.Ledger)(B)
local Piles=require(script.Parent.Piles)
local sessions={}
local random=Random.new()
local V=Vector3.new

local function fresh()
	return {s=L.new(),grid=Surface.new(B),piles={},start=os.clock(),lastCut=-1,lastUse=-1,
		lastRequest=os.clock(),tokens=18,scroll=0}
end
local function send(p,run,code,amount,fx,ticket)
	local s=run.s
	if not s.done then s.elapsed=math.floor(os.clock()-run.start) end
	local patch=fx and fx.patch
	if fx then fx.patch=nil end
	if code=="sync" or code=="spawn" then patch=Surface.snapshot(run.grid) end
	s.loose=s.removed-s.collected
	Core.Reply:FireClient(p,s,run.piles,code,amount,fx,patch,ticket)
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
	char:PivotTo(CFrame.new(W.spawnPoint(run.s))*CFrame.Angles(0,if run.s.side<0 then math.pi else 0,0))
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
local function accept(p,verb,a,b,c,d,ticket,eye)
	local run=sessions[p]
	if not run then return end
	local now=os.clock()
	run.tokens=math.min(18,run.tokens+12*(now-run.lastRequest))
	run.lastRequest=now
	local function reject(why)
		run.stroke=nil
		if verb=="begin" then run.denied=why
		elseif verb=="cut" then
			-- A small negative acknowledgement, never echo untrusted payloads.
			Core.Reply:FireClient(p,nil,nil,"reject",why,nil,nil,if type(ticket)=="number" then ticket else 0)
		end
	end
	if run.tokens<1 then
		if verb=="begin" or verb=="cut" then reject("rate") end
		return
	end
	run.tokens-=1
	local s=run.s
	if verb=="sync" then send(p,run,"sync") return end
	if s.done then
		if verb=="cut" then return reject("finished") end
		if verb=="restart" then
			sessions[p]=fresh()
			if p.Character then spawnAt(p,p.Character) end
		end
		return
	end
	local char=p.Character
	local head=char and char:FindFirstChild("Head")
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if not head or not hum or hum.Health<=0 then return reject("character") end
	local grid=run.grid
	if verb=="cancel" then run.stroke=nil run.shop=nil return end
	if verb=="buy" then
		run.stroke=nil
		if not run.shop or (head.Position-W.cart(s)*W.shop).Magnitude>12 then
			send(p,run,"far") return
		end
		if now-run.lastUse<0.16 then return end
		run.lastUse=now
		send(p,run,L.buy(s,a,b))
		return
	end
	if not goodView(head,a,b) then return reject("view") end
	if verb=="begin" then
		run.stroke,run.denied=nil,nil
		if run.shop or c~=s.strokes then return reject("sequence") end
		run.stroke={t=now,origin=a,dir=b}
	elseif verb=="cut" then
		local active=run.stroke
		local why=run.denied
		run.stroke,run.denied=nil,nil
		if not active then return reject(why or "begin") end
		if run.shop or c~=s.strokes then return reject("sequence") end
		if now-active.t<.045 or now-active.t>8 then return reject("duration") end
		if now-run.lastCut<B.cooldown(s)*.88 then return reject("cooldown") end
		if type(d)~="table" or #d>B.maxSamples then return reject("path") end
		eye=eye or active.origin
		if not goodView(head,eye,b) or (eye-active.origin).Magnitude>3.8 then return reject("eye") end
		local dirs={active.dir}
		local travel=0
		for i=1,#d+1 do
			local dir=if i<=#d then d[i] else b
			if typeof(dir)~="Vector3" or not (math.abs(dir.Magnitude-1)<.001) then return reject("direction") end
			local prev=dirs[i]
			if prev:Dot(dir)<.88 then return reject("jump") end
			travel+=(dir-prev).Magnitude
			table.insert(dirs,dir)
		end
		if travel<B.minTravel or travel>B.maxTravel then return reject("travel") end
		-- All contacts are recomputed from verified camera positions. Neither a
		-- player walking with a still cursor nor a client-supplied hit can cut.
		local result,point=Surface.sweep(grid,active.origin,dirs,B.effect(s,"Blade"),B.effect(s,"Width"),eye)
		if not result then return reject("surface") end
		run.lastCut=now
		local before=s.removed
		s.side=if a.Z<0 then -1 else 1
		local yield=L.cut(s,random:NextNumber(),result)
		local collapseList={}
		for _,entry in pairs(result.collapses) do table.insert(collapseList,entry) end
		local pos,lead=Piles.add(run.piles,s.strokes,W.pilePoint(s.side,point),yield,W.maxPiles)
		send(p,run,if yield.Gold>0 then "gold" else "cut",s.removed-before,
			{point=point,deposit=pos,lead=lead,counts=yield,patch=result.patch,collapse=result.collapse,collapses=collapseList,section=result.section},ticket)
	elseif verb=="use" and now-run.lastUse>=0.13 then
		run.stroke=nil
		run.lastUse=now
		local target=W.target(a,b,grid,run.piles,s)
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
