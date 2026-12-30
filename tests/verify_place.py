"""Verify the playable Studio XML contains the local Luau source, with no QA code."""
from pathlib import Path
import xml.etree.ElementTree as ET
import sys

project = Path(__file__).resolve().parents[1]
place = Path(sys.argv[1]) if len(sys.argv)>1 else project / "Sharpen.rbxlx"
tree = ET.parse(place)
def canonical(s):
    return s.replace('\r\n', '\n').strip()
sources = {p.name.split('.')[0]: canonical(p.read_text(encoding="utf-8-sig"))
           for p in (project / "src").glob("*/*.luau")}
found = set()
events = []
for item in tree.iter('Item'):
    tag = item.get("class")
    if tag not in ("RemoteEvent","Script","LocalScript","ModuleScript"):
        continue
    props=item.find('Properties')
    name=props.findtext('*[@name="Name"]')
    if tag=="RemoteEvent":
        events.append(name)
        continue
    assert name not in found, ('Duplicate',name)
    assert name in sources, ('Unexpected script',name)
    assert canonical(props.findtext('*[@name="Source"]'))==sources[name],('Mismatch',name)
    found.add(name)
assert found==set(sources), set(sources)-found
assert sorted(events)==['Action','Reply'],events
print(f'PASS {place.name}: {len(sources)} Luau sources, 2 RemoteEvents, no duplicate scripts or test entries.')
