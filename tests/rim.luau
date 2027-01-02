local B=require('../src/shared/Balance')
-- Sweep around an exposed rim, using only small paths legal on the wire.
local function path(t,turn)
	local x=t.front
	local a=turn%12*math.pi/6-math.pi
	local b=a+math.pi/6
	if x>=B.shoulder(t) then x+=.14 end
	local function p(a) return vector.create(x,a,0) end
	return {p(a),p((a+b)*.5),p(b)}
end
return function(t,level,turn) return B.stroke(t,path(t,turn),level,1) end
