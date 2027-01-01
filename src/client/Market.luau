-- Local carts, shop pages and placement. Only the server can spend,
-- collect or change a saved position.
local input=game:GetService("UserInputService")
local player=game.Players.LocalPlayer
local make=require(script.Parent.Counters)
local V,F,U=Vector3.new,CFrame.new,UDim2.fromOffset
local color=Color3.fromHex
local cream,muted,gold,ink=color("F9EFDA"),color("BFCFC7"),color("F3C174"),color("152423")
local names={Sell="Продажа",Shop="Мастерская",Wood="Дерево",Graphite="Графит",Paint="Краска",Gold="Золото",
	Plane="Рубанок",Bag="Сумка",Scoop="Сбор"}
local function box(parent,name,x,y,w,h,tint,kind)
	local node=Instance.new(kind or "Frame")
	node.Name=name node.Position=U(x,y) node.Size=U(w,h)
	node.BorderSizePixel=0 node.BackgroundColor3=tint or ink
	node.BackgroundTransparency=if tint then 0 else 1
	node.Parent=parent
	return node
end
local function round(node,n)
	local corners=Instance.new("UICorner")
	corners.CornerRadius=UDim.new(0,n) corners.Parent=node
end
local function lettering(t,txt,size,tint,bold)
	t.Text=txt t.TextScaled=true t.AutoLocalize=false
	t.Font=if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	t.TextColor3=tint or cream
	local limit=Instance.new("UITextSizeConstraint")
	limit.MaxTextSize=size limit.MinTextSize=8 limit.Parent=t
end
local function line(parent,txt,x,y,w,h,size,tint,bold,align)
	local node=box(parent,"Label",x,y,w,h,nil,"TextLabel")
	lettering(node,txt,size,tint,bold)
	node.TextXAlignment=align or Enum.TextXAlignment.Left
	return node
end
local function button(parent,name,txt,x,y,w,h,primary,fn)
	local b=box(parent,name,x,y,w,h,if primary then gold else color("324642"),"TextButton")
	round(b,7)
	lettering(b,txt,17,if primary then ink else cream,true)
	b.Activated:Connect(fn)
	return b
end
local function pose(E,p)
	return F(p.x,E.height(p.x,p.z),p.z)*CFrame.Angles(0,if p.z>9 then math.pi else 0,0)
end

return function(scene,E,send,cancel,hud)
	local api={}
	local cam=workspace.CurrentCamera
	local gui=Instance.new("ScreenGui")
	gui.DisplayOrder=12 gui.Name="Market" gui.ResetOnSpawn=false
	gui.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.Parent=player.PlayerGui
	local veil=box(gui,"Shade",0,0,1,1,color("07100F"),"TextButton")
	veil.Size=UDim2.fromScale(1,1) veil.Text="" veil.AutoButtonColor=false
	veil.BackgroundTransparency=.45 veil.Visible=false veil.Modal=true
	local panel=box(gui,"Ledger",0,0,526,375,ink)
	round(panel,13) panel.Active=true panel.Visible=false
	panel.AnchorPoint=Vector2.new(.5,.5) panel.Position=UDim2.fromScale(.5,.5)
	local scale=Instance.new("UIScale",panel)
	box(panel,"Brass",24,0,75,3,gold)
	local title=line(panel,"",24,14,378,39,26,cream,true)
	local sub=line(panel,"",24,57,478,24,16,muted)
	local page=box(panel,"Rows",0,89,526,278)
	local bar=box(gui,"Placement",0,0,404,103,ink)
	round(bar,10) bar.AnchorPoint=Vector2.new(.5,1) bar.Position=UDim2.new(.5,0,1,-9)
	local scaleBar=Instance.new("UIScale",bar)
	local tip=line(bar,"",9,6,386,33,16,cream,true,Enum.TextXAlignment.Center)
	bar.Visible=false
	local function resize()
		local size=gui.AbsoluteSize
		scale.Scale=math.min(1.42,(size.X-18)/526,(size.Y-20)/375)
		scaleBar.Scale=math.min(1.38,(size.X-16)/404,if input.TouchEnabled then size.X*.57/404 else 1.15)
	end
	resize() gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	local models={}
	local hits={}
	local data,stock,mode,preview,shadow,point,oldCam,oldFocus,oldType,oldFov
	local waiting,locked,valid,footprint
	local piles={}
	local function display(p,key)
		local model=models[key]
		model:PivotTo(pose(E,p))
	end
	for _,key in {"Sell","Shop"} do
		local m=make(nil,key)
		models[key]=m
		local hit=Instance.new("Part")
		hit.Name="CounterHit"
		hit.Size=V(9.6,6.6,5.1) hit.CFrame=F(0,3.3,0)
		hit.Anchored=true hit.CanCollide=false hit.CanTouch=false
		hit.Transparency=1 hit.CastShadow=false hit.Parent=m
		hits[hit]=key
		m.WorldPivot=F()
	end
	local rayParams=RaycastParams.new()
	rayParams.FilterType=Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances={models.Sell,models.Shop}
	local function root()
		return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	end
	local function close()
		mode=nil panel.Visible=false veil.Visible=false
		if preview then
			models[preview].Parent=scene
			shadow:Destroy() shadow=nil
			bar.Visible=false preview=nil point=nil waiting=nil
			cam.CFrame=oldCam cam.Focus=oldFocus cam.FieldOfView=oldFov cam.CameraType=oldType
		end
	end
	api.close=close
	function api:blocked() return mode~=nil or preview~=nil end
	veil.Activated:Connect(close)
	button(panel,"Close","×",455,14,48,42,false,close)
	local function position(x,z)
		point=Vector2.new(x,z)
		local why
		valid,why=E.valid(stock,data.stations,preview,point.X,point.Y,piles)
		shadow:PivotTo(pose(E,{x=x,z=z}))
		shadow.PlacementTint.FillColor=if valid then color("62C6A0") else color("F25437")
		shadow.PlacementTint.OutlineColor=shadow.PlacementTint.FillColor
		for _,p in ipairs(footprint) do p.Color=shadow.PlacementTint.FillColor end
		tip.Text=why or (if locked then "Место выбрано • "..names[preview] else "Укажи место на столе")
		tip.TextColor3=if valid then cream else color("FF9F84")
	end
	local function move(key)
		if not root() then return end
		close() cancel()
		preview=key
		oldCam,oldFocus,oldType,oldFov=cam.CFrame,cam.Focus,cam.CameraType,cam.FieldOfView
		cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=58
		models[key].Parent=nil
		shadow=models[key]:Clone()
		shadow:PivotTo(F())
		shadow.Name="Preview"
		for _,p in ipairs(shadow:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Transparency=math.max(p.Transparency,.55) p.CastShadow=false
			elseif p:IsA("SurfaceGui") then p.Enabled=false end
		end
		local tint=Instance.new("Highlight")
		tint.Name="PlacementTint" tint.FillTransparency=.52 tint.Adornee=shadow tint.Parent=shadow
		footprint={}
		for i=1,5 do
			local p=Instance.new("Part")
			p.Name="Footprint"
			p.Material=Enum.Material.Neon
			p.Transparency=if i==5 then .72 else .07
			p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
			local side=if i%2==1 then 1 else -1
			p.Size=if i==5 then V(10,.035,5.6) elseif i<=2 then V(10,.11,.14) else V(.14,.11,5.6)
			p.CFrame=if i==5 then F(0,.1,0) elseif i<=2 then F(0,.13,2.8*side) else F(5*side,.13,0)
			p.Parent=shadow
			table.insert(footprint,p)
		end
		shadow.WorldPivot=F()
		shadow.Parent=scene
		local pos=root().Position
		locked=false bar.Visible=true
		position(pos.X+7,if pos.Z<0 then -17 else 17)
	end
	button(bar,"Cancel","Отмена",12,46,153,46,false,close)
	button(bar,"Confirm","Установить",175,46,217,46,true,function()
		if not preview or not valid or waiting then return end
		waiting=os.clock() send("move",preview,point)
	end)
	local function pick(px)
		local ray=cam:ViewportPointToRay(px.X,px.Y)
		if ray.Direction.Y>=-.01 then return end
		local p=ray.Origin+ray.Direction*((.1-ray.Origin.Y)/ray.Direction.Y)
		position(p.X,p.Z)
	end
	local fill,lastNear,checkAt=nil,nil,0
	function api:step(pos)
		if mode and os.clock()>checkAt then
			checkAt=os.clock()+.18
			if mode=="List" then
				local dist=math.floor(pos.X/2).."/"..math.floor(pos.Z/2)
				if lastNear~=dist then lastNear=dist fill() end
			else
				local near=E.near(pos,data.stations[mode])
				if near~=lastNear then fill() end
			end
		end
		if not preview then return end
		-- Stay below the beams and clear of cabinets on both sides.
		local focus=V(math.clamp(pos.X,-32,3632),0,math.clamp(pos.Z,-28,28))
		cam.CFrame=CFrame.lookAt(focus+V(0,44,7),focus)
		cam.Focus=F(focus)
		if waiting and os.clock()-waiting>3 then waiting=nil end
		if not locked and not input.TouchEnabled then pick(input:GetMouseLocation()) end
	end
	function api:placed(ok,why)
		waiting=nil
		if ok then close() hud:notice("Прилавок установлен")
		else tip.Text=why or "Выбери другое место" end
	end
	local open
	function api:input(px,pencil)
		if preview then
			if not waiting then locked=true pick(px) end
			return true
		end
		if mode then return true end
		local ray=cam:ViewportPointToRay(px.X,px.Y)
		local hit=workspace:Raycast(ray.Origin,ray.Direction*90,rayParams)
		if hit and hits[hit.Instance] then
			local _,tool=pencil:pick(ray)
			if tool and (tool.Position-ray.Origin).Magnitude<hit.Distance then return false end
			open(hits[hit.Instance]) return true
		end
		return false
	end
	function api:setPiles(list)
		piles=list
		if preview and point then position(point.X,point.Y) end
	end
	local function distance(key)
		local p=data.stations[key]
		local c=root()
		if not c then return 999,false end
		return math.ceil((c.Position-V(p.x,3,p.z)).Magnitude/3.6),E.near(c.Position,p)
	end
	fill=function(feedback)
		page:ClearAllChildren()
		local used,capacity=E.count(data.inventory),E.effect(data,"Bag")
		title.Text=names[mode] or "Мои прилавки"
		sub.Text=feedback or ("Сумка   "..used.." / "..capacity.."       •       Монеты   "..data.coins)
		sub.TextColor3=if feedback then gold else muted
		if mode=="List" then
			for i,key in ipairs({"Sell","Shop"}) do
				local dist,near=distance(key)
				local y=6+(i-1)*96
				local block=box(page,key,20,y,486,86,color("203331")) round(block,7)
				line(block,names[key],13,12,168,30,19,cream,true)
				line(block,if near then "Рядом" else dist.." м до стойки",13,45,165,23,15,muted)
				button(block,"Move","Перенести",183,18,140,51,false,function() move(key) end)
				button(block,"Open","Открыть",333,18,140,51,true,function() open(key) end)
			end
			line(page,"Подойди к стружке, чтобы собрать её в сумку.",23,208,480,42,16,muted)
			return
		end
		local key=mode
		local dist,near=distance(key)
		lastNear=near
		if not near then
			line(page,"До прилавка  "..dist.." м",25,21,468,49,26,cream,true)
			line(page,"Подойди ближе или перенеси прилавок к себе.",25,79,472,38,17,muted)
		elseif key=="Sell" then
			local right=Enum.TextXAlignment.Right
			for i,label in {"Материал","В сумке","Цена","Сумма"} do
				local x=({26,199,291,395})[i]
				line(page,label,x,0,if i==1 then 160 else 98,22,14,muted,false,if i==1 then nil else right)
			end
			for i,k in ipairs(E.stocks) do
				local y=25+(i-1)*41
				local q=data.inventory[k]
				local row=box(page,k,23,y,480,40,if i%2==1 then color("203331") else nil)
				local hue=({Wood="D8A36A",Graphite="080808",Paint="4D9874",Gold="F6C039"})[k]
				round(box(row,"Sample",9,13,14,14,color(hue)),7)
				line(row,names[k],34,0,135,40,17,cream,true)
				for j,n in ipairs({q,E.prices[k],q*E.prices[k]}) do
					line(row,tostring(n),({176,268,372})[j],0,98,40,17,if j==3 then gold else cream,j==3,right)
				end
			end
			button(page,"SellAll","Продать всё   •   "..E.value(data.inventory),200,205,302,52,true,function() send("sell") end)
		else
			for i,k in ipairs(E.order) do
				local n=data.levels[k]
				local spec=E.upgrades[k]
				local function effect(j)
					local v=spec.effects[j+1]
					return if k=="Plane" then "×"..v else tostring(v)
				end
				local price=spec.costs[n+1]
				local row=box(page,k,23,3+(i-1)*65,480,60,color("203331")) round(row,6)
				line(row,names[k].."    "..n.." / "..#spec.costs,13,3,242,29,18,cream,true)
				local value=effect(n)..(if price then "    →    "..effect(n+1) else "")
				line(row,value,13,30,240,24,16,muted)
				button(row,"Buy",if price then "Купить   •   "..price else "Максимум",264,8,207,44,
					price~=nil and price<=data.coins,function() if price then send("buy",k,n) end end)
			end
			button(page,"Back","Все прилавки",200,205,302,52,false,function() open("List") end)
		end
		button(page,"Move","Перенести",23,205,165,52,false,function() move(key) end)
	end
	open=function(key)
		if not data or preview then return end
		cancel() mode=key checkAt=os.clock()+.45
		panel.Visible=true veil.Visible=true
		fill()
	end
	function api:open() open("List") end
	function api:refresh(d,t,msg)
		local previous=data
		data,stock=d,t
		for k,p in pairs(d.stations) do
			local last=previous and previous.stations[k]
			if not last or last.x~=p.x or last.z~=p.z then display(p,k) end
			if k~=preview then models[k].Parent=scene end
		end
		if mode then fill(msg) elseif msg then hud:notice(msg) end
	end
	local status=line(gui,"",0,0,418,21,15,color("FFC393"),true,Enum.TextXAlignment.Center)
	status.AnchorPoint=Vector2.new(.5,0) status.Position=UDim2.fromScale(.5,.31)
	function api:warning(msg) status.Text=msg or "" end
	return api
end
