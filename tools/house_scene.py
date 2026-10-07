"""Writes scenes/house.tscn: every room, door, lamp and thing as its own named node."""
from house_shell import *

def f(x): return ("%.4f" % x).rstrip("0").rstrip(".") if x else "0"
def vec(v): return "Vector3(%s)" % ", ".join(f(round(float(x), 4)) for x in v)
def at(p): return "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s)" % ", ".join(f(round(float(x), 4) + 0.) for x in turn(V(*p)))
class Scene:
    def __init__(s, root): s.ext_, s.sub_, s.nodes, s.tail = {}, [], ['[node name="%s" type="Node3D"]' % root], []
    def ext(s, path, kind="PackedScene"): return 'ExtResource("%s")' % s.ext_.setdefault((kind, "res://" + path), "e%d" % (len(s.ext_) + 1))
    def sub(s, kind, **p): i = "s%d" % (len(s.sub_) + 1); s.sub_.append('[sub_resource type="%s" id="%s"]\n%s' % (kind, i, "".join("%s = %s\n" % q for q in p.items()))); return 'SubResource("%s")' % i
    def node(s, name, parent=".", kind=None, scene=None, script=None, groups=(), pos=None, **p):
        head = '[node name="%s"%s parent="%s"%s%s]' % (name, ' type="%s"' % kind if kind else "", parent, ' instance=%s' % s.ext(scene) if scene else "", " groups=[%s]" % ", ".join('"%s"' % g for g in groups) if groups else "")
        if pos is not None: p = {"transform": at(pos), **p}
        if script: p = {**{k: v for k, v in p.items() if k == "transform"}, "script": s.ext(script, "Script"), **{k: v for k, v in p.items() if k != "transform"}}
        s.nodes.append(head + "".join("\n%s = %s" % (k.replace("__", "/"), v) for k, v in p.items())); return name if parent == "." else parent + "/" + name
    def box(s, parent, lo, hi, base=(0, 0, 0), name="Shape"):
        lo, hi, base = V(*lo), V(*hi), V(*base); d = hi - lo; s.node(name, parent, "CollisionShape3D", pos=(lo + hi) / 2 - base, shape=s.sub("BoxShape3D", size=vec((d[0], d[2], d[1]))))
    def save(s, path):
        e = ['[ext_resource type="%s" path="%s" id="%s"]' % (k, p, i) for (k, p), i in s.ext_.items()]
        open(path, "w", newline="\n").write("[gd_scene format=3]\n\n" + "\n".join(e) + "\n\n" + "\n".join(s.sub_) + "\n" + "\n\n".join(s.nodes + s.tail) + "\n")
MODEL = "art/models/house/"
def scene():
    s = Scene("House"); s.node("Outside", scene=MODEL + "outside.glb"); s.node("Bump", scene=MODEL + "bump.glb")
    for r in ROOMS: s.node("Room_" + r, kind="Node3D"); s.node("Walls", "Room_" + r, scene=MODEL + "room_%s.glb" % r)
    s.save("scenes/house.tscn")
