-- Simulation using the exact same progression as the server. No time skips
-- or test constants are present in the shipped place.
local B=require("../src/shared/Balance")
for _,boost in {false,true} do
	local stock=B.fresh()
	local elapsed,rewards,cash,level,cuts,milestones=0,0,0,0,0,0
	local last=0
	local counts={}
	while stock.section<B.sections do
		local oldX=B.position(stock)
		local beforeWood=stock.wood
		local face=math.min(6,math.floor(stock.wood/B.wood)+1)
		local earn,graphite,side,flag=B.cut(stock,level,face,boost)
		local m,layer=B.measure(stock)
		assert(earn>0 and side>=1 and side<=6)
		assert(m>last and m<=B.length and layer>=0 and layer<1)
		assert(graphite==(beforeWood==B.jacket))
		assert(not graphite or B.position(stock)>oldX)
		assert(B.position(stock)>=oldX and B.position(stock)<=B.total)
		local sum=0
		for i=1,6 do
			local f=stock.faces[i]
			assert(f>=0 and f<=B.wood)
			sum+=f
		end
		assert(sum==stock.wood)
		cuts+=1
		elapsed+=B.delay[level+1]
		last=m
		cash+=earn rewards+=earn
		if flag then
			milestones+=1
			assert(m==milestones*50)
			cash+=60
			if milestones==1 then print("first 50 m",elapsed,"s") end
		end
		local cost=B.costs[level+1]
		if cost and cash>=cost then
			level+=1
			cash-=cost
			table.insert(counts,string.format("%.2f",m))
		end
	end
	assert(milestones==20 and last==1000 and B.position(stock)==3600)
	assert(B.cut(stock,level,1)==nil)
	assert(level==5)
	print(if boost then "Always boosted" else "Ordinary",cuts,"cuts,",elapsed/60,"min,",rewards,"earned, levels at",table.concat(counts,", "))
end
-- Mix players, overlapping aims and power changes to test shared accounting.
math.randomseed(5166)
local t=B.fresh()
local sum=0
while t.section<B.sections do
	local before=B.measure(t)
	local earned=B.cut(t,math.random(0,5),math.random(1,6))
	sum+=earned
	assert(B.measure(t)>before)
end
assert(sum==B.sections*(B.jacket+3*B.lead))
print("Mixed cutters: 1,000 m, exactly",sum,"coins before milestone rewards")
