local Core=game:GetService("ReplicatedStorage").Pencil
local C=require(Core.Craft)
local W=require(Core.Work)
local Mesh=require(script.Parent.Mesh)
local tr=require(script.Parent.Locale)
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local ink,brass,cream="203949","F4B13D","FFF1CA"
local wood=Enum.Material.Wood
local metal=Enum.Material.Metal

-- Local coordinates: the customer is on +Z. One fixed-size coloured mesh
-- contains the turned, cast and folded details. The joinery uses native wood.
local function foundry()
	local raw={v={},f={},c={},smoothingGroups={}}
	local palette={}
	local function point(p)
		local a=raw.v
		local i=#a
		a[i+1],a[i+2],a[i+3]=p.X,p.Y,p.Z
		return i/3+1
	end
	local function tri(a,b,c,col,group)
		local k=palette[col]
		if not k then
			k=#raw.c+1
			raw.c[k]=tonumber(col,16)
			palette[col]=k
		end
		local f=raw.f
		local i=#f
		f[i+1],f[i+2],f[i+3],f[i+4]=a,b,c,k
		raw.smoothingGroups[i/4+1]=group or 0
	end
	local function quad(a,b,c,d,col,group)
		tri(a,b,c,col,group)
		tri(a,c,d,col,group)
	end
	local function join(a,b,col,group)
		for j=1,#a do
			local k=j%#a+1
			quad(a[j],a[k],b[k],b[j],col,group)
		end
	end
	local function lid(row,origin,col,front)
		local mid=point(origin)
		for i=1,#row do
			local a,b=row[i],row[i%#row+1]
			if front then tri(mid,a,b,col,6) else tri(mid,b,a,col,7) end
		end
	end
	-- Each section gives the axis offset, radius and finish of the incoming band.
	local function turn(pose,steps,profile)
		local prev
		for i,ring in ipairs(profile) do
			local row={}
			for j=0,steps-1 do
				local a=2*math.pi*j/steps
				row[j+1]=point(pose*v(ring[2]*math.cos(a),ring[2]*math.sin(a),ring[1]))
			end
			if prev then join(prev,row,ring[3],ring[4] or 1)
			else lid(row,pose*v(0,0,ring[1]),ring[3],false) end
			if i==#profile then lid(row,pose*v(0,0,ring[1]),ring[3],true) end
			prev=row
		end
	end
	local function disc(pose,r,t,col,n)
		turn(pose,n or 16,{{-.5*t,r,col},{.5*t,r,col}})
	end
	local function plate(pose,w,h,d,r,bevel,side,face)
		local function loop(z,cut)
			local row={}
			for j=0,3 do
				local cx=(if j==0 or j==3 then 1 else -1)*(w/2-r)
				local cy=(if j<=1 then 1 else -1)*(h/2-r)
				for k=0,3 do
					local a=(j+k/3)*math.pi/2
					row[#row+1]=point(pose*v(cx+(r-cut)*math.cos(a),cy+(r-cut)*math.sin(a),z))
				end
			end
			return row
		end
		local first=loop(-d/2,0)
		local mid=loop(d/2-bevel,0)
		local last=loop(d/2,bevel)
		lid(first,pose*v(0,0,-d/2),side,false)
		join(first,mid,side,1)
		join(mid,last,face,2)
		lid(last,pose*v(0,0,d/2),face,true)
	end
	-- A folded canvas with a continuous rolled edge and nine hanging scallops.
	local function shade()
		local vertex=point
		local function clothPoint(p) return vertex(p+v(0,.42,0)) end
		local path={{7.99,-1.92},{8.01,-1.32},{7.97,-.61},{7.83,.08},{7.61,.71},{7.35,1.32},{7.26,1.54}}
		for j=-4,4 do
			local x=j*.86
			local cloth=if j%2==0 then "137368" else "FAE5B5"
			local hem=if j%2==0 then "0A5047" else "DBB279"
			local left,right={},{}
			for i,p in ipairs(path) do
				left[i]=clothPoint(v(x-.43,p[1],p[2]))
				right[i]=clothPoint(v(x+.43,p[1],p[2]))
				if i>1 then
					quad(left[i-1],left[i],right[i],right[i-1],cloth,1)
					quad(right[i-1],right[i],left[i],left[i-1],hem,2)
				end
			end
			local a,b,c
			for i=0,8 do
				local u=i/8
				local px=x-.43*math.cos(u*math.pi)
				local y=7.08-.32*math.sin(u*math.pi)
				local h=clothPoint(v(px,7.26,1.54))
				local m=clothPoint(v(px,y+.048,1.58))
				local l=clothPoint(v(px,y,1.58))
				if i>0 then
					quad(a,b,m,h,cloth,3)
					quad(b,c,l,m,hem,4)
					quad(h,m,b,a,hem,5)
					quad(m,l,c,b,hem,5)
				end
				a,b,c=h,m,l
			end
		end
	end
	-- A thin wood curl wound around a local axis, with darker cut edges.
	local function shaving(pose,r,width,col)
		local a,b
		for i=0,19 do
			local ang=i*.39
			local radius=r*(.48+i*.028)
			local x,y=math.cos(ang)*radius,math.sin(ang)*radius
			local u=point(pose*v(x,y,-width/2+i*.006))
			local w=point(pose*v(x,y,width/2+i*.006))
			if i>0 then
				quad(a,u,w,b,col,1)
				quad(b,w,u,a,"BC6B28",2)
			end
			a,b=u,w
		end
	end
	local function tick(p,w,h,col)
		quad(point(p*v(-w/2,-h/2,0)),point(p*v(w/2,-h/2,0)),
			point(p*v(w/2,h/2,0)),point(p*v(-w/2,h/2,0)),col)
	end
	return raw,turn,disc,plate,shade,shaving,tick
end

local function market(group)
	local m=C.model(group,"sell")
	local base=cf(W.sell.X,0,W.sell.Z)*rot(0,.8,0)
	local raw,turn,disc,plate,shade,shaving,tick=foundry()
	local up=rot(-math.pi/2,0,0)
	local side=rot(0,math.pi/2,0)
	local evergreen,jade,mint="103B35","156453","45947A"
	local coal,honey,gold,light="28242A","A55822","EBAB48","FFE294"
	local walnut,oak,edge="67351C","B36A32","DA934E"
	local function timber(name,x,y,z,w,h,d,col,angle)
		local p=C.part(m,name,v(w,h,d),base*cf(x,y,z)*rot(0,0,angle or 0),col,wood)
		if math.min(w,h,d)<.15 then p.CastShadow=false end
		return p
	end
	-- Preserve the exact collision boxes used by the original moving shop.
	for _,info in ipairs({{2.05,6.44,1.69,3.3},{3.18,7.25,.25,4.03}}) do
		local p=C.part(m,"Counter collision",v(info[2],info[3],info[4]),base*cf(0,info[1],0),"FFFFFF",nil,true)
		p.Transparency=1
		p.CastShadow=false
	end
	-- Low timber chassis and four iron tyres on brass hubs.
	timber("Chassis",0,1.24,0,6.82,.33,3.55,walnut)
	timber("Cabinet",0,2.1,0,6.46,1.5,3.23,evergreen)
	for _,x in ipairs({-2.59,2.59}) do
		for _,s in ipairs({-1,1}) do
			local p=cf(x,.75,s*1.72)*rot(0,if s<0 then math.pi else 0,0)
			turn(p,16,{{-.18,.66,coal},{-.11,.75,coal},{.11,.75,"373436"},{.18,.68,coal},{.18,.52,"554136",2},{.2,.48,honey},{.206,.4,gold},{.206,.28,jade,2},{.26,.24,evergreen},{.28,.15,gold},{.3,.13,light}})
		end
	end
	for _,s in ipairs({-1,1}) do
		local x=s*3.12
		timber("Stile",x,2.15,1.65,.32,1.57,.23,oak)
		timber("Canopy post",x,5.61,-1.47,.36,5.38,.37,oak)
		timber("Rebate",x,5.51,-1.27,.23,4.23,.05,edge)
		timber("Knee brace",x-s*.41,5.39,-1.45,.21,1.38,.26,walnut,s*.73)
		for _,y in ipairs({3.48,5.76,7.75}) do
			plate(cf(x,y,-1.46),.46,.21,.46,.05,.024,honey,gold)
		end
		for i=0,3 do
			timber("Side board",s*3.24,2.11,-1.18+.79*i,.12,1.43,.76,if i%2==0 then jade else "1E705B")
		end
		C.rod(m,base*v(s*3.29,6.96,-1.36),base*v(s*3.62,7.675,1.32),.125,walnut,metal)
	end
	-- Framed, textured drawer faces with cast cup pulls.
	for j=-1,1 do
		local x=j*1.97
		timber("Drawer",x,2.15,1.666,1.916,1.27,.14,jade)
		timber("Field",x,2.14,1.746,1.59,.94,.045,"23775C")
		plate(cf(x,2.26,1.78),.89,.34,.10,.135,.04,honey,gold)
		plate(cf(x,2.22,1.846),.63,.18,.12,.08,.04,walnut,honey)
		for _,dx in ipairs({-.34,.34}) do disc(cf(x+dx,2.26,1.84),.038,.036,light,8) end
	end
	timber("Apron",0,2.92,0,6.97,.29,3.78,walnut)
	timber("Counter top",0,3.158,0,7.25,.291,4.03,oak)
	timber("Front edge",0,3.195,2.027,7.26,.169,.069,edge)
	timber("Rear rail",0,4.04,-1.58,6.2,1.48,.21,walnut)
	for j=-4,4 do
		timber("Wainscot",j*.648,4.04,-1.435,.626,1.49,.14,if j%2==0 then "94512A" else "A65D30")
	end
	timber("Rear capping",0,4.82,-1.47,6.12,.13,.43,edge)
	-- Enamel fascia under a sewn striped canopy.
	timber("Header",0,8.01,-1.41,7.39,.67,.56,walnut)
	timber("Front spar",0,7.68,1.305,7.53,.125,.116,walnut)
	shade()
	plate(cf(0,6.49,-.99),6.89,1.66,.47,.29,.085,walnut,honey)
	plate(cf(0,6.49,-.73),6.68,1.475,.12,.24,.048,gold,light)
	plate(cf(0,6.49,-.64),6.55,1.346,.09,.19,.018,evergreen,jade)
	for _,s in ipairs({-1,1}) do
		for _,y in ipairs({6.09,6.9}) do disc(cf(s*3.034,y,-.566),.064,.076,gold,10) end
	end
	local sign=C.part(m,"Shop name",v(5.85,1.2,.04),base*cf(0,6.49,-.58),"FFFFFF")
	sign.Transparency=1
	local title=C.label(sign,"",cream,nil,80)
	title.TextStrokeColor3=Color3.fromHex("09332C")
	title.TextStrokeTransparency=.1

	-- Cast iron grocer's scale. The broad weighing bowl is open at the top.
	local origin=cf(-1.15,3.307,.46)*rot(0,.085,0)
	plate(origin*cf(0,.11,0)*up,2.76,1.77,.22,.33,.079,evergreen,jade)
	plate(origin*cf(0,.244,0)*up,2.48,1.52,.092,.23,.034,honey,gold)
	turn(origin*up,24,{{.27,.748,evergreen},{.37,.78,jade},{1.19,.47,jade},{1.28,.41,mint},{1.32,.37,evergreen},{1.44,.37,honey},{1.48,.34,light}})
	local dial=origin*cf(0,.854,.547)
	turn(dial,36,{{-.38,.66,evergreen},{.06,.766,jade},{.187,.759,evergreen},{.25,.714,gold},{.265,.666,light},{.265,.615,honey,2},{.259,.587,coal},{.26,.567,"FFF2D0",2}})
	for i=-10,10 do
		local tr=dial*rot(0,0,i*.222)
		local major=i%5==0
		local a,b=if major then .145 else .074,if major then .04 else .022
		local col=if i< -6 then "BE3927" else ink
		tick(tr*cf(0,.514-a*.5,.277),b,a,col)
	end
	for _,x in ipairs({-.148,0,.148}) do
		tick(dial*cf(x,-.299,.277)*rot(0,0,.785),.075,.075,honey)
	end
	local needle=dial*rot(0,0,-.72)
	plate(needle*cf(0,.145,.302),.062,.61,.039,.023,.009,"932926","DB3725")
	disc(dial*cf(0,0,.341),.118,.06,evergreen)
	disc(dial*cf(0,0,.38),.067,.026,gold)
	turn(origin*up,28,{{1.477,.55,walnut},{1.535,.74,honey},{1.75,1.24,"DC8B34"},{1.825,1.31,gold},{1.885,1.305,light},{1.91,1.23,gold},{1.845,1.18,honey},{1.63,.69,"A96122"}})
	for i=0,5 do
		local angle=i*2.4
		local r=if i==0 then 0 else .65
		local p=origin*cf(r*math.sin(angle),if i==0 then 2.179 else 1.968,r*math.cos(angle))*rot(.23,angle+.42,.21)
		shaving(p,.26+.042*(i%3),.339,if i%2==0 then "FFCB73" else "FFE5A6")
	end
	-- A leather sample bag and three stacks of tokens on a wooden till tray.
	Mesh.clone("Bag",m,base*cf(1.95,3.312,-.21)*rot(0,-.24,0),1.25)
	plate(cf(1.85,3.369,1.29)*up,2.28,.97,.126,.14,.044,walnut,oak)
	for k,count in ipairs({3,5,2}) do
		for i=1,count do
			local x=.625*k+.522+.017*math.sin(i*2)
			local p=cf(x,3.432+.106*(i-1),1.24+.055*(k%2))*up
			turn(p,10,{{0,.268,honey},{.079,.268,gold},{.103,.242,light}})
		end
	end
	local part,mesh=Mesh.build(raw,"Market fittings")
	part:PivotTo(base)
	part.Parent=m
	return title,mesh
end

local function wagon(group,kind,tint,dark,yaw)
	local m=C.model(group,kind)
	local base=cf(W[kind].X,0,W[kind].Z)*rot(0,yaw,0)
	local function block(sz,where,col,mat,solid)
		return C.part(m,"Panel",sz,base*where,col,mat,solid)
	end
	local function disc(x,y,z,d,t,col)
		return C.round(m,v(t,d,d),base*cf(x,y,z)*rot(0,math.pi/2,0),col,metal)
	end
	for _,x in ipairs({-2.6,2.6}) do
		for _,z in ipairs({-1.42,1.42}) do
			disc(x,.77,z,1.53,.4,ink)
			disc(x,.77,z,1.03,.44,brass)
			disc(x,.77,z,.47,.52,dark)
		end
		block(v(.29,5.3,.29),cf(x,3.8,-1.21),ink,metal)
	end
	block(v(6.7,.32,3.5),cf(0,1.17,0),ink,metal)
	block(v(6.44,1.69,3.3),cf(0,2.05,0),dark,wood,true)
	for j=-1,1 do
		block(v(2.06,1.24,.12),cf(j*2.12,2.1,1.69),tint,wood)
		block(v(.7,.12,.17),cf(j*2.12,2.35,1.8),brass,metal)
	end
	block(v(6.9,.2,3.8),cf(0,2.96,0),"9F562F",wood)
	block(v(7.25,.25,4.03),cf(0,3.18,0),"F0B361",wood,true)
	block(v(6.74,2.12,.28),cf(0,4.38,-1.43),dark,wood)
	block(v(6.95,1.69,.41),cf(0,6.32,-1.1),ink)
	local sign=block(v(6.65,1.4,.15),cf(0,6.32,-.81),tint)
	local lab=C.label(sign,"",cream,nil,62)
	for _,x in ipairs({-3.13,3.13}) do
		for _,y in ipairs({5.82,6.82}) do disc(x,y,-.725,.11,.08,brass) end
	end
	block(v(6.94,.27,.87),cf(0,7.2,-1.06),"F6B465",wood)
	for j=-4,4 do
		block(v(.55,.14,.12),cf(.68*j,5.19,-1.2),brass,metal)
		if j%2==0 then
			block(v(.18,1.25,.22),cf(.68*j,4.52,-1.05),"CA763C",wood)
			block(v(.49,.43,.28),cf(.68*j,4.87,-1.02),ink,metal)
		end
	end
	Mesh.clone("Vise",m,base*cf(-2.01,3.32,.8)*rot(0,.15,0),1.2)
	Mesh.clone("Lamp",m,base*cf(2.52,3.33,-.28),.82)
	Mesh.clone("Plane",m,base*cf(.25,3.33,.75)*rot(0,math.pi/2+.24,0),.9)
	return lab
end
return function()
	local m=C.model(workspace,"Supply carts")
	local sell,fittings=market(m)
	local shop=wagon(m,"shop","D55837","863D32",1.58)
	m.WorldPivot=CFrame.identity
	return {
		model=m,
		mesh=fittings,
		language=function(lang)
			sell.Font=if lang=="ru" then Enum.Font.GothamBold else Enum.Font.FredokaOne
			sell.Text=tr(lang,"sell")
			shop.Text=tr(lang,"shop")
		end,
	}
end
