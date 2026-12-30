-- QA only. Run in Studio Play, Client command bar or Studio MCP Client.
-- Omitted from the place. No server state writes, economy overrides or time scaling.
-- Set 'step' per invocation. 'loop' needs a new session and leaves the shop open.
-- Close it with X before running 'after'. For manual UI tests run 'load',
-- 'collect', 'sell' then 'shop' in order and click Blade in the workshop.
-- 'snapshot' compares the rendered pencil with the server. 'reset' verifies
-- a fresh state after the tester clicks Restart on the completion screen.
-- Optional 'desktop' uses Studio VirtualInput for W, an idle press, and a
-- left-button drag from the fresh spawn. Next run 'load' or 'loop'.
-- The test positions the character and supplies aiming and gesture samples
-- directly. It does NOT test actual hardware input or human traversal time.
local step = "loop"
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
assert(Run:IsStudio() and Run:IsClient(), "Use a local Studio client in Play")
local player = Players.LocalPlayer
local char = assert(player.Character, "Wait for character")
local head = assert(char:FindFirstChild("Head"))
local core = game:GetService("ReplicatedStorage").Pencil
local B = require(core.Balance)
local W = require(core.Work)
local cam = workspace.CurrentCamera
local V = Vector3.new
local log, samples = {}, {}
local function note(...)
	local parts = {}
	for _, v in ipairs({...}) do table.insert(parts, tostring(v)) end
	table.insert(log, table.concat(parts, " "))
end
local state, piles, code, number, fx
local serial = 0
local replies = core.Reply.OnClientEvent:Connect(function(s,p,c,n,f)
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
			"coins", state.coins, "blade", state.levels.Blade, "done",state.done)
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
local function tip()
	return W.tip(state,B)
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
local function work()
	local x = tip()+8
	move(V(x,3.3,11.3),V(x,5.2,0))
end
local function toolAim(offset)
	local point = V(tip()+8+offset,5.2,0)
	local pos, ray = aim(point)
	assert(W.target(pos,ray,tip(),piles).kind=="cut","unsuitable working position")
	return pos,ray
end
local function checkGeometry()
	local pencil = assert(workspace:FindFirstChild("Sharpen • 01"),"missing pencil")
	local surface = assert(pencil:FindFirstChild("Cut surface"),"missing tip")
	local facing = surface:GetPivot().Position.X
	assert(math.abs(facing-tip())<.005,"client tip mismatch "..facing.." vs "..tip())
	local body = assert(pencil:FindFirstChild("Yellow lacquer • HB"),"missing body")
	local edge = body.Position.X+body.Size.X*.5
	assert(math.abs(edge-78.85)<.01,"far end moved")
	note(string.format("Rendered tip x=%.4f, body end x=%.2f",facing,edge))
end
local function reject()
	local before = state
	local p,d = toolAim(0)
	core.Action:FireServer("begin",p,d,state.strokes)
	task.wait(.65)
	expect("sync","sync")
	assert(state.removed==before.removed,"passive holding")
	core.Action:FireServer("cut",p,d,state.strokes,Vector2.zero)
	local upward = V(0,1,0)
	core.Action:FireServer("begin",p,upward,state.strokes)
	task.wait(.14)
	core.Action:FireServer("cut",p,upward,state.strokes,Vector2.new(B.effect(state,"Speed"),0))
	expect("sync","sync")
	assert(state.removed==before.removed and state.strokes==before.strokes, "invalid movement accepted")
	note("PASS hold, zero movement, upward aim")
end
local function sweep()
	local old = state
	local sign = old.strokes%2==0 and 1 or -1
	local p,d = toolAim(-sign*.75)
	core.Action:FireServer("begin",p,d,old.strokes)
	task.wait(.12)
	p,d = toolAim(sign*.75)
	local drag = Vector2.new(sign*(B.effect(old,"Speed")+2),0)
	local action = request("cut",p,d,old.strokes,drag)
	assert(action=="cut" or action=="gold","unexpected "..tostring(action))
	local units = math.min(B.total-old.removed,B.effect(old,"Blade")*B.effect(old,"Width"))
	assert(number==units and state.strokes==old.strokes+1 and state.removed==old.removed+units, "wrong yield")
	local expected = {Wood=0,Paint=0,Graphite=0,Gold=0}
	for i=1,units do
		local key = if action=="gold" and i==1 then "Gold" else B.material(old.removed+i)
		expected[key] += 1
	end
	for key,n in pairs(expected) do assert(fx.counts[key]==n,"wrong material "..key) end
	if old.strokes<=1 then
		task.wait(B.cooldown(old)+.03)
		core.Action:FireServer("cut",p,d,old.strokes,drag)
		expect("sync","sync")
		assert(state.strokes==old.strokes+1, "duplicate stroke")
		note("PASS stale stroke ignored")
	else
		task.wait(math.max(.1,B.cooldown(old)-.09))
	end
end
local function loadBag()
	work()
	reject()
	profile("Before valid work")
	local cap = B.effect(state,"Bag")
	while state.loose<=cap and not state.done do sweep() end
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
	local target = W.target(pos,dir,tip(),piles)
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
			move(pile.pos+V(0,3,5),pile.pos)
			last = pile.id
		end
		local before = state.used
		use("pile",pile.pos,pile.id,"collected")
		assert(number>0 and number<=B.effect(state,"Scoop") and state.used==before+number, "scoop")
		task.wait(.25)
	end
	local pile = assert(piles[1])
	if pile.id~=last then move(pile.pos+V(0,3,5),pile.pos) end
	local loose = state.loose
	use("pile",pile.pos,pile.id,"full")
	assert(state.used==limit and state.loose==loose, "overflow disappeared")
	note("PASS manual collection, full bag refusal, overflow preserved")
	summary()
end
local function station(kind)
	local point = W[kind]+V(tip(),0,0)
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
	work()
	local old = state.removed
	sweep()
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
	local pose = cam.CFrame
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
	assert(state.strokes==1 and state.removed==B.effect(state,"Blade")*B.effect(state,"Width"),"mouse swipe")
	local drift = (pose.LookVector-cam.CFrame.LookVector).Magnitude
	assert(drift<.003 and cam.CameraType==Enum.CameraType.Custom,"unstable camera")
	note("PASS VirtualInput, walked",walked,"studs, idle press 0, drag",state.removed,"drift",drift)
	checkGeometry()
end
local function run()
	note("Client",cam.ViewportSize,player.CameraMode,cam.CameraType)
	expect("sync","sync")
	summary()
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
	if step=="reset" then
		assert(not state.done and state.strokes==0 and state.removed==0, "progress not reset")
		assert(state.coins==B.startingCoins and state.earned==0 and state.gold==0, "coins not reset")
		assert(state.sold==0 and state.collected==0 and state.used==0 and #piles==0, "inventory not reset")
		for key,level in pairs(B.startingLevels) do assert(state.levels[key]==level,"upgrade not reset") end
		assert(not player.PlayerGui.PencilWorkshop.SafeArea:FindFirstChild("Overlay"), "shop or results left open")
		assert((char.HumanoidRootPart.Position-W.spawn).Magnitude<3, "restart position")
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
