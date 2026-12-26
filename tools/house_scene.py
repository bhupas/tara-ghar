"""Writes scenes/house.tscn: every room, door, lamp and thing as its own named node."""
import json
from house_mends import *

MODEL = "art/models/house/"; CODE = "scripts/house/"
NAMES = dict(living="LivingRoom", library="Library", hall0="HallGround", bath="Bathroom", art="ArtRoom", art2="ArtRoomEast", nook="ReadingNook", bedroom="Bedroom", hall1="HallFirst", guest="GuestRoom", kitchen="Kitchen", prayer="PrayerRoom", hall2="HallTop", terrace="Terrace", balcony="Balcony")
FLAGS = dict(living="living", hall0="living", hall1="living", kitchen="kitchen", hall2="kitchen", bedroom="bedroom", library="library", bath="bathroom", art="art", art2="art", nook="nook", guest="guest", prayer="prayer", terrace="terrace", balcony="balcony")
HEART = dict(living=(4.4, 6.3, 1.1), kitchen=(4.4, 9.6, 6.9), bedroom=(4.6, 1.2, 4.2), hall0=(6., 8.2, 1.), hall1=(6., 6., 4.), hall2=(6., 8.2, 7.), terrace=(1.2, 5.6, 7.), balcony=(3.6, -.4, 4.))

# Each room is its own render layer and a lamp lights only its own room and what opens into it, so no light leaks
# through walls and no pixel pays for lamps it cannot see. Layer 1 is people and animals, 18 what stands between rooms
# (arches, stairs), 15 to 17 the doors of each floor, 20 the outside. Whoever should throw a lamp shadow must be on 18 too: grass on layer 1 sways,
# and would make every lamp draw its shadows again each frame.
OUT, BETWEEN = 1 << 19, 1 << 17; DOORED = dict(library=["LibraryDoor"], bath=["BathDoor"], art=["ArtDoor"], art2=["ArtDoor"], guest=["GuestDoor"], bedroom=["BedroomDoor"], prayer=["PrayerDoor", "PrayerDoor2"])        # rooms without an open arch
LAYER = {**{r: 2 << i for i, r in enumerate(ROOMS)}, "terrace": OUT, "balcony": OUT}
OPEN = dict(living=("hall0",), hall0=("living",), art=("art2",), art2=("art",), nook=("hall1",), hall1=("nook",), kitchen=("hall2",), hall2=("kitchen",))
STOREY = lambda r: 2 if r == "terrace" else 1 if r == "balcony" else ROOMS[r][4]
lights = lambda r, near=True: 1 | BETWEEN | 1 << 14 + STOREY(r) | LAYER[r] | sum(LAYER[o] for o in OPEN.get(r, ()) if near) | OUT * (r in ("living", "nook"))

f = lambda x: ("%.4f" % x).rstrip("0").rstrip(".") if abs(x) > 5e-5 else "0"
vec = lambda *v: "Vector3(%s)" % ", ".join(f(float(x)) for x in v)
spot = lambda p: vec(*turn(V(*p)))                                      # plan axes to a Godot position
def at(p, yaw=0.):
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); return "Transform3D(%s)" % ", ".join(f(x) for x in (c, 0, s, 0, 1, 0, -s, 0, c, *turn(V(*p))))
q = lambda t: '"%s"' % t
class Scene:
    def __init__(s, root): s.ext_, s.sub_, s.tail, s.made = {}, {}, [], set(); s.nodes = ['[node name="%s" type="Node3D"]\nscript = %s' % (root, s.ext(CODE + "house.gd", "Script"))]
    def ext(s, path, kind="PackedScene"): return 'ExtResource("%s")' % s.ext_.setdefault((kind, "res://" + path), "e%d" % (len(s.ext_) + 1))
    def sub(s, kind, **p): body = "".join("%s = %s\n" % x for x in p.items()); return 'SubResource("%s")' % s.sub_.setdefault((kind, body), "s%d" % (len(s.sub_) + 1))
    def node(s, name, parent=".", kind=None, scene=None, script=None, groups=(), pos=None, yaw=0., **p):
        paths = [k for k, v in p.items() if k != "what" and str(v).startswith(("NodePath", "[NodePath"))]; head = '[node name="%s"%s parent="%s"%s%s%s]' % (name, ' type="%s"' % kind if kind else "", parent, ' node_paths=PackedStringArray(%s)' % ", ".join(map(q, paths)) if paths else "", ' instance=%s' % s.ext(scene) if scene else "", " groups=[%s]" % ", ".join(map(q, groups)) if groups else "")
        first = {} if pos is None else dict(transform=at(pos, yaw))
        if script: first["script"] = s.ext(script, "Script")
        s.made.add(name if parent == "." else parent + "/" + name); s.nodes.append(head + "".join("\n%s = %s" % x for x in {**first, **p}.items())); return name if parent == "." else parent + "/" + name
    def shape(s, parent, lo, hi, base=(0, 0, 0), name="Shape"):
        lo, hi, base = V(*lo), V(*hi), V(*base); d = hi - lo; return s.node(name, parent, "CollisionShape3D", pos=(lo + hi) / 2 - base, shape=s.sub("BoxShape3D", size=vec(d[0], d[2], d[1])))
    def save(s, path):
        e = ['[ext_resource type="%s" path="%s" id="%s"]' % (k, p, i) for (k, p), i in s.ext_.items()]; b = ['[sub_resource type="%s" id="%s"]\n%s' % (k, i, body) for (k, body), i in s.sub_.items()]
        open(path, "w", newline="\n").write("[gd_scene format=3]\n\n" + "\n".join(e) + "\n\n" + "\n".join(b) + "\n" + "\n\n".join(s.nodes + s.tail) + "\n")

def aim_box(name):
    """Where the player points at a thing that lies there, as a box: a little larger than it, and flat for what lies on the floor."""
    v = np.concatenate([p[0].reshape(-1, 3) for n in FILES["things/" + name] for q in n.parts.values() for p in q]).astype(float) + FILES["things/" + name][0].at; v = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1); lo, hi = v.min(0), v.max(0)
    if name == "WallWeeds": return V(0, 0, 6.9), V(11, .25, 7.35)
    if name.startswith("Boards"): x0, y0, z0, x1, y1, z1 = *lo, *hi; return (V(.38, y0 + .2, z0), V(.62, y1 - .2, z1)) if x1 < .1 else (V(x0 + .2, .38, z0), V(x1 - .2, .62, z1))          # they are nailed on outside: you reach through the window
    if name.endswith("Leaves"): z = THINGS[name]["at"][2]; return V(max(lo[0], -2.1), lo[1], z), V(*hi[:2], z + .05)          # not what lies in the yard
    return lo - V(.02, .02, 0), hi + V(.02, .02, .12 * name.endswith("Sheet"))
def scene():
    s = Scene("House"); s.node("Outside", scene=MODEL + "outside.glb"); s.node("Bump", scene=MODEL + "bump.glb"); room = {}; s.node("Garden", kind="Node3D"); room["outside"] = "Garden"
    for r, name in NAMES.items():
        x0, y0, x1, y1, l = ROOMS[r][:5] if r in ROOMS else (0, 0, 0, 0, 0); c = HEART.get(r, ((x0 + x1) / 2, (y0 + y1) / 2, F[l] + 1.)); extra = dict(clean="Vector4(%s, 0.75)" % ", ".join(f(x) for x in turn(V(3., 4.72, .9)))) if r == "living" else {}
        if r in DOORED: lo, hi = V(.5 if r == "art2" else x0, y0, F[l]) - .3, V(10.5 if r == "art" else x1, y1, F[l] + 3) + .3; extra.update(doors="[%s]" % ", ".join('NodePath("../%s/%s")' % (NAMES[THINGS[d]["room"]], d) for d in DOORED[r]), box="AABB(%s)" % ", ".join(f(q) for q in (lo[0], lo[2], -hi[1], *(hi - lo)[[0, 2, 1]])))
        if r in ROOMS:                          # its windows and the doors to the open, as boxes as deep as the wall (house.gd)
            W = [(V(*((x0 - .5, h[0]), (h[0], y0 - .5), (x1, h[0]), (h[0], y1))[k], h[1]), V(*((.5, h[2] - h[0]) if k % 2 == 0 else (h[2] - h[0], .5)), h[3] - h[1])) for k, outer in enumerate((x0 == .5, y0 == .5 or r in ("kitchen", "hall2"), x1 == 10.5, y1 == 12.5)) if outer for h in ROOMS[r][5 + k]]
            extra.update(inner="AABB(%s)" % ", ".join(f(q) for q in (x0, F[l] - .1, -y1, x1 - x0, (C[l] if l < 2 else 10.8) - F[l] + .1, y1 - y0)), windows="Array[AABB]([%s])" % ", ".join("AABB(%s)" % ", ".join(f(q) for q in (p[0], p[2], -p[1] - w[1], w[0], w[2], w[1])) for p, w in W))
        room[r] = s.node(name, kind="Node3D", script=CODE + "room.gd", flag=q("room_" + FLAGS[r]), heart=spot(c), layer=LAYER[r], **extra)
        if r in ROOMS: s.node("Walls", room[r], scene=MODEL + "room_%s.glb" % r); i = s.node("Indoors", room[r], "Area3D", groups=("indoors",), collision_layer=0, collision_mask=8); s.shape(i, (x0 - .4 * (x0 < 1), y0 - .4 * (y0 < 1), F[l]), (x1 + .4, y1 + .4, C[l] if l < 2 else 10.8))
        for w in ("Asleep", "Awake"): s.node(w, room[r], "Node3D")
    for nm, r, lo, hi in (("PorchRoof", "living", (-2.4, .6, .5), (0, 12.4, 2.9)), ("BigRoofEdge", "terrace", (-.9, 5.25, 6.3), (5.8, 6., 8.3))): i = s.node(nm, room[r], "Area3D", groups=("indoors", "open_air"), collision_layer=0, collision_mask=8); s.shape(i, lo, hi)      # dry, but outdoors
    s.node("Roof", "Terrace", scene=MODEL + "roof.glb", groups=("no_dust",))                       # not drawn from the lower floors, see room.gd
    # everything that only stands there
    moving = {}
    def use(name, r, pos, lo, hi, model=None, script="scripts/interactable.gd", groups=(), there="", **p):
        n = s.node(name, room.get(r, r), "Area3D", script=script, groups=groups, pos=pos, collision_layer=4, collision_mask=0, monitoring="false", **p); s.shape(n, lo, hi, pos)
        if model: s.node("Model", n, scene=MODEL + "things/%s.glb" % model, **(dict(script="scripts/village/shown.gd", flag=q(there)) if there else {})); moving[model] = 1
        return n
    MOVE = CODE + "moves.gd"
    for name, d in DOORS.items():
        T = THINGS[name]; p = T["at"]; a = math.radians(d["yaw"]); e = p + V(math.cos(a), math.sin(a), 0) * d["w"]; lo, hi = np.minimum(p, e) - V(.07, .07, 0), np.maximum(p, e) + V(.07, .07, d["h"]); sh = d.get("shutter")
        n = use(name, T["room"], p, lo, hi, name, MOVE, prompt=q("Close" if sh else "Open"), prompt_back=q("Open" if sh else "Close"), turn=vec(0, d["turn"], 0), sound=q("shutter" if sh else "door"))
        if not sh: b = s.node("Body", n, "StaticBody3D"); s.shape(b, lo + V(.03, .03, 0), hi - V(.03, .03, 0), p)
    p = THINGS["FrontDoor"]["at"]; n = use("FrontDoor", "living", p, (.08, 5.9, .5), (.32, 7.1, 2.65), "FrontDoor", CODE + "front_door.gd", id=q("front_door"), prompt=q("Knock"), flag=q("door_fell")); b = s.node("Body", n, "StaticBody3D"); s.shape(b, (.12, 5.9, .5), (.3, 7.1, 2.65), p)
    i = s.node("Threshold", "LivingRoom", "Area3D", collision_layer=0, collision_mask=2); s.shape(i, (-1.2, 6., .6), (1.2, 7., 2.))      # villagers who walk in open the hung door
    for nm, y in (("EyelidUp", 1), ("EyelidDown", -1)): t = THINGS[nm]["at"]; use(nm, "living", t, t - V(.01, .01, .01), t + V(.01, .01, .01), nm, MOVE, flag=q("room_living"), shift=vec(0, .125 * y, 0), seconds=3., enabled="false")
    for i in range(3): t = THINGS["Drawer%d" % (i + 1)]["at"]; y0, y1 = ((2.31, 2.79), (1.77, 2.25), (1.77, 2.79))[i]; z = F[1] + (.37, .37, .07)[i]; use("Drawer%d" % (i + 1), "bedroom", t, (.95, 13 - 13 + 4.56 - y1, z), (1.1, 4.56 - y0, z + .25), "Drawer%d" % (i + 1), MOVE, prompt=q("Open"), shift=vec(.32, 0, 0), sound=q("drawer"))
    for nm, r, lo, hi, w0, w1 in (("KitchenTap", "kitchen", (2.35, 12.15, 7.1), (2.65, 12.45, 7.4), (2.5, 12.24, 7.16), .16), ("BathTap", "bath", (6.1, 1.05, 1.3), (6.65, 1.4, 1.65), (6.5, 1.22, 1.3), .62)):
        t = THINGS[nm]["at"]; w = s.node(nm + "Water", room[r], "MeshInstance3D", pos=V(*w0) - V(0, 0, w1 / 2), visible="false", mesh=s.sub("CylinderMesh", top_radius=.011, bottom_radius=.014, height=w1, radial_segments=7, rings=1, material=s.ext(MODEL + "water.tres", "Material"))); use(nm, r, t, lo, hi, nm, MOVE, prompt=q("Turn on"), prompt_back=q("Turn off"), turn=vec(0, 110, 0), seconds=.5, shows='NodePath("../%sWater")' % nm, sound=q("tap"))
    for nm, r in (("TableBook", "living"), ("BedBook", "bedroom"), ("LibraryBook", "library")): t = THINGS[nm]["at"]; use(nm, r, t, t - V(.14, .16, .02), t + V(.14, .16, .08), nm, MOVE, prompt=q("Lift"), prompt_back=q("Put down"), shift=vec(0, .3, .0), turn=vec(28, 12, 0), seconds=.7, sound=q("book"))
    # the things the story knows by name
    use("Stove_", "living", (4.4, 6.3, 1.1), (3.9, 5.88, .6), (4.98, 6.72, 1.9), id=q("stove"), prompt=q("Look")); use("CatBed_", "living", (4.35, 4.95, .5), (3.98, 4.55, .5), (4.72, 5.36, .85), id=q("cat_bed"), prompt=q("Look")); use("Computer_", "living", (4.7, 11.05, 1.2), (4.1, 10.28, .5), (5., 11.82, 2.6), id=q("house_computer"), prompt=q("Look"))
    use("Bed_", "bedroom", (4., 1.15, 3.8), (2.95, .5, 3.4), (5., 1.85, 4.5), id=q("my_bed"), prompt=q("Sleep")); use("Hearth_", "kitchen", (4.4, 9.6, 6.6), (3.75, 8.92, 6.3), (4.98, 10.3, 7.3), id=q("kitchen_hearth"), prompt=q("Look")); use("Doorstep", "living", (-.65, 7.35, .5), (-.95, 7.1, .5), (-.35, 7.6, .85), id=q("doorstep"), prompt=q("Look"))
    for nm, r, id, lo, hi, eye, yaw in (("Chair_", "living", "dusted_chair", (2.62, 4.34, .5), (3.38, 5.1, 1.65), (3.02, 4.74, 1.66), -40.5), ("StarSeat_", "terrace", "star_seat", (1.95, 4.55, 6.3), (2.55, 5.25, 8.3), (.95, 9.5, 12.75), 90), ("FrontStep_", "living", "front_step", (-2.95, 6.3, .17), (-1.85, 7.5, .56), (-2.3, 6.95, 1.02), 90), ("BaySeat_", "nook", "nook_window", (-.4, 5.4, 3.95), (.48, 7.6, 4.6), (-.12, 6.5, 5.0), 90), ("Stool_", "kitchen", "kitchen_stool", (2.08, 8.33, 6.3), (2.52, 8.77, 6.8), (2.3, 8.55, 7.35), 0)):
        p = V(lo[0] + hi[0], lo[1] + hi[1], 2 * lo[2]) / 2; n = use(nm, r, p, lo, hi, groups=("seats",), id=q(id), prompt=q("Sit")); s.node("Eyes", n, "Marker3D", pos=V(*eye) - p, yaw=yaw)
    # what wakes each room: something you notice while it sleeps. Data/story.json says when, and what it is called.
    for id, r, lo, hi in (("nook", "nook", (1.15, 4.8, 3.4), (2.1, 5.8, 4.5)), ("library", "library", (8.95, 10.15, .8), (10.35, 11.05, 1.55)), ("guest", "guest", (6.05, .5, 3.6), (8.05, 1.65, 4.15)), ("art", "art", (1.05, 10.95, 3.6), (2.1, 11.8, 5.25)), ("bathroom", "bath", (6.45, .7, .6), (8.35, 1.72, 1.25)),
            ("prayer", "prayer", (9.9, 10.1, 6.75), (10.5, 11.4, 7.25)), ("balcony", "balcony", (4.1, -.55, 3.4), (4.7, 0, 4.1)), ("terrace", "terrace", (4., 2.1, 6.3), (5.1, 3.3, 7.4))): use("Wake", r, (V(*lo) + V(*hi)) / 2, lo, hi, id=q("wake_" + id))
    # what the story has something to say about later on (scripts/house/story_thing.gd: only then can it be used)
    for nm, r, id, lo, hi in (("CurtainPlace", "bedroom", "wake_bedroom", (.34, 1.7, 4.55), (.98, 2.85, 5.6)), ("BowlShelf_", "kitchen", "bowl_shelf", (.55, 8.3, 6.45), (1.22, 10.7, 7.05)), ("LastLamp_", "living", "last_lamp", (4.58, 4.24, .5), (4.9, 4.56, 1.05)), ("CatBowl_", "living", "cat_bowl", (3.72, 5.1, .5), (3.97, 5.42, .72)),
            ("NookCat_", "nook", "nook_cat", (-.3, 5.4, 4.05), (.54, 6.16, 4.62)), ("NookCushion_", "nook", "wake_nook", (-.3, 5.4, 4.05), (.54, 6.16, 4.62)), ("CrowPlate_", "terrace", "crow_plate", (1.35, 3.35, 6.3), (1.85, 3.85, 6.55))): use(nm, r, (V(*lo) + V(*hi)) / 2, lo, hi, script=CODE + "story_thing.gd", id=q(id))
    # the worn-down house (scripts/house/home.gd): what lies on it, its dusty floors, what is broken. The lists are in data/home.json.
    home = json.load(open("data/home.json", encoding="utf8")); key = lambda r: next(k for k in FLAGS if k == r or FLAGS[k] == r)
    for name in sum(home["cleared"].values(), []):
        T = THINGS[name]; parent = room[T["room"]] + "/Clear"; parent in s.made or s.node("Clear", room[T["room"]], "Node3D"); lo, hi = aim_box(name); n = s.node("%s" % name, parent, "Area3D", script=CODE + "clear.gd", pos=(lo + hi) / 2, id=q("home_clear_" + name), what='NodePath("../../Asleep/%s")' % name); s.shape(n, lo, hi, (lo + hi) / 2)
        if name == "WallWeeds": s.shape(n, (0, 0, 6.9), (.25, 6, 7.35), (lo + hi) / 2, "Shape2")
    for name in sum((r.get("sweep", []) for r in home["rooms"].values()), []): r = key(name); x0, y0, x1, y1, l = ROOMS[r][:5]; n = s.node("Floor", room[r], "Area3D", script=CODE + "floor.gd", pos=(x0, y0, F[l]), id=q("home_floor_" + name)); s.shape(n, (x0, y0, F[l] - .04), (x1, y1, F[l] + .01), (x0, y0, F[l]))
    for id in home["mends"]:
        m = MENDS[id]; parent = room[m["room"]] + "/Mends"; parent in s.made or s.node("Mends", room[m["room"]], "Node3D"); n = s.node(id, parent, scene=MODEL + m["file"] + ".glb", script=CODE + "mend.gd", pos=m["at"], id=q("home_mend_" + id)); s.shape(n, m["lo"], m["hi"], m["at"])
    t = THINGS["Broom"]["at"]; use("Broom_", "hall0", t, (10., 3.7, .5), (10.5, 4.3, 2.), "Broom", there="!has_broom", id=q("home_broom")); t = THINGS["HomeChest"]["at"]; use("Chest_", "living", t, (.5, 2.95, .5), (1.08, 3.85, 1.06), "HomeChest", id=q("home_chest")); t = THINGS["SawHorse"]["at"]; use("Saw_", "outside", t, t + V(-.75, -.35, 0), t + V(.75, .35, 1.1), "SawHorse", CODE + "story_thing.gd", id=q("home_saw"))
    z = F[1]; t = V(1.6, 11.3, z); n = use("Easel_", "art", t, (1.05, 10.95, z + .2), (2.1, 11.8, z + 1.85), script=CODE + "story_thing.gd", id=q("home_easel")); s.node("Canvas", n, "MeshInstance3D", pos=V(1.6, 11.092, z + 1.075) - t, cast_shadow=0, mesh=s.sub("QuadMesh", size="Vector2(0.8, 0.6)", material=s.sub("StandardMaterial3D", albedo_color="Color(0.86, 0.82, 0.74, 1)", roughness=1., metallic_specular=.1)))
    n = s.node("Crows", room["terrace"], "Node3D", script=CODE + "crows.gd")
    for i, (x, y, yaw) in enumerate(((1.34, 3.35, -60), (1.86, 3.42, 40), (1.52, 3.98, 170))): s.node("Crow%d" % (i + 1), n, scene="scenes/people/crow.tscn", pos=(x, y, 6.3), yaw=yaw, shy=1., roams=.3)
    # lamps: the numbers are in docs/architecture.md. Rooms without a number light up when they wake.
    for nm, r, id, p, e, reach in (("Lamp1", "living", 1, (2.1, 4.45, 1.2), 2.4, 5.5), ("Lamp5", "kitchen", 5, (2.45, 9.5, 8.2), 2.2, 8), ("Lamp6", "bedroom", 6, (4.76, 2.12, 4.14), 1.6, 7), ("Lamp7", "guest", 7, (8.4, 2.3, 5.5), 1.6, 6), ("Lamp8", "nook", 8, (2.6, 6.5, 5.5), 1.6, 6), ("Lamp9", "balcony", 9, (3.6, -.45, 5.), 1.4, 6), ("Lamp10", "prayer", 10, (9.55, 10.75, 7.78), 1.3, 6), ("Lamp11", "terrace", 11, (.9, 4.75, 7.9), 1.6, 8),
            ("LampLibrary", "library", 12, (9.6, 9.75, 2.62), 1.5, 6), ("LampBath", "bath", 24, (9.4, 2.4, 2.62), 1.5, 6), ("LampArt", "art", 56, (2.7, 10.2, 5.5), 1.5, 6), ("Lamp104", "living", 104, (4.72, 3.82, 2.), 1.3, 3.6), ("Lamp105", "kitchen", 105, (1.2, 9.5, 6.91), 1., 2.8), ("Lamp108", "living", 108, (4.74, 4.4, .875), 1.3, 3.4), ("Bulb0", "hall0", 0, (6.13, 4.35, 2.33), .8, 6), ("Bulb1", "hall1", 0, (6.13, 4.35, 5.23), .8, 6), ("Bulb2", "hall2", 0, (6.13, 4.75, 8.13), .8, 6), ("Bulb3", "art2", 0, (8., 10.2, 5.5), 1.4, 6)):
        n = s.node(nm, room[r] + ("" if id else "/Awake"), scene="scenes/lamp.tscn", pos=p, id=id, energy=e, reach=float(reach)); s.node("Light", n, shadow_enabled="true" if id not in (0, 1, 5, 104, 105, 108) else "false", omni_shadow_mode=0, light_cull_mask=lights(r, id), shadow_caster_mask=lights(r, id) & ~OUT & ~1, distance_fade_begin=45., distance_fade_shadow=8., distance_fade_length=4.); s.nodes[-1] = s.nodes[-1].replace("]", ' index="0"]', 1); s.tail.append('[editable path="%s"]' % n)
        if id not in (0, 108): use(nm + "Switch", r, p, V(*p) - V(.18, .18, .25), V(*p) + V(.18, .18, .25), script=CODE + "lamp_switch.gd", lamp='NodePath("../%s")' % nm)
    # fire, smoke, steam and the gift
    fire = lambda parent, p, size, nm: s.node(nm, parent, "MeshInstance3D", pos=p, cast_shadow=0, mesh=s.sub("QuadMesh", size="Vector2(%s, %s)" % (f(size), f(size * 1.3)), center_offset=vec(0, size * .65, 0), material=s.ext(MODEL + "flame.tres", "Material")), custom_aabb="AABB(-1, -1, -1, 2, 2, 2)")
    def puffs(nm, parent, p, k, life, s0, s1, up, colour, wide):
        ramp = s.sub("GradientTexture1D", gradient=s.sub("Gradient", offsets="PackedFloat32Array(0, 0.2, 1)", colors="PackedColorArray(%s, 0, %s, %s, %s, 0)" % (", ".join(map(f, colour[:3])), ", ".join(map(f, colour[:3])), f(colour[3]), ", ".join(map(f, colour[:3]))))); grow = s.sub("CurveTexture", curve=s.sub("Curve", _data="[Vector2(0, %s), 0.0, 0.0, 0, 0, Vector2(1, 1), 0.0, 0.0, 0, 0]" % f(s0 / s1), point_count=2))
        m = s.sub("ParticleProcessMaterial", emission_shape=1, emission_sphere_radius=wide, direction="Vector3(0, 1, 0)", spread=8., initial_velocity_min=up * .8, initial_velocity_max=up * 1.2, gravity="Vector3(0.05, 0.02, 0.03)", angle_min=0., angle_max=360., scale_min=s1 * .8, scale_max=s1 * 1.2, scale_curve=grow, color_ramp=ramp); s.node(nm, parent, "GPUParticles3D", pos=p, emitting="false", amount=k, lifetime=life, preprocess=0., cast_shadow=0, visibility_aabb="AABB(-4, -1, -4, 8, 12, 8)", process_material=m, draw_pass_1=s.sub("QuadMesh", material=s.ext(MODEL + "puff.tres", "Material")))
    glow = lambda parent, p, e, reach, r, nm="Glow", c="Color(1, 0.5, 0.18, 1)": s.node(nm, parent, "OmniLight3D", pos=p, light_color=c, light_energy=e, omni_range=float(reach), omni_attenuation=1.3, shadow_enabled="true", omni_shadow_mode=0, light_cull_mask=lights(r, False), shadow_caster_mask=lights(r, False) & ~OUT & ~1, distance_fade_enabled="true", distance_fade_begin=45., distance_fade_shadow=8., distance_fade_length=4.)
    n = s.node("StoveFire", room["living"], "Node3D", script=CODE + "when.gd", flag=q("stove_lit")); glow(n, (3.72, 6.3, 1.12), 2.8, 6.5, "living"); fire(n, (4.13, 6.21, .95), .2, "FlameA"); fire(n, (4.15, 6.37, .95), .24, "FlameB"); fire(n, (4.12, 6.3, .95), .16, "FlameC")
    puffs("Smoke", n, (5.5, 10.1, 12.95), 22, 6., .35, 1.7, .85, (.62, .6, .66, .5), .08)
    n = s.node("HearthFire", room["kitchen"], "Node3D", script=CODE + "when.gd", flag=q("cooking")); glow(n, (3.85, 9.6, 6.62), 1.8, 6, "kitchen")
    for i, y in enumerate((9.35, 9.87)): fire(n, (4.22, y - .05, 6.42), .2, "Flame%da" % i); fire(n, (4.28, y + .06, 6.42), .24, "Flame%db" % i); puffs("Steam%d" % i, n, (4.36, y, 6.98), 9, 2.6, .12, .5, .35, (.85, .82, .8, .35), .05)
    n = s.node("Gift", room["living"], "Node3D", script=CODE + "when.gd", flag=q("gift_1")); s.node("Model", n, scene=MODEL + "things/Gift.glb", pos=THINGS["Gift"]["at"]); moving["Gift"] = 1
    for name, T in THINGS.items():
        later = T["when"] if isinstance(T["when"], dict) else {}; n = room[T["room"]] + ("" if later else {"asleep": "/Asleep", "awake": "/Awake"}.get(T["when"], "")); later = dict(script="scripts/village/shown.gd", **{k: v if k == "lamps" else q(v) for k, v in later.items()}) if later else {}
        if name in ("LetterStone", "LetterPaper", "LetterStoneMoved"): n = s.node(name + "There", n, "Node3D", script="scripts/village/shown.gd", flag=q("tomorrow:letter_back" if name != "LetterStoneMoved" else "letter_back"))
        if name not in moving: s.node(name, n, **later, scene=MODEL + "things/%s.glb" % name, pos=T["at"], groups=("no_dust",) if name == "DustedChair" or name.startswith("Wear") or T["room"] == "prayer" else ())
    # the three crafts, and what you made (scripts/house/kept.gd)
    s.node("Pottery", scene="scenes/house/pottery.tscn"); s.node("Weaving", scene="scenes/house/weaving.tscn"); s.node("Momo", room["kitchen"], scene="scenes/house/momo.tscn", pos=(2.3, 9.1, F[2] + .424))
    for nm, r, p in (("YourPot", "kitchen", (.66, 9.8, 8.546)), ("YourCloth", "living", (2.05, .54, 1.94)), ("YourMomos", "kitchen", (2.3, 9.76, F[2] + .401))): s.node(nm, room[r], scene="scenes/house/%s.tscn" % nm.lower(), pos=p)
    b = s.node("Body", room["outside"] + "/SixthDay", "StaticBody3D"); s.shape(b, (-4.99, 2.9, -.2), (-4.41, 7.9, .35), THINGS["SixthDay"]["at"])
    s.save("scenes/house.tscn"); print(len(s.nodes), "nodes in scenes/house.tscn")
