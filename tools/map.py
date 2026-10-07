"""Draws the paper map and the small interface pictures in art/ui/ from the valley's own data."""
import json, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, zoom
H = 1024; h = np.fromfile('art/ground/height.bin', np.float32).reshape(2048, 2048); k = np.asarray(Image.open('art/ground/kinds.png')) / 255.; w = np.asarray(Image.open('art/ground/river.png')) / 255.; world = json.load(open('data/world.json')); rng = np.random.default_rng(3)
half = lambda a: a.reshape(1024, 2, 1024, 2).mean((1, 3)); mix = lambda c, t, m: c * (1 - m[..., None]) + np.array(t) * m[..., None]; h2 = half(h); gy, gx = np.gradient(gaussian_filter(h2, 1.5), 2.)
grainy = gaussian_filter(rng.random((1024, 1024)), 1.2); grainy = (grainy - grainy.mean()) / grainy.std(); blot = gaussian_filter(rng.random((1024, 1024)), 40); blot = (blot - blot.mean()) / blot.std()
paper = np.array([.89, .81, .64]) * (1 + .018 * grainy + .03 * blot)[..., None]; c = paper.copy()
c = mix(c, (.55, .62, .38), gaussian_filter(half(k[..., 2]), 2) * .55); c = mix(c, (.86, .72, .36), gaussian_filter(half(k[..., 0]), 1.5) * .55); c = mix(c, (.97, .96, .93), gaussian_filter(half(k[..., 3]), 2) * .8)
steep = np.clip((np.hypot(gx, gy) - .8) / .8, 0, 1); c = mix(c, (.60, .52, .42), steep * .6); c *= np.clip(1 - (gx * .5 + gy * .5) * .30, .72, 1.12)[..., None]
level = np.abs((h2 / 20) % 1 - .5) * 20 / np.maximum(np.hypot(gx, gy) * 2, .05); c = mix(c, (.45, .33, .22), np.clip(1 - np.abs(level) / 1.3, 0, 1) * .30 * (steep < .6))
c = mix(c, (.25, .47, .50), np.clip(gaussian_filter(half((w[..., 1] > .02) * 1.), .8) * 1.4, 0, 1) * .9)
im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).resize((2048, 2048), Image.LANCZOS); d = ImageDraw.Draw(im); at = lambda p: (p[0] + H, p[-1] + H); ink = (74, 45, 28)
for r in world['roads'].values(): d.line([at(p) for p in r], fill=(110, 62, 34), width=11, joint='curve')
for r in world['roads'].values(): d.line([at(p) for p in r], fill=(226, 178, 112), width=6, joint='curve')
for r in world['paths']:
    for i in range(0, len(r) - 3, 5): d.line([at(p) for p in r[i:i + 4]], fill=ink, width=3)
for b in world['bridges'].values(): d.line([at(p) for p in b], fill=ink, width=9)
for o in world['homes'] + [dict(x=world['house'][0] + 5, z=world['house'][2] - 6, big=1)]:
    s = 15 if 'big' in o else 9; x, y = o['x'] + H, o['z'] + H; d.polygon([(x - s, y), (x, y - s), (x + s, y)], fill=(158, 56, 34), outline=ink); d.rectangle([x - s * .75, y, x + s * .75, y + s * .8], fill=(238, 214, 170), outline=ink, width=2)
for name in world['places']:
    x, y = world['places'][name][0] + H, world['places'][name][2] + H
    if name not in ('tara_ghar', 'market'): d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=ink)
im.resize((1024, 1024), Image.LANCZOS).save('art/ui/map.png')
def paper_sheet(path, W, Ht, seed):                                                              # torn, slightly stained sheet
    r = np.random.default_rng(seed); g = gaussian_filter(r.random((Ht, W)), 1.1); g = (g - g.mean()) / g.std(); b = gaussian_filter(r.random((Ht, W)), 60); b = (b - b.mean()) / b.std(); y, x = np.mgrid[0:Ht, 0:W]; e = np.minimum.reduce([x, W - 1 - x, y, Ht - 1 - y]) + gaussian_filter(r.random((Ht, W)), 5) * 60 - 30 + gaussian_filter(r.random((Ht, W)), 1.5) * 10 - 5
    a = np.clip((e - 9) / 2, 0, 1); col = np.array([.93, .86, .71]) * (1 + .014 * g + .028 * b)[..., None] * (1 - .28 * np.exp(-np.maximum(e - 9, 0) / 26))[..., None]; Image.fromarray((np.dstack([np.clip(col, 0, 1), a]) * 255).astype(np.uint8), 'RGBA').save(path)
paper_sheet('art/ui/letter.png', 760, 980, 1); paper_sheet('art/ui/book.png', 1500, 940, 2)
s = 512; p = Image.new('L', (s, s)); d = ImageDraw.Draw(p); d.ellipse([140, 240, 372, 440], fill=255); d.ellipse([110, 300, 240, 440], fill=255); d.ellipse([272, 300, 402, 440], fill=255)
for x, y, a in ((70, 190, 20), (170, 90, 6), (290, 90, -6), (390, 190, -20)): t = Image.new('L', (100, 140)); ImageDraw.Draw(t).ellipse([8, 8, 92, 132], fill=255); p.paste(255, (x - 28, y - 30), t.rotate(a, expand=False))
m = np.asarray(p.filter(ImageFilter.GaussianBlur(5))) / 255.; n = zoom(gaussian_filter(rng.random((128, 128)), 1.2), 4); n = (n - n.min()) / np.ptp(n); m = np.clip((m - .35) * 3, 0, 1) * np.clip(.55 + n * .8, 0, 1); Image.fromarray((np.dstack([np.full((s, s), .24), np.full((s, s), .14), np.full((s, s), .08), m]) * 255).astype(np.uint8), 'RGBA').resize((256, 256), Image.LANCZOS).save('art/ui/paw.png')
