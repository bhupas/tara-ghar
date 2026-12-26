"""Write and shape simple models. One GLB file = named nodes, each with triangles per material.
Vertex colour rgb = tint, alpha = ambient occlusion (1 open, 0 closed). Godot axes: x east, y up, z south."""
import json, struct, numpy as np
from numba import njit, prange

class Node:
    def __init__(s, name, at=(0, 0, 0), parent=None): s.name, s.at, s.parent, s.parts = name, at, parent, {}
    def tris(s, mat, v, c=(1, 1, 1), uv=None, n=None, more=None):
        """v: (n,3,3). c: one colour, one per triangle, or one per corner. Flat normals unless n is given. more: (n,3,8) numbers a shader finds in CUSTOM0 and CUSTOM1."""
        v = np.asarray(v, np.float32).reshape(-1, 3, 3); k = len(v); c = np.asarray(c, np.float32)
        c = np.broadcast_to(c, (k, 3, 3)) if c.ndim == 1 else np.repeat(c[:, None], 3, 1) if c.ndim == 2 else c
        s.parts.setdefault(mat, []).append((v, np.array(c), None if uv is None else np.asarray(uv, np.float32).reshape(-1, 3, 2),
                                            None if n is None else np.asarray(n, np.float32).reshape(-1, 3, 3), *(() if more is None else (np.asarray(more, np.float32).reshape(-1, 3, 8),))))
    def quads(s, mat, q, c=(1, 1, 1), n=None):
        q = np.asarray(q, np.float32).reshape(-1, 4, 3); c = np.asarray(c, np.float32); i = [0, 1, 2, 0, 2, 3]
        s.tris(mat, q[:, i].reshape(-1, 3, 3), np.repeat(c, 2, 0) if c.ndim == 2 else c,
               n=None if n is None else np.asarray(n).reshape(-1, 4, 3)[:, i].reshape(-1, 3, 3))
    def all(s, mat):
        P = s.parts[mat]; v = np.concatenate([p[0] for p in P]); c = np.concatenate([p[1] for p in P])
        f = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-9)
        n = np.concatenate([p[3] if p[3] is not None else np.full(p[0].shape, np.nan, np.float32) for p in P])
        n = np.where(np.isnan(n), np.repeat(f[:, None], 3, 1), n)
        uv = np.concatenate([p[2] if p[2] is not None else np.zeros((len(p[0]), 3, 2), np.float32) for p in P])
        return v, n.astype(np.float32), c, uv

def save(path, nodes, ao=None):
    """ao(points, normals) -> 0..1 per corner, or None."""
    blob = bytearray(); views, acc, meshes, gn, mats = [], [], [], [], []
    def put(a, typ, comp, target, mm=False):
        while len(blob) % 4: blob.append(0)
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=target)); blob.extend(a.tobytes())
        d = dict(bufferView=len(views) - 1, componentType=comp, count=len(a), type=typ)
        if mm: d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        acc.append(d); return len(acc) - 1
    index = {n.name: i for i, n in enumerate(nodes)}
    for nd in nodes:
        g = dict(name=nd.name, translation=[float(x) for x in nd.at]); prims = []
        for m in nd.parts:
            v, n, c, uv = nd.all(m); v = v.reshape(-1, 3); n = n.reshape(-1, 3); c = c.reshape(-1, 3); uv = uv.reshape(-1, 2)
            a = np.ones(len(v), np.float32) if ao is None else ao(v + np.asarray(nd.at, np.float32), n)
            rgba = np.clip(np.column_stack([c, a]) * 255, 0, 255).astype(np.uint8)
            more = np.concatenate([p[4] for p in nd.parts[m]]).reshape(-1, 8) if len(nd.parts[m][0]) > 4 else np.zeros((len(v), 0), np.float32)
            key = np.column_stack([np.round(v, 4), np.round(n, 2), rgba, np.round(uv, 4), np.round(more, 4)]).astype(np.float32)
            _, first, inv = np.unique(key.view([('', key.dtype)] * key.shape[1]).ravel(), return_index=True, return_inverse=True)
            if m not in mats: mats.append(m)
            col = put(rgba[first], 'VEC4', 5121, 34962); acc[col]['normalized'] = True
            prims.append(dict(attributes=dict(POSITION=put(v[first], 'VEC3', 5126, 34962, True), NORMAL=put(n[first], 'VEC3', 5126, 34962),
                COLOR_0=col, TEXCOORD_0=put(uv[first], 'VEC2', 5126, 34962), **{f'TEXCOORD_{i // 2 + 2}': put(np.ascontiguousarray(more[first, i:i + 2]), 'VEC2', 5126, 34962) for i in range(0, more.shape[1], 2)}), indices=put(inv.astype(np.uint32), 'SCALAR', 5125, 34963), material=mats.index(m)))
        if prims: meshes.append(dict(name=nd.name, primitives=prims)); g['mesh'] = len(meshes) - 1
        gn.append(g)
    roots = []
    for i, nd in enumerate(nodes):
        if nd.parent: gn[index[nd.parent]].setdefault('children', []).append(i)
        else: roots.append(i)
    while len(blob) % 4: blob.append(0)
    j = json.dumps(dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=roots)], nodes=gn, meshes=meshes, accessors=acc, bufferViews=views,
        buffers=[dict(byteLength=len(blob))], materials=[dict(name=m, doubleSided=False, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.9)) for m in mats]), separators=(',', ':')).encode()
    j += b' ' * (-len(j) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(blob))); f.write(struct.pack('<II', len(j), 0x4E4F534A) + j); f.write(struct.pack('<II', len(blob), 0x004E4942) + bytes(blob))
    return sum(sum(len(p[0]) for p in q) for nd in nodes for q in nd.parts.values())

@njit(parallel=True, cache=True)
def _voxels(tri, lo, cell, dims):
    g = np.zeros(dims, np.uint8)
    for t in prange(len(tri)):
        a, b, c = tri[t]; m = max(np.sqrt(((b - a) ** 2).sum()), np.sqrt(((c - a) ** 2).sum()), np.sqrt(((c - b) ** 2).sum())); k = int(m / cell * 1.6) + 1
        for i in range(k + 1):
            for j in range(k + 1 - i):
                p = (a + (b - a) * (i / k) + (c - a) * (j / k) - lo) / cell
                x, y, z = int(p[0]), int(p[1]), int(p[2])
                if 0 <= x < dims[0] and 0 <= y < dims[1] and 0 <= z < dims[2]: g[x, y, z] = 1
    return g
@njit(parallel=True, cache=True)
def _march(p, n, g, lo, cell, D, reach):
    out = np.empty(len(p), np.float32); steps = int(reach / cell)
    for i in prange(len(p)):
        hit = 0.; tot = 0.
        for d in D:
            w = d[0] * n[i, 0] + d[1] * n[i, 1] + d[2] * n[i, 2]
            if w <= .05: continue
            tot += w; q = (p[i] + n[i] * cell * 1.5 - lo) / cell
            for s in range(1, steps):
                x, y, z = int(q[0] + d[0] * s), int(q[1] + d[1] * s), int(q[2] + d[2] * s)
                if x < 0 or y < 0 or z < 0 or x >= g.shape[0] or y >= g.shape[1] or z >= g.shape[2]: break
                if g[x, y, z]: hit += w * (1 - s / steps) ** .5; break
        out[i] = 1 - hit / max(tot, 1e-6)
    return out
def ao_from(nodes, cell=.12, reach=7., rays=96):
    """Bake soft shadow into vertex alpha, so rooms are dark and corners are soft. Split big faces first (about 0.5 m)."""
    tri = np.concatenate([nd.all(m)[0] + np.asarray(nd.at, np.float32) for nd in nodes for m in nd.parts]).astype(np.float64)
    lo = tri.min((0, 1)) - cell * 2; dims = tuple(int(x) for x in np.ceil((tri.max((0, 1)) - lo) / cell) + 3); g = _voxels(tri, lo, cell, dims)
    i = np.arange(rays) + .5; ph = np.arccos(1 - 2 * i / rays); th = np.pi * (1 + 5 ** .5) * i; D = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)
    return lambda p, n: _march(np.asarray(p, np.float64), np.asarray(n, np.float64), g, lo, cell, D, reach)
