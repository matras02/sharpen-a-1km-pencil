-- Run with tools/luau.exe tests/saves.luau. Uses the real serializer and
-- UpdateAsync transform with deterministic faults, without a network or game.
local new=require("../src/server/Saves")
local B=require("../src/shared/Balance")
local E=require("../src/shared/Economy")(B)

local clock,nextToken=1000,0
local rows={}
local failures,lostReply,blocked,waiting=0,false,false,false
local storage={
	mode="test",
	now=function() return clock end,
	token=function() nextToken+=1 return tostring(nextToken) end,
	pause=function(s)
		if waiting then coroutine.yield() end
		clock+=s
	end,
	update=function(key,transform)
		if failures>0 then
			failures-=1
			error("simulated network error")
		end
		if blocked then
			blocked=false
			coroutine.yield()
		end
		local data,ids=transform(rows[key])
		if not data then return nil end
		assert(type(ids)=="table")
		rows[key]=data
		if lostReply then
			lostReply=false
			error("committed, acknowledgement lost")
		end
		return data
	end,
}
local a,b=new(B,E,storage),new(B,E,storage)
local function first(server,kind,id)
	local d,ok=server:load(kind,id)
	assert(ok and d==nil)
end
local function read(server,kind,id)
	local d,ok=server:load(kind,id)
	assert(ok and d)
	return d
end
local function rejected(server,kind,id,reason)
	local d,ok,err=server:load(kind,id)
	assert(not ok and d==nil and err==reason, tostring(err))
end
local player,pencil="player","pencil"
local owner=1381
local inv=E.new()
inv.coins=1311
inv.levels={Plane=5,Bag=2,Scoop=1}
inv.inventory={Wood=33,Paint=18,Graphite=71,Gold=2}
inv.credit=.375
inv.stations.Sell={x=101.75,z=15}
inv.stations.Shop={x=142.37,z=-22.25}

-- Request retries, successful write followed by a lost acknowledgement,
-- stale-session protection, two different user profiles and studio ids.
failures=2
first(a,player,owner)
first(a,player,-1)
first(a,player,-2)
assert(a:release(player,-1,E.new()))
assert(a:release(player,-2,E.new()))
assert(a:save(player,owner,inv))
assert(not b:save(player,owner,E.new()))
rejected(b,player,owner,"busy")
lostReply=true
assert(a:release(player,owner,inv))
inv.coins=0
inv.inventory.Gold=0
inv.stations.Shop.x=1
local d=read(b,player,owner)
assert(d.coins==1311 and d.credit==.375 and d.inventory.Gold==2)
assert(d.levels.Plane==5 and d.levels.Scoop==1 and d.levels.Bag==2)
assert(d.stations.Sell.x==101.75 and d.stations.Shop.x==142.37)
assert(not a:save(player,owner,inv))

-- A second player must be able to acquire the pencil for a private server
-- even when the owner is playing in a different server.
first(a,pencil,owner)
local stock=B.fresh()
local v=vector.create
local sweep=require('./rim')
local function wearPoint(t)
	local x=t.front
	for i=0,300 do
		sweep(t,0,i)
		if t.front>x then break end
	end
	assert(t.front==x+1,"unable to sharpen the current point")
end
wearPoint(stock)
local shaft={v(31,.42,0),v(38,.42,0)}
for i=1,50 do B.stroke(stock,shaft,#B.power-1,1) end
assert(stock.front==1 and stock.meters>0 and B.axisAt(stock,1)==B.axis)
local radius=B.radiusAt(stock,33,2)
assert(radius>0 and radius<B.blank(stock,33,2))
local saved=buffer.tostring(stock.depth)
local front,meters=stock.front,stock.meters
assert(a:save(pencil,owner,stock))
rejected(b,pencil,owner,"busy")
assert(a:release(pencil,owner,stock))
buffer.fill(stock.depth,0,0)
local loaded=read(b,pencil,owner)
assert(buffer.tostring(loaded.depth)==saved and loaded.front==front and loaded.meters==meters)
assert(loaded.origin==0 and B.radiusAt(loaded,1,3)==B.original(1,3))
assert(B.radiusAt(loaded,33,2)==radius and B.axisAt(loaded,front)==B.axis)
local gain,w,g,lo,hi,paint=B.stroke(loaded,shaft,#B.power-1,1)
assert(gain==0 and w==0 and g==0 and paint==0 and not lo and not hi,"save reset the side limit")
wearPoint(loaded)
assert(buffer.len(loaded.depth)==266474)
assert(b:release(pencil,owner,loaded))
meters=loaded.meters
print("Restored worn tip, capped groove and profiles. Pencil bytes:",buffer.len(loaded.depth))

-- A flat end must stay flat after a round trip, including at the mesh seam.
local flat=B.fresh()
local flatOwner=owner+3
for _=1,B.shoulder(flat) do wearPoint(flat) end
first(a,pencil,flatOwner)
assert(a:release(pencil,flatOwner,flat))
local face=read(b,pencil,flatOwner)
assert(face.front==B.shoulder(face) and face.origin==0 and B.blocked(face,face.front))
for j=0,B.sides-1 do assert(B.radiusAt(face,face.front,j)==B.original(30,j)) end
assert(b:release(pencil,flatOwner,face))

-- A through-cut in a legacy save moves its credited distance to the tip.
-- Rejoining must leave the repaired pencil intact and its distance unchanged.
local legacy=B.fresh()
local gap=12
buffer.writeu16(legacy.depth,2*(gap*(B.sides+1)+B.sides),65535)
buffer.writeu16(legacy.depth,2*(gap*(B.sides+1)+3),math.ceil(B.original(gap,3)*4096))
legacy.meters=1/B.unit
local oldOwner=owner+1
first(a,pencil,oldOwner)
assert(a:release(pencil,oldOwner,legacy))
local fragment=read(b,pencil,oldOwner)
assert(fragment.front==1 and math.abs(B.progress(fragment,1)-.5)<1/65535)
assert(math.abs(fragment.meters-legacy.meters)<.00001 and B.axisAt(fragment,1)==B.axis)
for x=fragment.front,B.total do assert(B.progress(fragment,x)<1,"legacy hole survived") end
for j=0,B.sides-1 do assert(B.radiusAt(fragment,gap,j)>0,"legacy crack survived") end
local repaired=buffer.tostring(fragment.depth)
assert(b:release(pencil,oldOwner,fragment))
local rejoined=read(a,pencil,oldOwner)
assert(rejoined.front==fragment.front and rejoined.meters==fragment.meters)
assert(buffer.tostring(rejoined.depth)==repaired,"legacy fix was applied twice")
wearPoint(rejoined)
assert(a:release(pencil,oldOwner,rejoined))
-- This combination leaves 65534/65535 on ring one after consolidation.
-- Rounding the remaining radius below half a depth tick can strand the tip.
local near=B.fresh()
local almostOwner=oldOwner+1
for x,ticks in {[0]=21845,[8]=21844,[gap]=65535} do
	buffer.writeu16(near.depth,2*(x*(B.sides+1)+B.sides),ticks)
end
near.meters=(21845*.5+21844+65535)/(65535*B.unit)
first(a,pencil,almostOwner)
assert(a:release(pencil,almostOwner,near))
local almost=read(b,pencil,almostOwner)
assert(almost.front==1 and math.abs(almost.meters-near.meters)<.00001)
wearPoint(almost)
assert(b:release(pencil,almostOwner,almost))
print("PASS: legacy hole repaired once, distance preserved, tip remains playable")

-- A failed load never grants default data permission to save. Reject damaged
-- records and unknown versions without even claiming a lock.
assert(b:release(player,owner,d))
local key=player..":"..owner
local old=rows[key]
failures=4
rejected(a,player,owner,"unavailable")
assert(not a:release(player,owner,E.new()) and rows[key]==old)
local version=old.version
old.version=version+1
rejected(a,player,owner,"schema")
old.version=version
old.payload.inventory.Wood=999999
rejected(a,player,owner,"corrupt")
old.payload.inventory.Wood=33
local pencilRow=rows[pencil..":"..owner]
local oldDepth=pencilRow.payload.depth
pencilRow.payload.depth=buffer.create(8)
rejected(a,pencil,owner,"corrupt")
assert(not a:save(pencil,owner,B.fresh()))
pencilRow.payload.depth=oldDepth
pencilRow.payload.meters=0
rejected(a,pencil,owner,"corrupt")
pencilRow.payload.meters=meters
assert(rows[key]==old and not old.owner)

-- Expiration after a crashed process, followed by a stale server waking.
local stale=read(a,player,owner)
clock+=241
local newest=read(b,player,owner)
newest.coins+=90
assert(b:save(player,owner,newest))
assert(not a:save(player,owner,stale) and not a:release(player,owner,stale))
newest.coins=0/0
assert(not b:save(player,owner,newest))
assert(not b:release(player,owner,newest))
assert(read(a,player,owner).coins==1401)
assert(a:release(player,owner,nil))
print("PASS: retries, lost acknowledgement, expired lease, malformed data and load failures")

-- Simulate shutdown while an autosave is paused on the network. The last
-- valid transaction must reach the store after that older snapshot.
local active=read(a,player,owner)
blocked=true
local save=coroutine.create(function() assert(a:save(player,owner,active)) end)
assert(coroutine.resume(save))
active.coins+=10
active.inventory.Wood=2
waiting=true
local release=coroutine.create(function() assert(a:release(player,owner,active)) end)
assert(coroutine.resume(release))
assert(coroutine.status(release)=="suspended")
waiting=false
assert(not a:save(player,owner,active))
assert(coroutine.resume(save))
assert(rows[key].payload.coins==1401 and rows[key].payload.inventory.Wood==33)
assert(coroutine.resume(release))
local final=read(b,player,owner)
assert(final.coins==1411 and final.inventory.Wood==2)
assert(b:release(player,owner,nil))
print("PASS: in-flight autosave and final release serialized")
-- The unpublished Studio adapter uses module memory only. Create two API
-- wrappers in one VM to simulate leaving and rejoining that same server.
local env=getfenv(new)
env.task={wait=storage.pause}
env.game={GameId=0,GetService=function(_,service)
	if service=="RunService" then return {IsStudio=function() return true end} end
	if service=="HttpService" then return {GenerateGUID=storage.token} end
	error("unexpected external service for an unpublished Studio session")
end}
local localServer=new(B,E)
assert(localServer.mode=="memory")
first(localServer,player,-1)
assert(localServer:release(player,-1,final))
local nextJoin=new(B,E)
local localProfile=read(nextJoin,player,-1)
assert(localProfile.coins==1411 and localProfile.inventory.Wood==2)
assert(nextJoin:release(player,-1,nil))
print("PASS: unpublished Studio fallback through mock services")
