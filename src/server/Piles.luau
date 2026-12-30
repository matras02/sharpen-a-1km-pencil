-- Positions are independent of the current tip. Walking away does not discard material.
local Piles = {}
local gap=3.31 -- two 1.65-stud pickup targets

local function black(counts)
	return counts.Graphite>0
end

local function merge(dest,counts)
	for k,v in pairs(counts) do dest.counts[k]+=v end
	return dest.pos
end

-- Only move the new deposit. Find the nearest free X on the same side of
-- the barrel. At most 13 occupied intervals (2*gap each) fit in this strip.
local function freeSpot(list,at)
	local left,right=at.X,at.X
	local z=if at.Z<0 then math.min(at.Z,-8) else math.max(at.Z,8)
	for _=1,#list do
		local beforeL,beforeR=left,right
		for _,p in ipairs(list) do
			local x=p.pos.X
			if math.abs(p.pos.Z-z)<gap then
				if math.abs(x-left)<gap then left=x-gap end
				if math.abs(x-right)<gap then right=x+gap end
			end
		end
		if left==beforeL and right==beforeR then break end
	end
	local x=if right>87 or (left>=0 and at.X-left<right-at.X) then left else right
	return vector.create(x,at.Y,z)
end

local function compact(list,blockedAt)
	-- With 14 piles and two groups, a compatible pair always exists.
	local a,b,best=nil,nil,math.huge
	for i=1,#list-1 do
		for j=i+1,#list do
			if black(list[i].counts)==black(list[j].counts) then
				local keep,remove=i,j
				local d=vector.magnitude(list[i].pos-list[j].pos)
				if blockedAt then
					-- Prefer freeing a local slot when the entire lane is crowded.
					local di=vector.magnitude(list[i].pos-blockedAt)
					local dj=vector.magnitude(list[j].pos-blockedAt)
					if di<dj then keep,remove=j,i end
					d+=math.min(di,dj)
				end
				if d<best then a,b,best=keep,remove,d end
			end
		end
	end
	local dest=list[a]
	merge(dest,table.remove(list,b).counts)
end

function Piles.add(list,id,at,counts,max)
	-- A sweep through the cedar/lead seam can yield both at once. Keep
	-- black shavings separate, including after compaction and collection.
	if black(counts) and counts.Wood+counts.Gold+counts.Paint>0 then
		local other=table.clone(counts)
		other.Graphite=0
		local wood=Piles.add(list,id,at,other,max)
		local lead=Piles.add(list,-id,at,{Graphite=counts.Graphite,Wood=0,Paint=0,Gold=0},max)
		return wood,lead
	end
	local graphite=black(counts)
	local nearest,best,blocked=nil,math.huge,false
	for _,p in ipairs(list) do
		local d=vector.magnitude(p.pos-at)
		if d<gap then blocked=true end
		if black(p.counts)==graphite and d<best then nearest,best=p,d end
	end
	if best<=3.8 then return merge(nearest,counts) end
	local spot=if blocked then freeSpot(list,at) else at
	if best<=vector.magnitude(spot-at) and nearest.pos.Z*at.Z>0 then return merge(nearest,counts) end
	if #list>=max then
		compact(list,if blocked then at else nil)
		if blocked then spot=freeSpot(list,at) end
	end
	table.insert(list,{id=id,pos=spot,counts=table.clone(counts)})
	return spot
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
