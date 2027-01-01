-- Based on main's Ledger. Never accept counts, money, or prices from a client.
return function(E)
	local L={}
	-- Amortize gold over small batches rather than rolling once per network
	-- packet. Gold replaces an ordinary shaving. Budget is in old sale value.
	local rare=.02/8
	function L.cut(carry,gain,w,g,p,random)
		local result=E.empty()
		local mass=w+g+p
		if mass<=0 then return result end
		for k,amount in pairs({Wood=w,Paint=p,Graphite=g}) do
			if amount<=0 then continue end
			local chance=if k=="Graphite" then 0 else rare
			local value=E.prices[k]+chance*(E.prices.Gold-E.prices[k])
			local share=42*gain*(amount/mass)+.35*amount*(if k=="Graphite" then 2 else 1)
			local units=carry[k]+share/value
			local qty=math.floor(units)
			carry[k]=units-qty
			result[k]=qty
			if chance>0 then
				for _=1,qty do
					if random()<chance then
						result[k]-=1 result.Gold+=1
					end
				end
			end
		end
		return result
	end
	function L.collect(data,counts)
		local limit=math.min(E.effect(data,"Bag")-E.count(data.inventory),E.effect(data,"Scoop"))
		local n=0
		for _,k in ipairs(E.pickupOrder) do
			local q=math.min(limit-n,counts[k])
			if q>0 then
				data.inventory[k]+=q counts[k]-=q n+=q
			end
			if n>=limit then break end
		end
		return n
	end
	function L.sell(data)
		local income=E.value(data.inventory)
		data.inventory=E.empty()
		data.coins+=income
		return income
	end
	function L.buy(data,key,current)
		local spec=E.upgrades[key]
		if not spec or current~=data.levels[key] then return "invalid" end
		local cost=spec.costs[current+1]
		if not cost then return "max" end
		if data.coins<cost then return "poor" end
		data.coins-=cost
		data.levels[key]+=1
		return "bought"
	end
	return L
end
