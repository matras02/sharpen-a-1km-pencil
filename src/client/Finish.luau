-- One local atlas for the entire pencil. U runs along the shaft. V wraps
-- once around each material, with a 16 texel bleed for mip filtering.
local W = 576
local tau = 2*math.pi
local sin,cos,floor = math.sin,math.cos,math.floor
local function rgba(r,g,b)
	return 0xff000000 + math.clamp(floor(r),0,255)
		+ 256*math.clamp(floor(g),0,255) + 65536*math.clamp(floor(b),0,255)
end

local function paint(pixels)
	-- Local sequence. Generating the finish must not affect game randoms.
	local seed = 7521
	local function random()
		seed = (seed*1664525+1013904223)%4294967296
		return seed/4294967296
	end
	local last = os.clock()
	local function pace()
		if os.clock()-last>.012 then task.wait() last=os.clock() end
	end
	-- Vary the width of the soft earlywood and the density of the fine,
	-- darker latewood. The blade crosses the fibres at a slight angle.
	local rings = table.create(276*16)
	for i=0,276*16-1 do
		local a = tau*i/(276*16)
		-- Dry pencil cedar has fine, close growth lines. Keep their edges
		-- narrow so the grain doesn't look like flutes feeding into the tip.
		local ring = 17*a + .94*sin(3*a) + .36*sin(9*a+.38)
		local line = (.5+.5*cos(ring))
		rings[i+1] = 4*sin(4*a)+3*cos(11*a+.35)+4.2*sin(ring)
			- (21+7*sin(8*a))*line^10 + 3*sin(92*a+sin(19*a))
	end
	local function strip(start,h,kind)
		local cedar,lead=kind=="cedar",kind=="lead"
		local colors=table.create(193)
		for i=-96,96 do
			-- Keep enough headroom for sun-facing dry heartwood. The core
			-- is dark neutral graphite even on a freshly exposed facet.
			colors[97+i] = if cedar then rgba(207+i*.91,151+i*1.11,105+i*1.02)
				elseif lead then rgba(55+i,56+i,60+i*1.02)
				else rgba(40+i*.88,92+i,76+i*.91)
		end
		local strength = if cedar then 16 elseif lead then 3 else 6
		local speck = if cedar then 14 elseif lead then 17 else 8
		local span = if lead then 36 else 48
		local knots = W/span
		for y=0,h-1 do
			local a=tau*y/h
			local grain = (random()-.5)*strength
			local body = if cedar then 0 else (3*sin(3*a)+1.8*cos(9*a))
			local offset = (start+y)*W
			local first = (random()-.5)*strength
			local value = first
			local warp = 0
			local wave = .54+.19*cos(2*a)
			for j=0,knots-1 do
				local x0=j*span
				local b=tau*(j+1)/knots
				local nextValue = if j==knots-1 then first else (random()-.5)*strength
				local nextWarp = if cedar then 16*(wave*4.6*sin(b)+1.2*sin(2*b)*cos(3*a)
					+.24*sin(4*b)*sin(9*a)+.11*sin(7*b)) else 0
				local dv,dw=(nextValue-value)/span,(nextWarp-warp)/span
				for x=x0,x0+span-1 do
					seed = (seed*1664525+1013904223)%4294967296
					local shade = body+grain+value+(seed/4294967296-.5)*speck
					if cedar then shade+=rings[1+floor(16*y+warp)%(276*16)] end
					buffer.writeu32(pixels,4*(offset+x),colors[97+floor(.5+shade)])
					value+=dv warp+=dw
				end
				value=nextValue warp=nextWarp
			end
			if y%24==0 then pace() end
		end
		-- Interrupted fibres and pores, burnished graphite particles, and
		-- occasional abrasions through the enamel. Dashes wrap across U.
		local count = if cedar then 5280 elseif lead then 2400 else 1170
		for i=1,count do
			local x,y=floor(random()*W),floor(random()*h)
			local n = 1+floor(random()^3*(if cedar then 42 elseif lead then 6 else 84))
			local bright = random()>.66
			local worn = kind=="enamel" and random()<.047
			local delta = if cedar then (if bright then 21 else -30)
				elseif lead then (if bright then 17 else -14) else (if bright then 12 else -12)
			local intensity = delta*(.4+random()*.6)
			for k=0,n-1 do
				local p = 4*((start+y)*W+(x+k)%W)
				local t = 2*(k+.5)/n-1
				local f = (.8+.2*random())*(1-t*t)
				local d = f*intensity
				local r,g,b=buffer.readu8(pixels,p),buffer.readu8(pixels,p+1),buffer.readu8(pixels,p+2)
				if worn then r+=f*106 g+=f*47 b+=f*6 end
				buffer.writeu32(pixels,p,rgba(r+d,g+d,b+d))
			end
			if i%512==0 then pace() end
		end
		buffer.copy(pixels,(start-16)*W*4,pixels,(start+h-16)*W*4,16*W*4)
		buffer.copy(pixels,(start+h)*W*4,pixels,start*W*4,16*W*4)
	end
	strip(16,290,"enamel")
	strip(338,276,"cedar")
	strip(646,106,"lead")
end

-- Small relief across the fibres, with the same direction and slight
-- wander as the albedo. Downsample along the grain, retain each growth
-- line across it. UV islands include guard rows, so neighbouring materials
-- never contribute to the derivatives.
local AS=game:GetService("AssetService")
local function relief(pixels)
	local w=W/3
	local map=AS:CreateEditableImage({Size=Vector2.new(w,768)})
	if not map then return nil end
	local normals=buffer.create(w*768*4)
	for y=0,767 do
		local cedar=y>=322 and y<630
		local lead=y>=630
		local strength=if cedar then .68 elseif lead then .49 else .14
		local base=(y*W+1)*4+1
		for x=0,w-1 do
			local p=base+x*12
			local dx=buffer.readu8(pixels,p-4)-buffer.readu8(pixels,p+4)
			local dy=buffer.readu8(pixels,p+(if y<767 then W*4 else 0))
				-buffer.readu8(pixels,p-(if y>0 then W*4 else 0))
			local u=math.clamp(dx*strength,-25,25)
			local v=math.clamp(dy*strength,-30,30)
			local z=math.sqrt(127*127-u*u-v*v)
			buffer.writeu32(normals,4*(y*w+x),rgba(128+u,128+v,128+z))
		end
	end
	map:WritePixelsBuffer(Vector2.zero,map.Size,normals)
	return Content.fromObject(map)
end

return function()
	local size=Vector2.new(W,768)
	local image=AS:CreateEditableImage({Size=size})
	if not image then return nil end
	local pixels=buffer.create(W*768*4)
	paint(pixels)
	image:WritePixelsBuffer(Vector2.zero,size,pixels)
	-- Same UV islands as the colour map. Roughness is nearly constant
	-- across a layer, so a tiny shared map suffices. One pixel per 8 rows.
	local function drySurface()
		local rough=assert(AS:CreateEditableImage({Size=Vector2.new(4,96)}))
		local data=buffer.create(4*96*4)
		for y=0,95 do
			local r=if y<40 then 194 elseif y<79 then 251 else 248
			buffer.fill(data,y*16,r,16)
			for i=0,3 do buffer.writeu8(data,y*16+i*4+3,255) end
		end
		rough:WritePixelsBuffer(Vector2.zero,rough.Size,data)
		local surface=AS:CreateSurfaceAppearanceAsync({
			ColorMap=Content.fromObject(image),
			RoughnessMap=Content.fromObject(rough),
			NormalMap=relief(pixels),
		})
		surface.Name="Dry cedar"
		return surface
	end
	local ok,appearance=pcall(drySurface)
	if not ok then warn("Pencil finish fallback",appearance) end
	return {color=image,appearance=if ok then appearance else nil}
end
