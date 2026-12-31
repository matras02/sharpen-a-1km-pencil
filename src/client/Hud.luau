-- Read-only view of the shared stock and personal tool. Movement and cutting
-- remain bound by the game controller, including all native walking controls.
local Input = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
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
	local shop = mount("Upgrade",186,65,1,0)
	local buy = frame(shop,"Buy",0,0,186,65,true)
	local buyFace = frame(buy,"Face",0,0,186,65)
	buyFace.BackgroundTransparency = .54
	local border = rule(buyFace,184,0,2,65,ivory,.55)
	local level = caption(buyFace,"Рубанок    0 / 5",12,5,162,22,16,right,pale)
	local verb = caption(buyFace,"Улучшить",10,28,104,30,18,left,ivory,true)
	local cost = caption(buyFace,"100",112,28,62,30,18,right,ivory,true)
	local gain = caption(purse,"",81,0,48,26,14,right,amber,true)
	gain.Visible = false

	local touch = Input.TouchEnabled
	local guide = mount("Hint",310,50,0,1)
	local walk = caption(guide,"WASD    Ходьба       Shift    Бег",0,0,310,25,17,left,ivory,true)
	local look = caption(guide,"ПКМ    Осмотр       ЛКМ    По карандашу",0,26,310,23,15,left,pale)
	local control = mount("Control",164,66,1,1)
	local sharpen = frame(control,"Sharpen",0,0,164,66,true)
	local face = frame(sharpen,"Face",0,0,164,66)
	face.BackgroundTransparency = .42
	local action = caption(face,"Точить",0,1,164,38,21,center,ivory,true)
	local method = caption(face,if touch then "Удерживай" else "E  /  ЛКМ",0,34,164,25,15,center,pale)
	local indicator = rule(face,0,64,164,2,amber)
	local layer = mount("CurrentCut",200,45,.5,1)
	local material = caption(layer,"Дерево",0,0,200,30,17,center,ivory,true)
	local depth = bar(layer,0,35,200,3)
	local reach = mount("Approach",330,42,.5,1)
	local distance = caption(reach,"Подойди к острию",0,0,330,42,19,center,ivory,true)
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

	local compact = false
	local function resize()
		local w,h = gui.AbsoluteSize.X,gui.AbsoluteSize.Y
		if w<1 or h<1 then return end
		compact = w<580 or h>w or (touch and w<665)
		local scale = math.min(w/440,math.clamp(math.min(w/1130,h/701),.72,1.66))
		for _,node in ipairs(scaled) do node.Scale=scale end
		local margin = math.round(22*scale)
		local titleY = if compact then 55 else math.round(15*scale)
		header.Size = UDim2.new(1,0,0,math.min(h*.4,titleY+146*scale))
		footer.Size = UDim2.new(1,0,0,math.min(h*.35,129*scale))
		meter.Position = UDim2.new(.5,0,0,titleY)
		purse.Position = UDim2.new(1,-margin,0,math.round(15*scale))
		shop.Position = UDim2.new(1,-margin,0,if compact then titleY+61*scale else 48*scale)
		message.Position = UDim2.new(.5,0,0,titleY+(if compact then 134 else 61)*scale)
		if touch or compact then
			guide.AnchorPoint = Vector2.new(.5,1)
			guide.Position = UDim2.new(.5,0,1,-margin-(if compact then 92 else 0))
			walk.TextXAlignment = center
			look.TextXAlignment = center
			walk.Text = if touch then "Стик слева   ·   Ходьба" else "WASD    Ходьба       Shift    Бег"
			look.Text = if touch then "Веди пальцем по карандашу" else "ПКМ    Осмотр       ЛКМ    По карандашу"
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

	local held,latest,canBuy,away
	local function stop()
		if not held then return end
		held = nil
		command("release")
	end
	sharpen.InputBegan:Connect(function(i)
		if held or away or not latest or latest.done then return end
		if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
			held=i
			command("press")
		end
	end)
	Input.InputEnded:Connect(function(i)
		if i==held or (held and held.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==held.UserInputType) then
			stop()
		end
	end)
	Input.WindowFocusReleased:Connect(stop)
	Gui.MenuOpened:Connect(stop)
	buy.Activated:Connect(function() if canBuy then command("upgrade") end end)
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
		away=far
		local now=os.clock()
		local playing=not s.done
		if not playing or far then stop() end
		victory.Visible=not playing
		meter.Visible=playing
		purse.Visible=playing
		shop.Visible=playing
		control.Visible=playing and not far
		reach.Visible=playing and far
		layer.Visible=playing and not far and cutting
		guide.Visible=playing and (not (touch or compact) or (not cutting and not far))
		if far then
			local meters=math.max(1,math.ceil(s.distance or 0))
			distance.Text=(s.direction or "").."    Подойди к острию   ·   "..digits(meters).." м"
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
		canBuy=playing and s.cost~=nil and s.coins>=s.cost
		level.Text="Рубанок     "..s.level.." / 5"
		border.BackgroundColor3=if canBuy then amber else ivory
		border.BackgroundTransparency=if canBuy then 0 else .7
		verb.Text=if s.cost then "Улучшить" else "Максимум"
		cost.Text=if s.cost then digits(s.cost) else ""
		verb.TextColor3=if canBuy then amber else ivory
		cost.TextColor3=verb.TextColor3
		material.Text=if s.graphite then "Грифель" else "Дерево"
		depth(s.layer,if s.graphite then pale else amber)
		indicator.BackgroundTransparency=if cutting then 0 else .46
		face.BackgroundTransparency=if cutting then .18 else .42
		action.Text=if cutting then "Заточка" else "Точить"
		method.Text=if touch then (if cutting then "Отпусти для паузы" else "Удерживай") else "E  /  ЛКМ"
	end
	return hud
end
