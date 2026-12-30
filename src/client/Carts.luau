local Core=game:GetService("ReplicatedStorage").Pencil
local C=require(Core.Craft)
local W=require(Core.Work)
local Mesh=require(script.Parent.Mesh)
local tr=require(script.Parent.Locale)
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local wood,metal=Enum.Material.Wood,Enum.Material.Metal
local brass,bronze,iron,steel="D6A75B","966332","32363A","B6B4A9"
local walnut,oak,cream="643921","BA8048","FFF1CA"
local upright,forward=rot(0,0,math.pi/2),rot(0,math.pi/2,0)

local function wagon(group,kind,tint,dark,yaw)
	local m=C.model(group,kind)
	local base=cf(W[kind].X,0,W[kind].Z)*rot(0,yaw,0)
	local function block(sz,where,col,mat,solid)
		local part=C.part(m,"Panel",sz,base*where,col,mat,solid)
		if sz.Magnitude<1.6 then part.CastShadow=false end
		return part
	end
	local function turned(pose,length,diameter,col,mat)
		local part=C.round(m,v(length,diameter,diameter),base*pose,col,mat or metal)
		if diameter<.5 then part.CastShadow=false end
	end
	local function disc(x,y,z,d,t,col)
		turned(cf(x,y,z)*forward,t,d,col)
	end
	local function spindle(x,y,z,d,h,col,mat)
		turned(cf(x,y,z)*upright,h,d,col,mat)
	end

	-- Restrained contact beneath the chassis on graphics tiers without sun shadows.
	for _,t in ipairs({{6.05,3.55,.8},{5.45,3.12,.8}}) do
		local p=block(v(t[1],.035,t[2]),cf(0,if t[1]>6 then .005 else .02,0),"2B1D13")
		p.CastShadow=false
		p.Transparency=t[3]
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType=Enum.MeshType.Sphere
		mesh.Parent=p
	end

	-- Cast undercarriage, rubber tyres, enamel wheel centres and brass axle caps.
	for _,x in ipairs({-2.52,2.52}) do
		disc(x,.64,0,.24,3.38,iron)
		for _,z in ipairs({-1.47,1.47}) do
			local patch=block(v(1.09,.025,.62),cf(x,.018,z),"2E2117")
			patch.Transparency=.64
			patch.CastShadow=false
			disc(x,.64,z,1.28,.39,"222020")
			disc(x,.64,z,.99,.42,bronze)
			disc(x,.64,z,.88,.46,dark)
			disc(x,.64,z,.37,.53,brass)
		end
	end
	block(v(6.7,.26,3.52),cf(0,1.17,0),iron,metal)
	block(v(6.62,.07,3.42),cf(0,1.33,0),bronze,metal)

	-- Only these two original solid panels take part in collision or queries.
	block(v(6.44,1.69,3.3),cf(0,2.05,0),dark,wood,true)
	block(v(7.25,.25,4.03),cf(0,3.18,0),oak,wood,true)
	block(v(6.94,.19,3.79),cf(0,2.94,0),walnut,wood)
	block(v(7.09,.055,3.91),cf(0,3.043,0),brass,metal)
	for _,s in ipairs({-1,1}) do
		block(v(.1,1.22,2.91),cf(s*3.23,2.1,0),tint,wood)
		block(v(.16,1.51,.19),cf(s*3.15,2.1,1.65),bronze,metal)
	end

	-- The merchant's filing drawers are narrower than the bench's tool drawers.
	local columns=if kind=="sell" then 3 else 2
	local pitch=6.01/columns
	for j=1,columns do
		local x=(j-(columns+1)/2)*pitch
		for _,y in ipairs({1.75,2.45}) do
			block(v(pitch-.07,.63,.15),cf(x,y,1.68),tint,wood)
			block(v(.74,.26,.055),cf(x,y,1.774),bronze,metal)
			block(v(.57,.15,.045),cf(x,y,1.809),"33251B")
			turned(cf(x,y+.07,1.84),.76,.112,brass)
		end
	end

	-- Framed enamel signs retain the original face, dimensions and localisation.
	block(v(6.95,1.69,.41),cf(0,6.32,-1.1),walnut,wood)
	block(v(6.79,1.52,.1),cf(0,6.32,-.869),brass,metal)
	local sign=block(v(6.65,1.4,.15),cf(0,6.32,-.81),tint)
	local lab=C.label(sign,"",cream,nil,62)
	for _,x in ipairs({-3.13,3.13}) do
		for _,y in ipairs({5.82,6.82}) do disc(x,y,-.725,.11,.08,brass) end
	end

	if kind=="sell" then
		-- An open brass gallery with a stepped wooden cornice and turned finials.
		block(v(7.08,.14,.72),cf(0,7.19,-1.08),dark,wood)
		block(v(7.23,.09,.83),cf(0,7.3,-1.08),walnut,wood)
		for _,x in ipairs({-3.09,3.09}) do
			spindle(x,4.43,-1.12,.19,2.26,brass)
			spindle(x,3.49,-1.12,.35,.37,bronze)
			spindle(x,5.4,-1.12,.34,.2,bronze)
			spindle(x,7.4,-1.12,.27,.15,bronze)
			C.ball(m,v(.36,.36,.36),base*cf(x,7.57,-1.12),brass,metal)
		end
		turned(cf(0,3.74,-1.12),6.12,.11,brass)

		-- Mechanical grocer's scale. The pan and dial face the same aisle as the sign.
		local cx,cy=-.91,4.17
		block(v(2.26,.14,1.78),cf(cx,3.375,.59),iron,metal)
		block(v(2.07,.08,1.6),cf(cx,3.48,.59),brass,metal)
		block(v(1.69,.23,1.39),cf(cx,3.63,.59),tint,metal)
		spindle(cx,4.2,.39,.69,1.12,dark)
		spindle(cx,4.79,.39,.33,.32,brass)
		disc(cx,cy,.93,1.49,.84,tint)
		disc(cx,cy,1.355,1.47,.15,brass)
		disc(cx,cy,1.435,1.32,.064,iron)
		disc(cx,cy,1.47,1.21,.04,"F6E1B7")
		local dial=cf(cx,cy,1.502)
		for i=-6,6 do
			local major=i%3==0
			local length=if major then .133 else .075
			block(v(if major then .045 else .026,length,.022),
				dial*rot(0,0,i*.37)*cf(0,.57-length/2,0),iron)
		end
		block(v(.056,.63,.035),dial*rot(0,0,-.7)*cf(0,.14,.022),"B63724")
		disc(cx,cy,1.556,.155,.067,bronze)
		spindle(cx,4.981,.39,1.22,.13,bronze)
		spindle(cx,5.08,.39,1.87,.112,bronze)
		spindle(cx,5.16,.39,2.28,.09,brass)
		spindle(cx,5.21,.39,2.12,.048,"B27F3C")
		for i=1,5 do
			local a=i*math.pi*.4
			Mesh.clone("Wood",m,base*cf(cx+.43*math.cos(a),5.425,.39+.43*math.sin(a))
				*rot(.12,a+.45,i*.32),.75)
		end

		-- A graduated set of brass weights and a coopered sample pail.
		for i=0,2 do
			local z,h,d=1.3-i*.66,.32+i*.17,.42+i*.09
			spindle(-2.78,3.305+h/2,z,d,h,bronze)
			spindle(-2.78,3.31+h,z,d*.84,.085,brass)
			spindle(-2.78,3.42+h,z,d*.49,.16,brass)
		end
		spindle(1.79,4.03,.54,1.87,1.45,walnut,wood)
		for j=0,11 do
			local angle=j*math.pi/6
			block(v(.498,1.51,.13),cf(1.79,4.064,.54)*rot(0,angle,0)*cf(0,0,.936),
				if j%2==0 then oak else "A97040",wood)
		end
		for _,y in ipairs({3.54,4.59}) do spindle(1.79,y,.54,2.095,.133,iron) end
		for j=0,6 do
			local a=j*2.39
			local r=if j==0 then 0 else .59
			Mesh.clone("Wood",m,base*cf(1.79+r*math.cos(a),4.87+.05*(j%3),.54+r*math.sin(a))
				*rot(.28,a,.68*j),.94)
		end
	else
		-- Stout backboard, steel end straps and a timber tool rail.
		block(v(6.61,2.22,.25),cf(0,4.4,-1.38),walnut,wood)
		block(v(6.93,.19,.81),cf(0,7.22,-1.14),oak,wood)
		block(v(7.07,.08,.88),cf(0,7.35,-1.14),iron,metal)
		for _,x in ipairs({-3.13,3.13}) do
			block(v(.26,2.2,.45),cf(x,4.4,-1.27),iron,metal)
			for _,y in ipairs({3.57,5.25}) do disc(x,y,-1.038,.12,.08,brass) end
		end
		block(v(6.14,.24,.31),cf(0,4.58,-1.11),oak,wood)
		block(v(6.14,.075,.36),cf(0,4.47,-1.09),bronze,metal)

		-- Mallet, steel hammer, bench chisels of graduated width and a try square.
		for i,x in ipairs({-2.43,-1.43}) do
			spindle(x,4.39,-.9,.17,1.53,oak,wood)
			spindle(x,3.94,-.9,.21,.56,walnut,wood)
			if i==1 then
				turned(cf(x,5.01,-.9),.77,.5,"D39B5E",wood)
				for _,s in ipairs({-1,1}) do turned(cf(x+s*.29,5.01,-.9),.07,.52,bronze) end
			else
				block(v(.72,.33,.32),cf(x,5,-.9),iron,metal)
				turned(cf(x+.37,5,-.9),.16,.39,steel)
			end
		end
		for i=0,3 do
			local x=-.6+i*.49
			spindle(x,4.91,-.9,.23,.69,if i%2==0 then "AC6237" else oak,wood)
			spindle(x,4.56,-.9,.25,.13,brass)
			block(v(.12+i*.057,.78,.073),cf(x,4.11,-.93),steel,metal)
		end
		block(v(.28,1.55,.12),cf(1.53,4.45,-.91),steel,metal)
		block(v(1.1,.24,.19),cf(1.94,5.1,-.91),oak,wood)
		block(v(.12,.25,.21),cf(2.44,5.1,-.91),brass,metal)

		Mesh.clone("Vise",m,base*cf(-2.27,3.305,.56)*rot(0,.22,0),1.28)
		Mesh.clone("Lamp",m,base*cf(2.64,3.305,.08),.8)
		Mesh.clone("Plane",m,base*cf(.24,3.305,1.04)*rot(0,math.pi/2+.24,0),.99)
	end
	return lab
end
return function()
	local m=C.model(workspace,"Supply carts")
	local sell=wagon(m,"sell","24654E","143C30",.8)
	local shop=wagon(m,"shop","963D30","54251F",1.58)
	m.WorldPivot=CFrame.identity
	return {
		model=m,
		language=function(lang)
			sell.Text=tr(lang,"sell")
			shop.Text=tr(lang,"shop")
		end,
	}
end
