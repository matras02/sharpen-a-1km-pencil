-- Standalone scenery. All dimensions are in studs, with the worktop at y = 0.
return function()
	local lighting = game:GetService("Lighting")
	local rgb, v, at = Color3.fromRGB, Vector3.new, CFrame.new
	lighting.ClockTime = 10.4
	lighting.GeographicLatitude = 48
	lighting.Brightness = 2.05
	lighting.Ambient = rgb(127, 124, 128)
	lighting.OutdoorAmbient = rgb(164, 159, 154)
	lighting.GlobalShadows = true
	lighting.EnvironmentDiffuseScale = 0.42
	lighting.EnvironmentSpecularScale = 0.32
	lighting.ShadowSoftness = 0.32
	lighting.ExposureCompensation = -0.035

	if workspace:FindFirstChild("DrawingDesk") then return end
	local desk = Instance.new("Model")
	desk.Name = "DrawingDesk"

	local wood, metal = Enum.Material.Wood, Enum.Material.Metal
	local oak, walnut, edge = rgb(175, 113, 67), rgb(102, 61, 43), rgb(74, 46, 34)
	local iron, steel, brass = rgb(58, 68, 75), rgb(165, 181, 181), rgb(219, 158, 72)
	local cream, ink = rgb(224, 206, 170), rgb(48, 65, 77)
	local function turn(degrees)
		return CFrame.Angles(0, math.rad(degrees), 0)
	end
	local function tilt(degrees)
		return CFrame.Angles(0, 0, math.rad(degrees))
	end
	local function part(name, cf, size, color, material, shape)
		local p = Instance.new(if shape == "wedge" then "WedgePart" else "Part")
		if shape == "pin" then p.Shape = Enum.PartType.Cylinder end
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = desk
		return p
	end
	local function pin(cf, diameter, color)
		part("Rivet", cf * turn(90), v(0.06, diameter, diameter), color, metal, "pin")
	end

	-- Broad maple boards. The edges meet above a recessed, darker subtop.
	part("Bench frame", at(0, -1.32, 1), v(72, 1.1, 26), walnut, wood)
	local maple = {rgb(185, 128, 79), rgb(191, 131, 80), rgb(188, 127, 75)}
	for i = 0, 7 do
		part("Maple plank", at(0, -0.4, -10.375 + 3.25 * i), v(72, 0.8, 3.23),
			maple[i % 3 + 1], wood).CanCollide = true
	end
	part("Front lip", at(0, -0.9, 14.15), v(72, 1.8, 0.3), oak, wood)
	for _, x in {-35, 35} do
		part("End wall", at(x, 6, 2), v(1, 54, 60), rgb(91, 123, 117))
		for _, z in {-9, 1, 11} do
			part("Upright", at(x * 0.977, 11, z), v(0.8, 23, 0.68), walnut, wood)
		end
	end

	-- Dark painted tool board and joinery, wrapping around a recessed window.
	local board = rgb(59, 102, 99)
	part("Tool board", at(-13.5, 12, -12.35), v(43, 26, 0.7), board, wood)
	part("Far wall", at(29.5, 12, -12.35), v(11, 26, 0.7), board, wood)
	part("Lintel", at(16, 20, -12.35), v(16, 10, 0.7), board, wood)
	part("Apron", at(16, 0.8, -12.35), v(16, 2.1, 0.7), board, wood)
	part("Kickboard", at(0, 0.48, -11.71), v(70, 0.96, 0.58), walnut, wood)
	part("Bead", at(0, 1, -11.71), v(70, 0.11, 0.65), oak, wood)
	for _, x in {-29, -21, -6.7, 7.8, 24.2, 31} do
		part("Stile", at(x, 10.2, -11.78), v(0.45, 20.4, 0.5), rgb(47, 82, 79), wood)
	end
	for _, y in {6.5, 13.35} do
		part("Rail", at(-13.5, y, -11.81), v(43, 0.29, 0.41), rgb(46, 81, 77), wood)
	end
	for _, x in {-19, -17.5, -16, -14.5, -13, -11.5, -10, -8.5, -5, -3.5, -2, -0.5, 1, 2.5, 4, 5.5} do
		for _, y in {7.45, 9.7, 11.95} do
			part("Peg hole", at(x, y, -11.99) * turn(90), v(0.045, 0.14, 0.14),
				rgb(40, 73, 72), nil, "pin").CastShadow = false
		end
	end

	-- Carpenter's saw. A tapered blade, cut teeth and an open wooden grip.
	local saw = at(-11.74, 10.2, -11.42) * tilt(-12)
	part("Saw back", saw * at(-0.4, 0.28, 0), v(6.7, 0.61, 0.13), steel, metal)
	part("Taper", saw * at(-0.4, -0.55, 0) * turn(90) * tilt(180),
		v(0.13, 1.05, 6.7), steel, metal, "wedge")
	for i = 0, 16 do
		part("Tooth", saw * at(-3.55 + i * 0.39, -0.057 - i * 0.061, 0) * tilt(-40),
			v(0.26, 0.26, 0.11), steel, metal)
	end
	local handle = saw * at(3.21, -0.15, 0) * tilt(-9)
	part("Heel", handle, v(0.73, 2.2, 0.42), oak, wood)
	part("Grip", handle * at(1.45, 0, 0), v(0.49, 2.12, 0.42), oak, wood)
	for _, dy in {-0.9, 0.9} do
		part("Handle rail", handle * at(0.76, dy, 0), v(1.4, 0.42, 0.42), oak, wood)
		pin(handle * at(0, dy * 0.64, 0.21), 0.24, brass)
	end
	for _, x in {-14, -9} do
		part("Hook", at(x, 11.34 - (x + 14) * 0.21, -11.62), v(0.14, 0.17, 0.82), iron, metal)
	end

	local hammer = at(-17.55, 9.62, -11.31) * tilt(-13)
	part("Hickory", hammer, v(0.53, 5, 0.52), oak, wood)
	part("Grip", hammer * at(0, -1.7, 0), v(0.62, 1.65, 0.62), ink)
	part("Mallet", hammer * at(0, 1.94, 0), v(3.05, 1.35, 0.98), walnut, wood)
	for _, x in {-1.39, 1.39} do
		part("Striking face", hammer * at(x, 1.94, 0), v(0.38, 1.44, 1.06), cream, wood)
	end
	for i, width in {0.32, 0.51, 0.73, 1.01} do
		local chisel = at(1.67 * i - 3.12, 9.5, -11.31)
		part("Steel tang", chisel * at(0, -0.53, 0), v(0.24, 1.86, 0.23), iron, metal)
		part("Chisel", chisel * at(0, -1.75, 0), v(width, 1.26, 0.23), steel, metal)
		part("Honed edge", chisel * at(0, -2.29, 0.12), v(width, 0.17, 0.03), cream, metal)
		part("Boxwood", chisel * at(0, 1.32, 0), v(0.65, 2.31, 0.66), oak, wood)
		part("Ferrule", chisel * at(0, 0.33, 0), v(0.7, 0.43, 0.7), brass, metal)
		part("Cap", chisel * at(0, 2.45, 0), v(0.71, 0.22, 0.71), walnut, wood)
	end
	part("Chisel rack", at(1.05, 9.37, -10.97), v(8.34, 0.53, 0.39), walnut, wood)
	for _, x in {-2.7, 4.8} do
		pin(at(x, 9.37, -10.76), 0.2, brass)
	end

	-- Pantry-style drawers, kept at the far end of the bench.
	part("Parts cabinet", at(-18.05, 2.24, -9.98), v(9.4, 4.48, 3.53), walnut, wood)
	part("Cabinet top", at(-18.05, 4.58, -9.98), v(9.76, 0.2, 3.86), oak, wood)
	for _, x in {-20.32, -15.78} do
		for _, y in {0.83, 2.23, 3.63} do
			part("Drawer", at(x, y, -8.14), v(4.36, 1.29, 0.24), rgb(138, 82, 52), wood)
			part("Label holder", at(x, y, -7.99), v(1.64, 0.66, 0.11), brass, metal)
			part("Paper", at(x, y + 0.07, -7.91), v(1.42, 0.37, 0.06), cream)
			part("Pull", at(x, y - 0.25, -7.84), v(1.3, 0.14, 0.3), edge)
		end
	end

	-- Layered outdoor silhouettes behind the sash instead of a decal or transparent panes.
	local sky = part("Daylight", at(16, 11, -23), v(64, 38, 0.2), rgb(139, 158, 177), Enum.Material.Neon)
	sky.CastShadow = false
	local canopy = {rgb(92, 142, 106), rgb(129, 165, 103), rgb(172, 190, 114)}
	for _, spec in {{7, 6, -18}, {14, 3, -19.3}, {21, 5, -17.5}, {26, 10, -20.7}} do
		local tree = at(spec[1], spec[2], spec[3])
		part("Branch", tree * at(-0.62, -4.1, 0) * tilt(-9), v(0.73, 9.4, 0.67), walnut, wood)
		for j = 1, 3 do
			part("Leaves", tree * at((j - 2) * 2.25, (j % 2) * -1.55, j * 0.49)
				* tilt(36 - j * 16) * turn(j * 13), v(5.1, 5.2, 3.8), canopy[j]).CastShadow = false
		end
	end
	for _, x in {8.28, 23.72} do
		part("Jamb", at(x, 8.27, -11.98), v(0.76, 13.64, 1.04), cream, wood)
	end
	for _, y in {2.15, 14.67} do
		part("Sash", at(16, y, -11.92), v(15.1, 0.77, 1), cream, wood)
	end
	part("Mullion", at(15.65, 8.32, -12.04), v(0.39, 12.51, 0.53), cream, wood)
	part("Transom", at(16, 8.66, -12.06), v(15, 0.35, 0.52), cream, wood)
	part("Window sill", at(16, 1.79, -10.98), v(17.25, 0.48, 2.86), oak, wood)

	local pot = at(15.82, 2.03, -10.68) * turn(16)
	local clay = rgb(165, 81, 54)
	part("Pot", pot * at(0, 0.76, 0), v(1.88, 1.52, 1.88), clay)
	part("Lip", pot * at(0, 1.52, 0), v(2.18, 0.44, 2.18), rgb(191, 101, 63))
	part("Soil", pot * at(0, 1.75, 0), v(1.9, 0.07, 1.9), edge)
	for i = 1, 8 do
		local leaf = pot * at(0, 1.7, 0) * turn(i * 137) * tilt(12 + i * 7)
		part("Leaf", leaf * at(0, 1.1, 0) * turn(90), v(0.63, 2.27, 0.38),
			canopy[i % 3 + 1], nil, "wedge")
	end

	-- Near silhouettes frame the mechanism without entering its working volume.
	for i, cover in {ink, rgb(55, 110, 93)} do
		local book = at(-15.53, (i - 1) * 0.71, 1.94) * turn(if i == 1 then 11 else -6)
		for _, height in {0.06, 0.65} do
			part("Book cloth", book * at(0, height, 0), v(5.25, 0.12, 6.36), cover)
		end
		part("Pages", book * at(0, 0.35, 0), v(5.01, 0.53, 6.17), cream)
		part("Spine", book * at(2.49, 0.35, 0), v(0.3, 0.68, 6.34), cover)
		for _, z in {-2.55, 2.55} do
			part("Binding", book * at(2.5, 0.35, z), v(0.32, 0.7, 0.26), brass)
		end
	end
	local ruler = at(13.45, 0.1, 3.93) * turn(17)
	part("Folding rule", ruler, v(7.5, 0.2, 1.33), rgb(215, 164, 94), wood)
	for i = 0, 24 do
		local length = if i % 4 == 0 then 0.71 elseif i % 2 == 0 then 0.47 else 0.29
		part("Graduation", ruler * at(-3.23 + 0.26 * i, 0.106, -0.62 + length / 2),
			v(0.043, 0.014, length), edge).CastShadow = false
	end
	part("End shoe", ruler * at(-3.58, 0, 0), v(0.36, 0.23, 1.37), brass, metal)
	-- A narrow contact shadow keeps the machine grounded at low graphics quality.
	for j=1,3 do
		local pad=part("Contact",at(-1.85,.011*j,0),v(20.3-.46*j,.01,7.18-.46*j),rgb(50,27,26))
		pad.Transparency=.84-.035*j
		pad.CastShadow=false
	end
	desk.Parent = workspace
end
