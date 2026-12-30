-- Coordinate contract shared by the authoritative solver and client renderer.
local Work = {}
local V = Vector3.new
Work.sell = V(-4, 3.2, 5)
Work.shop = V(-5, 3.2, 15)
Work.spawn = V(6, 3.5, 15)
Work.reach = 12.5
Work.half = 5.2
Work.maxPiles = 14
function Work.tip(state, B)
	return B.studs * state.removed / B.total
end

function Work.material(x)
	return if x<3.5 then "Graphite" elseif x>=14.7 then "Paint" else "Wood"
end

function Work.radius(x)
	return math.clamp(x*0.4,0,6)
end

-- Intersect a convex faceted point. The same six planes define the painted barrel.
function Work.surface(origin, direction, tip)
	local o = origin - V(tip,Work.half,0)
	local lo, hi, normal = 0, 100, nil
	local function clip(n, limit)
		local projected = n:Dot(direction)
		local offset = limit-n:Dot(o)
		if math.abs(projected) < 1e-6 then return offset>=0 end
		local d = offset/projected
		if projected < 0 and d>lo then lo,normal = d,n.Unit end
		if projected > 0 then hi = math.min(d,hi) end
		return lo<=hi
	end
	for i=0,5 do
		local a = math.pi*(i+0.5)/3
		local radial = V(0,math.sin(a),math.cos(a))
		if not clip(radial - V(math.sqrt(3)/5,0,0),0) or not clip(radial,3*math.sqrt(3)) then return end
	end
	if not normal or not clip(V(1,0,0),96-tip) then return end
	local p = origin + direction*lo
	local dx = p.X-tip
	return p,normal,dx,lo
end

function Work.valid(origin,dir,tip)
	local pos,normal,x,d = Work.surface(origin,dir,tip)
	if not pos or d>Work.reach or x<0.7 or x>16 or dir:Dot(normal)>-0.1 then return nil end
	return pos,normal,x
end

function Work.pilePoint(tip, hit)
	local x = math.clamp(hit.X-tip,3.8,14)
	local side = if hit.Z < 0 then -1 else 1
	return V(tip+x,0.38,side*(3.25+Work.radius(x)))
end

-- Find the closest deliberate target in a small cone, with the pencil occluding it.
function Work.target(origin,dir,tip,piles)
	local p,n,x,range = Work.surface(origin,dir,tip)
	local best,rank = nil, math.huge
	local function consider(kind,id,point,r,reach)
		local offset = point-origin
		local depth = offset:Dot(dir)
		local dist = offset.Magnitude
		if depth<=0 or dist>reach or (range and range<depth-r) then return end
		local score = (offset-dir*depth).Magnitude/r
		if score<1 and score<rank then
			rank=score
			best={kind=kind,id=id,point=point,dist=dist}
		end
	end
	for _,pile in ipairs(piles) do consider("pile",pile.id,pile.pos,1.65,10) end
	for _,key in ipairs({"sell","shop"}) do
		consider(key,0,Work[key]+V(tip,0,0),3.7,10.8)
	end
	if best then return best end
	if p and range<Work.reach-0.15 then
		if x>=0.7 and x<=16 and dir:Dot(n)<-0.1 then
			return {kind="cut",point=p,normal=n,x=x,dist=range}
		end
		return {kind="spent"}
	end
	local far = (origin-V(tip+7,5,0)).Magnitude>15
	return {kind=if p or far then "far" else "aim"}
end
return Work

