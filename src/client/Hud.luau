-- Read-only view of the shared stock and personal tool. Movement and cutting
-- remain bound by the game controller, including all native walking controls.
local Input = game:GetService("UserInputService")
local Players = game:GetService("Players")
local px = UDim2.fromOffset
local ivory = Color3.fromHex("F8F5EA")
local pale = Color3.fromHex("E1DED5")
local amber = Color3.fromHex("F3C280")
local ink = Color3.fromHex("0E1112")
local regular = Font.new("rbxasset://fonts/families/Montserrat.json",Enum.FontWeight.Medium)
local strong = Font.new("rbxasset://fonts/families/Montserrat.json",Enum.FontWeight.SemiBold)
local left,center,right = Enum.TextXAlignment.Left,Enum.TextXAlignment.Center,Enum.TextXAlignment.Right

local function digits(value)
	local n = tostring(math.floor(value))
	local changed
	repeat n,changed = n:gsub("^(%d+)(%d%d%d)","%1 %2") until changed==0
	return n
end

local function frame(parent,name,x,y,w,h,button)
	local box = Instance.new(if button then "TextButton" else "Frame")
	box.Name = name
	box.Size = px(w,h)
	box.Position = px(x,y)
	box.BorderSizePixel = 0
	box.BackgroundColor3 = ink
	box.BackgroundTransparency = 1
	if button then box.Text="" box.AutoButtonColor=false end
	box.Parent = parent
	return box
end

local function caption(parent,text,x,y,w,h,size,align,color,bold)
	local t = Instance.new("TextLabel")
	t.Name = "Caption"
	t.BackgroundTransparency = 1
	t.Position = px(x,y)
	t.Size = px(w,h)
	t.AutoLocalize = false
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color or ivory
	t.TextXAlignment = align or center
	t.TextStrokeColor3 = ink
	t.TextStrokeTransparency = .68
	t.FontFace = if bold then strong else regular
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MinTextSize = 8
	sizeLimit.MaxTextSize = size
	sizeLimit.Parent = t
	t.Parent = parent
	return t
end

local function rule(parent,x,y,w,h,color,alpha)
	local line = frame(parent,"Rule",x,y,w,h)
	line.BackgroundColor3 = color
	line.BackgroundTransparency = alpha or 0
	return line
end

-- Fade the edge of the scene behind the lettering instead of covering it
-- with separate badges. The centre of the frame stays entirely clear.
local function shade(gui,top)
	local holder = frame(gui,if top then "Header" else "Footer",0,0,0,0)
	holder.AnchorPoint = Vector2.new(0,if top then 0 else 1)
	holder.Position = UDim2.fromScale(0,if top then 0 else 1)
	holder.BackgroundTransparency = 0
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = if top then 90 else -90
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0,.27),
		NumberSequenceKeypoint.new(.44,.55),
		NumberSequenceKeypoint.new(1,1),
	})
	gradient.Parent = holder
	return holder
end

local function bar(parent,x,y,w,h)
	rule(parent,x,y,w,h,ivory,.72)
	local fill = rule(parent,x,y,0,h,amber)
	fill.Name = "Progress"
	return function(ratio,color)
		fill.Visible = ratio>0
		fill.Size = px(math.clamp(ratio,0,1)*w,h)
		fill.BackgroundColor3 = color or amber
	end
end

return function(command)
	local hud = {}
	local gui = Instance.new("ScreenGui")
	gui.Name = "GiantHUD"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local header,footer = shade(gui,true),shade(gui,false)
	local scaled = {}
	local function mount(name,w,h,ax,ay)
		local group = frame(gui,name,0,0,w,h)
		group.AnchorPoint = Vector2.new(ax,ay)
		local scale = Instance.new("UIScale")
		scale.Parent = group
		table.insert(scaled,scale)
		return group
	end

	local meter = mount("Kilometre",296,55,.5,0)
	caption(meter,"ОСТАЛОСЬ",24,0,104,30,15,right,pale,true)
	local remaining = caption(meter,"1 000,0 м",142,0,139,30,24,left,ivory,true)
	local first = caption(meter,"0 м",0,32,55,20,14,left,pale)
	local last = caption(meter,"50 м",236,32,60,20,14,right,pale)
	local progress = bar(meter,58,40,175,3)
	for j=1,4 do rule(meter,58+35*j,39,1,5,ivory,.38) end

	local purse = mount("Wallet",210,26,1,0)
	local balance = caption(purse,"0",95,0,115,26,22,right,ivory,true)
	caption(purse,"МОНЕТЫ",0,0,80,26,14,right,pale)
	local shop = mount("Inventory",216,70,1,0)
	local buy = frame(shop,"Counters",0,0,216,70,true)
	buy.BackgroundTransparency=.22
	local level=caption(buy,"Сумка",10,2,196,26,17,right,pale,true)
	local bagBar=bar(buy,12,30,192,3)
	local verb=caption(buy,"ПРИЛАВКИ   ›",10,36,195,31,16,right,amber,true)
	local gain = caption(purse,"",81,0,48,26,14,right,amber,true)
	gain.Visible = false

	local touch = Input.TouchEnabled
	local guide = mount("Hint",310,50,0,1)
	local walk = caption(guide,"WASD    Ходьба       Shift    Бег",0,0,310,25,17,left,ivory,true)
	local look = caption(guide,"ПКМ    Осмотр       ЛКМ    Веди по карандашу",0,26,310,23,15,left,pale)
	local control = mount("Control",164,66,1,1)
	local sharpen = frame(control,"Sharpen",0,0,164,66)
	local face = frame(sharpen,"Face",0,0,164,66)
	face.BackgroundTransparency = .42
	local action = caption(face,"По поверхности",0,1,164,38,21,center,ivory,true)
	local method = caption(face,"ЛКМ + движение",0,34,164,25,15,center,pale)
	local indicator = rule(face,0,64,164,2,amber)
	local layer = mount("CurrentCut",200,45,.5,1)
	local material = caption(layer,"Дерево",0,0,200,30,17,center,ivory,true)
	local depth = bar(layer,0,35,200,3)
	local reach = mount("Approach",330,42,.5,1)
	local distance = caption(reach,"Подойди ближе",0,0,330,42,19,center,ivory,true)
	local message = mount("Message",375,34,.5,0)
	local notice = caption(message,"",0,0,375,34,19,center,ivory,true)
	local victory = mount("Victory",410,178,.5,.5)
	victory.BackgroundTransparency = .21
	rule(victory,155,0,100,2,amber)
	caption(victory,"Карандаш сточен",15,19,380,43,31,center,ivory,true)
	caption(victory,"Пройден весь километр",15,61,380,28,18,center,pale)
	local again = frame(victory,"Again",112,103,186,55,true)
	again.BackgroundTransparency = .35
	caption(again,"Начать заново",0,0,186,55,18,center,amber,true)
	victory.Visible = false
	layer.Visible = false
	message.Visible = false
	reach.Visible = false

	local marker=mount("Bank",218,58,.5,1)
	marker.Visible=false
	marker.BackgroundTransparency=.1
	local hint=caption(marker,"Расширь с этого края",8,0,202,35,17,center,amber,true)
	caption(marker,"▼",0,30,218,25,19,center,amber,true)
	function hud:edge(point,capped)
		local cam=workspace.CurrentCamera
		if not point then marker.Visible=false return end
		local vp,visible=cam:WorldToScreenPoint(point)
		if capped then
			-- Keep the direction marker off the counters and progress meter.
			-- The footer still gives instructions when the tip is offscreen.
			local x,y=vp.X-gui.AbsolutePosition.X,vp.Y-gui.AbsolutePosition.Y
			local half=marker.AbsoluteSize.X*.5
			visible=visible and x>=half and x<=gui.AbsoluteSize.X-half
				and y>1.3*marker.AbsoluteSize.Y+shop.AbsolutePosition.Y-gui.AbsolutePosition.Y+shop.AbsoluteSize.Y
				and y<gui.AbsoluteSize.Y-layer.AbsoluteSize.Y*1.6
		end
		marker.Visible=visible
		if visible then
			hint.Text=if capped then "Точи здесь" else "Расширь с этого края"
			-- The arrow floats clear of the graphite, even on a small screen.
			marker.BackgroundTransparency=if capped then 1 else .1
			hint.BackgroundTransparency=if capped then .15 else 1
			hint.BackgroundColor3=ink
			hint.Position=px(if capped then 49 else 8,0)
			hint.Size=px(if capped then 120 else 202,35)
			local gap=if capped then marker.AbsoluteSize.Y*.26 else 0
			marker.Position=UDim2.fromOffset(vp.X-gui.AbsolutePosition.X,vp.Y-gui.AbsolutePosition.Y-gap)
		end
	end
	local compact = false
	local function resize()
		local w,h = gui.AbsoluteSize.X,gui.AbsoluteSize.Y
		if w<1 or h<1 then return end
		compact = w<580 or h>w or (touch and w<665)
		local scale = math.min(w/520,math.clamp(math.min(w/1130,h/701),.72,1.66))
		for _,node in ipairs(scaled) do node.Scale=scale end
		local margin = math.round(22*scale)
		local titleY = if compact then 55 else math.round(15*scale)
		header.Size = UDim2.new(1,0,0,math.min(h*.4,titleY+146*scale))
		footer.Size = UDim2.new(1,0,0,math.min(h*.35,129*scale))
		meter.Position = UDim2.new(.5,0,0,titleY)
		purse.Position = UDim2.new(1,-margin,0,math.round(15*scale))
		shop.Position = UDim2.new(1,-margin,0,if compact then titleY+61*scale else 45*scale)
		message.Position = UDim2.new(.5,0,0,titleY+(if compact then 134 else 61)*scale)
		if touch or compact then
			guide.AnchorPoint = Vector2.new(.5,1)
			guide.Position = UDim2.new(.5,0,1,-margin-(if compact then 92 else 0))
			walk.TextXAlignment = center
			look.TextXAlignment = center
			walk.Text = if touch then "Стик слева   ·   Ходьба" else "WASD    Ходьба       Shift    Бег"
			look.Text = if touch then "Веди пальцем по карандашу" else "ПКМ    Осмотр       ЛКМ    Веди по карандашу"
		else
			guide.AnchorPoint = Vector2.new(0,1)
			guide.Position = UDim2.new(0,margin,1,-margin)
			walk.TextXAlignment = left
			look.TextXAlignment = left
		end
		local lift = if compact then 92 else 0
		control.Position = UDim2.new(1,-margin-(if touch then 94 else 0),1,-margin)
		layer.Position = UDim2.new(.5,0,1,-margin-lift)
		reach.Position = UDim2.new(.5,0,1,-margin-(if compact then 82 else 0))
		victory.Position = UDim2.fromScale(.5,.5)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()

	local latest
	buy.Activated:Connect(function() command("market") end)
	again.Activated:Connect(function() if latest and latest.done then command("again") end end)

	local expires,pickupUntil,subtotal=0,0,0
	function hud:notice(text)
		notice.Text=text
		expires=os.clock()+1.9
		message.Visible=not (latest and latest.done)
	end
	function hud:milestone(meters)
		self:notice("Пройдено "..digits(meters).." м")
	end
	function hud:reward(amount,graphite,boost)
		if amount<=0 then return end
		local now=os.clock()
		subtotal=(if now>pickupUntil then 0 else subtotal)+amount
		pickupUntil=now+.8
		gain.Text="+"..digits(subtotal)
		gain.TextColor3=if graphite or boost then amber else pale
	end

	function hud:update(s,far,cutting)
		latest=s
		local now=os.clock()
		local playing=not s.done
		victory.Visible=not playing
		meter.Visible=playing
		purse.Visible=true
		shop.Visible=true
		control.Visible=playing and not far and not touch
		reach.Visible=playing and far
		layer.Visible=playing and not far and cutting
		guide.Visible=playing and (not (touch or compact) or (not cutting and not far))
		if far then
			local meters=math.max(1,math.ceil(s.distance or 0))
			distance.Text=(s.direction or "").."    Подойди ближе   ·   "..digits(meters).." м"
		end
		if not playing or now>=expires then message.Visible=false end
		local m=math.clamp(s.meters,0,1000)
		local finishLine=math.min(1000,50*(1+math.floor(m/50)))
		local tenths=if m==1000 then 0 else math.ceil((1000-m)*10-1e-6)
		remaining.Text=digits(math.floor(tenths/10))..","..(tenths%10).." м"
		first.Text=digits(finishLine-50).." м"
		last.Text=digits(finishLine).." м"
		progress((m-finishLine+50)/50)
		balance.Text=digits(s.coins)
		gain.Visible=playing and now<pickupUntil
		level.Text="Сумка   "..digits(s.used).." / "..digits(s.capacity)
		bagBar(s.used/s.capacity,if s.used>=s.capacity then Color3.fromHex("FF9276") else amber)
		verb.Text=if s.used>=s.capacity then "СУМКА ПОЛНА   ›" else "ПРИЛАВКИ   ›"
		material.Text=if s.capped then "Дальше точи остриё" elseif s.graphite then "Грифель" elseif s.paint then "Лак" else "Кедр"
		depth(if s.capped then 1 else s.layer,if s.graphite then pale else amber)
		indicator.BackgroundTransparency=if cutting then 0 else .46
		face.BackgroundTransparency=if cutting then .18 else .42
		action.Text=if s.capped then "Предел" elseif cutting then "Срез" else "По поверхности"
		method.Text=if s.capped then "Ямка готова" elseif cutting then "Веди рубанок" else "ЛКМ + движение"
	end
	return hud
end
