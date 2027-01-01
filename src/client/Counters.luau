-- Travelling counters. +Z faces the customer. Each assembly is timber
-- with one fixed mesh for the cast, spun and turned fittings.
local C=require(game.ReplicatedStorage.Pencil.Craft)
local Mesh=require(script.Parent.Mesh)
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local up,side=rot(-pi/2,0,0),rot(0,pi/2,0)
local wood,metal=Enum.Material.Wood,Enum.Material.Metal
local brass,bronze,gold,iron,steel="C59953","825630","F3D28B","282B29","B4B4AA"
local walnut,oak,honey="52311F","96603B","BE8C52"
local dark,green="182C29","244C42"
local top=3.4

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
				for k=0,2 do
					local a=(j+k/2)*math.pi/2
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
	-- A thin wood curl wound around a local axis, with darker cut edges.
	local function shaving(pose,r,width,col)
		local a,b
		for i=0,15 do
			local ang=i*.47
			local radius=r*(.48+i*.034)
			local x,y=math.cos(ang)*radius,math.sin(ang)*radius
			local u=point(pose*v(x,y,-width/2+i*.006))
			local w=point(pose*v(x,y,width/2+i*.006))
			if i>0 then
				quad(a,u,w,b,col,1)
				quad(b,w,u,a,"916336",2)
			end
			a,b=u,w
		end
	end
	local function tick(p,w,h,col)
		quad(point(p*v(-w/2,-h/2,0)),point(p*v(w/2,-h/2,0)),
			point(p*v(w/2,h/2,0)),point(p*v(-w/2,h/2,0)),col)
	end
	local function bar(a,b,r,col,n)
		disc(CFrame.lookAt((a+b)*.5,b),r,(a-b).Magnitude,col,n or 8)
	end
	return {raw=raw,turn=turn,disc=disc,plate=plate,shaving=shaving,tick=tick,bar=bar}
end

local function bench(model,kit,sell)
	local function cut(name,q,w,h,d,c,mat)
		local part=C.part(model,name,v(w,h,d),q,c,mat or wood)
		if math.min(w,h,d)<.12 then part.CastShadow=false end
		return part
	end
	local enamel=if sell then green else "53312A"
	local frame=if sell then walnut else "6A4025"
	local drawer=if sell then "74442B" else oak
	-- The cabinet rides on black rubber casters. The workbench has
	-- through legs, ferrules and a low shelf of spare planing stock.
	if sell then
		for _,x in {-3.71,3.71} do
			for _,s in {-1,1} do
				local q=cf(x,.43,1.66*s)*rot(0,if s==1 then 0 else pi,0)
				kit.turn(q,16,{{-.18,.35,iron},{-.12,.43,"161615"},{.12,.43,iron},
					{.18,.37,"383835"},{.19,.27,bronze,2},{.2,.20,dark},{.245,.108,brass}})
				cut("Caster bracket",q*cf(0,.27,-.015),.35,.42,.4,iron,metal)
			end
		end
		cut("Plinth",cf(0,.94,0),8.65,.24,4.06,frame)
		cut("Recess",cf(0,1.965,0),8.28,1.84,3.79,"271912")
		for _,s in {-1,1} do
			cut("Raised end",cf(4.17*s,1.98,0),.15,1.58,3.39,drawer)
			for _,a in {-1,1} do
				cut("Stile",cf(4.04*s,1.99,a*1.89),.37,1.87,.29,frame)
			end
		end
	else
		for _,x in {-3.87,3.87} do
			for _,z in {-1.65,1.65} do
				cut("Leg",cf(x,1.51,z),.57,2.89,.57,oak)
				kit.plate(cf(x,.17,z)*up,.64,.64,.34,.075,.028,iron,"4E514C")
			end
			cut("Stretcher",cf(x,.86,0),.4,.46,3.3,frame)
		end
		cut("Lower shelf",cf(0,.79,0),7.62,.24,3.47,frame)
		for j=0,3 do
			cut("Beech offcut",cf(-.95+j*.38,1.016+.209*j,.69)*rot(0,.037*j,0),
				4.86-j*.37,.207,1.49,if j%2==0 then "D2A974" else honey)
		end
		cut("Drawer housing",cf(0,2.43,0),7.43,1.06,3.83,"342117")
	end
	-- Solid wood drawer faces, shadow gaps and rolled brass cup pulls.
	local columns,rows=if sell then 4 else 2,if sell then 3 else 1
	local pitch=if sell then 1.89 else 3.55
	for i=1,columns do
		for j=1,rows do
			local x=(i-(columns+1)/2)*pitch
			local y=if sell then .77+j*.59 else 2.43
			local q=cf(x,y,1.989)
			cut("Drawer",q,pitch-.055,if sell then .545 else .94,.168,drawer)
			local width=if sell then .68 else 1.15
			kit.plate(q*cf(0,.025,.104),width,.246,.072,.089,.017,bronze,brass)
			kit.plate(q*cf(0,-.015,.15),width-.16,.118,.053,.05,.009,walnut,iron)
			kit.plate(q*cf(0,.074,.197)*rot(-.26,0,0),width-.12,.099,.18,.04,.019,bronze,brass)
		end
	end
	cut("Apron",cf(0,2.939,0),8.92,.17,4.29,frame)
	cut("Inlay",cf(0,3.038,0),9.015,.058,4.47,bronze,metal)
	cut("Top",cf(0,3.23,0),9.29,.34,4.68,if sell then oak else honey)
	cut("Rounded edge",cf(0,3.223,2.346),9.29,.156,.054,if sell then honey else oak)
	for _,s in {-1,1} do
		local x=4.02*s
		if sell then
			kit.turn(cf(x,top,-1.873)*up,12,{{0,.225,bronze},{.09,.216,brass},{.17,.16,bronze},
				{.29,.16,brass},{.4,.1,bronze},{2.69,.1,brass},{2.76,.16,bronze},
				{2.91,.16,brass},{3.04,.205,bronze}})
		else
			cut("Rail post",cf(x,4.94,-1.873),.36,3.1,.45,frame)
			cut("Corner shoe",cf(x,3.63,-1.873),.45,.46,.51,iron,metal)
		end
	end
	local sign=cf(0,7.04,-1.856)
	cut("Pediment",sign,8.91,1.4,.57,frame)
	cut("Crown",sign*cf(0,.771,0),9.2,.142,.846,if sell then walnut else oak)
	cut("Lower bead",sign*cf(0,-.723,0),9.04,.099,.69,bronze,metal)
	cut("Brass surround",sign*cf(0,0,.309),8.6,1.253,.072,brass,metal)
	local face=cut("Lettering",sign*cf(0,0,.355),8.47,1.13,.052,enamel,Enum.Material.SmoothPlastic)
	for _,x in {-3.99,3.99} do
		for _,y in {-.36,.36} do kit.disc(sign*cf(x,y,.385),.051,.045,gold,8) end
	end
	local label=C.label(face,if sell then "ПРОДАЖА" else "МАСТЕРСКАЯ","FFE3A0",Enum.NormalId.Back,52)
	label.Size=UDim2.fromScale(.85,.76)
	label.Position=UDim2.fromScale(.075,.12)
	label.Parent.LightInfluence=.31
	label.Parent.MaxDistance=98
	label.Parent.Active=false
	return cut
end

local function balance(kit,cut)
	local turn,plate,disc,bar=kit.turn,kit.plate,kit.disc,kit.bar
	local origin=cf(0,top,-.27)
	plate(origin*cf(0,.11,0)*up,2.26,1.69,.22,.33,.045,iron,dark)
	plate(origin*cf(0,.238,0)*up,2.01,1.49,.08,.23,.024,bronze,brass)
	turn(origin*up,16,{{.27,.64,dark},{.38,.54,green},{.4,.41,bronze},{.44,.408,brass},
		{.53,.28,bronze},{.68,.22,brass},{.77,.27,gold},{.84,.184,bronze},
		{2.13,.136,brass},{2.21,.176,gold},{2.26,.17,bronze},{2.42,.235,brass},{2.7,.215,bronze}})
	-- A slightly off-centre balance. The crossbeam and the two pan
	-- suspension points share the same tilt, the pans remain level.
	local beam=origin*cf(0,2.61,.26)*rot(0,0,.044)
	plate(beam,5.23,.14,.145,.065,.018,bronze,brass)
	for _,s in {-1,1} do
		bar(beam*v(0,.21,0),beam*v(2.42*s,0,0),.042,gold)
		disc(beam*cf(2.45*s,0,.016),.126,.196,bronze,12)
		disc(beam*cf(2.45*s,0,.138),.064,.066,gold,10)
	end
	local dial=origin*cf(0,2.61,.47)
	turn(dial,26,{{-.087,.34,iron},{.036,.35,brass},{.05,.316,gold},{.062,.295,bronze},{.062,.269,"F7E5BC",2}})
	for i=-5,5 do
		kit.tick(dial*rot(0,0,i*.311)*cf(0,.214,.072),.018,if i%2==1 then .058 else .089,iron)
	end
	kit.tick(dial*rot(0,0,-.24)*cf(0,.078,.084),.026,.279,"A43122")
	disc(dial*cf(0,0,.095),.051,.04,brass,10)
	local function weight(q,r)
		turn(q*up,12,{{0,r,bronze},{.06,r,brass},{1.35*r,r,"AA7E43"},{1.5*r,.87*r,gold},
			{1.55*r,.35*r,bronze},{1.96*r,.35*r,brass},{2.07*r,.56*r,gold},{2.31*r,.54*r,brass}})
	end
	for _,s in {-1,1} do
		local pin=beam*v(2.45*s,-.062,0)
		local pan=cf(pin-v(0,1.85,0))
		turn(pan*up,24,{{0,.435,bronze},{.064,.671,brass},{.227,1.05,"A87B41"},{.353,1.22,brass},
			{.395,1.23,gold},{.419,1.19,brass},{.346,1.152,bronze},{.255,1.043,brass},
			{.113,.66,"CCA561"},{.09,.46,bronze}})
		for j=0,2 do
			local pivot=pan*rot(0,j*2*pi/3,0)*cf(0,.373,-1.196)
			bar(pin,pivot.Position,.025,brass,6)
			disc(pivot,.066,.094,gold,8)
		end
		if s<0 then
			for i=0,6 do
				local angle=2.4*i
				local d=if i==0 then 0 else .646
				local q=pan*cf(d*math.sin(angle),if i==0 then .632 else .43,d*math.cos(angle))
				kit.shaving(q*rot(.18,angle,.51*i),.32,.38,if i%2==0 then "FFDC94" else honey)
			end
		else
			weight(pan*cf(-.33,.102,0),.307)
			weight(pan*cf(.294,.096,-.12),.258)
		end
	end
	local tray=cf(2.59,top,1.73)*rot(0,-.05,0)
	plate(tray*cf(0,.056,0)*up,2.7,.95,.112,.14,.038,walnut,oak)
	for i=1,4 do weight(tray*cf((i-2.5)*.597,.113,0),.131+i*.037) end
	-- Bookcloth cover, ivory leaves, ruled columns and a fountain pen.
	local book=cf(-2.51,top,1.666)*rot(0,.082,0)
	cut("Ledger",book*cf(0,.051,0),2.65,.102,1.06,dark,Enum.Material.Fabric)
	for _,s in {-1,1} do
		local page=book*cf(s*.639,.155,0)*rot(0,0,.054*s)
		cut("Leaves",page,1.268,.111,1.004,"E6D0A7",Enum.Material.SmoothPlastic)
		for i=0,4 do kit.tick(page*cf(0,.061,-.375+.18*i)*up,1.063,.014,bronze) end
		kit.tick(page*cf(.299,.062,0)*up,.018,.884,"A1513D")
	end
	bar(book*v(.124,.275,.337),book*v(1.46,.262,-.013),.061,iron)
	bar(book*v(1.228,.266,.046),book*v(1.29,.265,.032),.065,brass)
end

local function workshop(kit,cut)
	local turn,plate,disc,bar=kit.turn,kit.plate,kit.disc,kit.bar
	local blue,cast="30454B","1E3032"
	-- Wall rack of mortise chisels, a mallet, square and marking gauge.
	cut("Tool board",cf(0,4.87,-1.964),7.92,2.935,.25,walnut)
	for i=-5,5 do
		cut("Slat",cf(i*.69,4.87,-1.808),.668,2.83,.08,if i%2==1 then oak else "895333")
	end
	cut("Rack",cf(0,4.89,-1.681),7.68,.301,.214,honey)
	for i=0,4 do
		local x=-1.52+i*.62
		local h=cf(x,4.33,-1.432)
		turn(h*up,10,{{.18,.065,steel},{.678,.073,"898986"},{.703,.144,brass},{.802,.144,bronze},
			{.861,.113,walnut},{1.382,.173,if i%2==1 then "AA6B35" else "824329"},
			{1.493,.158,honey},{1.535,.127,walnut}})
		local w=.165+.047*i
		plate(h*cf(0,-.076,0),w,.696,.105,.034,.014,iron,steel)
		kit.tick(h*cf(0,-.386,.055),w-.024,.036,"E9E9DF")
		disc(h*cf(0,.565,0)*up,.147,.116,bronze,10)
	end
	local mallet=cf(-2.798,3.825,-1.396)*rot(0,0,.041)
	turn(mallet*up,10,{{0,.114,walnut},{.08,.146,oak},{.87,.102,honey},{2.11,.095,oak}})
	turn(mallet*cf(0,1.774,0)*side,12,{{-.643,.287,walnut},{-.582,.356,honey},{-.474,.356,bronze},
		{-.392,.356,brass},{.393,.356,honey},{.474,.356,bronze},{.588,.356,oak},{.644,.308,honey}})
	disc(mallet*cf(0,1.061,0)*up,.165,.084,bronze,10)
	local square=cf(1.622,4.855,-1.381)
	plate(square,.32,2.111,.132,.032,.01,iron,steel)
	for i=0,12 do
		kit.tick(square*cf(.092,-.948+i*.121,.068),if i%3==0 then .123 else .066,.02,iron)
	end
	plate(square*cf(.574,.756,.1),1.558,.311,.172,.051,.011,walnut,honey)
	for _,x in {-.08,1.238} do disc(square*cf(x,.756,.197),.075,.03,brass,10) end

	-- Swivelling machinist's vice. The steel jaws hold a small board.
	local vise=cf(-2.874,top,.747)*rot(0,.075,0)
	turn(vise*up,18,{{0,1.01,iron},{.125,1.02,blue},{.176,.932,steel},
		{.216,.891,iron},{.304,.828,cast},{.637,.653,blue}})
	plate(vise*cf(0,.668,.086),1.058,.579,1.92,.17,.047,cast,blue)
	plate(vise*cf(0,.811,.51),.83,.411,1.54,.103,.038,iron,steel)
	for _,s in {-1,1} do
		local jaw=vise*cf(0,1.16,.172+s*.489)
		plate(jaw,1.736,.931,.54,.212,.045,cast,blue)
		plate(jaw*cf(0,.434,-s*.199),1.797,.262,.245,.045,.02,iron,steel)
		for _,x in {-.64,.64} do disc(jaw*cf(x,.112,.274),.071,.034,iron,8) end
	end
	cut("Clamped stock",vise*cf(0,1.626,.166),2.27,.656,.34,honey)
	local axle=vise*cf(0,.891,1.372)
	turn(axle,14,{{-.354,.266,iron},{-.205,.269,steel},{-.176,.207,iron},{.195,.191,steel},{.24,.15,iron}})
	local screw=axle*rot(0,0,-.221)*side
	disc(screw,.061,1.898,steel,10)
	for _,s in {-1,1} do disc(screw*cf(0,0,s*.982),.116,.13,brass,10) end

	-- A smoothing plane with a rolled sole, sloping iron, adjustment nut,
	-- a turned rosewood knob and a swept rear tote.
	local plane=cf(.387,top,1.147)*rot(0,.196,0)
	plate(plane*cf(0,.073,0)*up,3.278,1.092,.146,.241,.032,iron,steel)
	plate(plane*cf(0,.218,0)*up,3.172,1.002,.189,.212,.039,iron,dark)
	for _,s in {-1,1} do
		plate(plane*cf(0,.334,s*.448),2.721,.321,.089,.133,.027,iron,green)
	end
	local blade=plane*cf(-.19,.699,0)*rot(0,0,-.732)*up
	plate(blade,1.332,.813,.202,.089,.017,iron,steel)
	plate(blade*cf(.162,0,.132),.971,.66,.136,.16,.022,dark,bronze)
	disc(blade*cf(.148,0,.27),.155,.124,gold,12)
	turn(plane*cf(.982,0,0)*up,12,{{.29,.223,iron},{.354,.208,bronze},{.41,.148,walnut},{.545,.177,walnut},
		{.68,.258,"763C20"},{.807,.229,"8C4B2D"},{.87,.159,"72371D"},{.91,.067,brass}})
	local grip=plane*cf(-1.136,0,0)
	bar(grip*v(.1,.289,0),grip*v(.198,1.124,0),.161,walnut,12)
	plate(grip*cf(.153,1.104,0)*rot(0,0,.232),.624,.206,.32,.096,.033,walnut,"86462B")
	disc(grip*cf(.216,1.22,0)*up,.07,.07,brass,8)
	disc(grip*cf(.124,.337,0)*up,.281,.123,walnut,10)

	-- Articulated green enamel task lamp. Reflected ivory lining, no
	-- extra light or shadows from a new light source.
	local lamp=cf(3.399,top,.11)
	turn(lamp*up,16,{{0,.789,iron},{.132,.802,green},{.161,.741,brass},
		{.243,.609,dark},{.36,.166,green},{.46,.137,bronze}})
	local base=lamp*v(0,.396,0)
	local elbow=lamp*v(.492,1.761,-.14)
	local wrist=lamp*v(-.873,2.347,.254)
	for _,p in {base,elbow,wrist} do
		disc(cf(p),.164,.242,dark,12)
		disc(cf(p)*cf(0,0,.139),.082,.071,brass,10)
	end
	for _,s in {-1,1} do
		local offset=v(0,0,.071*s)
		bar(base+offset,elbow+offset,.058,brass)
		bar(elbow+offset,wrist+offset,.053,brass)
	end
	local shade=cf(wrist)*rot(0,0,-.51)*rot(pi/2,0,0)
	turn(shade,20,{{-.046,.127,brass},{.164,.137,bronze},{.209,.343,dark},{.348,.485,green},
		{.668,.764,green},{.721,.771,brass},{.753,.734,dark},{.673,.702,"E7D7B5"},
		{.37,.432,"FAE7C3"},{.34,.235,iron}})
	turn(shade,12,{{.344,.141,bronze},{.53,.168,"F7DFA7"},{.674,.25,"FFF3D1"},{.806,.216,"FFF3D1"},{.89,.089,"F7EDCF"}})
end

-- Even if the device has exhausted its editable geometry budget, keep
-- the frame supported, the sign readable and both work surfaces usable.
local function simpleHardware(m,cut,sell)
	if sell then
		for _,s in {-1,1} do
			local x=s*4.02
			C.rod(m,v(x,top,-1.873),v(x,6.32,-1.873),.285,brass,metal)
			for _,z in {-1.66,1.66} do
				C.round(m,v(.36,.86,.86),cf(s*3.71,.43,z)*side,iron,metal)
			end
			local a=v(2.45*s,5.92,0)
			for _,z in {-.92,.92} do C.rod(m,a,v(a.X,4.23,z),.053,brass,metal) end
			C.round(m,v(.12,2.1,2.1),cf(a.X,4.2,0)*rot(0,0,pi/2),brass,metal)
		end
		C.round(m,v(.18,1.5,1.5),cf(0,3.49,0)*rot(0,0,pi/2),green,metal)
		C.rod(m,v(0,top,0),v(0,6,0),.34,brass,metal)
		C.rod(m,v(-2.51,5.92,0),v(2.51,5.92,0),.144,brass,metal)
	else
		for _,x in {-3.87,3.87} do
			for _,z in {-1.65,1.65} do cut("Shoe",cf(x,.16,z),.64,.32,.64,iron,metal) end
		end
		local vise=cf(-2.874,top,.747)*rot(0,.075,0)
		C.round(m,v(.68,1.91,1.91),vise*cf(0,.34,0)*rot(0,0,pi/2),iron,metal)
		for _,s in {-1,1} do cut("Jaw",vise*cf(0,1.11,.166+s*.431),1.7,1.07,.52,green,metal) end
		for i=0,4 do
			local x=-1.52+i*.62
			C.rod(m,v(x,4.91,-1.47),v(x,5.76,-1.47),.29,honey,wood)
			cut("Chisel",cf(x,4.4,-1.47),.218,.99,.065,steel,metal)
		end
	end
end

-- Cache hardware independent of placement. A model clone shares the
-- immutable mesh data with its original, including during relocation.
local fittings={}
return function(parent,kind)
	assert(kind=="Sell" or kind=="Shop")
	local sell=kind=="Sell"
	local model=C.model(nil,kind)
	local kit=foundry()
	local cut=bench(model,kit,sell)
	if sell then balance(kit,cut) else workshop(kit,cut) end
	local entry=fittings[kind]
	if not entry then
		local ok,part,mesh=pcall(Mesh.build,kit.raw,kind.." fittings")
		if ok then
			part.Material=metal
			part.Reflectance=.027
			part:PivotTo(cf())
			entry={part=part,mesh=mesh}
			fittings[kind]=entry
		else
			warn("Counter fittings unavailable",part)
		end
	end
	if entry then entry.part:Clone().Parent=model else simpleHardware(model,cut,sell) end
	model.WorldPivot=cf()
	model.Parent=parent
	return model
end
