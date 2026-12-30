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
local step = script and script:GetAttribute("Step") or "local"
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
assert(Run:IsStudio() and Run:IsClient(), "Use a local Studio client in Play")
local player = Players.LocalPlayer
local char = player.Character or player.CharacterAdded:Wait()
local head = assert(char:WaitForChild("Head",30))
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
	if c=="reject" then code,number,serial=c,n,serial+1 return end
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
	local drag = {(d+V(.02,0,0)).Unit}
	core.Action:FireServer("begin",p,d,state.strokes)
	task.wait(.65)
	expect("sync","sync")
	assert(state.removed==before.removed,"passive holding")
	expect("reject","cut",p,d,state.strokes,{})
	assert(number=="travel","expected no motion, got "..tostring(number))
	local up = V(0,1,0)
	core.Action:FireServer("begin",p,up,state.strokes)
	task.wait(.12)
	expect("reject","cut",p,(up+V(.02,0,0)).Unit,state.strokes,{})
	core.Action:FireServer("begin",p+V(0,4,0),d,state.strokes)
	task.wait(.1)
	expect("reject","cut",p,d,state.strokes,drag)
	assert(number=="view","stale origin was not acknowledged")
	core.Action:FireServer("begin",p,d,state.strokes-1)
	task.wait(.12)
	expect("reject","cut",p,d,state.strokes-1,drag)
	core.Action:FireServer("begin",p,d,state.strokes)
	expect("reject","cut",p,d,state.strokes,drag)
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
	-- A short, genuine ray segment at the requested contact. Refresh the
	-- camera on the avatar before submitting. Never reuse a falling eye.
	cam.CFrame = CFrame.lookAt(o,o+d)
	local from=(d+V(.007*sign,0,0)).Unit
	core.Action:FireServer("begin",o,from,before.strokes)
	task.wait(math.max(.12,lastCut+B.cooldown(before)-os.clock()))
	lastCut = os.clock()
	local action = request("cut",head.Position,d,before.strokes,{},before.strokes+1)
	assert(action=="cut" or action=="gold","unexpected "..tostring(action).." "..tostring(number))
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
-- Test helpers only move a test avatar/camera. Cuts go through begin/cut on the
-- release server with its actual ray checks and cooldowns. No radii are assigned.
local axis=V(0,5.2,0)
local function pointRay(n)
	local pos=n.pos+axis
	local radial=V(0,n.dir.Y,n.dir.Z)
	local root=char.HumanoidRootPart
	local wanted=V(n.base.X,5.05,math.sign(n.dir.Z)*math.max(6.7,math.abs(n.base.Z)+3.1))
	local delta=wanted-head.Position
	if delta.Magnitude>.85 then
		char:PivotTo(char:GetPivot()+delta)
		-- Long relocations need a physics replication round trip in Studio.
		task.wait(if delta.Magnitude>6 then 1.15 else .42)
	end
	local o=head.Position
	local d=(pos-o).Unit
	local h=W.target(o,d,grid,piles,state)
	if h.id==n.id and h.section==n.section then return o,d,h end
	-- A ray along the normal is more stable inside the hollow. Keep its origin
	-- within the same camera/head tolerance as interactive first-person input.
	local ro=n.base+axis+radial*2.35
	if (ro-head.Position).Magnitude<2.8 then
		d=-radial
		h=W.target(ro,d,grid,piles,state)
		if h.id==n.id and h.section==n.section then return ro,d,h end
	end
	return nil,nil,h
end
local function chooseNode(section,x,tip)
	local winner,score=nil,math.huge
	for _,id in ipairs(grid.sections[section].ids) do
		local n=grid.nodes[id]
		if n.tip==tip and n.rest>n.floor+.002 and n.dir.Z>.99 then
			local s=math.abs(n.base.X-x)+4*math.abs(n.dir.Y)
			if s<score then score,winner=s,n end
		end
	end
	return assert(winner,"no fitting probe node in section")
end
local function waitCapture(tag,n)
	if step~="showcase" then return end
	local p=n.pos+axis
	local camera=workspace.CurrentCamera
	-- Identical camera position and lens for all three images.
	local from=n.base+axis+V(3.2,3.8,9.1)
	camera.CameraType=Enum.CameraType.Scriptable
	camera.CFrame=CFrame.lookAt(from,n.base+axis-V(0,0,(n.rest-n.floor)*.44))
	player:SetAttribute("BasinQAStage",tag)
	print("[BASIN QA] CAPTURE",tag,"center depth",n.rest-n.r,"strokes",state.strokes)
	local untilTime=os.clock()+50
	repeat task.wait(.25) until player:GetAttribute("BasinQAAdvance")==tag or os.clock()>untilTime
	camera.CameraType=Enum.CameraType.Custom
end
local function localCuts()
	assert(B.count>=5,"use the release 50 m place")
	assert(state.strokes<=3 and not state.done,"fresh Play required")
	local sec=grid.sections[5]
	local n=chooseNode(5,(sec.x0+sec.x1)*.5,false)
	assert(n.floor>=B.coreRadius-1e-4 and n.floor<=B.coreRadius*1.005,"wrong side core stop")
	local o,d,h=pointRay(n); assert(o and h.kind=="cut","bad side probe")
	reject(o,d)
	n=grid.nodes[n.id] -- sync rebuilds the replica; never keep pre-sync node references
	local orig=radii()
	sweep(o,d)
	assert(n.r<orig[n.id],"center not deepened")
	local unchangedRemote=0
	for id,v in ipairs(grid.nodes) do
		if math.abs(v.base.X-n.base.X)>4 or v.dir.Z<0 then
			assert(v.r==orig[id],"remote surface changed")
			unchangedRemote+=1
		end
	end
	assert(unchangedRemote>0)
	waitCapture("start",n)
	for _=1,100 do
		o,d,h=pointRay(n);assert(o,"lost center ray")
		if h.kind~="cut" then break end
		sweep(o,d)
	end
	assert(h.kind=="widen" and h.edgeId and h.edgePoint,"center never asks for an edge")
	assert(n.r>n.floor+.02,"one spot reached the core without widening")
	cam.CameraType=Enum.CameraType.Scriptable
	cam.CFrame=CFrame.lookAt(o,o+d)
	task.wait(.25)
	local hint=false
	for _,el in ipairs(player.PlayerGui.PencilWorkshop:GetDescendants()) do
		if el:IsA("TextLabel") and el.Visible and (string.find(el.Text,"Расшир") or string.find(el.Text:lower(),"widen")) then hint=true end
	end
	assert(hint,"no localized widen instruction on HUD")
	local marker=assert(workspace:FindFirstChild("Widen here",true),"world marker absent")
	assert(marker.Enabled and (marker.Parent.Position-h.edgePoint).Magnitude<.25,"rim marker did not highlight suggested vertex")
	cam.CameraType=Enum.CameraType.Custom
	local blocked=state
	local saved=radii()
	core.Action:FireServer("begin",o,d,blocked.strokes)
	task.wait(.14)
	core.Action:FireServer("cut",o,d,blocked.strokes,{(d+V(.007,0,0)).Unit})
	unchanged(blocked,saved)
	n=grid.nodes[n.id]
	note("PASS widen tells where to cut; blocked center pays nothing; no passive erosion")
	local midpoint=false
	local successful=0
	for _=1,if step=="regression" then 30 else 4000 do
		o,d,h=pointRay(n)
		assert(o,"center not visible")
		if h.kind=="limit" then break end
		local target=n
		local seen={}
		while h.kind=="widen" do
			assert(h.edgeId and not seen[h.edgeId],"circular/missing rim guidance")
			seen[h.edgeId]=true
			target=grid.nodes[h.edgeId]
			o,d,h=pointRay(target)
			assert(o,"highlighted rim cannot be reached")
		end
		assert(h.kind=="cut","widen pointed to unavailable material: "..tostring(h.kind))
		sweep(o,d)
		successful+=1
		if not midpoint and n.rest-n.r>=(n.rest-n.floor)*.50 then
			midpoint=true
			waitCapture("middle",n)
		end
	end
	if step=="regression" then
		note("PASS 30 accepted sweeps after first stop, explicit view rejection, no cut timeouts")
		checkGeometry()
		summary()
		return
	end
	o,d,h=pointRay(n)
	assert(o and h.kind=="limit" and h.material=="Graphite" and math.abs(n.r-n.floor)<.001 and midpoint,"did not reach side graphite by legal widening")
	local protected,ledger=radii(),state
	core.Action:FireServer("begin",o,d,state.strokes)
	task.wait(.13)
	core.Action:FireServer("cut",o,d,state.strokes,{(d+V(.007,0,0)).Unit})
	unchanged(ledger,protected)
	note("PASS side graphite exposed and protected; strokes after first block",successful,"depth",n.rest-n.r)
	waitCapture("limit",n)
	local tip=chooseNode(1,2.4,true)
	o,d,h=pointRay(tip)
	assert(o and h.kind=="cut" and h.material=="Graphite","cannot target exposed graphite at the tip")
	sweep(o,d)
	assert(fx.counts.Graphite==number and number>0,"not pure black tip shavings")
	note("PASS exposed tip pays graphite only")
	profile("Basin play probe")
	checkGeometry()
	summary()
end
local function loadBag()
	assert(B.count>=5,"use the full stage for the shop cycle")
	-- No side-graphite farming. Favor untouched colored lacquer (2 coins/unit)
	-- to buy the first upgrade on a single full bag even if zero gold drops.
	local cap=B.effect(state,"Bag")
	local beforeGold=state.gold
	local tip=chooseNode(1,2.4,true)
	local o,d,h=pointRay(tip)
	assert(o and h.kind=="cut" and h.material=="Graphite","cannot target tip")
	sweep(o,d)
	assert(fx.counts.Graphite==number and number>0)
	local tested=0
	for k=4,B.count do
		for _,id in ipairs(grid.sections[k].ids) do
			local n=grid.nodes[id]
			if n.lacquer and n.dir.Z>.12 and G.material(grid,n)=="Paint" then
				o,d,h=pointRay(n)
				if o and h.kind=="cut" and h.material=="Paint" then sweep(o,d);tested+=1 end
			end
			if state.loose>cap then break end
		end
		if state.loose>cap then break end
	end
	assert(tested>0 and state.used==0 and state.loose>cap,"expected uncollected overflow")
	assert(cap*math.min(B.prices.Graphite,B.prices.Paint)>=B.upgrades.Blade.costs[1],"paint won't fund first upgrade")
	note("PASS tip/paint yield for deterministic shop cycle; gold encountered",state.gold-beforeGold)
	profile("Repeated strokes");checkGeometry();summary()
	task.wait(1.5);profile("Accumulated shavings")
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
				local ok=pcall(function() vi:SendMouseDelta(Vector2.new(10,0)) end)
				if not ok then vi:SendMousePosition(cam.ViewportSize/2+Vector2.new(_*10,0)) end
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
	assert(state.strokes>=1 and state.removed>0 and state.progress>0,"mouse swipe")
	local drift = (pose.LookVector-cam.CFrame.LookVector).Magnitude
	assert(drift<.003 and cam.CameraType==Enum.CameraType.Custom,"unstable camera")
	note("PASS VirtualInput, walked",walked,"studs, idle press 0, drag",state.removed,"drift",drift)
	checkGeometry()
end
local function run()
	note("Client",cam.ViewportSize,player.CameraMode,cam.CameraType, "touch",game:GetService("UserInputService").TouchEnabled,"preferred",game:GetService("UserInputService").PreferredInput)
	expect("sync","sync")
	summary()
	if step=="local" or step=="showcase" or step=="regression" then localCuts() end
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
