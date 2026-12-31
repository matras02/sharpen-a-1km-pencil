-- Stationery and a working articulated enamel drafting lamp. Coordinates
-- are in a single bay of the bench, so the assembly can move as one model.
local C = require(script.Parent.Craft)
local V,F,R = Vector3.new,CFrame.new,CFrame.Angles
local pi = math.pi
local up = R(0,0,pi/2)
local wood,metal,cloth = Enum.Material.Wood, Enum.Material.Metal, Enum.Material.Fabric
local enamel,edge,rubber = "222727","383C38","151719"
local brass,patina,nickel = "C69854","84633D","9D9B90"

local function cylinder(parent,name,pose,length,diameter,tint,material)
    return C.part(parent,name,V(length,diameter,diameter),pose,tint,
        material or metal,false,Enum.PartType.Cylinder)
end

local function head(parent,wrist)
    -- Positive local Y follows the lamp beam. Each spun-metal panel of
    -- the bell shares its long edges with the two adjacent panels.
    local axis = V(.52,-.82,.31).Unit
    local q = CFrame.lookAt(wrist,wrist+axis)*R(-pi/2,0,0)
    local function ring(y,h,d,color,mat)
        return cylinder(parent,"Lamp head",q*F(0,y,0)*up,h,d,color,mat)
    end
    ring(.71,1.26,1.18,patina)
    ring(1.37,.56,2.88,edge)
    ring(2.42,1.82,3.54,enamel)
    ring(1.72,.094,3.61,brass)
    ring(3.12,.16,3.73,edge)
    for i=0,7 do
        C.part(parent,"Vent",V(.22,.77,.07),
            q*R(0,i*pi/4,0)*F(0,2.43,1.76),rubber)
    end
    local segments,run = 16,4.27
    local a,b = 1.76,4.57
    local len = math.sqrt(run*run+(b-a)^2)
    local narrow,wide = a*math.tan(pi/segments),b*math.tan(pi/segments)
    for j=0,segments-1 do
        local face = q*R(0,j*2*pi/segments,0)*F(0,3.27+run/2,(a+b)/2)
            *R(0,0,pi/2)*R(0,-math.atan((b-a)/run),0)
        C.part(parent,"Black enamel",V(len,narrow*2,.115),face,enamel,metal)
        for _,sign in {-1,1} do
            local wing = Instance.new("WedgePart")
            wing.Name = "Reflector"
            wing.Size = V(.115,wide-narrow,len)
            wing.CFrame = face*F(0,sign*(narrow+wide)/2,0)
                *R(0,pi/2,0)*R(0,0,if sign==1 then 0 else pi)
            wing.Color=Color3.fromHex(enamel)
            wing.Material=metal
            wing.Anchored=true
            wing.CanCollide=false
            wing.CanTouch=false
            wing.CanQuery=false
            wing.Parent=parent
        end
    end
    ring(7.52,.23,9.42,edge)
    ring(7.617,.077,9.33,patina)
    local diffuser=ring(7.66,.08,8.94,"F6D6A0",Enum.Material.SmoothPlastic)
    diffuser.CastShadow=false
    local bulb=C.ball(parent,V(2.78,2.78,2.78),q*F(0,7.17,0),"FFDBA9",Enum.Material.Neon)
    bulb.CastShadow=false
    local pool=Instance.new("SpotLight")
    pool.Name="Task light"
    pool.Face=Enum.NormalId.Top
    pool.Range=33
    pool.Brightness=2.3
    pool.Color=Color3.fromRGB(255,213,154)
    pool.Angle=76
    pool.Shadows=true
    pool.Parent=bulb
end

local function lamp(root)
    local m=C.model(root,"Counterbalanced drafting lamp")
    local foot=V(11,0,-36.4)
    local function turn(y,h,d,tint)
        return cylinder(m,"Iron foot",F(foot+V(0,y,0))*up,h,d,tint)
    end
    turn(.12,.24,10.48,rubber)
    turn(.54,.65,10.78,enamel)
    turn(.87,.094,10.57,edge)
    turn(.96,.14,10.12,enamel)
    turn(1.055,.052,9.68,patina)
    turn(1.15,.17,9.58,enamel)
    turn(1.3,.28,3.3,edge)
    turn(1.69,.67,2.33,enamel)
    turn(2.08,.24,1.84,brass)
    turn(2.53,.81,1.34,edge)
    cylinder(m,"Switch bezel",F(foot+V(-2.01,1.33,2.69))*up,.26,1.12,patina)
    cylinder(m,"Toggle",F(foot+V(-1.9,1.77,2.69))*R(0,0,1.19),.94,.39,nickel)

    local base=foot+V(0,3.14,0)
    local elbow=foot+V(-9.43,14.18,0)
    local wrist=foot+V(.64,24.64,0)
    for _,p in {base,elbow,wrist} do
        local q=F(p)*R(0,-pi/2,0)
        cylinder(m,"Hinge",q,1.96,2.73,enamel)
        cylinder(m,"Bearing",q*F(1.02,0,0),.18,2.25,edge)
        cylinder(m,"Washer",q*F(1.17,0,0),.17,1.58,patina)
        cylinder(m,"Bolt",q*F(1.33,0,0),.24,1.06,brass)
        C.part(m,"Screw slot",V(.772,.09,.04),F(p)*F(0,0,1.46)*R(0,0,.54),rubber)
    end
    local function link(start,finish,spring)
        local d=finish-start
        local q=F((start+finish)*.5)*R(0,0,math.atan2(d.Y,d.X))
        for _,s in {-1,1} do
            C.part(m,"Radius arm",V(d.Magnitude,.52,.71),q*F(0,.84*s,0),enamel,metal)
        end
        cylinder(m,"Tension wire",q*F(0,0,.21),d.Magnitude-.92,.13,nickel)
        if spring then
            cylinder(m,"Spring",q*F(-1.82,0,.21),5.36,.63,edge)
            for i=-6,6 do
                cylinder(m,"Helix",q*F(-1.82+.41*i,0,.21)*R(0,0,.14),.19,.7,nickel)
            end
        end
    end
    link(base,elbow,true)
    link(elbow,wrist,false)
    local last=foot+V(-4.78,.5,0)
    for _,offset in {V(-6.48,.21,-.37),V(-8.57,.14,-1.66),V(-10.49,.14,-2.36),
            V(-14.79,.14,-2.78),V(-18.21,.14,-4.29),V(-20.87,.14,-6.29)} do
        C.rod(m,last,foot+offset,.26,rubber)
        last=foot+offset
    end
    head(m,wrist)
end

local function brushes(root)
    local m=C.model(root,"Bristle and copper")
    local base=F(-5.65,0,-31.97)
    local function tin(h,d,w,c)
        cylinder(m,"Rolled tin",base*F(0,h,0)*up,w,d,c)
    end
    tin(3.66,6.41,7.32,"38423E")
    tin(.18,6.57,.33,edge)
    for _,y in {1.03,1.37,5.63,5.97,6.31} do tin(y,6.54,.18,"4D5550") end
    tin(7.31,6.58,.22,nickel)
    tin(7.43,6.13,.052,"1C211F")
    -- Offset the bottom of each handle so its centre clears the can lip.
    for i,s in ipairs({
        {-1.32,-.61,.139,.04,.69,15,"AD794B"},
        {-.45,.85,.037,.13,.5,12.41,"714131"},
        {.42,-1.43,-.111,-.024,.6,16.9,"B48457"},
        {1.24,.15,-.183,.065,.66,13.4,"775039"},
        {.9,.34,-.028,.072,.37,16.5,"9F673D"}
    }) do
        local q=base*F(s[1],.11,s[2])*R(s[4],0,s[3])
        local d,h=s[5],s[6]
        local function rod(y,len,width,col,mat)
            cylinder(m,"Brush",q*F(0,y,0)*up,len,width,col,mat)
        end
        rod(h/2,h,d,s[7],wood)
        rod(h-1.11,1.96,d*1.41,if i%2==0 then patina else nickel)
        rod(h-1.86,.19,d*1.58,edge)
        rod(h-.32,.12,d*1.53,brass)
        rod(h+.86,2.1,d*1.29,if i%2==0 then "704731" else "BA895C",cloth)
    end
end

local function folios(root)
    local m=C.model(root,"Pattern books")
    for j,s in ipairs({{0,.027,3.15,"3B382D"},{3.15,-.083,2.3,"253D36"}}) do
        local q=F(29.72+j*.42,s[1],-34.6)*R(0,s[2],0)
        local h=s[3]
        local function block(x,y,z,w,t,l,c,mat)
            C.part(m,"Binding",V(w,t,l),q*F(x,y,z),c,mat)
        end
        block(0,h*.5,-.05,19.1,h-.47,11.55,"C8B695",wood)
        for _,y in {.14,h-.14} do block(0,y,0,19.75,.28,12.29,s[4],cloth) end
        block(0,h*.5,5.91,19.82,h,.63,s[4],cloth)
        for _,x in {-8.49,-7.95,7.95,8.49} do
            block(x,h*.5,6.249,.14,h-.14,.065,patina,metal)
        end
        block(0,h*.5,6.268,8.39,h*.61,.113,"5A3428",cloth)
        for _,y in {h*.31,h*.69} do block(0,y,6.35,7.96,.07,.07,brass,metal) end
        -- Thin strokes catch highlights like a worn foil cartouche.
        block(0,h*.5,6.35,4.28,.135,.074,brass,metal)
    end
    for i,t in ipairs({{47.45,-37.4,17.41,5.48},{53.67,-36.27,13.93,6.28}}) do
        local q=F(t[1],0,t[2])
        local h,d=t[3],t[4]
        local function band(y,l,w,c,mat)
            cylinder(m,"Plan tube",q*F(0,y,0)*up,l,w,c,mat)
        end
        band(h/2,h,d,if i==1 then "957550" else "745035",wood)
        band(.25,.5,d+.1,"5D4631",metal)
        band(h-.32,.68,d+.11,patina)
        band(h+.05,.12,d-.32,rubber)
        band(h+.98,2.1,d*.73,"E0CFB1",Enum.Material.SmoothPlastic)
        band(h+2.03,.04,d*.65,"76684A",wood)
        band(h-.89,.17,d+.03,edge)
        band(h*.64,.83,d+.05,"5C4936",cloth)
    end
end

return function(parent)
    local model=C.model(parent,"Architect's tools")
    lamp(model)
    brushes(model)
    folios(model)
    return model
end