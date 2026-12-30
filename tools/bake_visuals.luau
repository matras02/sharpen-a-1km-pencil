-- Studio's Edit command bar, only in a fresh intermediate copy with the two
-- visual sources already synced. Does not rebuild the editor pencil.
assert(game.Name == "VisualsStaging.rbxlx" and not game:GetService("RunService"):IsRunning(),
	"Open VisualsStaging.rbxlx in Edit")
local preview = workspace.EditorPreview
local desks = require(game.ReplicatedStorage.Pencil.Desk)
local carts = require(game.StarterPlayer.StarterPlayerScripts.PencilClient.Carts)()
carts.language("ru")
-- Editable meshes are client-only. The rest of the carts are native Studio parts.
for _,p in carts.model:GetDescendants() do
	if p:IsA("MeshPart") then p:Destroy() end
end
preview["Supply carts"]:Destroy()
carts.model.Parent = preview
workspace.DrawingDesk:Destroy()
desks()
return #workspace.DrawingDesk:GetDescendants(), #carts.model:GetDescendants()
