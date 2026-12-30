"""Sync Luau into a Studio-saved place while preserving all unrelated XML bytes."""
import argparse
from pathlib import Path
from tempfile import NamedTemporaryFile
from xml.parsers import expat

PROJECT = Path(__file__).resolve().parents[1]
FOLDERS = {
    "client": "StarterPlayer/StarterPlayerScripts/PencilClient",
    "shared": "ReplicatedStorage/Pencil",
    "server": "ServerScriptService/Game",
}
SURFACE = FOLDERS["shared"] + "/Surface"
WORK = FOLDERS["shared"] + "/Work"


def sources():
    scripts = {}
    for path in sorted((PROJECT / "src").glob("*/*.luau")):
        key = FOLDERS[path.parent.name] + "/" + path.name.split(".")[0]
        kind = {"client": "LocalScript", "server": "Script"}.get(
            path.stem.split(".")[-1], "ModuleScript")
        if key in scripts:
            raise ValueError(f"Duplicate script in src: {key}")
        scripts[key] = kind, path.read_text(encoding="utf-8-sig")
    return scripts


def index(data):
    # Expat's offsets are byte positions, including when a script contains UTF-8,
    # split CDATA, or literal XML tags inside a Luau string.
    parser = expat.ParserCreate()
    stack, scripts, refs = [], {}, set()

    def start(tag, attrs):
        pos = parser.CurrentByteIndex
        if tag == "Item":
            refs.add(attrs.get("referent"))
            stack.append(dict(kind=attrs["class"], pos=pos, name=[]))
        elif tag == "string" and attrs.get("name") == "Name":
            parser.CharacterDataHandler = stack[-1]["name"].append
        elif tag == "ProtectedString" and attrs.get("name") == "Source":
            item = stack[-1]
            if "source" in item:
                raise ValueError("Duplicate Source property")
            item["start"] = data.index(b">", pos) + 1
            item["source"] = []
            parser.CharacterDataHandler = item["source"].append

    def end(tag):
        if tag == "Item":
            item = stack.pop()
            if item["kind"] in ("Script", "ModuleScript", "LocalScript"):
                key = "/".join("".join(node["name"]) for node in stack + [item])
                if key in scripts or "end" not in item:
                    raise ValueError(f"Duplicate script or missing Source: {key}")
                item["source"] = "".join(item["source"])
                scripts[key] = item
        elif tag in ("string", "ProtectedString"):
            if tag == "ProtectedString" and parser.CharacterDataHandler:
                stack[-1]["end"] = parser.CurrentByteIndex
            parser.CharacterDataHandler = None

    parser.StartElementHandler, parser.EndElementHandler = start, end
    parser.Parse(data, True)
    return scripts, refs


def cdata(text):
    return b"<![CDATA[" + text.encode().replace(b"]]>", b"]]]]><![CDATA[>") + b"]]>"


def update(data):
    expected = sources()
    scripts, refs = index(data)
    edits = []
    for key, item in scripts.items():
        if key not in expected or item["kind"] != expected[key][0]:
            raise ValueError(f"Unexpected script or class: {key}")
        source = expected[key][1]
        if item["source"] != source:
            edits.append((item["start"], item["end"], cdata(source)))

    if SURFACE not in scripts:
        # Insert a sibling before Work. Studio supplies default properties for a new module.
        pos = scripts[WORK]["pos"]
        ref = next(f"RBX{i}" for i in range(1, len(refs) + 2) if f"RBX{i}" not in refs)
        module = (f'<Item class="ModuleScript" referent="{ref}"><Properties>\n'
                  '\t\t\t\t<string name="Name">Surface</string>\n'
                  '\t\t\t\t<ProtectedString name="Source">').encode()
        module += cdata(expected[SURFACE][1]) + b"</ProtectedString>\n\t\t\t</Properties></Item>\n\t\t\t"
        edits.append((pos, pos, module))

    out = bytearray(data)
    for start, end, value in sorted(edits, reverse=True):
        out[start:end] = value
    actual, _ = index(out)
    if {key: (item["kind"], item["source"]) for key, item in actual.items()} != expected:
        raise ValueError("Output scripts do not match src, refusing to write")
    return out, len(edits)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("place", type=Path, nargs="?", default=PROJECT / "Sharpen.rbxlx")
    place = parser.parse_args().place
    original = place.read_bytes()
    updated, count = update(original)
    if count:
        handle = NamedTemporaryFile(dir=place.parent, delete=False)
        temp = Path(handle.name)
        try:
            with handle:
                handle.write(updated)
            if place.read_bytes() != original:
                raise RuntimeError(f"{place} changed during update, refusing to overwrite")
            temp.replace(place)
        finally:
            temp.unlink(missing_ok=True)
    print(f"{place.name}: {count} script(s) updated")


if __name__ == "__main__":
    main()
