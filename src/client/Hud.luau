-- The HUD never awards currency or changes the shared pencil.
local Input = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local Gui = game:GetService("GuiService")
local Players = game:GetService("Players")
local px, at = UDim2.fromOffset, UDim2.fromScale
local face = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
local C = {}
for k,v in pairs({
	ink="142338", border="0D1929", panel="223954", line="416080", white="FFFEF6",
	soft="C8DCEC", gold="FFCF44", light="FFF4B1", copper="D68116", amber="FFAC29",
	coral="F65C48", darkRed="B93230", wood="FFC27A", steel="AEBFD8", lead="4B5978",
	blue="2788E8", ocean="144EA8", green="32D28A", pine="168A6B", mint="83FFD2",
}) do C[k]=Color3.fromHex(v) end

local function new(kind,parent,props)
	local instance=Instance.new(kind)
	for k,v in pairs(props) do instance[k]=v end
	instance.Parent=parent
	return instance
end

local function rect(parent,name,x,y,w,h,color,r,button)
	local node=Instance.new(if button then "TextButton" else "Frame")
	node.Name=name
	node.Size=px(w,h)
	node.Position=px(x,y)
	node.BackgroundColor3=color or C.ink
	node.BackgroundTransparency=if color then 0 else 1
	node.BorderSizePixel=0
	if button then node.Text="" node.AutoButtonColor=false end
	if r then new("UICorner",node,{CornerRadius=UDim.new(0,r)}) end
	node.Parent=parent
	return node
end

local function rim(node,thickness,color,mode)
	return new("UIStroke",node,{
		Color=color or C.border,Thickness=thickness,
		ApplyStrokeMode=mode or Enum.ApplyStrokeMode.Border,
	})
end

local function label(parent,text,x,y,w,h,fontSize,color,outline)
	local t=new("TextLabel",parent,{
		Name="Caption",Text=text,TextColor3=color or C.white,FontFace=face,
		TextScaled=true,AutoLocalize=false,BackgroundTransparency=1,Position=px(x,y),Size=px(w,h),
	})
	new("UITextSizeConstraint",t,{MaxTextSize=fontSize,MinTextSize=8})
	if outline then rim(t,outline,C.ink,Enum.ApplyStrokeMode.Contextual) end
	return t
end

-- Original pictograms built from simple shapes, with no external image IDs.
local function pictogram(parent,name,x,y,scale,layers)
	local holder=rect(parent,name,x,y,32,32)
	new("UIScale",holder,{Scale=scale})
	for _,p in ipairs(layers) do
		local item=rect(holder,"Detail",p[1],p[2],p[3],p[4],p[5],p[6])
		item.Rotation=p[7] or 0
	end
	return holder
end

local function coin(parent,x,y,scale)
	return pictogram(parent,"Coin",x,y,scale,{
		{0,2,32,31,C.copper,16},{0,0,32,30,C.gold,16},
		{4,3,24,24,C.copper,12},{5,5,22,22,C.amber,11},
		{13,8,6,14,C.light,3},{6,2,9,3,C.white,2,-23},
	})
end

local function drawPlane(parent)
	pictogram(parent,"Plane",15,15,1.34,{
		{3,5,7,18,C.ink,2,-9},{1,3,10,7,C.coral,3,-9},
		{14,4,5,19,C.steel,1,24},{22,11,7,10,C.ink,2},
		{20,9,11,7,C.coral,3},{0,17,32,11,C.ink,3},
		{1,17,30,7,C.coral,2},{2,25,28,2,C.white,1},{5,19,4,4,C.light,2},
	})
end

local function drawPencil(parent)
	local pencil=pictogram(parent,"Pencil",18,11,1.03,{
		{0,11,10,10,C.wood,1,45},{-2,14,4,4,C.ink,1,45},
		{5,9,22,14,C.amber,1},{5,10,22,5,C.gold,1},{5,10,22,2,C.light,1},
		{27,9,9,14,C.coral,3},{24,9,5,14,C.steel,1},{25,9,1,14,C.white,1},
	})
	pencil.Rotation=-38
end

local function bar(parent,x,y,w,h,tint)
	local track=rect(parent,"Track",x,y,w,h,C.border,h/2)
	local fill=rect(track,"Progress",0,0,w,h,tint,h/2)
	local shine=rect(fill,"Glint",0,2,0,3,C.white,2)
	shine.Size=UDim2.new(1,-6,0,3)
	shine.Position=px(3,2)
	shine.BackgroundTransparency=.63
	return function(progress,color)
		local width=math.clamp(progress,0,1)*w
		fill.Visible=width>0
		shine.Visible=width>10
		fill.Size=px(width,h)
		fill.BackgroundColor3=color or tint
	end
end

local function action(parent,name,w,h,color,base)
	local button=rect(parent,name,0,0,w,h,base,18,true)
	rim(button,3)
	local front=rect(button,"Face",0,0,w,h-6,color,18)
	local edge=rect(front,"Glint",14,3,w-28,3,C.white,2)
	edge.BackgroundTransparency=.58
	local function pressed(held)
		front.Position=px(0,if held then 4 else 0)
	end
	return button,front,pressed
end

local function digits(n)
	local str=tostring(math.floor(n))
	local count
	repeat str,count=str:gsub("^(%d+)(%d%d%d)","%1 %2") until count==0
	return str
end

return function(command)
	local gui=new("ScreenGui",Players.LocalPlayer:WaitForChild("PlayerGui"),{
		Name="GiantHUD",ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=5,
	})
	local hud={}
	local nodes={}
	local function mount(name,w,h,ax,ay,color)
		local panel=rect(gui,name,0,0,w,h,color,18)
		panel.AnchorPoint=Vector2.new(ax,ay)
		if color then rim(panel,3) end
		nodes[panel]=new("UIScale",panel,{Scale=1})
		return panel
	end
	local top=mount("Kilometre",370,87,.5,0,C.panel)
	drawPencil(top)
	label(top,"Осталось",61,7,118,36,23,C.white,1.7)
	local left=label(top,"1 000,0 м",181,6,175,38,31,C.gold,2)
	local start=label(top,"0 м",7,48,75,29,18,C.soft)
	local finish=label(top,"50 м",288,48,75,29,18,C.white)
	local progress=bar(top,84,54,202,18,C.gold)
	for i=1,4 do
		local tick=rect(top,"Notch",83+202*i/5,54,2,18,C.panel)
		tick.BackgroundTransparency=.48
	end

	local purse=mount("Wallet",185,48,1,0,C.panel)
	coin(purse,10,7,1)
	local balance=label(purse,"0",43,4,132,39,26,C.gold,1.8)
	local store=mount("Upgrade",222,81,1,0)
	local buy,shopFace=action(store,"Buy",222,81,C.line,C.ink)
	local level=label(shopFace,"Рубанок  ·  ур. 0",6,4,210,29,20,C.white,1.5)
	local verb=label(shopFace,"Улучшить",7,33,114,36,20,C.white,1.6)
	local priceIcon=coin(shopFace,124,39,.73)
	local cost=label(shopFace,"0",150,32,65,37,22,C.light,1.4)

	local hint=mount("Hint",349,50,.5,1,C.panel)
	label(hint,"Зажми ЛКМ и води по карандашу",8,5,333,39,21,C.white,1.6)
	local layer=mount("CurrentCut",308,57,.5,1,C.panel)
	local material=label(layer,"Дерево",9,7,123,42,21,C.wood,1.5)
	local depth=bar(layer,138,20,155,17,C.amber)
	local right=mount("Control",205,78,1,1)
	local cut,cutFace,pressed=action(right,"Sharpen",205,78,C.amber,C.copper)
	drawPlane(cutFace)
	local cutText=label(cutFace,"Точить",60,9,136,54,30,C.white,2.4)
	local back,backFace=action(right,"Return",205,78,C.blue,C.ocean)
	label(backFace,"К острию",8,8,189,55,28,C.white,2)

	local message=mount("Message",425,50,.5,0,C.ink)
	local notice=label(message,"",10,4,405,41,23,C.mint,1.4)
	local victory=mount("Victory",465,211,.5,.5,C.panel)
	label(victory,"Карандаш сточен!",13,9,439,60,37,C.gold,2.5)
	label(victory,"Весь километр пройден",13,70,439,39,24,C.white,1.5)
	local reset,resetFace=action(victory,"Again",244,66,C.green,C.pine)
	reset.Position=px(110,126)
	label(resetFace,"Ещё раз",7,4,230,51,26,C.white,2)
	victory.Visible=false
	message.Visible=false
	layer.Visible=false
	back.Visible=false
	hint.Visible=false

	local touch=Input.TouchEnabled
	local compact=false
	local scale=1
	local function resize()
		local w,h=gui.AbsoluteSize.X,gui.AbsoluteSize.Y
		if w<1 or h<1 then return end
		compact=w<575 or h>w
		scale=math.min(w/485,math.clamp(math.min(w/1230,h/790),.62,1.45))
		local gap=math.round(17*scale)
		local titleY=if compact then 62 else gap
		for _,s in pairs(nodes) do s.Scale=scale end
		top.Position=UDim2.new(.5,0,0,titleY)
		purse.Position=UDim2.new(1,-gap,0,gap)
		store.Position=UDim2.new(1,-gap,0,if compact then titleY+104*scale else gap+60*scale)
		message.Position=UDim2.new(.5,0,0,titleY+99*scale)
		hint.Position=UDim2.new(.5,0,1,-gap)
		local floatUp=if compact then math.min(136,h*.24) else 0
		layer.Position=UDim2.new(.5,0,1,-gap-floatUp)
		-- Leave the bottom left for the thumbstick, and room for Roblox jump.
		local extra=if touch and not compact then math.min(98,w*.14) else 0
		local rise=if touch and compact then 87 else 0
		right.Position=UDim2.new(1,-gap-extra,1,-gap-rise)
		victory.Position=at(.5,.5)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()

	local held,latest,canBuy,away
	local function stop()
		if not held then return end
		held=nil
		pressed(false)
		command("release")
	end
	cut.InputBegan:Connect(function(i)
		if held or away or not latest or latest.done then return end
		if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
			held=i
			pressed(true)
			command("press")
		end
	end)
	-- Releasing outside the button must stop the same hold, even with another
	-- finger steering the character at the same time.
	Input.InputEnded:Connect(function(i)
		if i==held or (held and held.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==held.UserInputType) then
			stop()
		end
	end)
	Input.WindowFocusReleased:Connect(stop)
	Gui.MenuOpened:Connect(stop)
	buy.Activated:Connect(function()
		if canBuy then command("upgrade") end
	end)
	back.Activated:Connect(function() if away then command("back") end end)
	reset.Activated:Connect(function() if latest and latest.done then command("again") end end)

	local expires=0
	function hud:notice(text)
		notice.Text=text
		notice.TextColor3=C.white
		expires=os.clock()+1.85
		message.Visible=not (latest and latest.done)
	end
	function hud:milestone(meters)
		self:notice("★  Пройдено "..digits(meters).." м!  ★")
		notice.TextColor3=C.gold
		local s=nodes[message]
		s.Scale=scale*.74
		Tween:Create(s,TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=scale}):Play()
	end

	-- Recycle a small pool of floating pickup captions on fast blades.
	local bursts={}
	local nextSlot=0
	for i=1,4 do
		local card=mount("Pickup",145,42,.5,.5)
		local amount=label(card,"",0,0,145,42,28,C.gold,2)
		amount.TextTransparency=1
		local outline=amount:FindFirstChildOfClass("UIStroke")
		outline.Transparency=1
		bursts[i]={card=card,label=amount,stroke=outline}
	end
	function hud:reward(amount,graphite,boost)
		if amount<=0 then return end
		nextSlot=nextSlot%#bursts+1
		local b=bursts[nextSlot]
		local x=if nextSlot%2==0 then .61 else .67
		b.card.Position=at(x,.65)
		nodes[b.card].Scale=scale
		b.label.Text="+"..digits(amount)..(if boost then " ★" else "")
		b.label.TextColor3=if graphite or boost then C.mint else C.gold
		b.label.TextTransparency=0
		b.stroke.Transparency=0
		local fly=TweenInfo.new(.62,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
		local fade=TweenInfo.new(.34,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,.28)
		Tween:Create(b.card,fly,{Position=at(x+.025,.48)}):Play()
		Tween:Create(b.label,fade,{TextTransparency=1}):Play()
		Tween:Create(b.stroke,fade,{Transparency=1}):Play()
	end

	function hud:update(s,far,cutting)
		latest=s
		away=far
		local playing=not s.done
		if not playing or far then stop() end
		victory.Visible=not playing
		top.Visible=playing
		store.Visible=playing
		right.Visible=playing
		back.Visible=far
		cut.Visible=not far
		layer.Visible=playing and not far and cutting
		hint.Visible=playing and not touch and not compact and not far and not cutting
		if not playing or os.clock()>=expires then message.Visible=false end
		local m=math.clamp(s.meters,0,1000)
		local finishLine=math.min(1000,50*(1+math.floor(m/50)))
		local tenths=if m==1000 then 0 else math.ceil((1000-m)*10-1e-6)
		left.Text=digits(math.floor(tenths/10))..","..(tenths%10).." м"
		start.Text=digits(finishLine-50).." м"
		finish.Text=digits(finishLine).." м"
		progress((m-finishLine+50)/50)
		balance.Text=digits(s.coins)
		canBuy=playing and s.cost~=nil and s.coins>=s.cost
		level.Text="Рубанок  ·  ур. "..s.level
		buy.BackgroundColor3=if canBuy then C.pine else C.ink
		shopFace.BackgroundColor3=if canBuy then C.green else C.line
		priceIcon.Visible=s.cost~=nil
		cost.Visible=s.cost~=nil
		cost.Text=if s.cost then digits(s.cost) else ""
		verb.Size=px(if s.cost then 114 else 208,36)
		verb.Text=if s.cost then "Улучшить" else "Максимум"
		material.Text=if s.graphite then "Грифель" else "Дерево"
		material.TextColor3=if s.graphite then C.soft else C.wood
		depth(s.layer,if s.graphite then C.steel else C.amber)
		cutFace.BackgroundColor3=if cutting then C.coral else C.amber
		cut.BackgroundColor3=if cutting then C.darkRed else C.copper
		cutText.Text=if cutting then "Точим!" else "Точить"
	end
	return hud
end
