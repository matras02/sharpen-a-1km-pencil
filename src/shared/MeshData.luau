-- Generated from art/workshop.py via Blender. Vertex xyz, triangle ijk + palette index.
local MeshPlane = require(script.Parent.MeshPlane)
local MeshChips = require(script.Parent.MeshChips)
local MeshBag = require(script.Parent.MeshBag)
local MeshProps = require(script.Parent.MeshProps)
local MeshPencil = require(script.Parent.MeshPencil)
return {
    Plane = MeshPlane.Plane,
    Wood = MeshChips.Wood,
    Paint = MeshChips.Paint,
    Gold = MeshChips.Gold,
    Graphite = MeshChips.Graphite,
    Bag = MeshBag.Bag,
    Lamp = MeshProps.Lamp,
    Vise = MeshProps.Vise,
    Pencil = MeshPencil.Pencil,
    Tail = MeshPencil.Tail,
}
