-- Run from Studio Play on the client. One placement at the start, then walk.
local Players, Run = game:GetService("Players"), game:GetService("RunService")
assert(Run:IsStudio() and Run:IsClient())
local char = assert(Players.LocalPlayer.Character)
local root, hum = char.HumanoidRootPart, char.Humanoid
local v, cam = Vector3.new, workspace.CurrentCamera
local route = {{2,8.6},{104,8.6},{104,-8.6},{-13,-8.6},{-13,22},{2,22},{2,8.6}}
local log, samples = {}, {}
local function note(msg) table.insert(log,msg) end
local function flat(p) return v(p.X,0,p.Z) end
local destination, travel, visited, last = nil, 0, 0, nil
char:PivotTo(CFrame.new(2,3.55,8.6))
task.wait(.75)
local function drive(dt)
	if not destination then return end
	local p = flat(root.Position)
	if last then travel += (p-last).Magnitude end
	last = p
	local delta = destination-p
	hum:Move(if delta.Magnitude>.55 then delta.Unit else v(), false)
	cam.CFrame = CFrame.lookAt(char.Head.Position, v(math.clamp(p.X+math.sign(delta.X)*16,0,96),5.2,0))
	table.insert(samples,dt)
end
local function walk()
	cam.CameraType = Enum.CameraType.Scriptable
	Run:BindToRenderStep("VisualsQA", Enum.RenderPriority.Camera.Value+1, drive)
	for i=2,#route do
		local pt = route[i]
		destination = v(pt[1],0,pt[2])
		local deadline = os.clock()+13
		repeat task.wait(.04) until (flat(root.Position)-destination).Magnitude<.9 or os.clock()>deadline
		note(string.format("Leg %d: x=%.2f y=%.2f z=%.2f",i-1,root.Position.X,root.Position.Y,root.Position.Z))
		assert((flat(root.Position)-destination).Magnitude<1,"stalled on leg "..(i-1))
		visited += 1
	end
end
local ok,why = pcall(walk)
Run:UnbindFromRenderStep("VisualsQA")
hum:Move(v(), false)
cam.CameraType = Enum.CameraType.Custom
local elapsed = 0
for _,dt in samples do elapsed += dt end
table.sort(samples)
if #samples>0 then
	note(string.format("%d/%d legs, %.1f studs. %d frames, %.2fs, %.1f FPS, p95 %.2f ms, worst %.2f ms",
		visited,#route-1,travel,#samples,elapsed,#samples/elapsed,samples[math.ceil(#samples*.95)]*1000,samples[#samples]*1000))
end
note(if ok then "PASS full circuit" else "FAIL "..tostring(why))
return table.concat(log,"\n")
