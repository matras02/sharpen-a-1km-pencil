local kit=game:GetService("ReplicatedStorage").Pencil
local B=require(kit.Balance)
local U=game:GetService("UserInputService")
local dark,cream,amber,muted,teal="182939","FFF2CE","FFBF49","C4D0CE","72E0BF"
local function frame(parent,name,x,y,w,h,hex,r)
	local f=Instance.new("Frame")
	f.Name=name
	f.AnchorPoint=Vector2.new(.5,.5)
	f.Size=UDim2.fromOffset(w,h)
	f.Position=UDim2.fromOffset(x,y)
	f.BorderSizePixel=0
	if hex then f.BackgroundColor3=Color3.fromHex(hex) else f.BackgroundTransparency=1 end
	if r then
		local c=Instance.new("UICorner")
		c.CornerRadius=UDim.new(0,r) c.Parent=f
	end
	f.Parent=parent
	return f
end
local function text(parent,x,y,w,h,t,size,hex,button)
	local label=Instance.new(if button then "TextButton" else "TextLabel")
	label.Name=if button then "Action" else "Text"
	label.AnchorPoint=Vector2.new(.5,.5)
	label.Position=UDim2.fromOffset(x,y)
	label.Size=UDim2.fromOffset(w,h)
	label.BackgroundTransparency=1
	label.Text=t label.TextSize=size
	label.AutoLocalize=false
	label.TextColor3=Color3.fromHex(hex)
	label.Font=Enum.Font.GothamBold
	label.Parent=parent
	return label
end
return function(onChoose,onPaper,onClear)
	local gui=Instance.new("ScreenGui")
	gui.Name="Atelier" gui.ResetOnSpawn=false
	gui.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.Parent=game.Players.LocalPlayer:WaitForChild("PlayerGui")
	local function panel(n,x,y,w,h,bg,r)
		local f=frame(gui,n,0,0,w,h,bg,r)
		f.Position=UDim2.fromScale(x,y)
		local s=Instance.new("UIScale") s.Parent=f
		return f
	end
	local top=panel("Meter",.5,.1,346,75,dark,15)
	local title=text(top,111,24,182,32,"",21,cream)
	title.TextXAlignment=Enum.TextXAlignment.Left
	local percent=text(top,271,24,110,32,"",23,amber)
	percent.TextXAlignment=Enum.TextXAlignment.Right
	local track=frame(top,"Gauge",173,53,306,10,"42505A",4)
	local fill=frame(track,"Cut",0,5,0,10,amber,4)
	fill.AnchorPoint=Vector2.new(0,.5)
	local stop=frame(track,"Core",220,5,4,16,cream,2)
	local tabs=panel("Blanks",.87,.1,218,75,dark,15)
	local buttons={}
	for i,spec in ipairs(B.pencils) do
		local x=(i-2)*68+109
		local swatch=frame(tabs,"Swatch",x,37,62,55,"304357",10)
		local line=frame(swatch,"Lacquer",31,44,36,5,"FFFFFF",2)
		line.BackgroundColor3=Color3.fromHex(string.format("%06x",spec.body))
		local btn=text(swatch,31,25,62,55,spec.grade,20,cream,true)
		btn.Activated:Connect(function() onChoose(i) end)
		buttons[i]={swatch,btn}
	end
	local bottom=panel("Instruction",.5,.91,480,60,dark,15)
	local prompt=text(bottom,240,30,465,52,"",20,cream)
	local nextButton=panel("Next",.5,.91,336,62,amber,15)
	local advance=text(nextButton,168,31,336,61,"",22,dark,true)
	advance.Activated:Connect(function() onChoose(0) end)
	nextButton.Visible=false
	local sheet=panel("Paper",.5,.9,282,62,dark,15)
	local try=text(sheet,141,31,282,62,"Проба на бумаге",22,cream,true)
	try.Activated:Connect(onPaper)
	sheet.Visible=false
	local clear=panel("Clear",.5,.9,218,62,dark,15)
	text(clear,109,31,218,62,"Чистый лист",21,cream,true).Activated:Connect(onClear)
	clear.Visible=false
	local pace=frame(top,"Pace",173,87,244,10,"182939",5)
	frame(pace,"Safe",87,5,158,5,teal,3)
	frame(pace,"Overload",201,5,70,5,"EE7950",3)
	local needle=frame(pace,"Needle",8,5,7,17,cream,3)
	pace.Visible=false
	local guide=frame(gui,"Grip",0,0,60,60,nil,100)
	local outline=Instance.new("UIStroke")
	outline.Thickness=3 outline.Color=Color3.fromHex(cream) outline.Parent=guide
	local api={drawing=false,available=true}
	local scale=1
	local function arrange()
		local y=if U.TouchEnabled then -38*scale else -55*scale
		bottom.Position=UDim2.new(.5,0,1,y)
		nextButton.Position=UDim2.new(.5,(if api.drawing then 118 elseif api.available then 150 else 0)*scale,1,y)
		sheet.Position=UDim2.new(.5,-176*scale,1,y)
		clear.Position=sheet.Position
	end
	function api:paper(drawing,available)
		self.drawing=drawing self.available=available
		arrange()
	end
	function api:resize(size)
		scale=math.min(size.X/734,math.clamp(math.min(size.Y/764,size.X/1130),.62,1.48))
		for _,p in ipairs({top,bottom,nextButton,tabs,sheet,clear}) do p.UIScale.Scale=scale end
		top.Position=UDim2.new(.5,0,0,math.max(52*scale,35))
		tabs.Position=UDim2.new(1,-141*scale,0,math.max(52*scale,35))
		arrange()
	end
	function api:reset(index)
		local s=B.pencils[index]
		stop.Position=UDim2.fromOffset(306*s.wood/(s.wood+s.lead),5)
		for i,b in ipairs(buttons) do
			b[1].BackgroundColor3=Color3.fromHex(if i==index then cream else "304357")
			b[2].TextColor3=Color3.fromHex(if i==index then dark else cream)
		end
		advance.Text="Следующий   "..B.pencils[index%#B.pencils+1].grade.."   →"
	end
	function api:update(spec,turn,speed,grip,radius,finished,quality)
		local t=turn/(spec.wood+spec.lead)
		local core=turn>=spec.wood
		local fast=core and speed>B.limit
		pace.Visible=core and not finished
		if pace.Visible then needle.Position=UDim2.fromOffset(8+math.min(228,speed*158/B.limit),5) end
		clear.Visible=self.drawing
		sheet.Visible=finished and self.available and not self.drawing
		track.Visible=not self.drawing
		title.Position=UDim2.fromOffset(111,if self.drawing then 37 else 24)
		percent.Position=UDim2.fromOffset(271,if self.drawing then 37 else 24)
		title.Text=if self.drawing then "Рисуй   "..spec.grade elseif finished then "Готово   "..spec.grade elseif core then "Грифель" else "Дерево"
		percent.Text=if finished then string.rep("★",quality)..string.rep("☆",3-quality) else math.floor(t*100).."%"
		fill.Size=UDim2.fromOffset(306*t,10)
		fill.BackgroundColor3=Color3.fromHex(if finished then teal elseif fast then "FF846A" elseif core then "A7C6EB" else amber)
		guide.Visible=turn<.15 and not finished
		if guide.Visible then
			local wave=.5+.5*math.sin(time()*4)
			local d=radius*(.68+.12*wave)
			guide.Position=UDim2.fromOffset(grip.X,grip.Y)
			guide.Size=UDim2.fromOffset(d,d)
			outline.Transparency=.05+.44*wave
		end
		nextButton.Visible=finished
		bottom.Visible=not finished
		if turn==0 then
			prompt.Text=if U.TouchEnabled then "Крути ручку или води по карандашу" else "Крути ручку мышью  ·  или зажми пробел"
		elseif core then
			prompt.Text=if fast then "Чуть медленнее для чистого среза" else "Держи скорость в зелёной зоне"
		else
			prompt.Text=if U.TouchEnabled then "Крути по кругу или води по карандашу" else "Крути в любую сторону, затем замедлись"
		end
		prompt.TextColor3=Color3.fromHex(if fast then "FFAA83" else cream)
	end
	return api
end
