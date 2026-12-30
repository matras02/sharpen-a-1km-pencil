-- Positions are independent of the current tip. Walking away does not discard material.
local Piles = {}
function Piles.add(list,id,at,counts,max)
	local nearest,best = nil,math.huge
	for _,p in ipairs(list) do
		local d=(p.pos-at).Magnitude
		if d<best then nearest,best=p,d end
	end
	if best>3.8 and #list<max then
		nearest={id=id,pos=at,counts={Wood=0,Paint=0,Gold=0,Graphite=0}}
		table.insert(list,nearest)
	elseif best>3.8 then
		-- Compact two old piles together to leave room for a new local deposit.
		local a,b,d=1,2,math.huge
		for i=1,#list-1 do
			for j=i+1,#list do
				local dist=(list[i].pos-list[j].pos).Magnitude
				if dist<d then a,b,d=i,j,dist end
			end
		end
		local merged=table.remove(list,b)
		for k,v in pairs(merged.counts) do list[a].counts[k]+=v end
		return Piles.add(list,id,at,counts,max)
	end
	for k,v in pairs(counts) do nearest.counts[k]+=v end
	return nearest.pos
end
function Piles.take(list,id,ledger,state)
	for i,p in ipairs(list) do
		if id==p.id then
			local taken=ledger.collect(state,p.counts)
			local remaining=0
			for _,v in pairs(p.counts) do remaining+=v end
			if remaining==0 then table.remove(list,i) end
			return taken
		end
	end
	return 0
end
return Piles
