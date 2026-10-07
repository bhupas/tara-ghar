"""Fetches the free CC0 models the house uses from Poly Haven and makes them small: textures at 512 px, one mesh each.
Run once: "$PY" -I tools/house_props.py   (downloads go to build/props/, which is not in git; textures go to art/)"""
import json, os, struct, sys, urllib.request
import numpy as np
from PIL import Image
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); DL = os.path.join(ROOT, "build", "props"); ART = os.path.join(ROOT, "art", "models", "house", "props")
IDS = ["brass_pot_01", "brass_pan_01", "planter_pot_clay", "wooden_bucket_01", "painted_wooden_cabinet", "vintage_oil_lamp", "brass_diya_lantern"]
MATERIAL = """[gd_resource type="ShaderMaterial" format=3]
[ext_resource type="Shader" path="res://art/models/house/prop.gdshader" id="1"]
[ext_resource type="Texture2D" path="res://art/models/house/props/{0}_diff.jpg" id="2"]
[ext_resource type="Texture2D" path="res://art/models/house/props/{0}_nor.jpg" id="3"]
[ext_resource type="Texture2D" path="res://art/models/house/props/{0}_arm.jpg" id="4"]
[resource]
resource_name = "prop_{0}"
shader = ExtResource("1")
shader_parameter/albedo_tex = ExtResource("2")
shader_parameter/normal_tex = ExtResource("3")
shader_parameter/arm_tex = ExtResource("4")
"""
def get(url, path):
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=60) as r: open(path, "wb").write(r.read())
    return path
def mesh(folder, gltf):
    """All triangles of a glTF file as positions, normals, uvs, plus the material name of each."""
    d = json.load(open(gltf)); buf = [open(os.path.join(folder, os.path.basename(b["uri"])), "rb").read() for b in d["buffers"]]; out = []
    def read(i):
        a = d["accessors"][i]; v = d["bufferViews"][a["bufferView"]]; t = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]; k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        assert v.get("byteStride", 0) in (0, k * np.dtype(t).itemsize); return np.frombuffer(buf[v["buffer"]], t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k).astype(float)
    def walk(i, M):
        n = d["nodes"][i]; L = np.eye(4)
        if "matrix" in n: L = np.array(n["matrix"], float).reshape(4, 4).T
        else:
            x, y, z, w = n.get("rotation", (0, 0, 0, 1)); R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]); L[:3, :3] = R * np.array(n.get("scale", (1, 1, 1))); L[:3, 3] = n.get("translation", (0, 0, 0))
        M = M @ L
        for p in d["meshes"][n["mesh"]]["primitives"] if "mesh" in n else ():
            A = p["attributes"]; j = read(p["indices"]).astype(int).ravel(); v = read(A["POSITION"]) @ M[:3, :3].T + M[:3, 3]; m = read(A["NORMAL"]) @ np.linalg.inv(M[:3, :3]); m /= np.linalg.norm(m, axis=1, keepdims=True); out.append((d["materials"][p["material"]]["name"], v[j], m[j], read(A["TEXCOORD_0"])[j]))
        for c in n.get("children", ()): walk(c, M)
    for i in d["scenes"][d.get("scene", 0)]["nodes"]: walk(i, np.eye(4))
    return out
def main():
    os.makedirs(ART, exist_ok=True)
    for name in IDS:
        F = json.load(open(get("https://api.polyhaven.com/files/" + name, os.path.join(DL, name, "files.json")))); g = F["gltf"]["1k"]["gltf"]; folder = os.path.join(DL, name); path = get(g["url"], os.path.join(folder, name + ".gltf"))
        for rel, i in g["include"].items(): get(i["url"], os.path.join(folder, os.path.basename(rel)))
        for kind, key in (("diff", "diff"), ("nor", "nor_gl"), ("arm", "arm")):
            src = [f for f in sorted(os.listdir(folder)) if key in f and f.endswith((".jpg", ".png")) and "glass" not in f][0]; Image.open(os.path.join(folder, src)).convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(ART, "%s_%s.jpg" % (name, kind)), quality=88)
        open(os.path.join(ART, "..", "prop_%s.tres" % name), "w", newline="\n").write(MATERIAL.format(name)); parts = mesh(folder, path); print(name, [(m, len(v) // 3) for m, v, _, _ in parts], np.round(np.concatenate([p[1] for p in parts]).min(0), 2), np.round(np.concatenate([p[1] for p in parts]).max(0), 2), sorted(f for f in os.listdir(folder)))
        keep = [p for p in parts if not any(w in p[0].lower() for w in ("glass", "flame"))]; np.savez_compressed(os.path.join(DL, name + ".npz"), v=np.concatenate([p[1] for p in keep]), n=np.concatenate([p[2] for p in keep]), uv=np.concatenate([p[3] for p in keep]))
if __name__ == "__main__": main()
