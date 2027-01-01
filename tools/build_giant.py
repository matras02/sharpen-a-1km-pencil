"""Rebuild the giant pencil simulator. No previous place or assets needed."""
import argparse
import base64
import subprocess
import math
from pathlib import Path
from tempfile import NamedTemporaryFile
from xml.etree import ElementTree as ET

PROJECT = Path(__file__).resolve().parents[1]
SOURCES = {
    "ReplicatedStorage/Pencil": ("shared", ["Desk", "Craft", "Balance", "Economy", "Fittings"]),
    "StarterPlayer/StarterPlayerScripts/PencilClient": (
        "client", ["Plane", "Sole", "Mesh", "Pencil", "Finish", "Hud", "Shavings", "Counters", "Market", "Materials", "Play.client"]
    ),
    "ServerScriptService/Game": ("server", ["Ledger", "Piles", "Saves", "Workshop.server"]),
}


def sources():
    for folder, (directory, names) in SOURCES.items():
        for stem in names:
            path = PROJECT / "src" / directory / (stem + ".luau")
            name, _, suffix = stem.partition(".")
            kind = {"": "ModuleScript", "client": "LocalScript", "server": "Script"}[suffix]
            yield folder + "/" + name, kind, path.read_text(encoding="utf-8-sig")


def prop(node, kind, name, value=None):
    child = ET.SubElement(node.find("Properties"), kind, name=name)
    if value is not None:
        child.text = str(value)
    return child


def frame(cam, name, xyz, rows):
    cf = prop(cam, "CoordinateFrame", name)
    for axis, value in zip("XYZ", xyz):
        ET.SubElement(cf, axis).text = str(value)
    for i, row in enumerate(rows):
        for j, value in enumerate(row):
            ET.SubElement(cf, f"R{i}{j}").text = f"{value:.10g}"


def build():
    root = ET.Element("roblox", version="4")
    for key in ("null", "nil"):
        ET.SubElement(root, "External").text = key
    nodes = {"": root}

    def item(path, kind=None):
        parent, _, name = path.rpartition("/")
        obj = ET.SubElement(nodes[parent], "Item", {
            "class": kind or name, "referent": f"RBX{len(nodes)}"
        })
        nodes[path] = obj
        ET.SubElement(obj, "Properties")
        prop(obj, "string", "Name", name)
        return obj

    world = item("Workspace")
    item("Workspace/Terrain")
    cam = item("Workspace/Camera")
    prop(world, "Ref", "CurrentCamera", cam.get("referent"))
    prop(world, "bool", "StreamingEnabled", "false")
    # CFrame.lookAt(eye, focus) with world up +Y. Columns are right, up, back.
    eye, focus = (-25, 16, 29), (11, 6, 0)
    x, y, z = (a - b for a, b in zip(eye, focus))
    h, d = math.hypot(x, z), math.hypot(x, y, z)
    frame(cam, "CFrame", eye, [
        (z/h, -x*y/(h*d), x/d), (0, h/d, y/d), (-x/h, -z*y/(h*d), z/d)
    ])
    frame(cam, "Focus", focus, [(1, 0, 0), (0, 1, 0), (0, 0, 1)])
    prop(cam, "float", "FieldOfView", 53)
    light = item("Lighting")
    prop(light, "token", "Technology", 4)
    prop(light, "token", "LightingStyle", 0)
    prop(light, "bool", "PrioritizeLightingQuality", "true")
    prop(light, "bool", "GlobalShadows", "true")
    prop(item("StarterGui"), "token", "ScreenOrientation", 2)  # LandscapeSensor
    for folder in SOURCES:
        path = ""
        for name in folder.split("/"):
            path = path + "/" + name if path else name
            if path not in nodes:
                item(path, "Folder" if path == folder else name)
    for path, kind, source in sources():
        prop(item(path, kind), "ProtectedString", "Source", source)
    # Package local originals in bounded chunks for EditableImage. No asset
    # uploads, network downloads or third-party texture dependencies at runtime.
    for name, dimensions in [("Harbour", "1024:512"), ("Oak", "768:768")]:
        original = PROJECT / "art" / "sunroom" / (name + ".png")
        pixels = subprocess.check_output([
            "ffmpeg", "-v", "error", "-i", str(original), "-vf", "scale=" + dimensions + ":flags=lanczos",
            "-pix_fmt", "rgba", "-f", "rawvideo", "-frames:v", "1", "pipe:1"
        ])
        folder = "ReplicatedStorage/Pencil/" + name
        item(folder, "Folder")
        for index, offset in enumerate(range(0, len(pixels), 120000)):
            data = base64.b64encode(pixels[offset:offset+120000]).decode("ascii")
            prop(item(folder + "/" + str(index), "StringValue"), "string", "Value", data)
    for remote in ["Action", "Reply"]:
        item("ReplicatedStorage/Pencil/" + remote, "RemoteEvent")
    prop(nodes["StarterPlayer"], "float", "CameraMinZoomDistance", 0.5)
    prop(nodes["StarterPlayer"], "float", "CameraMaxZoomDistance", 52)
    ET.indent(root, space="\t")
    data = ET.tostring(root, encoding="utf-8") + b"\n"
    ET.fromstring(data)  # Invalid XML must never replace a playable file.
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("place", type=Path, nargs="?", default=PROJECT / "Sharpen.rbxlx")
    place = parser.parse_args().place
    if place.suffix.lower() != ".rbxlx":
        parser.error("Choose an .rbxlx output file")
    data = build()
    with NamedTemporaryFile(dir=place.parent, delete=False) as handle:
        temp = Path(handle.name)
        handle.write(data)
    try:
        temp.replace(place)
    finally:
        temp.unlink(missing_ok=True)
    print(f"Built {place} ({len(data):,} bytes)")


if __name__ == "__main__":
    main()
