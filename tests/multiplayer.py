"""Generate a disposable two-client test copy next to the test sources."""
from pathlib import Path
from xml.etree import ElementTree as ET

here=Path(__file__).resolve().parent
tree=ET.parse(here.parent / "Sharpen.rbxlx")
for service,kind,name in [("ReplicatedStorage","RemoteEvent","TestWire"),
                          ("ServerScriptService","Script","TestServer"),
                          ("StarterPlayerScripts","LocalScript","TestClient")]:
    folder=next(node for node in tree.iter("Item") if node.get("class")==service)
    item=ET.SubElement(folder,"Item",{"class":kind,"referent":"RBXQA"+name})
    props=ET.SubElement(item,"Properties")
    ET.SubElement(props,"string",name="Name").text=name
    if kind!="RemoteEvent":
        ET.SubElement(props,"ProtectedString",name="Source").text=(here/(name+".luau")).read_text(encoding="utf-8")
tree.write(here/"LocalPair.rbxlx",encoding="utf-8")
