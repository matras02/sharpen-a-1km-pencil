-- Integration endurance test. Execute in Client Command Bar / Studio MCP Client
-- while playing a local 5 m copy (Balance.testMode=true before Play).
-- For a long 50 m run use the release settings. Not bundled with game.
-- Tests the real server at real cooldowns with synthetic player aim and movement.
-- Never changes balances, level limits, clocks, inventory, or server variables.
-- May be resumed by re-running from the current state if the playtest is paused.
local Run = game:GetService("RunService")
assert(Run:IsStudio() and Run:IsClient(),"Requires Studio Play, Client")
local player = game:GetService("Players").LocalPlayer
local core = game:GetService("ReplicatedStorage").Pencil
local B, W, G = require(core.Balance), require(core.Work), require(core.Surface)
local camera = workspace.CurrentCamera
local V = Vector3.new
local route = {"Width","Blade","Speed","Bag","Scoop","Width","Blade","Speed",
	"Bag","Scoop","Width","Blade","Speed","Bag","Scoop"}
local frames = {}
local deltas = Run.PreRender:Connect(function(dt)
	table.insert(frames,dt)
end)
local s,piles,code,n,serial = nil,nil,nil,nil,0
local grid,fx
local listener = core.Reply.OnClientEvent:Connect(function(state,list,action,amount,effects,patch)
	if action=="reject" then code,n,serial=action,amount,serial+1 return end
	if action=="sync" or action=="spawn" then grid = G.new(B) end
	if patch then G.apply(grid,patch) end
	for i,sec in ipairs(grid.sections) do sec.pct=state.sections[i] end
	fx = effects
	s,piles,code,n = state,list,action,amount
	serial += 1
end)
local begin = os.clock()
local lines = {}
local function note(...)
	local line = string.format("[QA +%.1fs] ",os.clock()-begin)
	for _,v in ipairs({...}) do line ..= tostring(v).." " end
	table.insert(lines,line)
	print(line)
end
local function measure()
	if #frames==0 then return end
	local span = 0
	for _,dt in ipairs(frames) do span += dt end
	table.sort(frames)
	note(string.format("n=%d span=%.1fs fps=%.1f p95=%.1fms max=%.1fms",
		#frames,span,#frames/span,1000*frames[math.ceil(#frames*.95)],frames[#frames]*1000))
	table.clear(frames)
end
local function total(counts)
	local units,coins = 0,0
	for key,q in pairs(counts) do
		assert(q>=0 and q%1==0,"invalid amount")
		units += q
		coins += q*B.prices[key]
	end
	return units,coins
end
local maxPiles,maxLoose,missed,failedKeys = 0,0,0,0
local function audit()
	local loose = 0
	for _,pile in ipairs(piles) do loose += total(pile.counts) end
	assert(#piles<=W.maxPiles and loose==s.loose,"pile mismatch")
	assert(s.used==total(s.inventory) and s.used<=B.effect(s,"Bag"),"inventory mismatch")
	assert(s.removed==loose+s.used+s.sold and s.collected==s.used+s.sold,"lost material")
	local sum,finished = 0,0
	for k,sec in ipairs(grid.sections) do
		local pct = s.sections[k]
		if pct==100 then
			finished += 1
			for _,id in ipairs(sec.ids) do
				local node = grid.nodes[id]
				assert(node.r>=node.floor-1e-5 and (node.tip or node.floor>=math.min(node.rest,B.coreRadius)-1e-5) and (not s.done or math.abs(node.r-node.floor)<1e-5),"missing protected core")
			end
		else
			local measured = 100*(sec.initial-G.volume(grid.nodes,sec.faces))/(sec.initial-sec.floorVolume)
			assert(math.abs(measured-pct)<1e-3,"volume does not match server percentage")
			assert(pct>=0 and pct<80,"missing automatic collapse")
		end
		sum += pct
	end
	assert(finished==s.finished and s.done==(finished==B.count),"incorrect completion state")
	assert(math.abs(s.progress-sum/(100*B.count))<1e-5,"wrong overall progress")
	maxPiles = math.max(maxPiles,#piles)
	maxLoose = math.max(maxLoose,loose)
end
local function send(...)
	local prior,deadline = serial,os.clock()+1.3
	core.Action:FireServer(...)
	repeat task.wait() until serial>prior or os.clock()>deadline
	if serial==prior then return "timeout" end
	audit()
	return code
end
local function expect(want,...)
	local before = s
	local got = send(...)
	if got=="timeout" and before and want~="sync" then
		missed += 1
		assert(send("sync")=="sync","no sync after timeout")
		assert(before.used==s.used and before.coins==s.coins and before.removed==s.removed,
			"request timeout after state changed")
		note("retry after unchanged state",want)
		task.wait(.35)
		got = send(...)
	end
	assert(want==got,"expected "..want..", received "..tostring(got))
end
local function aim(point)
	local pos = player.Character.Head.Position
	camera.CFrame = CFrame.lookAt(pos,point)
	return pos,(point-pos).Unit
end
local function move(pos,point)
	player.Character:PivotTo(CFrame.lookAt(pos,V(point.X,pos.Y,point.Z)))
	task.wait(.40)
	aim(point)
	task.wait(.03)
end
local function station(kind,action)
	local point = W.cart(s)*W[kind]
	move(point+(if s.side<0 then V(0,0,4.5) else V(7,0,1)),point)
	local o,d = aim(point)
	assert(W.target(o,d,grid,piles,s).kind==kind,"bad station position")
	expect(action,"use",o,d,kind,0)
end
local function shopList()
	local levels,basket,coins = table.clone(s.levels),{},s.coins
	local wanted = {}
	for _,key in ipairs(route) do
		wanted[key] = (wanted[key] or 0)+1
		local level = levels[key]
		if level<wanted[key] then
			local cost = B.upgrades[key].costs[level+1]
			if not cost or cost>coins then break end
			table.insert(basket,key)
			levels[key] += 1
			coins -= cost
		end
	end
	return basket
end
local function closeShop()
	-- Attempt the normal X shortcut. Some background Studio windows lack
	-- input focus. The server-side close is sufficient to continue testing.
	pcall(function()
		local vi = game:GetService("UserInputService"):CreateVirtualInput()
		vi:SendKey(true,Enum.KeyCode.X)
		task.wait(.04)
		vi:SendKey(false,Enum.KeyCode.X)
		task.wait(.04)
	end)
	if player.PlayerGui.PencilWorkshop.SafeArea:FindFirstChild("Overlay") then
		failedKeys += 1
	end
	core.Action:FireServer("cancel")
end
local sales,purchases,pickups = 0,0,0
local function deposit()
	local cap = B.effect(s,"Bag")
	while s.used<cap do
		local p = assert(piles[1],"missing pile")
		local point = p.pos
		local pose = point+V(0,3,5*math.sign(point.Z))
		if (player.Character.Head.Position-point).Magnitude>8 then move(pose,point) end
		local o,d = aim(point)
		local goal = W.target(o,d,grid,piles,s)
		if goal.kind~="pile" or goal.id~=p.id then
			move(pose,point)
			o,d = aim(point)
		end
		local old = s.used
		task.wait(.15)
		expect("collected","use",o,d,"pile",p.id)
		assert(s.used>old and s.used-old==n and n<=B.effect(s,"Scoop"),"bad scoop")
		pickups += 1
	end
	local before = s.coins
	local _,price = total(s.inventory)
	station("sell","sold")
	assert(s.coins==before+price and s.used==0 and n==price,"wrong sale")
	sales += 1
	local basket = shopList()
	if #basket==0 then return end
	station("shop","shop")
	for _,key in ipairs(basket) do
		local level,coins = s.levels[key],s.coins
		task.wait(.2)
		expect("bought","buy",key,level)
		assert(s.coins==coins-B.upgrades[key].costs[level+1] and s.levels[key]==level+1,"bad purchase")
		purchases += 1
		note("buy",key,level+1,"at",s.removed,"balance",s.coins)
	end
	closeShop()
end
-- Pick a visible vertex with plenty of material left. Retest the whole sight
-- line against the deformed surface, including pits, neighbouring walls and
-- other interaction targets. The server receives a camera ray, never a node ID.
local function choose(k,o,side)
	local section = grid.sections[k]
	local options = {}
	for _,id in ipairs(section.ids) do
		local node = grid.nodes[id]
		if node.r<=node.floor+.00001 or node.pos.Z*side<-.05 then continue end
		local margin = math.min(node.pos.X-section.x0,section.x1-node.pos.X)
		local score = (node.r-node.floor)*(.01+math.min(1,margin))*(1+.1*side*node.dir.Z)
		table.insert(options,{node=node,score=score})
	end
	table.sort(options,function(a,b) return a.score>b.score end)
	for _,item in ipairs(options) do
		local d = (item.node.pos+V(0,5.2,0)-o).Unit
		local hit = W.target(o,d,grid,piles,s)
		if hit.kind=="cut" and hit.section==k and hit.id==item.node.id then
			return hit,d
		end
	end
end
local function workingRay(k)
	local sec = grid.sections[k]
	local side = if math.floor(s.strokes/22)%2==0 then 1 else -1
	for _,offset in ipairs({0,-2.4,2.4}) do
		for _=1,2 do
			local x = (sec.x0+sec.x1)*.5+offset
			local spot = V(x,3.3,side*(if k==1 then 7.5 else 9.5))
			if (player.Character.HumanoidRootPart.Position-spot).Magnitude>1.8 then
				move(spot,V(x,5.2,0))
			end
			local o = player.Character.Head.Position
			local hit,d = choose(k,o,side)
			if hit then
				camera.CFrame = CFrame.lookAt(o,o+d)
				return o,d,hit
			end
			side = -side
		end
	end
	error("no exposed material reachable in section "..k.." at "..s.sections[k])
end
local previous = -1
local function stroke(k)
	local o,d,hit = workingRay(k)
	local old = s
	local sign = if old.strokes%2==0 then 1 else -1
	local side=if math.abs(d.X)<.7 then V(1,0,0) else V(0,1,0)
	core.Action:FireServer("begin",o,(d+side*(sign*.011)).Unit,old.strokes)
	task.wait(math.max(.1,previous+B.cooldown(old)-os.clock()))
	previous = os.clock()
	local result = send("cut",player.Character.Head.Position,d,old.strokes,{},old.strokes+1)
	if result=="timeout" then
		missed += 1
		expect("sync","sync")
		assert(missed<16,"repeatedly missed")
		assert(old.strokes==s.strokes and old.removed==s.removed,"cut reply missing after state changed")
		return
	end
	assert(result=="cut" or result=="gold","unexpected "..tostring(result).." "..tostring(n))
	assert(n>0 and n<=B.effect(old,"Blade")*B.effect(old,"Width"),"stroke yield outside blade limits")
	assert(s.removed==old.removed+n and s.strokes==old.strokes+1,"wrong stroke size")
	assert(fx.section==k and s.sections[k]>old.sections[k],"no progress at contact")
	for i,pct in ipairs(old.sections) do
		assert(s.sections[i]+1e-5>=pct,"section progress reversed")
		-- An actual broad stroke may cross a seam. A well-separated section
		-- cannot change, except when the accepted stroke triggers its collapse.
		if math.abs(i-k)>1 then assert(math.abs(s.sections[i]-pct)<.0001,"nonlocal section changed") end
		if pct<100 and s.sections[i]==100 then
			local fall
			for _,entry in ipairs(fx.collapses or {}) do if entry.section==i then fall=entry; break end end
			assert(fall and fall.percent>=B.collapse and pct<80,"missing/premature cross-border collapse")
		end
	end
	assert(total(fx.counts)==n and fx.counts[hit.material]+fx.counts.Gold==n,"material other than contact")
	if hit.material=="Graphite" then assert(fx.counts.Graphite==n,"black layer must yield graphite only") end
	if s.sections[k]==100 then
		assert(fx.collapse and fx.collapse.percent>=.8 and old.sections[k]<80,"premature collapse")
		note("PASS collapse",k,string.format("%.3f%% -> %.3f%% -> 100%%",old.sections[k],fx.collapse.percent*100))
	else
		for _,entry in ipairs(fx.collapses or {}) do assert(entry.section~=k,"contact section fell before threshold") end
	end
end
local function run()
	expect("sync","sync")
	note("start",B.meters,"m",B.count,"sections","progress",s.progress,"cooldown",B.cooldown(s))
	local bucket = math.floor(10*s.progress)
	for k=1,B.count do
		while s.sections[k]<100 do
			-- The short copy measures the unmodified base blade. Use the normal
			-- economy in a long playthrough until all upgrades have been bought.
			if B.count>1 and s.loose+s.used>=B.effect(s,"Bag") and (s.levels.Scoop<3 or s.levels.Bag<3) then deposit() end
			stroke(k)
			local progress = math.floor(10*s.progress)
			if progress>bucket then
				bucket = progress
				note(string.format("%.2f%%",s.progress*100),"strokes",s.strokes,"piles",#piles,"loose",s.loose)
				measure()
			end
		end
	end
	assert(s.done and s.finished==B.count and s.progress==1,"did not finish all sections")
	local final = s
	core.Action:FireServer("begin",player.Character.Head.Position,camera.CFrame.LookVector,s.strokes)
	task.wait(.25)
	core.Action:FireServer("cut",player.Character.Head.Position,camera.CFrame.LookVector,s.strokes,{})
	task.wait(1.05)
	expect("sync","sync")
	assert(s.strokes==final.strokes and s.elapsed==final.elapsed and s.done,"stage not frozen")
	note("PASS final",s.removed,"strokes",s.strokes,"gold",s.gold,"taken",s.collected,
		"earned",s.earned,"elapsed",s.elapsed,"sales",sales,"pickups",pickups,"upgrades",purchases)
	note("peak piles",maxPiles,"peak loose",maxLoose,"request timeouts",missed,"overlay still visible after X",failedKeys)
	local overlay = player.PlayerGui.PencilWorkshop.SafeArea:FindFirstChild("Overlay")
	assert(overlay and overlay:FindFirstChild("complete"),"completion screen missing")
	note("PASS completion screen. Inspect and click Restart to test the next session.")
end
local ok,why = pcall(run)
deltas:Disconnect()
listener:Disconnect()
if not ok then note("FAIL",why,"at",s and s.removed or -1) end
return table.concat(lines,"\n")
