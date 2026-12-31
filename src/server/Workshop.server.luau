-- Each player has their own workpiece and crank. No shared inventory or saves.
game:GetService("Players").CharacterAutoLoads = false
local stand=workspace:FindFirstChild("EditorStand")
if stand then stand:Destroy() end
require(game:GetService("ReplicatedStorage").Pencil.Desk)()
