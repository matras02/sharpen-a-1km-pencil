-- Integration endurance test. Execute in Client Command Bar / Studio MCP Client
-- while playing a local copy. Give it up to 900 seconds. Not bundled with game.
-- Tests the real server at real cooldowns with synthetic player aim and movement.
-- Never changes balances, level limits, clocks, inventory, or server variables.
-- May be resumed by re-running from the current state if the playtest is paused.
local Run = game:GetService("RunService")
assert(Run:IsStudio() and Run:IsClient(),"Requires Studio Play, Client")
local player = game:GetService("Players").LocalPlayer
local core = game:GetService("ReplicatedStorage").Pencil
local B, W = require(core.Balance), require(core.Work)
local camera = workspace.CurrentCamera
local V = Vector3.new
local route = {"Width","Blade","Speed","Bag","Scoop","Width","Blade","Speed",
	"Bag","Scoop","Width","Blade","Speed","Bag","Scoop"}
local frames = {}
local deltas = Run.PreRender:Connect(function(dt)
	table.insert(frames,dt)
end)
local s,piles,code,n,serial = nil,nil,nil,nil,0
local listener = core.Reply.OnClientEvent:Connect(function(state,list,action,amount)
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
	assert(s.removed<=B.total and s.done==(s.removed==B.total),"incorrect completion state")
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
local function tip()
	return W.tip(s,B)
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
	local point = W[kind]+V(tip(),0,0)
	move(point+V(7,0,1),point)
	local o,d = aim(point)
	assert(W.target(o,d,tip(),piles).kind==kind,"bad station position")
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
		if (player.Character.Head.Position-point).Magnitude>8 then move(point+V(0,3,5),point) end
		local o,d = aim(point)
		local goal = W.target(o,d,tip(),piles)
		if goal.kind~="pile" or goal.id~=p.id then
			move(point+V(0,3,5),point)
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
local previous = -1
local function stroke()
	local x = tip()+8
	local spot = V(x,3.3,11.3)
	if (player.Character.HumanoidRootPart.Position-spot).Magnitude>2.3 then
		move(spot,V(x,5.2,0))
	end
	local sign = s.strokes%2==0 and 1 or -1
	local o,d = aim(V(x-.75*sign,5.2,0))
	assert(W.valid(o,d,tip()),"not on tip")
	local old = s
	core.Action:FireServer("begin",o,d,old.strokes)
	local duration = math.max(.10,previous+B.cooldown(old)-os.clock())
	task.wait(duration)
	o,d = aim(V(x+.75*sign,5.2,0))
	previous = os.clock()
	local result = send("cut",o,d,old.strokes,Vector2.new(sign*(B.effect(old,"Speed")+2),0))
	if result=="timeout" then
		missed += 1
		expect("sync","sync")
		assert(missed<16,"repeatedly missed")
		if old.strokes==s.strokes then return end
	else
		assert(result=="cut" or result=="gold","unexpected "..tostring(result))
	end
	local quantity = math.min(B.total-old.removed,B.effect(old,"Blade")*B.effect(old,"Width"))
	assert(s.removed==old.removed+quantity and s.strokes==old.strokes+1,"wrong stroke size")
end
local function run()
	expect("sync","sync")
	note("start",s.removed,"of",B.total,"cooldown",B.cooldown(s))
	local bucket = math.floor(10*s.removed/B.total)
	while not s.done do
		-- Once all upgrades are owned, intentionally leave uncollected piles.
		if s.loose+s.used>=B.effect(s,"Bag") and (s.levels.Scoop<3 or s.levels.Bag<3) then deposit() end
		stroke()
		local progress = math.floor(10*s.removed/B.total)
		if progress>bucket then
			bucket = progress
			note((progress*10).."%","strokes",s.strokes,"piles",#piles,"loose",s.loose)
			measure()
		end
	end
	local final = s
	core.Action:FireServer("begin",player.Character.Head.Position,camera.CFrame.LookVector,s.strokes)
	task.wait(.25)
	core.Action:FireServer("cut",player.Character.Head.Position,camera.CFrame.LookVector,s.strokes,Vector2.new(B.effect(s,"Speed"),0))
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
