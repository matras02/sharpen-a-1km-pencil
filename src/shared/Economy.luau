-- Shared price list and desk plan. All transactions run on the server.
return function(B)
	local E={
		prices={Wood=1,Paint=2,Graphite=4,Gold=90},
		pickupOrder={"Gold","Graphite","Paint","Wood"},
		stocks={"Wood","Paint","Graphite","Gold"},
		order={"Plane","Bag","Scoop"},
		upgrades={
			Plane={costs=B.costs,effects=B.power},
			Bag={costs={700,2350,4800},effects={576,960,1536,2304}},
			Scoop={costs={650,2000,3950},effects={144,288,576,1152}},
		},
		range=14,maxPiles=24,
	}
	function E.empty()
		return {Wood=0,Paint=0,Graphite=0,Gold=0}
	end
	function E.new()
		return {coins=0,credit=0,inventory=E.empty(),levels={Plane=0,Bag=0,Scoop=0},
			stations={Sell={x=-10,z=3.5},Shop={x=-21.5,z=3.5}}}
	end
	function E.effect(data,key)
		return E.upgrades[key].effects[data.levels[key]+1]
	end
	function E.count(inv)
		return inv.Wood+inv.Paint+inv.Graphite+inv.Gold
	end
	function E.value(inv)
		local sum=0
		for k,price in pairs(E.prices) do sum+=inv[k]*price end
		return sum
	end
	function E.near(pos,p)
		return (pos.X-p.x)^2+(pos.Z-p.z)^2<=E.range^2 and math.abs(pos.Y-3)<10
	end
	function E.height(x,z)
		if x>=-5 and x<=3605 and math.abs(z-21)<5.2 then return .18 end
		return .045
	end
	-- Project the actual hexagon (including carved and missing rings) on
	-- the desktop. The 10 x 5.6 footprint is aligned with the shaft.
	local function overlaps(t,x,z)
		if math.abs(z)>12 or x< -5 or x>B.total+19.5 then return false end
		if x+5>=B.total and math.abs(z)<11 then return true end
		local side=if z>0 then 1 else -1
		for i=math.max(0,math.floor(x-5)),math.min(B.total,math.ceil(x+5)) do
			if B.progress(t,i)<1 then
				for j=0,B.sides-1 do
					if side*math.cos(j*B.pitch)*B.radiusAt(t,i,j)>=math.abs(z)-2.85 then return true end
				end
			end
		end
		return false
	end
	-- Fittings and millwork repeat every 180 studs. Reserve their footprints
	-- even before the client streams that bay in.
	local objects={
		{-6.6,-40.85,3.55,2.1},{1.6,-37.95,4.95,1.65},
		{-5.65,-31.97,4.4,4.4},{11,-36.4,5.6,5.6},{30.4,-34.6,10.8,7.4},
		{47.45,-37.4,2.9,2.9},{53.67,-36.27,3.3,3.3},
		{101,-43.7,30.5,6.1},{45,43.7,30.5,6.1},
	}
	function E.inside(p,x,z)
		return math.abs(p.x-x)<6.65 and math.abs(p.z-z)<4.4
	end
	function E.valid(t,stations,key,x,z,piles)
		if key~="Sell" and key~="Shop" then return false,"Неизвестный прилавок" end
		if type(x)~="number" or type(z)~="number" or not (x>=-38.7 and x<=3638.7 and math.abs(z)<=42.9) then
			return false,"За краем стола"
		end
		local other=stations[if key=="Sell" then "Shop" else "Sell"]
		if other and math.abs(x-other.x)<10.3 and math.abs(z-other.z)<5.9 then return false,"Здесь другой прилавок" end
		if overlaps(t,x,z) then return false,"Здесь карандаш" end
		for i=math.max(0,math.floor(x/180)-1),math.min(19,math.floor(x/180)+1) do
			for _,obj in ipairs(objects) do
				if math.abs(x-180*i-obj[1])<obj[3]+5 and math.abs(z-obj[2])<obj[4]+2.8 then
					return false,"Место занято"
				end
			end
		end
		for _,p in ipairs(piles or {}) do
			if E.inside(p,x,z) then return false,"Здесь лежит стружка" end
		end
		return true
	end
	function E.repair(t,stations,piles)
		local changed=false
		for _,key in ipairs({"Sell","Shop"}) do
			local p=stations[key]
			if not E.valid(t,stations,key,p.x,p.z,piles) then
				local x=math.clamp(p.x,-38,3638)
				for i=0,E.maxPiles+2 do
					local px=x+14*i*(if x<1800 then 1 else -1)
					local free=false
					for _,z in ipairs({15,-15,26,-23,34}) do
						if E.valid(t,stations,key,px,z,piles) then
							stations[key]={x=px,z=z}
							changed=true free=true break
						end
					end
					if free then break end
				end
			end
		end
		return changed
	end
	return E
end
