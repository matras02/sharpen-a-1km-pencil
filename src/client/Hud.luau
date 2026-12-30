-- HUD and menus for the manual stage. Only renders snapshots and sends player intent.
local Input = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local Locale = require(script.Parent.Locale)
local Hud = {}
Hud.__index = Hud

local C = {}
for key, value in pairs({
	ink="172C3C", slate="2B4655", edge="476371", paper="FFF7E4", white="FFFEF6", dim="C5D6D6",
	amber="FFCE52", brass="C78028", jade="147C69", mint="74E4B4", red="B8402A", coral="FF9371",
	wood="E6A36B", graphite="556271", gold="FFB52A", line="EAE2CE", gray="50646A",
}) do
	C[key] = Color3.fromHex(value)
end

-- Original workshop pictograms. Each layer describes a rounded rect in a 24 px square.
-- The same geometry is exported as editable vector source for the design.
local icons = {
	coin = {
		{"brass",1,2,22,22,11}, {"amber",1,0,22,22,11}, {"brass",4,3,16,16,8},
		{"amber",5,4,14,14,7}, {"white",10,6,4,10,2}, {"white",6,2,5,2,1},
	},
	bag = {
		{"wood",7,1,10,8,4}, {"ink",9,3,6,6,2}, {"brass",1,11,22,10,3},
		{"wood",3,5,18,18,5}, {"amber",3,5,18,8,4}, {"brass",6,14,12,7,2},
		{"paper",10,11,4,5,1},
	},
	plane = {
		{"wood",3,6,5,12,2}, {"wood",2,4,7,4,2}, {"dim",10,5,4,12,1,23},
		{"wood",17,9,4,7,2}, {"wood",16,7,6,5,2}, {"amber",1,13,22,6,2},
		{"brass",1,17,22,3,1}, {"white",1,20,22,2,1}, {"ink",6,15,3,2,1},
	},
	blade = {
		{"slate",5,2,14,20,2}, {"edge",5,2,14,14,2}, {"paper",10,5,4,8,2}, {"amber",5,19,14,3,1},
	},
	width = {
		{"jade",1,3,4,18,1}, {"jade",19,3,4,18,1}, {"slate",7,7,10,10,2},
		{"amber",7,13,10,4,1},
	},
	speed = {
		{"slate",5,2,4,20,2,23}, {"jade",11,2,4,20,2,23}, {"brass",17,2,4,20,2,23},
	},
	scoop = {
		{"brass",10,1,4,13,2}, {"jade",5,9,14,13,5}, {"mint",8,12,8,7,3},
	},
}


local px = UDim2.fromOffset
local function new(kind, parent, props)
	local obj = Instance.new(kind)
	for k, value in pairs(props) do obj[k] = value end
	obj.Parent = parent
	return obj
end

local function box(parent,name,x,y,w,h,color,radius,button)
	local node = Instance.new(button and "TextButton" or "Frame")
	node.Name = name
	node.Position = px(x,y)
	node.Size = px(w,h)
	node.BorderSizePixel = 0
	node.BackgroundTransparency = color and 0 or 1
	node.BackgroundColor3 = color or C.ink
	if button then
		node.Text = ""
		node.AutoButtonColor = false
		node.Selectable = false
	end
	if radius then new("UICorner",node,{CornerRadius = UDim.new(0,radius)}) end
	node.Parent = parent
	return node
end

local function button(parent,name,x,y,w,h,color,callback)
	local b = box(parent,name,x,y,w,h,color,11,true)
	local rim = new("UIStroke",b,{
		Color=C.amber,Thickness=2,Transparency=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
	})
	b.MouseEnter:Connect(function() rim.Transparency = .3 end)
	b.MouseLeave:Connect(function() rim.Transparency = 1 end)
	b.Activated:Connect(callback)
	return b
end

local fontFile = "rbxasset://fonts/families/Montserrat.json"
local bold = Font.new(fontFile,Enum.FontWeight.Bold)
local medium = Font.new(fontFile,Enum.FontWeight.Medium)
local heavy = Font.new(fontFile,Enum.FontWeight.ExtraBold)

local function label(parent,text,x,y,w,h,maxFont,color,align,font)
	local obj = new("TextLabel",parent,{
		Name="Label",BackgroundTransparency=1,Text=text,TextColor3=color,TextScaled=true,
		TextXAlignment=align or Enum.TextXAlignment.Left,FontFace=font or bold,Position=px(x,y),Size=px(w,h),
	})
	new("UITextSizeConstraint",obj,{MinTextSize=8,MaxTextSize=maxFont})
	return obj
end
local center = Enum.TextXAlignment.Center
local right = Enum.TextXAlignment.Right
local function icon(parent,name,x,y)
	local frame = box(parent,name,x,y,24,24)
	for _,layer in ipairs(icons[name]) do
		local c,a,b,w,h,r,deg = table.unpack(layer)
		local part = box(frame,"Layer",a,b,w,h,C[c],r)
		part.Rotation = deg or 0
	end
	return frame
end

local function meter(parent,x,y,w,h,color)
	local track = box(parent,"Track",x,y,w,h,C.edge,h/2)
	return box(track,"Value",0,0,0,h,color,h/2)
end

local function fill(node,ratio)
	node.Size = UDim2.fromScale(math.clamp(ratio,0,1),1)
end

local function wallet(parent,x,y,w)
	local plate = box(parent,"Balance",x,y,w,48,C.ink,12)
	icon(plate,"coin",10,12)
	return label(plate,"0",39,11,w-47,26,18,C.white,center)
end

function Hud:t(key,...)
	return Locale(self.language,key,...)
end

local function letter(index)
	return string.char(64+index)
end

function Hud:length(meters)
	local value = ("%.2f"):format(meters)
	if meters > 0 and value == "0.00" then value = "<0.01" end
	if self.language == "ru" then value = value:gsub("%.",",") end
	return value.." "..self:t("m")
end

function Hud:percentage(amount)
	local text = ("%.1f%%"):format(amount)
	return self.language=="ru" and text:gsub("%.",",") or text
end

local function paintReticle(self)
	-- A cut flash must not turn a blocked target green after the pointer moves.
	if self.flash and self.kind~="cut" then
		self.flash:Cancel()
		self.dot.Size = px(7,7)
	end
	local blocked = self.kind=="widen" or self.kind=="limit" or self.kind=="spent"
	local active = blocked or self.kind == "cut" or self.kind == "pile" or self.kind == "sell" or self.kind == "shop"
	self.reticle.Visible = not self.page and not self.state.done
	self.reticle.Size = px(active and 18 or 10, active and 18 or 10)
	self.dot.Visible = active
	self.dot.BackgroundColor3 = (blocked or self.kind=="shop") and C.coral or self.kind=="pile" and C.amber or C.mint
end

function Hud:endTouch()
	local contact = self.contact
	if contact then
		self.contact = nil
		self.cb.drag("end",contact.Position.X,contact.Position.Y)
	end
end

function Hud:mount()
	self:endTouch()
	local root = self.root
	local w,h = math.floor(root.AbsoluteSize.X),math.floor(root.AbsoluteSize.Y)
	if w < 1 or h < 1 then return end
	root:ClearAllChildren()
	self.w,self.h = w,h
	local small = self.touch or w<800 or h<425
	local narrow = w<580
	local pad = w<480 and 7 or small and 12 or 20
	local hud = box(root,"Meters",0,0,w,h)
	self.hud = hud
	local langW = self.touch and 46 or 62
	local moneyW = w<400 and 83 or 106
	local langX = w-pad-langW
	local bagW = narrow and math.min(154,math.floor((w-pad*2-8)*.5)) or 156
	local bagX = narrow and w-pad-bagW or langX-8-bagW
	local moneyX = (narrow and langX or bagX)-8-moneyW
	local stageW = math.min(small and 228 or 300,moneyX-pad-8)
	local stageH = small and 74 or 96
	local panel = box(hud,"Stage",pad,pad,stageW,stageH,C.ink,14)
	self.compact = stageW < 205
	local inset = small and 8 or 12
	local width = stageW - 2*inset
	local valueW = math.floor(width*(self.compact and .68 or .58))
	self.distance = label(panel,"",inset,4,valueW,small and 22 or 30,small and 15 or 19,C.white,nil,heavy)
	self.percent = label(panel,"",inset+valueW,small and 4 or 7,width-valueW,small and 22 or 24,small and 13 or 16,C.amber,right)
	-- The slots follow the pencil from tip to eraser, even when cut out of order.
	self.sectionBars = {}
	local slot = width/self.B.count
	for i=1,self.B.count do
		local x = inset+(i-1)*slot
		self.sectionBars[i] = {
			name=label(panel,letter(i),x,small and 25 or 34,slot,small and 16 or 19,small and 12 or 14,C.dim,center),
			bar=meter(panel,x+1,small and 43 or 56,slot-2,small and 5 or 7,C.amber),
		}
	end
	self.sectionText = label(panel,"",inset,small and 50 or 66,width*.5,small and 19 or 23,small and 13 or 15,C.amber)
	self.goal = label(panel,"",inset+width*.5,small and 50 or 66,width*.5,small and 19 or 23,small and 13 or 15,C.dim,right)
	self.coins = wallet(hud,moneyX,pad,moneyW)
	local lang = button(hud,"Language",langX,pad,langW,48,C.ink,function() self:toggleLanguage() end)
	label(lang,(self.touch and "" or "L   ")..self.language:upper(),3,10,langW-6,28,15,C.white,center)
	local bag = button(hud,"Bag",bagX,narrow and pad+stageH+7 or pad,bagW,48,C.ink,function() self:toggleBag() end)
	icon(bag,"bag",9,10)
	self.load = label(bag,"",39,5,bagW-47,22,15,C.white,center)
	self.capacity = meter(bag,39,32,bagW-49,5,C.mint)
	local planeW = small and math.min(138,bagW) or 166
	local planeY = small and pad+stageH+7 or h-pad-48
	local plane = box(hud,"Tool",pad,planeY,planeW,small and 42 or 48,C.ink,12)
	icon(plane,"plane",9,small and 9 or 12)
	label(plane,self:t("plane"),38,small and 8 or 11,planeW-47,26,15,C.white,center)

	local portrait = self.touch and h>w
	local actionW = math.min(small and 310 or 388, w-2*pad)
	if self.touch and not portrait then actionW = math.min(actionW,math.floor(.54*w)-pad) end
	local actionH = h < 320 and 59 or 72
	-- Keep the left thumbstick clear. In portrait, move above both thumb zones.
	local actionX = math.floor((w-actionW)/2)
	local actionY = h-pad-actionH-(portrait and math.clamp(math.floor(h*.22),90,138) or 0)
	if self.touch and not portrait then
		actionX = math.min(math.floor(.47*w),w-pad-actionW)
	end
	local action = box(hud,"Action",actionX,actionY,actionW,actionH,C.ink,14,true)
	self.action = action
	self.verb = label(action,"",9,actionH==72 and 9 or 4,actionW-18,24,17,C.white,center)
	self.hint = label(action,"",9,actionH==72 and 35 or 27,actionW-18,19,14,C.mint,center,medium)
	self.dragBar = meter(action,16,actionH-12,actionW-32,4,C.amber)
	local tapTarget
	action.InputBegan:Connect(function(input)
		if self.page or not self.state or not self.touch or input.UserInputType ~= Enum.UserInputType.Touch or self.contact then return end
		tapTarget = self.kind
		if self.kind == "cut" and not self.state.done then
			tapTarget = nil
			self.contact = input
			self.cb.drag("begin",input.Position.X,input.Position.Y)
		end
	end)
	action.Activated:Connect(function()
		if self.page or not self.state or (self.touch and tapTarget~=self.kind) then return end
		tapTarget = nil
		if self.state.done then
			self:show("complete")
		elseif self.kind == "pile" or self.kind == "sell" or self.kind == "shop" then
			self.cb.interact()
		end
	end)
	self.noticeY = actionY-44
	self.noticeX = actionX+math.floor(actionW/2)
	self.cached = nil
	self.shown = {}
	self.progressValue = nil
	self:refresh()
	self:drawMenu()
end


function Hud:lesson()
	local s,B = self.state,self.B
	if s.done then return self:t("inspect") end
	if s.used >= B.effect(s,"Bag") then return self:t("toSell") end
	local levels,minCost,worth = 0, math.huge, 0
	for _,key in ipairs(B.order) do
		levels += s.levels[key]
		minCost = math.min(minCost,B.upgrades[key].costs[1])
	end
	for key,n in pairs(s.inventory) do worth += n*B.prices[key] end
	if levels == 0 then
		if s.coins >= minCost then return self:t("toShop") end
		if s.coins+worth >= minCost then return self:t("toSell") end
		if s.strokes == 0 then
			if self.kind == "cut" then return self:t(self.touch and "swipe" or "mouse") end
			return self:t(self.touch and "joystick" or "walk")
		end
		if s.loose >= B.effect(s,"Scoop") then return self:t("gather") end
		if s.sold>0 then return self:t("more") end
	end
	if s.used >= B.effect(s,"Bag")*.85 then return self:t("almost") end
	return self:t("loose",s.loose)
end

function Hud:selectSection(index)
	local s,shown = self.state,self.shown
	local amount = s.sections[index]
	if shown.index==index and shown.amount==amount and shown.finished==s.finished then return end
	if shown.index and shown.index~=index then
		local previous = self.sectionBars[shown.index]
		previous.name.TextColor3 = previous.amount==100 and C.mint or C.dim
	end
	shown.index,shown.amount,shown.finished = index,amount,s.finished
	local complete = amount==100
	local color = complete and C.mint or C.amber
	self.sectionBars[index].name.TextColor3 = color
	self.sectionText.TextColor3 = color
	if complete then
		self.sectionText.Text = self:t("cleared",letter(index))
		self.goal.Text = self:t("finished",s.finished,self.B.count)
	else
		local threshold = math.round(self.B.collapse*100)
		local pct = self:percentage(math.min(amount,threshold-.1))
		self.sectionText.Text = self.compact and (letter(index).." · "..pct) or self:t("section",letter(index),pct)
		self.goal.Text = self:t("threshold",threshold)
	end
end

function Hud:nextSection(index)
	local sections = self.state.sections
	for step=1,#sections-1 do
		if sections[index+step] and sections[index+step]<100 then return self:t("towardEnd",letter(index+step)) end
		if sections[index-step] and sections[index-step]<100 then return self:t("towardTip",letter(index-step)) end
	end
	return self:t("aim")
end

function Hud:target(kind,progress,material,sectionIndex,depth,edgeHidden)
	local deep = kind=="cut" and (depth or 0)>=.75
	local same = self.cached==kind and self.edgeHidden==edgeHidden and self.material==material and self.sectionIndex==sectionIndex and self.deep==deep
	self.edgeHidden=edgeHidden
	self.kind,self.material,self.sectionIndex,self.depth,self.deep = kind,material,sectionIndex,depth,deep
	if not self.state or not self.hud or self.page then return end
	local p = math.floor(math.clamp(progress or 0,0,1)*100)
	if self.progressValue ~= p then
		self.progressValue = p
		fill(self.dragBar,p*.01)
	end
	if same then return end
	self.cached = kind
	local s = self.state
	local index = math.clamp(sectionIndex or s.active or 1,1,self.B.count)
	self:selectSection(index)
	paintReticle(self)
	local action = kind == "pile" or kind == "sell" or kind == "shop"
	local key = kind == "shop" and "openShop" or kind
	if kind == "cut" and self.touch then key = "touch" end
	local full = s.used >= self.B.effect(s,"Bag")
	local caption = self:lesson()
	local tint = C.mint
	if kind=="pile" then
		caption = full and self:t("full") or self:t("loose",s.loose)
		tint = full and C.coral or C.amber
	elseif kind=="sell" then
		caption = s.used>0 and (self:t("value").."   "..self:saleValue()) or self:t("empty")
	elseif kind=="shop" then
		caption = self:t("plane").."   /   "..self:t("collection")
		tint = C.coral
	elseif kind=="cut" then
		if deep then
			caption = self:t("deep")
			tint = C.amber
		elseif material and (s.strokes>0 or not self.touch) then
			caption = self:t(material).."   /   "..caption
		end
	end
	if full and not action then
		caption = self:t("full").."   /   "..self:t("toSell")
		tint = C.coral
	end
	if kind=="widen" then
		caption=self:t(edgeHidden and "moveToRim" or "rimMarker")
		tint=C.amber
	elseif kind=="limit" then
		key=if material=="Graphite" then "graphiteLimit" else "collarLimit"
		caption = self:t(s.sections[index]>=self.B.collapse*50 and "otherSide" or "edges")
		tint = C.coral
	elseif kind=="spent" then
		if sectionIndex and s.sections[index]==100 then
			caption = self:nextSection(index)
		else
			key = "aim"
			caption = self.B.count==1 and self:t("singleSection") or self:t("orientation",letter(self.B.count))
		end
		tint = C.amber
	elseif not action and kind~="cut" then
		local untouched=true
		for _,lv in pairs(s.levels) do if lv>0 then untouched=false end end
		if full then
			key="toSell" caption=self:t("full")
		elseif untouched and s.coins>=math.min(self.B.upgrades.Scoop.costs[1],self.B.upgrades.Blade.costs[1]) then
			key="toShop" caption=self:t("shop")
		elseif untouched and s.loose>0 and s.used==0 then
			key="gather" caption=self:t("loose",s.loose)
		end
	end
	if s.done then
		key = "result"
		action = false
		caption = self:t("complete")
	end
	self.verb.Text = (not self.touch and (action and "[E]   " or s.done and "[B]   ") or "")..self:t(key)
	self.hint.Text = caption
	self.hint.TextColor3 = tint
	self.dragBar.Parent.Visible = kind=="cut" and not s.done
	self.action.Active = action or s.done or (self.touch and kind=="cut")
end

function Hud:saleValue()
	local value = 0
	for k,v in pairs(self.state.inventory) do value += v*self.B.prices[k] end
	return value
end

function Hud:refresh()
	if not self.hud or not self.state then return end
	local s,shown = self.state,self.shown
	-- Metres express remaining work. Shavings exclude the material that collapsed.
	local ratio = s.done and 1 or s.progress
	if shown.ratio~=ratio then
		shown.ratio = ratio
		self.distance.Text = self:t("remaining",self:length(self.B.meters*(1-ratio)))
		local percent = s.done and "100%" or self:percentage(math.min(ratio*100,99.9))
		self.percent.Text = self.compact and percent or self:t("stage",percent)
	end
	for i,entry in ipairs(self.sectionBars) do
		local amount = s.sections[i]
		if entry.amount~=amount then
			entry.amount = amount
			entry.bar.BackgroundColor3 = amount==100 and C.mint or C.amber
			entry.name.TextColor3 = amount==100 and C.mint or i==shown.index and C.amber or C.dim
			fill(entry.bar,amount*.01)
		end
	end
	if shown.coins~=s.coins then
		shown.coins = s.coins
		self.coins.Text = tostring(s.coins)
	end
	local cap = self.B.effect(s,"Bag")
	if shown.used~=s.used or shown.cap~=cap then
		shown.used,shown.cap = s.used,cap
		self.load.Text = (self.touch and "" or "B   ")..s.used.." / "..cap
		self.capacity.BackgroundColor3 = s.used >= cap and C.coral or s.used >= cap*.85 and C.amber or C.mint
		self.load.TextColor3 = s.used>=cap and C.coral or C.white
		fill(self.capacity,s.used/cap)
	end
	self.cached = nil
	self:target(self.kind,0,self.material,self.sectionIndex,self.depth)
end

local function tween(obj,duration,props)
	Tween:Create(obj,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end

function Hud:notify(code,n,material)
	if not self.hud or not self.state or self.state.done then return end
	if code=="cut" then
		if self.kind=="cut" then
			if not self.flash then
				self.flash = Tween:Create(self.dot,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
					{Size=px(7,7),BackgroundColor3=C.mint})
			end
			self.flash:Cancel()
			self.dot.Size = px(15,15)
			self.dot.BackgroundColor3 = C.amber
			self.flash:Play()
		end
		if os.clock()<(self.priorityUntil or 0) then return end
	else
		self.priorityUntil = os.clock()+1.35
	end
	local quick = code=="cut"
	local positive = code=="bought" or code=="sold" or code=="collected" or code=="collapse"
	local color = code=="gold" and C.amber or (positive or quick) and C.jade or C.red
	local txt
	if quick then
		txt = "+"..tostring(n or 0).."   "..self:t("inventory")
	elseif code=="collapse" then
		txt = self:t("collapse",letter(n)).."   /   "..self:t("finished",self.state.finished,self.B.count)
	else
		txt = self:t(code,n or 0)
	end
	if code=="collected" and self.state.used>=self.B.effect(self.state,"Bag") then
		txt ..= "   /   "..self:t("full")
	end
	if self.notice then self.notice:Destroy() end
	local w = math.min(self.w-16,quick and 164 or 282)
	local x = (self.page and self.w*.5 or self.noticeX)-w*.5
	local y = self.page and math.max(4,math.floor((self.h-self.menuHeight)/2)+55) or self.noticeY
	local note = box(self.root,"Feedback",x,y+8,w,35,color,11)
	note.ZIndex=9
	self.notice = note
	label(note,txt,6,6,w-12,23,15,code=="gold" and C.ink or C.white,center)
	tween(note,.12,{Position=px(x,y)})
	task.delay(quick and .45 or 1.65,function()
		if self.notice==note then
			note:Destroy()
			self.notice=nil
		end
	end)
end

function Hud:shopRows(body,w)
	local s,B = self.state,self.B
	for i,key in ipairs(B.order) do
		local y = 44+(i-1)*78+(i>3 and 36 or 0)
		if i==1 or i==4 then
			label(body,self:t(i==1 and "plane" or "collection"),8,y-35,w-16,24,15,C.red)
		end
		local row = box(body,key,0,y,w,70,C.white,12)
		local costW = w>=420 and 116 or 88
		local small = w<345
		local inset = small and 10 or 44
		if not small then icon(row,key:lower(),11,23) end
		local width = w-costW-inset-19
		local level = s.levels[key]
		local nextIdx = level+1
		local up = B.upgrades[key]
		local cost = up.costs[nextIdx]
		local effect = tostring(B.effect(s,key))
		if cost then effect ..= " → "..up.effects[nextIdx+1] end
		label(row,self:t(key).."  ·  "..self:t("level",level),inset,10,width,23,17,C.ink)
		label(row,effect.."  •  "..self:t(key.."Unit"),inset,37,width,21,14,C.gray,nil,medium)
		local purchase = button(row,"Buy",w-costW-9,11,costW,48,not cost and C.slate or s.coins>=cost and C.jade or C.gray,function()
			if self.page~="shop" or self.state.levels[key]~=level then return end
			if not cost then return self:notify("max") end
			if self.state.coins<cost then return self:notify("poor") end
			if os.clock()<(self.buyAfter or 0) then return end
			self.buyAfter = os.clock()+.47
			self.cb.buy(key,level)
		end)
		if cost then icon(purchase,"coin",9,12) end
		local left = cost and 37 or 8
		label(purchase,cost and tostring(cost) or self:t("maxed"),left,10,costW-left-8,28,17,C.white,center)
	end
	return 480
end


function Hud:bagRows(body,w)
	local s,B = self.state,self.B
	label(body,self:t("used"),6,9,w*.5,24,16,C.gray)
	label(body,s.used.." / "..B.effect(s,"Bag"),w*.5,9,w*.5-6,24,16,C.ink,right)
	local colors = { Wood=C.wood, Paint=C.amber, Graphite=C.graphite, Gold=C.gold }
	for i,key in ipairs({"Wood","Paint","Graphite","Gold"}) do
		local item = box(body,key,0,45+(i-1)*60,w,52,C.white,12)
		local swatch = box(item,"Sample",10,16,19,19,colors[key],5)
		swatch.Rotation = key=="Gold" and 45 or -10
		if key=="Gold" then box(swatch,"Spark",6,6,7,7,C.white,2) end
		label(item,self:t(key),38,14,w-168,24,16,C.ink)
		label(item,s.inventory[key].." × "..B.prices[key],w-125,14,80,24,15,C.gray,right)
		icon(item,"coin",w-35,14)
	end
	label(body,self:t("value"),6,294,w-155,27,17,C.jade)
	label(body,tostring(self:saleValue()),w-145,294,101,27,20,C.ink,right)
	icon(body,"coin",w-36,295)
	return 338
end

function Hud:summaryRows(body,w)
	local s = self.state
	local elapsed = math.floor(s.elapsed)
	local rows = {
		{"length",self:length(self.B.meters)},
		{"time",("%02d:%02d"):format(math.floor(elapsed/60),elapsed%60)},
		{"strokes",s.strokes},
		{"collectedStat",s.collected},
		{"goldStat",s.gold},
		{"earned",s.earned},
	}
	for i,entry in ipairs(rows) do
		local y = 12+(i-1)*38
		label(body,self:t(entry[1]),6,y,w-118,26,16,C.gray,nil,medium)
		label(body,tostring(entry[2]),w-108,y,102,26,18,C.ink,right)
		if i<6 then box(body,"Rule",6,y+32,w-12,1,C.line) end
	end
	return 250
end

function Hud:drawMenu()
	if self.shade then
		self.shade:Destroy()
		self.shade=nil
	end
	if not self.hud or not self.state then return end
	self.hud.Visible = self.page==nil
	self.dimmer.Visible = self.page~=nil
	paintReticle(self)
	if not self.page then return end
	local done = self.page=="complete"
	local shop = self.page=="shop"
	local w = math.min(self.w-16,548)
	local h = math.min(self.h-16,shop and 552 or done and 392 or 414)
	self.menuHeight=h
	local x,y = math.floor((self.w-w)/2),math.floor((self.h-h)/2)
	local shade = box(self.root,"Overlay",0,0,self.w,self.h,C.ink,nil,true)
	shade.BackgroundTransparency=1
	shade.Modal=true
	shade.ZIndex=4
	self.shade=shade
	local shell = box(shade,self.page,x,y,w,h,C.ink,18)
	local headH = h<300 and 55 or 70
	local titleW = w-(shop and 175 or 79)
	label(shell,self:t(self.page),14,math.floor(headH/2)-16,titleW,32,24,C.paper,nil,heavy)
	if shop then wallet(shell,w-164,(headH-48)/2,101).Text = tostring(self.state.coins) end
	local close = button(shell,"Close",w-54,(headH-44)/2,44,44,C.slate,function() self:show(nil) end)
	label(close,"×",0,4,44,34,29,C.white,center)
	local bg = box(shell,"Paper",3,headH,w-6,h-headH-3,C.paper,15)
	local inset = w<380 and 9 or 15
	local bw = w-6-inset*2
	local vh = h-headH-8-(done and 68 or 0)
	local scroll = new("ScrollingFrame",bg,{
		Name="Contents",Position=px(inset,2),Size=px(bw,vh),BackgroundTransparency=1,BorderSizePixel=0,
		CanvasSize=px(0,0),ScrollBarThickness=4,ScrollBarImageColor3=C.brass,ScrollingDirection=Enum.ScrollingDirection.Y,
	})
	local contentHeight
	if shop then contentHeight = self:shopRows(scroll,bw-6)
	elseif done then contentHeight = self:summaryRows(scroll,bw-6)
	else contentHeight = self:bagRows(scroll,bw-6) end
	scroll.CanvasSize = px(0,contentHeight)
	scroll.CanvasPosition = Vector2.new(0,math.min(self.scrollY or 0,math.max(0,contentHeight-vh)))
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function() self.scrollY=scroll.CanvasPosition.Y end)
	if done then
		local width = (bw-10)*.5
		local inspect = button(bg,"Inspect",inset,vh+7,width,51,C.slate,function() self:show(nil) end)
		label(inspect,self:t("inspect"),6,11,width-12,29,17,C.white,center)
		local restart = button(bg,"Restart",inset+width+10,vh+7,width,51,C.jade,function()
			if os.clock()<(self.restartAfter or 0) then return end
			self.restartAfter = os.clock()+1
			self.cb.restart()
		end)
		label(restart,self:t("restart"),6,11,width-12,29,17,C.white,center)
	end
end

function Hud:isModal()
	return self.page~=nil
end

function Hud:show(page)
	if not self.state or page==self.page then return end
	self:endTouch()
	if self.notice then
		self.notice:Destroy()
		self.notice=nil
	end
	self.page = page
	self.scrollY = 0
	self:drawMenu()
	self.cb.modal(page~=nil)
	if not page then self:refresh() end
end

function Hud:openShop()
	if self.state and not self.state.done then self:show("shop") end
end

function Hud:toggleBag()
	if not self.state then return end
	local target = self.state.done and "complete" or "inventory"
	if self.page==target then self:show(nil) else self:show(target) end
end

function Hud:toggleLanguage()
	self.language = self.language=="ru" and "en" or "ru"
	self:mount()
	if self.cb.language then self.cb.language(self.language) end
end

function Hud:update(state)
	self.state = state
	self:refresh()
	if self.wasDone~=state.done then
		self.wasDone = state.done
		self:show(state.done and "complete" or nil)
	elseif self.page and (self.balance~=state.coins or self.inventoryCount~=state.used) then
		self:drawMenu()
	end
	self.balance,self.inventoryCount = state.coins,state.used
end

function Hud.new(playerGui,B,isTouch,callbacks)
	local language = game:GetService("LocalizationService").RobloxLocaleId:lower():sub(1,2)=="ru" and "ru" or "en"
	local self = setmetatable({
		B=B,touch=isTouch,cb=callbacks,language=language,kind="aim",wasDone=false,
	},Hud)
	-- The targeting dot follows the camera ray, independent of the safe area of the HUD.
	local aim = new("ScreenGui",playerGui,{
		Name="PencilTarget",ScreenInsets=Enum.ScreenInsets.None,ResetOnSpawn=false,
		AutoLocalize=false,DisplayOrder=12,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
	})
	self.dimmer = box(aim,"Shade",0,0,1,1,C.ink)
	self.dimmer.Size=UDim2.fromScale(1,1)
	self.dimmer.Visible=false
	self.dimmer.BackgroundTransparency=.4
	local dot = box(aim,"Reticle",0,0,10,10,C.white,20)
	dot.AnchorPoint = Vector2.new(.5,.5)
	dot.Position = UDim2.fromScale(.5,.5)
	local centerDot = box(dot,"Ring",2,2,6,6,C.ink,20)
	centerDot.Size = UDim2.new(1,-4,1,-4)
	self.reticle=dot
	self.dot=box(centerDot,"Contact",0,0,7,7,C.mint,20)
	self.dot.AnchorPoint=Vector2.new(.5,.5)
	self.dot.Position=UDim2.fromScale(.5,.5)
	self.dot.Visible=false
	local screen = new("ScreenGui",playerGui,{
		Name="PencilWorkshop",ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ResetOnSpawn=false,
		AutoLocalize=false,DisplayOrder=13,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
	})
	self.root=box(screen,"SafeArea",0,0,1,1)
	self.root.Size=UDim2.fromScale(1,1)
	self.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:mount() end)
	self:mount()
	local connections = {
		Input.InputBegan:Connect(function(input,handled)
			if handled or Input:GetFocusedTextBox() then return end
			if input.KeyCode==Enum.KeyCode.B then self:toggleBag()
			elseif input.KeyCode==Enum.KeyCode.L then self:toggleLanguage()
			elseif input.KeyCode==Enum.KeyCode.X then self:show(nil) end
		end),
		Input.InputChanged:Connect(function(input)
			if self.contact==input then self.cb.drag("move",input.Position.X,input.Position.Y) end
		end),
		Input.InputEnded:Connect(function(input)
			if self.contact==input then self:endTouch() end
		end),
		Input.WindowFocusReleased:Connect(function() self:endTouch() end),
	}
	screen.Destroying:Connect(function()
		for _,c in ipairs(connections) do c:Disconnect() end
		aim:Destroy()
	end)
	return self
end

return Hud
