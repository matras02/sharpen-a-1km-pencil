-- Mature Scots pine. A slightly windswept leader carries broken tiers of
-- broad, upturned sprays. Local +X follows the prevailing wind.
local V=Vector3.new
local up=V(0,1,0)
local function radial(yaw)
	return V(math.cos(yaw),0,-math.sin(yaw))
end
-- Attachment height, spread and rise. Leave sky between the lower boughs.
local limbs={
	{19,9,2.4},{22,11,3.8},{23,9,4.7},
	{27,10,3.5},{28,12,4.3},{29,9,5.1},
	{33,10,4.6},{34,9,5.6},{36,8,4.2},
	{39,7,4.6},{40,6,4.5},{42,5,3.9},
}
local shade={"344732","394F36","435735"}
local green={"415532","4A6038","52683C","606F3D"}
local sun={"52673B","596D39","64743E","6A763C"}

return function(rng,stem,tuft)
	local function rand(a,b) return rng:NextNumber(a,b) end
	local function pick(colors)
		return colors[1+math.floor(rand(0,#colors-.001))]
	end
	local phase=rand(0,2*math.pi)
	local lean=rand(1.2,3.4)
	local function trunk(y)
		local t=y/47
		return V(lean*t*t+.48*math.sin(9*t),y,.75*t*math.sin(phase+7*t))
	end
	local function radius(y)
		return 1.05-.017*y+math.max(0,1-y/3)*.52
	end
	local last=0
	for _,y in {2,10,19,23,29,34,40,44,47} do
		local bark=if y<17 then "544237" elseif y<28 then "6E4E3B" else "915F42"
		stem(trunk(last),trunk(y),radius(last),radius(y),bark,if y<25 then 7 else 5)
		last=y
	end
	for j=1,5 do
		local root=trunk(8+j*2.35)
		local tip=root+radial(phase+j*2.4)*rand(1.1,3.1)+up*rand(-.8,.7)
		stem(root,tip,.27,.07,"594238",4)
	end

	for i,arm in ipairs(limbs) do
		local yaw=phase+i*2.4+rand(-.33,.33)
		local outward=radial(yaw)
		local across=radial(yaw+math.pi/2)
		local span=arm[2]*rand(.89,1.08)*(1+.12*outward.X)
		local start=trunk(arm[1])
		local elbow=start+outward*(span*.58)+across*rand(-.8,.8)
			+up*(arm[3]*.27+rand(-1,.4))
		local endPt=start+outward*span+up*(arm[3]+rand(-.65,.3))
		local r=.48-.018*i
		stem(start,elbow,r,r*.65,"654532",5)
		stem(elbow,endPt,r*.67,.095,"815539",4)

		local size=rand(.86,1.13)*(if i>9 then .82 else 1)
		local side=if i%2==0 then -1 else 1
		local fork=endPt-outward*2.3+across*(side*3.1)+up*rand(-1.6,.65)
		if i<=6 then
			stem(elbow,fork,r*.43,.08,"715039",4)
			tuft(fork,V(3.2,1.48,2.36)*size,pick(green),yaw+side*.85,.31)
		end
		tuft(endPt-outward*1.6-up*.74,V(4.5,1.32,3.1)*size,pick(shade),yaw,.14)
		tuft(endPt+outward*.52,V(3.83,1.69,2.8)*size,pick(green),yaw,.26)
		tuft(endPt-outward*2.57-across*(side*2),V(3.47,1.75,2.31)*size,pick(green),yaw-side*.71,.33)
		tuft(endPt-outward*1.2+up*1.44,V(3.12,1.44,2.44)*size,pick(sun),yaw+.5,.22)
	end

	-- A ragged cap merges the highest branches without forming a spire.
	for j=1,5 do
		local a=phase+j*1.257
		tuft(trunk(46)+radial(a)*rand(1.6,3.4)+up*rand(-.5,.9),
			V(3.5,2.05,2.56),pick(green),a,.25)
	end
	tuft(trunk(47)+up,V(3.9,2,3.3),pick(sun),phase,.04)
end
