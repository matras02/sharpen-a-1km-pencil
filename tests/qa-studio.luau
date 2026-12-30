-- QA only. Run in Studio Play, Client command bar or Studio MCP Client.
-- Omitted from the place. No server state writes, economy overrides or time scaling.
-- 'carts' checks the two approach rays on both sides of each section.
-- 'graphite' checks every graphite model currently on the desk.
-- Set 'step' per invocation. Run 'desktop' from fresh spawn followed by 'local'
-- and qa-full on the 5 m copy. 'loop' needs a fresh 50 m session and leaves the shop open.
-- Close it with X before running 'after'. For manual UI tests run 'load',
-- 'collect', 'sell' then 'shop' in order and click Blade in the workshop.
-- 'snapshot' compares the rendered pencil with the server. 'reset' verifies
-- a fresh state after the tester clicks Restart on the completion screen.
-- Optional 'desktop' uses Studio VirtualInput for W, an idle press, and a
-- left-button drag from the fresh spawn. Keep the viewport focused.
-- The test positions the character and supplies aiming and gesture samples
-- directly. It does NOT test actual hardware input or human traversal time.
local step = "local"
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
assert(Run:IsStudio() and Run:IsClient(), "Use a local Studio client in Play")
local player = Players.LocalPlayer
local char = assert(player.Character, "Wait for character")
local head = assert(char:FindFirstChild("Head"))
local core = game:GetService("ReplicatedStorage").Pencil
local B = require(core.Balance)
local W = require(core.Work)
local G = require(core.Surface)
local cam = workspace.CurrentCamera
local V = Vector3.new
local log, samples = {}, {}
local function note(...)
	local parts = {}
	for _, v in ipairs({...}) do table.insert(parts, tostring(v)) end
	table.insert(log, table.concat(parts, " "))
end
local state, piles, code, number, fx, grid
local serial = 0
local replies = core.Reply.OnClientEvent:Connect(function(s,p,c,n,f,patch)
	if c=="sync" or c=="spawn" then grid = G.new(B) end
	if patch then G.apply(grid,patch) end
	for i,sec in ipairs(grid.sections) do sec.pct=s.sections[i] end
	state,piles,code,number,fx = s,p,c,n,f
	serial += 1
end)
local render = Run.PreRender:Connect(function(dt)
	table.insert(samples,dt)
end)
local function profile(label)
	if #samples < 2 then return end
	table.sort(samples)
	local elapsed = 0
	for _, dt in samples do elapsed += dt end
	note(string.format("%s: n=%d, %.2fs, %.1f FPS, p95 %.1f ms, worst %.1f ms", label,
		#samples, elapsed, #samples/elapsed, 1000*samples[math.ceil(#samples*.95)], 1000*samples[#samples]))
	table.clear(samples)
end
local function summary()
	if state then
		note("t", state.elapsed, "strokes", state.strokes, "removed", state.removed, "piles", #piles,
			"loose", state.loose, "bag", state.used, "sold", state.sold, "gold", state.gold,
			"coins", state.coins, "blade", state.levels.Blade, "done",state.done,
			"progress",string.format("%.3f%%",state.progress*100),"sections",state.finished,"of",B.count)
	end
end
local function checkLedger()
	local held, ground = 0, 0
	for key, n in pairs(state.inventory) do
		assert(B.prices[key] and n>=0 and n%1==0, "inventory unit")
		held += n
	end
	local known = {}
	for _, p in ipairs(piles) do
		assert(not known[p.id], "duplicate pile")
		known[p.id] = true
		for key, n in pairs(p.counts) do
			assert(B.prices[key] and n>=0 and n%1==0, "pile unit")
			ground += n
		end
	end
	assert(#piles<=W.maxPiles and state.loose==ground, "pile accounting")
	assert(state.used==held and held<=B.effect(state,"Bag"), "bag accounting")
	assert(state.collected==held+state.sold and state.removed==ground+held+state.sold, "material conservation")
	local sum,finished = 0,0
	assert(#state.sections==B.count, "missing sections")
	for _,q in ipairs(state.sections) do
		assert(q>=0 and (q<80 or q==100), "uncollapsed section past 80%")
		if q==100 then finished += 1 end
		sum += q
	end
	assert(finished==state.finished and state.done==(finished==B.count), "completion before all sections")
	assert(math.abs(state.progress-sum/(100*B.count))<1e-5, "wrong aggregate progress")
	for _,node in ipairs(grid.nodes) do
		assert(node.r>=node.floor-1e-5 and node.r<=node.rest+1e-5,"radius out of bounds")
	end
end
local function request(...)
	local start = serial
	core.Action:FireServer(...)
	local deadline = os.clock()+3
	repeat task.wait() until serial>start or os.clock()>deadline
	assert(serial>start,"No reply for "..tostring((...)))
	checkLedger()
	return code
end
local function expect(want,...)
	local got = request(...)
	assert(want==got, "expected "..tostring(want)..", got "..tostring(got))
end
local function aim(point)
	local pos = head.Position
	local ray = (point-pos).Unit
	cam.CFrame = CFrame.lookAt(pos,point)
	return pos,ray
end
local function move(pos,point)
	char:PivotTo(CFrame.lookAt(pos,V(point.X,pos.Y,point.Z)))
	task.wait(.35)
	aim(point)
	task.wait(.12)
end
local function checkGeometry()
	local pencil = assert(workspace:FindFirstChild("Sharpen • 01"),"missing pencil")
	local surface = assert(pencil:FindFirstChild("Cut surface"),"missing tip")
	local facing = surface:GetPivot().Position.X
	assert((surface:GetPivot().Position-V(0,5.2,0)).Magnitude<.005,"tip or axis moved")
	local mesh = assert(surface.MeshContent.Object,"expected live editable surface")
	-- IDs returned by GetVertices are neither contiguous nor ordered. Compare
	-- positions in the same centered coordinate system used by Mesh.build.
	local offset = surface.PivotOffset.Position
	local expected = {}
	local function add(pos)
		local x = math.round(pos.X*1000)
		if not expected[x] then expected[x] = {} end
		table.insert(expected[x],pos)
	end
	add(offset) -- cap at x=0
	for _,node in ipairs(grid.nodes) do add(node.pos+offset) end
	local ids = mesh:GetVertices()
	local edge = -math.huge
	assert(#ids==#grid.nodes+1,"missing mesh vertices")
	for _,id in ipairs(ids) do
		local pos = mesh:GetPosition(id)
		local x = math.round(pos.X*1000)
		local bucket = assert(expected[x],"unexpected x coordinate")
		local match
		-- Restoring radius from a unit vector can round the last digit.
		for i,point in ipairs(bucket) do
			if (point-pos).Magnitude<1e-4 then match=i break end
		end
		assert(match,"surface differs from server at "..tostring(pos-offset))
		table.remove(bucket,match)
		if #bucket==0 then expected[x]=nil end
		edge=math.max(edge,(surface.CFrame*pos).X)
	end
	assert(next(expected)==nil,"missing server positions")
	assert(math.abs(edge-78.85)<.01,"far end moved")
	note(string.format("Rendered tip x=%.4f, body end x=%.2f, %d vertices verified",facing,edge,#ids))
end
local function radii()
	local result = {}
	for id,node in ipairs(grid.nodes) do result[id] = node.r end
	return result
end
local function unchanged(before,original)
	task.wait(.28)
	expect("sync","sync")
	assert(state.strokes==before.strokes and state.removed==before.removed and state.progress==before.progress,
		"invalid request changed the ledger")
	for id,r in ipairs(original) do
		assert(math.abs(grid.nodes[id].r-r)<1e-5, "invalid request changed surface")
	end
end
local function reject(p,d)
	local before,original = state,radii()
	local drag = Vector2.new(B.effect(state,"Speed")+2,0)
	core.Action:FireServer("begin",p,d,state.strokes)
	task.wait(.65)
	expect("sync","sync")
	assert(state.removed==before.removed,"passive holding")
	core.Action:FireServer("cut",p,d,state.strokes,Vector2.zero)
	local up = V(0,1,0)
	core.Action:FireServer("begin",p,up,state.strokes)
	task.wait(.12)
	core.Action:FireServer("cut",p,up,state.strokes,drag)
	core.Action:FireServer("begin",p,d,state.strokes-1)
	task.wait(.12)
	core.Action:FireServer("cut",p,d,state.strokes-1,drag)
	core.Action:FireServer("begin",p,d,state.strokes)
	core.Action:FireServer("cut",p,d,state.strokes,drag)
	-- A burst of unpaired cuts may use up the rate limit. Wait before sync.
	for _=1,28 do core.Action:FireServer("cut",p,d,state.strokes,drag) end
	unchanged(before,original)
	note("PASS hold, zero movement, upward aim, stale sequence, instant stroke, cut spam")
end
local lastCut = os.clock()
local function sweep(o,d)
	local before = state
	local hit = assert(G.hit(grid,o,d), "off pencil")
	assert(hit.kind=="cut" and W.target(o,d,grid,piles,state).kind=="cut","not an available cut")
	local sign = if before.strokes%2==0 then 1 else -1
	-- Locked first-person camera. The gesture is mouse delta, not a new aim ray.
	cam.CFrame = CFrame.lookAt(o,o+d)
	core.Action:FireServer("begin",o,d,before.strokes)
	task.wait(math.max(.12,lastCut+B.cooldown(before)-os.clock()))
	lastCut = os.clock()
	local action = request("cut",o,d,before.strokes,Vector2.new(sign*(B.effect(before,"Speed")+2),0))
	assert(action=="cut" or action=="gold","unexpected "..tostring(action))
	assert(number>0 and number<=B.effect(before,"Blade")*B.effect(before,"Width"), "wrong yield")
	assert(state.strokes==before.strokes+1 and state.removed==before.removed+number,"wrong stroke ledger")
	assert(state.sections[hit.section]>before.sections[hit.section],"no local progress")
	local total = 0
	for key,n in pairs(fx.counts) do
		total += n
		if key=="Graphite" and n>0 then assert(hit.material=="Graphite","graphite outside black lead") end
	end
	assert(total==number and fx.counts[hit.material]+fx.counts.Gold==number, "shavings do not match contact")
	if hit.material=="Graphite" then assert(fx.counts.Graphite==number,"mixed black shavings") end
	return hit
end
local function sectionCenter(i)
	return B.sectionStart+B.sectionSize*(i-.5)
end
local function work(i,side)
	local x = sectionCenter(i)
	move(V(x,3.3,side*(if i==1 then 6.5 else 8.5)),V(x,5.2,0))
end
local function localCuts()
	assert(state.strokes<=1 and not state.done,"fresh Play or one virtual stroke required")
	work(1,1)
	-- Aim along the radius of one front vertex. Keep the same ray even as the
	-- pit deepens. A small eye offset still has to pass the real head check.
	local center = sectionCenter(1)
	local best,score = nil,math.huge
	for id,node in ipairs(grid.nodes) do
		if node.section==1 and node.pos.Z>0 and node.rest>.7 then
			local distance = math.abs(node.pos.X-center)+math.abs(node.pos.Y)*4
			if distance<score then best,score = id,distance end
		end
	end
	local node = assert(grid.nodes[best],"no front vertex")
	local d = -V(0,node.pos.Y,node.pos.Z).Unit
	local o = V(node.pos.X,5.2,0)-d*head.Position.Z
	-- The polygonal guard is circumscribed, so a vertex can be a few
	-- thousandths beyond .7 while every chord still protects the core.
	assert((o-head.Position).Magnitude<3 and node.floor>=.7 and node.floor<.705,"bad core probe")
	local function probe() return assert(G.hit(grid,o,d),"lost core ray") end
	assert(probe().kind=="cut","front face unavailable")
	reject(o,d)
	profile("Before valid work")
	local original,before = radii(),state
	local initial = probe()
	sweep(o,d)
	assert(grid.nodes[initial.id].r<original[initial.id],"contact did not deepen")
	local untouched = 0
	for id,v in ipairs(grid.nodes) do
		if v.section~=1 or v.pos.Z<0 then
			assert(original[id]==v.r,"remote surface moved")
			untouched += 1
		end
	end
	assert(untouched>0, "missing opposite side")
	for i=2,B.count do assert(state.sections[i]==before.sections[i],"another section progressed") end
	note("PASS isolated contact",initial.id,"unchanged remote vertices",untouched,"section 1",state.sections[1])
	for _=1,100 do
		if probe().kind~="cut" then break end
		sweep(o,d)
	end
	local limit = probe()
	assert(limit.kind=="limit" and math.abs(grid.nodes[limit.id].r-node.floor)<1e-5,"failed to reach protected core")
	local atFloor,protected = state,radii()
	task.wait(B.cooldown(state))
	core.Action:FireServer("begin",o,d,state.strokes)
	task.wait(.12)
	core.Action:FireServer("cut",o,d,state.strokes,Vector2.new(B.effect(state,"Speed")+2,0))
	unchanged(atFloor,protected)
	note("PASS depth limit at",grid.nodes[limit.id].r,"strokes",state.strokes,"no extra yield")
	-- Select the nearest remaining lip along the same face, outside the floor.
	for i=1,28 do
		for _,sign in ipairs({1,-1}) do
			local edge = V(o.X+sign*i*.1,o.Y,o.Z)
			if (edge-head.Position).Magnitude>=2.8 then continue end
			local hit = G.hit(grid,edge,d)
			if hit and hit.kind=="cut" and hit.section==1 and hit.id~=limit.id then
				sweep(edge,d)
				assert(grid.nodes[hit.id].r<protected[hit.id],"edge did not deepen")
				assert(grid.nodes[limit.id].r==protected[limit.id],"widening cut the core")
				note("PASS widened pit at",hit.id,"section 1",state.sections[1])
				profile("Local cuts")
				checkGeometry()
				summary()
				return
			end
		end
	end
	error("could not target pit edge")
end
local function loadBag()
	assert(B.count>1,"use the full stage for the shop cycle")
	-- The first sale must pay for Blade even without a random gold bonus.
	-- Gather graphite from several pits before filling with cedar.
	work(1,1)
	local graphite = 0
	for _,x in ipairs({4.6,5.8,3.38}) do
		for _,dy in ipairs({0,.35,-.35,.55,-.55,.9,-.9}) do
			local pos,dir = V(x,5.2+dy,head.Position.Z),V(0,0,-1)
			assert((pos-head.Position).Magnitude<3,"probe out of reach")
			while graphite<80 and W.target(pos,dir,grid,piles,state).kind=="cut" do
				sweep(pos,dir)
				graphite += fx.counts.Graphite
			end
			if graphite>=80 then break end
		end
		if graphite>=80 then break end
	end
	assert(graphite>=80,"not enough graphite for deterministic upgrade")
	work(2,1)
	local cap = B.effect(state,"Bag")
	local x = sectionCenter(2)
	local index = 0
	while state.loose<=cap and not state.done do
		-- Alternate across multiple independent tracks to avoid a spent spot.
		local indexBefore = index
		local hit
		repeat
			local at = V(x+(index%5-2),5.2+(math.floor(index/5)%5-2)*1.25,0)
			local pos,dir = aim(at)
			hit = G.hit(grid,pos,dir)
			index += 1
			if hit and hit.kind=="cut" and W.target(pos,dir,grid,piles,state).kind=="cut" then
				sweep(pos,dir)
				break
			end
			assert(index-indexBefore<25,"no fresh cuts for collection test")
		until false
	end
	profile("Repeated strokes")
	checkGeometry()
	assert(state.used==0 and state.loose>cap,"expected uncollected overflow")
	note("PASS stroke yields, material types, no automatic collection")
	summary()
	task.wait(1.5)
	profile("Accumulated shavings")
end
local function use(kind,point,id,want)
	local pos, dir = aim(point)
	local target = W.target(pos,dir,grid,piles,state)
	assert(target.kind==kind and target.id==id, "expected "..kind..", aimed at "..target.kind)
	expect(want,"use",pos,dir,kind,id)
end
local function collect()
	local limit = B.effect(state,"Bag")
	assert(state.loose+state.used>limit,"need overflow to check full bag")
	local last
	while state.used<limit do
		local pile = assert(piles[1],"missing pile")
		if pile.id~=last then
			move(pile.pos+V(0,3,5*math.sign(pile.pos.Z)),pile.pos)
			last = pile.id
		end
		local before = state.used
		use("pile",pile.pos,pile.id,"collected")
		assert(number>0 and number<=B.effect(state,"Scoop") and state.used==before+number, "scoop")
		task.wait(.25)
	end
	local pile = assert(piles[1])
	if pile.id~=last then move(pile.pos+V(0,3,5*math.sign(pile.pos.Z)),pile.pos) end
	local loose = state.loose
	use("pile",pile.pos,pile.id,"full")
	assert(state.used==limit and state.loose==loose, "overflow disappeared")
	note("PASS manual collection, full bag refusal, overflow preserved")
	summary()
end
local function station(kind)
	local point = W.cart(state)*W[kind]
	move(point+V(7,0,1),point)
	return point
end
local function sell()
	local point = station("sell")
	local old = state
	assert(old.used>0,"empty bag before sale")
	local amount = 0
	for k,n in pairs(state.inventory) do
		amount += B.prices[k]*n
		note(k,n,"x",B.prices[k])
	end
	use("sell",point,0,"sold")
	assert(state.used==0 and state.coins==old.coins+amount and number==amount,"sale price")
	task.wait(.25)
	use("sell",point,0,"empty")
	assert(state.coins==old.coins+amount,"duplicate payment")
	note("PASS sale",amount,"and repeated sale")
	summary()
end
local function shop()
	local point = station("shop")
	use("shop",point,0,"shop")
	task.wait(.4)
	assert(player.PlayerGui.PencilWorkshop.SafeArea:FindFirstChild("Overlay"), "shop UI did not open")
	note("PASS workshop reached")
end
local function buy()
	local old = state
	local cost = B.upgrades.Blade.costs[1]
	assert(old.levels.Blade==0 and old.coins>=cost,"cannot afford first upgrade")
	expect("bought","buy","Blade",0)
	assert(state.coins==old.coins-cost and state.levels.Blade==1,"wrong purchase price")
	task.wait(.35)
	expect("invalid","buy","Blade",0)
	assert(state.coins==old.coins-cost and state.levels.Blade==1,"duplicate purchase")
	task.wait(.35)
	if state.coins<B.upgrades.Blade.costs[2] then
		expect("poor","buy","Blade",1)
		assert(state.coins==old.coins-cost and state.levels.Blade==1,"insufficient funds")
		note("PASS insufficient funds")
	end
	note("PASS first upgrade",cost,"and stale purchase")
	summary()
end
local function after()
	assert(state.levels.Blade==1, "purchase Blade before continuing")
	local old = state.removed
	-- Use fresh cedar on the reverse side. Thin lacquer can yield a partial stroke.
	work(2,-1)
	sweep(V(11,5.2,head.Position.Z),V(0,0,1))
	checkGeometry()
	local base = B.upgrades.Blade.effects[1]*B.upgrades.Width.effects[1]
	assert(state.removed-old>base,"Blade had no effect")
	note("PASS improved stroke",base,"->",state.removed-old)
	summary()
end
local function desktop()
	assert(state.strokes==0 and state.used==0,"start a new session")
	local vi = game:GetService("UserInputService"):CreateVirtualInput()
	local before = head.Position
	vi:SendKey(true,Enum.KeyCode.W)
	task.wait(.25)
	vi:SendKey(false,Enum.KeyCode.W)
	task.wait(.25)
	local walked = (head.Position-before).Magnitude
	assert(walked>.5 and player.CameraMode==Enum.CameraMode.LockFirstPerson,"movement or camera")
	-- A background Studio window can rotate when it gains focus. Re-aim
	-- from the walked position before sending actual mouse events.
	aim(V(sectionCenter(1),5.2,0))
	task.wait(.15)
	local pose = cam.CFrame
	assert(W.target(pose.Position,pose.LookVector,grid,piles,state).kind=="cut","camera missed pencil")
	local button = Enum.UserInputType.MouseButton1
	local function drag(steps)
		vi:SendMouseButton(cam.ViewportSize/2,button,true)
		local ok,why = pcall(function()
			task.wait(.25)
			for _=1,steps do
				vi:SendMouseDelta(Vector2.new(10,0))
				task.wait(.035)
			end
			task.wait(.3)
		end)
		vi:SendMouseButton(cam.ViewportSize/2,button,false)
		task.wait(.25)
		assert(ok,why)
		expect("sync","sync")
	end
	drag(0)
	assert(state.removed==0,"passive holding")
	drag(12)
	assert(state.strokes==1 and state.removed>0 and state.progress>0,"mouse swipe")
	local drift = (pose.LookVector-cam.CFrame.LookVector).Magnitude
	assert(drift<.003 and cam.CameraType==Enum.CameraType.Custom,"unstable camera")
	note("PASS VirtualInput, walked",walked,"studs, idle press 0, drag",state.removed,"drift",drift)
	checkGeometry()
end
local function run()
	note("Client",cam.ViewportSize,player.CameraMode,cam.CameraType)
	expect("sync","sync")
	summary()
	if step=="local" then localCuts() end
	if step=="loop" or step=="load" then
		assert(state.strokes<=1 and state.coins==0, "fresh Play or one manual stroke required")
		checkGeometry()
		loadBag()
	end
	if step=="loop" or step=="collect" then collect() end
	if step=="loop" or step=="sell" then sell() end
	if step=="loop" or step=="shop" then shop() end
	if step=="loop" or step=="buy" then buy() end
	if step=="after" then after() end
	if step=="desktop" then desktop() end
	if step=="snapshot" then checkGeometry() end
	if step=="carts" then
		local count=0
		for i=1,B.count do
			for _,side in ipairs({1,-1}) do
				local probe={active=i,side=side}
				for _,kind in ipairs({"sell","shop"}) do
					local point=W.cart(probe)*W[kind]
					local origin=point+(if side<0 then V(0,1.8,4.5) else V(7,1.8,1))
					local ray=(point-origin).Unit
					assert(W.target(origin,ray,grid,{},probe).kind==kind,"unreachable cart "..kind.." "..i)
					count+=1
				end
			end
		end
		note("PASS cart approach rays",count)
	end
	if step=="graphite" then
		local total=0
		for _,pile in ipairs(piles) do
			if pile.counts.Graphite>0 then
				assert(pile.counts.Wood+pile.counts.Paint+pile.counts.Gold==0)
				local m=assert(workspace.Shavings:FindFirstChild("Pile "..pile.id))
				for _,p in ipairs(m:GetChildren()) do
					assert(p.Name=="Graphite" and p.Color==Color3.new() and p.Material==Enum.Material.Neon)
					total+=1
				end
			end
		end
		assert(total>0,"cut graphite first")
		note("PASS black graphite pieces on desk",total)
	end
	if step=="reset" then
		assert(not state.done and state.strokes==0 and state.removed==0 and state.progress==0, "progress not reset")
		for _,node in ipairs(grid.nodes) do assert(node.r==node.rest,"dent survived restart") end
		assert(state.coins==B.startingCoins and state.earned==0 and state.gold==0, "coins not reset")
		assert(state.sold==0 and state.collected==0 and state.used==0 and #piles==0, "inventory not reset")
		for key,level in pairs(B.startingLevels) do assert(state.levels[key]==level,"upgrade not reset") end
		assert(not player.PlayerGui.PencilWorkshop.SafeArea:FindFirstChild("Overlay"), "shop or results left open")
		assert((char.HumanoidRootPart.Position-W.spawnPoint(state)).Magnitude<3, "restart position")
		checkGeometry()
		note("PASS reset, spawn and clean HUD")
	end
end
local ok,why = pcall(run)
render:Disconnect()
replies:Disconnect()
if not ok then
	note("FAIL",why,"reply",code or "-")
	summary()
end
return table.concat(log,"\n")
