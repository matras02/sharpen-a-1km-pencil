-- Run from the repository root with tools/luau.exe tests/crank_profile.luau.
local B=require("../src/shared/Balance")
for _,spec in ipairs(B.pencils) do
	local total=spec.wood+spec.lead
	assert(B.radius(spec,0)==B.blunt)
	assert(math.abs(B.radius(spec,spec.wood)-spec.core)<1e-8)
	assert(math.abs(B.radius(spec,total)-B.point)<1e-8)
	local cut=0
	for j=0,47 do
		local last=B.blunt
		for i=0,900 do
			local turn=total*i/900
			local phase=math.min(turn,total-turn,math.abs(spec.wood-turn),.65)
			local dt=.22*math.sin(j*math.pi/24-2*math.pi*turn-math.pi/2)*phase
			local r=B.radius(spec,turn+dt)
			assert(r<=last+1e-9 and r>=B.point-1e-9,"reverse cut")
			assert((turn<spec.wood and r>=spec.core-1e-9) or (turn>=spec.wood and r<=spec.core+1e-9))
			local start=math.max(.001,(spec.core-r)/B.slope)+.002
			local finish=(B.stock*math.cos(math.pi/spec.sides)-r)/B.slope
			assert(finish>start and B.tip+finish<5.3,"wood clearance")
			last=r
			cut+=1
		end
	end
	print(spec.grade,cut,"samples OK",total,"turns")
end
