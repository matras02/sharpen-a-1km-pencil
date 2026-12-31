-- Run once in Studio's Edit command bar, after Desk(). The server removes this
-- entire model on Play. The scene uses native solids so it survives a local save.
local kit = game:GetService("ReplicatedStorage").Pencil
local C, B = require(kit.Craft), require(kit.Balance)
local v, at, rot = Vector3.new, CFrame.new, CFrame.Angles
local wood, metal = Enum.Material.Wood, Enum.Material.Metal
local brass, gold, walnut, leather = "C28A42", "FFD689", "63362B", "172F37"
local stand = C.model(nil, "EditorStand")
local frame = C.model(stand, "Walnut display case")

-- Two splayed rear braces hold the velvet panel 13 degrees off vertical.
local panel = at(0, 0.53, 1.24) * rot(math.rad(-13), 0, 0)
local function trim(name, x, y, z, width, height, depth, color, material)
	return C.part(frame, name, v(width, height, depth), panel * at(x, y, z), color, material)
end
local function screw(base)
	C.round(frame, v(0.055, 0.17, 0.17), base * rot(0, math.pi / 2, 0), gold, metal)
	C.part(frame, "Slot", v(0.11, 0.03, 0.016), base * at(0, 0, 0.03) * rot(0, 0, 0.63), walnut)
end
for _, side in {-1, 1} do
	local x = side * 6.72
	C.part(frame, "Foot", v(1.23, 0.52, 6.17), at(x, 0.26, -0.5), walnut, wood)
	C.part(frame, "Shoe", v(1.27, 0.51, 0.47), at(x, 0.26, 2.4), brass, metal)
	local a, b = v(x, 0.5, -3.2), panel * v(x, 8.86, -0.57)
	C.part(frame, "Brace", v(0.71, 0.62, (a-b).Magnitude), CFrame.lookAt((a+b)/2, b), walnut, wood)
end
trim("Carcass", 0, 5.2, -0.44, 16.65, 10.4, 0.85, walnut, wood)
trim("Velvet", 0, 5.2, 0, 15.92, 9.91, 0.09, "567C78", Enum.Material.SmoothPlastic)
for _, s in {-1, 1} do
	trim("Stile", 8.09*s, 5.2, 0.08, 0.51, 10.4, 0.52, "965136", wood)
	trim("Fillet", 7.79*s, 5.2, 0.095, 0.074, 10, 0.11, brass, metal)
	trim("Rail", 0, 5.2 + s*5.04, 0.08, 15.71, 0.32, 0.52, "985135", wood)
	trim("Inlay", 0, 5.2 + s*4.83, 0.095, 15.52, 0.072, 0.11, brass, metal)
	for _, y in {0.51, 9.89} do
		trim("Corner strap", 8.08*s, y, 0.349, 0.57, 0.96, 0.065, brass, metal)
		screw(panel * at(8.08*s, y, 0.38))
	end
end

local function inscription(part, text, color)
	local label = C.label(part, text, color, Enum.NormalId.Back, 92)
	label.Parent.LightInfluence = 0.08
	return label
end
local heading = trim("Enamel", 0, 9.14, 0.1, 11.92, 1.31, 0.13, leather)
inscription(heading, "Мастерская карандашей", "FFE7B2")
for _, side in {-1, 1} do
	trim("Rule", 6.78 * side, 9.13, 0.16, 1.06, 0.053, 0.08, brass, metal)
	C.part(frame, "Diamond", v(0.22, 0.22, 0.085),
		panel * at(side * 6.05, 9.13, 0.16) * rot(0, 0, math.pi/4), gold, metal)
end
trim("Plaque rim", 0, 1.08, 0.14, 10.85, 1.2, 0.18, brass, metal)
local plaque = trim("Plaque", 0, 1.08, 0.24, 10.64, 1.02, 0.06, "F0C174")
inscription(plaque, "Нажми F5, чтобы начать", "3B251C")
for _, x in {-5, 5} do screw(panel * at(x, 1.08, 0.27)) end

-- A regular even-sided prism is the union of half as many crossed blocks.
-- Each face of the tip is a flat trapezoid. A strip between two wedges gives
-- wood and graphite an identical boundary with no floating cylindrical core.
local function hex(n) return string.format("%06X", n) end
local function pencil(spec, row)
	local pencilModel = C.model(stand, "ATELIER " .. spec.grade)
	local origin = panel * at(0, row, 1.02)
	local count, radius = spec.sides, 0.925
	local half = math.pi/count
	local height, width = radius * math.cos(half), radius * math.sin(half)
	local endX, tipX = -3.9, -7.16
	local function prism(name, left, right, color, material)
		for j = 0, count/2-1 do
			local face = origin * at((left+right)/2, 0, 0) * rot(j*2*half, 0, 0)
			C.part(pencilModel, name, v(right-left, width*2, height*2), face, color, material)
		end
	end
	prism("Lacquer", endX, 4.65, hex(spec.body))
	prism("Foil", 4.65, 4.79, gold, metal)
	prism("Dipped end", 4.79, 5.42, hex(spec.cap))

	local function bevel(face, start, finish, color, name)
		local delta = finish - start
		local run = endX - tipX
		local length = math.sqrt(run*run + height*height)*delta
		local center = (start+finish) * 0.5
		local plane = face * at(tipX + run*center, 0, height*center)
			* rot(0, -math.atan(height/run), 0) * at(0, 0, -0.012)
		if start > 0 then
			C.part(pencilModel, name, v(length, width*2*start, 0.024), plane, color)
		end
		for _, sign in {-1, 1} do
			local wedge = Instance.new("WedgePart")
			wedge.Name = name
			wedge.Size = v(0.024, width*delta, length)
			wedge.CFrame = plane * at(0, sign*width*center, 0)
				* rot(0, math.pi/2, 0) * rot(0, 0, if sign == 1 then 0 else math.pi)
			wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = true, false, false, false
			wedge.Color = Color3.fromHex(color)
			wedge.Material = Enum.Material.SmoothPlastic
			wedge.Parent = pencilModel
		end
	end
	local chips = {"F4B86C", "DE9450", "FFE0A6", "ECA45E", "FFCF86"}
	local lead = {"302A35", "423D49", "211F26"}
	local ratio = spec.core/B.stock
	for j = 0, count-1 do
		local face = origin * rot(j*2*half, 0, 0)
		bevel(face, 0, ratio, lead[j%3+1], "Graphite")
		bevel(face, ratio, 1, chips[(j*3)%5+1], "Cedar")
		for _, sign in {-1, 1} do
			local line = if sign == 1 then spec.stripe else spec.edge
			C.part(pencilModel, "Pinstripe", v(4.65-endX, 0.055, 0.014),
				face * at((4.65+endX)/2, sign*(width-0.037), height+0.002), hex(line))
		end
	end
	local mark = C.part(pencilModel, "Stamp", v(4.69, width*1.6, 0.012),
		origin * at(1.31, 0, height+0.01), "FFFFFF")
	mark.Transparency = 1
	inscription(mark, "ATELIER  •  " .. spec.grade, spec.foil)
	local function ring(a, b, diameter, color, material)
		C.round(pencilModel, v(b-a, diameter, diameter), origin * at((a+b)/2, 0, 0), color, material)
	end
	ring(5.42, 6.38, 1.78, "BC8651", metal)
	for _, x in {5.48, 5.69, 6.11, 6.32} do ring(x-0.049, x+0.049, 1.87, "FFE2A0", metal) end
	ring(6.38, 7.08, 1.57, hex(spec.rubber))
	ring(7.08, 7.15, 1.48, hex(spec.rubber))

	for _, x in {-2.94, 4.14} do
		trim("Rest", x, row-0.92, 0.86, 0.45, 0.2, 1.65, brass, metal)
		trim("Catch", x, row-0.69, 1.75, 0.45, 0.66, 0.16, brass, metal)
		screw(panel * at(x, row-0.67, 1.83))
	end
end

for index, spec in ipairs(B.pencils) do
	pencil(spec, 7.39 - (index-1)*2.22)
end
local old = workspace:FindFirstChild("EditorStand")
if old then old:Destroy() end
stand.Parent = workspace

local camera = workspace.CurrentCamera
local target = v(0, 5.51, 0.35)
local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
camera.FieldOfView = 28
camera.Focus = at(target)
camera.CFrame = CFrame.lookAt(target + v(-4.3, 6.3, 26.5) * math.clamp(1.53/aspect, 1, 2.3), target)
