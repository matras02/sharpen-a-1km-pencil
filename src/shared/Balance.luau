-- The single stock is 3,600 studs long. A jacket has six faces and one lead.
local B = {
	length=1000, unit=3.6, step=2, axis=7.8, radius=9, core=2.22, reach=19,
	wood=4, lead=8, milestone=50,
	costs={100,580,1720,4110,7950},
	power={1,1,2,2,4,4},
	delay={.32,.245,.245,.19,.19,.145},
}
B.run=B.step*B.unit
B.sections=B.length/B.step
B.total=B.length*B.unit
B.jacket=6*B.wood
B.max=B.jacket+B.lead
function B.fresh()
	return {section=0,faces={0,0,0,0,0,0},wood=0,lead=0}
end

function B.measure(t)
	local layer=(t.wood+t.lead)/B.max
	return (t.section+layer)*B.step,layer
end

function B.position(t)
	return (t.section+t.lead/B.lead)*B.run
end

-- When wood peels back the exposed graphite is progressively blunter.
-- Graphite passes reduce the flat end to a small, sharp point again.
function B.nose(point,wood)
	return .112+1.04*math.clamp((wood-point)/B.run,0,1)
end

-- Neighbouring facets share one rim. Prefer the selected face, then peel
-- its neighbours. A sweep can never skip a face or cut past the current lead.
function B.cut(t,level,face,boost)
	if t.section>=B.sections then return end
	local power=B.power[level+1]*(if boost then 2 else 1)
	local graphite=t.wood==B.jacket
	local amount
	if graphite then
		amount=math.min(power,B.lead-t.lead)
		t.lead+=amount
	else
		for _,i in ipairs({0,1,-1,2,-2,3}) do
			local f=(face+i-1)%6+1
			if t.faces[f]<B.wood then
				face=f
				break
			end
		end
		amount=math.min(power,B.wood-t.faces[face])
		t.faces[face]+=amount
		t.wood+=amount
	end
	local checkpoint=false
	if t.lead==B.lead then
		t.section+=1
		t.wood=0 t.lead=0
		for j=1,6 do t.faces[j]=0 end
		checkpoint=t.section*B.step%B.milestone==0
	end
	return amount*(if graphite then 3 else 1)+(if boost then 1 else 0),graphite,face,checkpoint
end
return B
