"""Builds the star house: models in art/models/house/ and the scene scenes/house.tscn.
Run:  "$PY" tools/house.py            everything
      "$PY" tools/house.py scene      only the scene file (quick)
Hand changes: move things freely in the editor, but this tool writes scenes/house.tscn again, so copy moves back here."""
import time
from house_scene import *

OUT = "art/models/house/"; OUTDOORS = set()
IMPORT = """[remap]
importer="scene"
[params]
nodes/root_type=""
meshes/generate_lods=false
meshes/create_shadow_meshes=true
meshes/light_baking=0
import_script/path="res://scripts/house/import.gd"
"""
def write():
    solid = [n for F_ in FILES.values() for n in F_]; t = time.time(); light = daylight(solid); print("light baked for", round(time.time() - t, 1), "s"); total = 0
    for name, nodes in FILES.items():
        path = OUT + name + ".glb"; os.makedirs(os.path.dirname(path), exist_ok=True); at = nodes[0].at if "/" in name else V(0, 0, 0)
        for n in nodes: n.at = n.at - at
        out = name == "outside" or name in OUTDOORS
        soft = (lambda e: 1.1 * e ** .6) if out else (lambda e: 1.3 * e ** .33)                 # eyes adapt indoors, so lift the dim end
        k = glb.save(path, nodes, lambda p, m: np.clip(soft(light(p + at, m)), 0, 1)); total += k; print("%6d %s" % (k, name))
        for n in nodes: n.at = n.at + at
        if not os.path.exists(path + ".import"): open(path + ".import", "w", newline="\n").write(IMPORT)
    print(total, "triangles in all")
if __name__ == "__main__":
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")); outside(); inside(); everything(); bump()
    if "scene" not in sys.argv: write()
    eyes(OUT + "walls.tres"); scene()
