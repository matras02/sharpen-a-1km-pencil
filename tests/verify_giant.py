"""Check all runtime scripts against local sources, including after a Studio save."""
import argparse
import base64
from pathlib import Path
import sys
from xml.etree import ElementTree as ET

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / "tools"))
from build_giant import sources


def verify(root):
    if root.tag != "roblox" or root.get("version") != "4":
        raise ValueError("Expected Roblox XML v4")
    expected = {path: (kind, source) for path, kind, source in sources()}
    sizes = {"Harbour": 1024 * 512 * 4, "Oak": 768 * 768 * 4}
    textures = {"ReplicatedStorage/Pencil/" + name: size for name, size in sizes.items()}
    seen = set()
    lighting = root.find("Item[@class='Lighting']/Properties")
    for setting, required in {"LightingStyle": "0", "PrioritizeLightingQuality": "true", "GlobalShadows": "true"}.items():
        if lighting is None or lighting.findtext(f"*[@name='{setting}']") != required:
            raise ValueError(f"Incorrect lighting setting: {setting}")
    events = {"ReplicatedStorage/Pencil/Action", "ReplicatedStorage/Pencil/Reply"}

    def walk(node, prefix=""):
        for item in node.findall("Item"):
            name = item.findtext("Properties/*[@name='Name']")
            path = prefix + name
            kind = item.get("class")
            if path in textures:
                expected_bytes = textures.pop(path)
                chunks = {}
                for child in item.findall("Item"):
                    key = int(child.findtext("Properties/*[@name='Name']"))
                    data = child.findtext("Properties/string[@name='Value']")
                    if key in chunks or child.get("class") != "StringValue":
                        raise ValueError(f"Invalid chunk {key} at {path}")
                    chunks[key] = base64.b64decode(data, validate=True)
                if sorted(chunks) != list(range(len(chunks))) or sum(map(len, chunks.values())) != expected_bytes:
                    raise ValueError(f"Incomplete RGBA data at {path}")
            if kind in {"RemoteEvent", "UnreliableRemoteEvent", "RemoteFunction"}:
                if path not in events or kind != "RemoteEvent":
                    raise ValueError(f"Unexpected {kind} at {path}")
                events.remove(path)
            if kind in {"Script", "LocalScript", "ModuleScript"}:
                if path in seen or path not in expected:
                    raise ValueError(f"Duplicate or unexpected {kind} at {path}")
                seen.add(path)
                source = item.findtext("Properties/ProtectedString[@name='Source']")
                if (kind, source) != expected[path]:
                    raise ValueError(f"Class or source mismatch at {path}")
                if item.findtext("Properties/bool[@name='Disabled']") == "true":
                    raise ValueError(f"Disabled script at {path}")
            walk(item, path + "/")

    walk(root)
    missing = (expected.keys() - seen) | events | set(textures)
    if missing:
        raise ValueError(f"Missing instances: {sorted(missing)}")
    return len(seen)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("place", type=Path, nargs="?", default=PROJECT / "Sharpen.rbxlx")
    place = parser.parse_args().place
    count = verify(ET.parse(place).getroot())
    print(f"PASS {place.name}: {count} Luau sources, exact paths, no extra scripts or remotes, 2 embedded textures, realistic lighting and shadows.")
