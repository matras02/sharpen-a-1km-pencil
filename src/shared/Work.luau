local Surface=require(script.Parent.Surface)
local B=require(script.Parent.Balance)
local Work = {}
local V = Vector3.new
Work.sell = V(-4, 3.2, 5)
Work.shop = V(-5, 3.2, 15)
Work.spawn = V(6, 3.5, 15)
Work.reach = 12.5
Work.half = 5.2
Work.maxPiles = 14

-- Reuse the two original wagons and their pivots on the side being worked.
-- Keep the player's lane by the pencil free, including on the ruler side.
function Work.cart(s)
	local x=(s.active-1)*B.sectionSize
	if s.side<0 then
		return CFrame.new(x+18,.51,-8)*CFrame.Angles(0,-math.pi/2,0)
	end
	return CFrame.new(x,0,math.min(8,x*.75))
end
function Work.spawnPoint(s)
	return V((s.active-1)*B.sectionSize+6,3.5,if s.side<0 then -8 else 15)
end
function Work.pilePoint(side,hit)
	return V(math.max(2,hit.X),.38,if side<0 then -8 else 8.5)
end
function Work.valid(origin,dir,g,blade,width)
	local h=Surface.hit(g,origin,dir,blade,width,false)
	if h and h.kind=="cut" then return h end
end
function Work.target(origin,dir,g,piles,s)
	local h=Surface.hit(g,origin,dir,B.effect(s,"Blade"),B.effect(s,"Width"))
	local best,rank = nil, math.huge
	local function consider(kind,id,point,r,reach)
		local offset = point-origin
		local depth = offset:Dot(dir)
		local dist = offset.Magnitude
		if depth<=0 or dist>reach or (h and h.dist<depth-r) then return end
		local score = (offset-dir*depth).Magnitude/r
		if score<1 and score<rank then
			rank=score
			best={kind=kind,id=id,point=point,dist=dist}
		end
	end
	for _,pile in ipairs(piles) do consider("pile",pile.id,pile.pos,1.65,10) end
	local pose=Work.cart(s)
	consider("sell",0,pose*Work.sell,3.7,10.8)
	consider("shop",0,pose*Work.shop,3.7,10.8)
	if best then return best end
	if h then return h end
	local x=math.clamp(origin.X,B.sectionStart,B.sectionStart+B.studs)
	return {kind=if (origin-V(x,5.2,0)).Magnitude>14 then "far" else "aim"}
end
return Work
