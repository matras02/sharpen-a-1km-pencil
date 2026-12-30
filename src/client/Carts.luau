local Core=game:GetService("ReplicatedStorage").Pencil
local C=require(Core.Craft)
local W=require(Core.Work)
local Mesh=require(script.Parent.Mesh)
local tr=require(script.Parent.Locale)
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local ink,brass,cream="203949","F4B13D","FFF1CA"
local wood=Enum.Material.Wood
local metal=Enum.Material.Metal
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
	if kind=="sell" then
		for i=-4,4 do
			local col=if i%2==0 then tint else cream
			block(v(.85,.18,2.55),cf(i*.85,7.23,-.26)*rot(.17,0,0),col)
			C.round(m,v(.845,.55,.55),base*cf(i*.85,6.99,1),col)
		end
		block(v(2.85,.25,2.08),cf(-.88,3.46,.39),ink,metal)
		block(v(1.7,.5,1.3),cf(-.88,3.85,.39),tint,metal)
		block(v(2.96,.14,2),cf(-.88,4.16,.39),brass,metal)
		disc(-.88,3.91,1.14,.91,.2,ink)
		disc(-.88,3.91,1.26,.74,.1,cream)
		block(v(.085,.35,.08),cf(-.91,3.99,1.33)*rot(0,0,.42),dark)
		Mesh.clone("Bag",m,base*cf(1.81,3.32,.42)*rot(0,-.24,0),1.18)
		for j=0,2 do
			for i=0,2+j do
				C.round(m,v(.12,.62,.62),base*cf(-1.7+j*.8,4.31+i*.127,.44)*rot(0,0,math.pi/2),brass,metal)
			end
		end
	else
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
	end
	return lab
end
return function()
	local m=C.model(workspace,"Supply carts")
	local sell=wagon(m,"sell","158571","105854",.8)
	local shop=wagon(m,"shop","D55837","863D32",1.58)
	m.WorldPivot=CFrame.identity
	return {
		model=m,
		language=function(lang)
			sell.Text=tr(lang,"sell")
			shop.Text=tr(lang,"shop")
		end,
	}
end
