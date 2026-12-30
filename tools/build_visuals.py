"""Build the visual test place from a Studio-saved VisualsStaging.rbxlx.

Run with --verify to audit the shipped copy without staging or writing files.
The original is always read-only. Never reserialize its XML or save over it.
"""
import argparse
from pathlib import Path
from tempfile import NamedTemporaryFile
from xml.etree import ElementTree as ET
from xml.parsers import expat

from update_place import PROJECT, FOLDERS, cdata, index, sources

BASE = PROJECT / "Sharpen.rbxlx"
STAGING = PROJECT / "VisualsStaging.rbxlx"
OUTPUT = PROJECT / "Sharpen-Visuals.rbxlx"
SCENE = {
    ("Workspace", "DrawingDesk"): "Model",
    ("Workspace", "EditorPreview", "Supply carts"): "Model",
    ("Lighting",): "Lighting",
}
MODULES = (FOLDERS["shared"] + "/Desk", FOLDERS["client"] + "/Carts")


def scene_spans(data):
    """Find complete Item byte ranges without consuming surrounding whitespace."""
    parser = expat.ParserCreate()
    stack, spans = [], {}

    def start(tag, attrs):
        if tag == "Item":
            stack.append((parser.CurrentByteIndex, attrs["class"], []))
        elif tag == "string" and attrs.get("name") == "Name":
            parser.CharacterDataHandler = stack[-1][2].append

    def end(tag):
        if tag == "string":
            parser.CharacterDataHandler = None
        elif tag == "Item":
            path = tuple("".join(names) for _, _, names in stack)
            begin, kind, _ = stack.pop()
            if path in SCENE:
                if path in spans or kind != SCENE[path]:
                    raise ValueError(f"Duplicate or unexpected class at {path}")
                spans[path] = begin, data.index(b">", parser.CurrentByteIndex) + 1

    parser.StartElementHandler = start
    parser.EndElementHandler = end
    parser.Parse(data, True)
    if spans.keys() != SCENE.keys():
        raise ValueError(f"Missing visual models or lighting: {SCENE.keys() - spans.keys()}")
    return spans


def build(original, staging):
    old, new = scene_spans(original), scene_spans(staging)
    edits = []
    for path in SCENE:
        start, end = new[path]
        edits.append((*old[path], staging[start:end]))

    # Do not import any scripts from the Studio session.
    scripts, _ = index(original)
    expected = sources()
    for key in MODULES:
        item = scripts[key]
        source = expected[key][1]
        if source != item["source"]:
            edits.append((item["start"], item["end"], cdata(source)))
    output = bytearray(original)
    for start, end, value in sorted(edits, reverse=True):
        output[start:end] = value
    return bytes(output)


def check_geometry(original, output):
    """Keep the original floor, rail, spawn and four shop colliders exactly."""
    def geometry(data, *, baseline=False):
        spans = scene_spans(data)
        def subtree(path):
            start, end = spans[path]
            return ET.fromstring(data[start:end])

        def signature(item):
            props = item.find("Properties")
            return tuple(props.findtext(f"*[@name='{name}']") for name in
                         ("shape", "CanCollide", "CanQuery", "CanTouch", "Anchored")) + tuple(
                float(n.text) for name in ("size", "CFrame") for n in props.find(f"*[@name='{name}']"))

        def solids(model):
            for item in model.iter("Item"):
                if item.find("Properties/Vector3[@name='size']") is not None and item.findtext(
                        "Properties/bool[@name='CanCollide']") == "true":
                    yield item

        desk = subtree(("Workspace", "DrawingDesk"))
        # In the original only the base, boards, perimeter and ruler span >80 studs.
        # Every solid in the new desk must be one of those structural parts.
        floor = [signature(part) for part in solids(desk)
                 if not baseline or max(float(n.text) for n in part.find("Properties/Vector3[@name='size']")) > 80]
        spawn, = [item for item in desk.iter("Item") if item.get("class") == "SpawnLocation"]
        carts = subtree(("Workspace", "EditorPreview", "Supply carts"))
        wagons = {model.findtext("Properties/string[@name='Name']"):
                  sorted(signature(p) for p in solids(model)) for model in carts.findall("Item")}
        return sorted(floor), signature(spawn), wagons

    before = geometry(original, baseline=True)
    if len(before[0]) != 15 or {k: len(v) for k, v in before[2].items()} != {"sell": 2, "shop": 2}:
        raise ValueError("Unexpected baseline collider layout")
    if geometry(output) != before:
        raise ValueError("Changed floor, perimeter, rule, spawn or cart collision geometry")


def verify(original, output):
    # Reconstruct from the original using only the allowed slices of the candidate.
    # Even a whitespace change to the preview pencil, camera or UI fails this test.
    if output != build(original, output):
        raise ValueError("Unexpected change outside the visual models, lighting or two sources")
    check_geometry(original, output)
    scripts, refs = index(output)
    if {k: (v["kind"], v["source"]) for k, v in scripts.items()} != sources():
        raise ValueError("Embedded scripts differ from src or contain extra scripts")
    root = ET.fromstring(output)
    items = list(root.iter("Item"))
    if None in refs or len(refs) != len(items):
        raise ValueError("Duplicate or missing Item referent")
    ids = [e.text for e in root.iter("UniqueId") if e.get("name") == "UniqueId"]
    if len(set(ids)) != len(ids):
        raise ValueError("Duplicate instance UniqueId")
    dangling = {e.text for e in root.iter("Ref")} - refs - {"null", "nil"}
    shared = {e.get("md5") for e in root.findall("./SharedStrings/SharedString")}
    missing = {e.text for e in root.iter("SharedString") if e.get("name")} - shared
    if dangling or missing:
        raise ValueError(f"Unresolved references: {dangling}, shared strings: {missing}")
    events = sorted(e.findtext("Properties/string[@name='Name']")
                    for e in items if e.get("class") == "RemoteEvent")
    if events != ["Action", "Reply"]:
        raise ValueError(f"Unexpected game events: {events}")
    return len(items), len(scripts)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", action="store_true", help="Check the test file only")
    args = parser.parse_args()
    original = BASE.read_bytes()
    output = OUTPUT.read_bytes() if args.verify else build(original, STAGING.read_bytes())
    items, scripts = verify(original, output)
    if not args.verify:
        if OUTPUT.with_suffix(".rbxlx.lock").exists():
            raise RuntimeError(f"Close {OUTPUT.name} in Studio before rebuilding")
        with NamedTemporaryFile(dir=PROJECT, delete=False) as handle:
            temp = Path(handle.name)
        try:
            temp.write_bytes(output)
            temp.replace(OUTPUT)
        finally:
            temp.unlink(missing_ok=True)
    print(f"PASS {OUTPUT.name}: {items} instances, {scripts} scripts, references valid. "
          "Floor, spawn and cart colliders preserved. "
          "All bytes outside the three scene subtrees and two visual sources match Sharpen.rbxlx.")


if __name__ == "__main__":
    main()
