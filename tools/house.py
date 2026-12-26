"""Builds the star house: models in art/models/house/ and the scene scenes/house.tscn.
Run:  "$PY" tools/house.py            everything
      "$PY" tools/house.py scene      only the scene file (quick)
Hand changes: move things freely in the editor, but this tool writes scenes/house.tscn again, so copy moves back here."""
import re, time
from house_scene import *

OUT = "art/models/house/"
IMPORT = """[remap]
importer="scene"
[params]
nodes/root_type=""
meshes/generate_lods=false
meshes/create_shadow_meshes=true
meshes/light_baking=0
import_script/path="res://scripts/house/import.gd"
"""
MATT = ("wood", "plaster", "cloth", "brick", "paint", "floor", "earth", "stone", "paving", "tile")
def matt():
    """Inside, the materials of art/materials/ without shine, bumps and air. They cover most of the screen there."""
    for m in MATT:
        s = open("art/materials/%s.tres" % m).read().replace("res://shaders/solid.gdshader", "res://art/models/house/room.gdshader")
        open(OUT + "room_%s.tres" % m, "w", newline="\n").write("\n".join(x for x in s.splitlines() if not any(k in x for k in ("nor_gl", "normal_tex", "/bump", "/rough", "/metal"))) + "\n")
def outer():
    """Outside, the same materials, but a model that gives way to a simpler one further away goes grain by grain: this renderer cannot fade solid things."""
    for m in ("wood", "plaster", "brick", "stone", "paving", "earth", "brass", "leaf"):
        own = OUT + m + ".tres"; s = open(own if os.path.exists(own) else "art/materials/%s.tres" % m).read(); old = re.search(r'res://(\S+?\.gdshader)', s)[1]; new = OUT + "outer_%s" % os.path.basename(old)
        t = open(old).read(); t = t.replace("void vertex() {", """instance uniform vec4 melt = vec4(0.0, 0.0, 0.0, 1e9);          // the middle of the house, and how far from it this model is gone: house.gd
instance uniform float behind = 0.0;          // metres further from the eye than it is, so that it shows only where the finer one has gone
varying float gone;
void vertex() {
	VERTEX += normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD) * behind;
	gone = smoothstep(melt.w - 6.0, melt.w - 0.5, distance(CAMERA_POSITION_WORLD, melt.xyz));""", 1).replace("void fragment() {", """void fragment() {
	if (gone > 0.0 && gone >= fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) discard;""", 1)
        assert t.count("melt.w") == 2 and "discard" in t; open(new, "w", newline="\n").write("// made by tools/house.py from %s\n" % old + t); open(OUT + "outer_%s.tres" % m, "w", newline="\n").write(s.replace(old, new))
def write():
    solid = [n for F_ in FILES.values() for n in F_]; t = time.time(); light = daylight(solid); print("light baked for", round(time.time() - t, 1), "s"); total = 0
    for name, nodes in FILES.items():
        path = OUT + name + ".glb"; os.makedirs(os.path.dirname(path), exist_ok=True); at = nodes[0].at if "/" in name else V(0, 0, 0)
        for n in nodes: n.at = n.at - at
        solid_ = [n for n in nodes if n.name.endswith("-colonly")]
        if "/" in name and solid_ and sum(len(p[0]) for n in nodes for q in n.parts.values() for p in q) > 1300:      # finely made things borrow the shadow of their collision boxes
            v = np.concatenate([p[0] for p in solid_[0].parts["x"]]).reshape(-1, 36, 3); mid = (v.min(1) + v.max(1)) / 2; v = mid[:, None] + (v - mid[:, None]) * (1 - .05 / np.maximum(np.ptp(v, 1), .1))[:, None]
            nodes = nodes + [N("Shade", at, False)]; nodes[-1].at = solid_[0].at * 1.; nodes[-1].parts = {"plaster": [(v.reshape(-1, 3, 3), np.ones_like(v).reshape(-1, 3, 3), None, None)]}
        out = name in ("outside", "roof") or "/outside/" in name
        soft = (lambda e: 1.1 * e ** .6) if out else (lambda e: 1.9 * e ** .27)                 # eyes adapt indoors, so lift the dim end
        k = glb.save(path, nodes, lambda p, m: np.clip(soft(light(p + at, m)), 0, 1)); total += k; print("%6d %s" % (k, name))
        for n in nodes: n.at = n.at + at
        if not os.path.exists(path + ".import"): open(path + ".import", "w", newline="\n").write(IMPORT.replace('root_type=""', 'root_type="Area3D"') if name.startswith("mends/") else IMPORT)
    print(total, "triangles in all")
if __name__ == "__main__":
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")); outside(); inside(); everything(); story(); crafts(); mends(); worn(); to_use(); bump(); shade(); far(); mid()
    matt(); outer()
    if "scene" not in sys.argv: write()
    scene()
