"""Makes the land of the map and the small paper pictures in art/ui/ from the valley's own data."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, zoom
rng = np.random.default_rng(3)
# The land of the map (shaders/map_land.gdshader paints it). land.png: r forest, g fields, b rock, a snow, each soft at its edge, so that the shader can cut it cleanly at every zoom.
# relief.png: r light and shadow of the hills, g and b the height as an angle that goes once round every 25 m: contour lines stay whole between the points.
h = np.fromfile('art/ground/height.bin', np.float32).reshape(2048, 2048); k = np.asarray(Image.open('art/ground/kinds.png')) / 255.
half = lambda a: a.reshape(1024, 2, 1024, 2).mean((1, 3)); cut = lambda a, soft, at: np.clip((gaussian_filter(a, soft) - at) * 2.5 + .5, 0, 1)
smooth = gaussian_filter(h, 2.5); gy, gx = np.gradient(smooth); wy, wx = np.gradient(gaussian_filter(h, 14)); steep = np.clip((np.hypot(gx, gy) - .75) * 2.2, 0, 1)
bytes_ = lambda *all: (np.dstack([half(a) for a in all]) * 255 + .5).astype(np.uint8)
Image.fromarray(bytes_(cut(k[..., 2], 9, .45), cut(k[..., 0], 8, .47), cut(steep, 6, .5), cut(k[..., 3], 8, .48)), 'RGBA').save('art/ui/land.png')
light = np.clip(.5 - ((gx + gy) * .5 + (wx + wy) * .8) * .22, 0, 1); turn = gaussian_filter(h, 6) / 25 * 2 * np.pi
Image.fromarray(bytes_(light, np.cos(turn) * .5 + .5, np.sin(turn) * .5 + .5), 'RGB').save('art/ui/relief.png')
def paper_sheet(path, W, Ht, seed):                                                              # torn, slightly stained sheet
    r = np.random.default_rng(seed); g = gaussian_filter(r.random((Ht, W)), 1.1); g = (g - g.mean()) / g.std(); b = gaussian_filter(r.random((Ht, W)), 60); b = (b - b.mean()) / b.std(); y, x = np.mgrid[0:Ht, 0:W]; e = np.minimum.reduce([x, W - 1 - x, y, Ht - 1 - y]) + gaussian_filter(r.random((Ht, W)), 5) * 60 - 30 + gaussian_filter(r.random((Ht, W)), 1.5) * 10 - 5
    a = np.clip((e - 9) / 2, 0, 1); col = np.array([.93, .86, .71]) * (1 + .014 * g + .028 * b)[..., None] * (1 - .28 * np.exp(-np.maximum(e - 9, 0) / 26))[..., None]; Image.fromarray((np.dstack([np.clip(col, 0, 1), a]) * 255).astype(np.uint8), 'RGBA').save(path)
paper_sheet('art/ui/letter.png', 760, 980, 1)
s = 512; p = Image.new('L', (s, s)); d = ImageDraw.Draw(p); d.ellipse([140, 240, 372, 440], fill=255); d.ellipse([110, 300, 240, 440], fill=255); d.ellipse([272, 300, 402, 440], fill=255)
for x, y, a in ((70, 190, 20), (170, 90, 6), (290, 90, -6), (390, 190, -20)): t = Image.new('L', (100, 140)); ImageDraw.Draw(t).ellipse([8, 8, 92, 132], fill=255); p.paste(255, (x - 28, y - 30), t.rotate(a, expand=False))
m = np.asarray(p.filter(ImageFilter.GaussianBlur(5))) / 255.; n = zoom(gaussian_filter(rng.random((128, 128)), 1.2), 4); n = (n - n.min()) / np.ptp(n); m = np.clip((m - .35) * 3, 0, 1) * np.clip(.55 + n * .8, 0, 1); Image.fromarray((np.dstack([np.full((s, s), .24), np.full((s, s), .14), np.full((s, s), .08), m]) * 255).astype(np.uint8), 'RGBA').resize((256, 256), Image.LANCZOS).save('art/ui/paw.png')
