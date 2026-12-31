"""Check all runtime scripts against local sources, including after a Studio save."""
import argparse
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
    seen = set()
    events = {"ReplicatedStorage/Pencil/Action", "ReplicatedStorage/Pencil/Reply"}

    def walk(node, prefix=""):
        for item in node.findall("Item"):
            name = item.findtext("Properties/*[@name='Name']")
            path = prefix + name
            kind = item.get("class")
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
    missing = (expected.keys() - seen) | events
    if missing:
        raise ValueError(f"Missing scripts: {sorted(missing)}")
    return len(seen)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("place", type=Path, nargs="?", default=PROJECT / "Sharpen.rbxlx")
    place = parser.parse_args().place
    count = verify(ET.parse(place).getroot())
    print(f"PASS {place.name}: {count} Luau sources, exact paths, no extra scripts or remotes.")
