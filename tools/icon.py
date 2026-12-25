"""The icon of the game, from the layers of our own title picture: the house on its hill, the peaks, and the star. Run: "$PY" tools/icon.py"""
from PIL import Image, ImageDraw, ImageFilter

# the layers begin at row 500 and 736 of the picture, see ROWS in title.py
S = 1024          # phones show only a round piece from the middle, two thirds as wide: everything that matters is inside it
layer = lambda name, box: Image.open(f"art/ui/title/{name}.png").convert("RGBA").crop(box).resize((S, S), Image.LANCZOS)
top, low = (24, 16, 48), (224, 104, 96)
whole = Image.new("RGBA", (1, S))
for y in range(S): whole.putpixel((0, y), tuple(round(a + (b - a) * min(1, y / S * 1.35) ** 1.6) for a, b in zip(top, low)) + (255,))
whole = whole.resize((S, S)); whole.alpha_composite(layer("peaks", (700, 130 - 500, 1580, 1010 - 500)))
star = Image.new("RGBA", (S, S)); d = ImageDraw.Draw(star); x, y = 512, 300
for long, wide, turn in ((112, 13, 0), (50, 11, 1)):
    ring = [(0, -long), (wide, -wide), (long, 0), (wide, wide), (0, long), (-wide, wide), (-long, 0), (-wide, -wide)]
    d.polygon([(x + (a - b) * 0.707, y + (a + b) * 0.707) if turn else (x + a, y + b) for a, b in ring], fill=(255, 250, 225, 255))
for soft in (40, 14, 0): whole.alpha_composite(star.filter(ImageFilter.GaussianBlur(soft)))
whole.alpha_composite(layer("house", (1493, 406 - 736, 2383, 1296 - 736)))
whole.convert("RGB").resize((432, 432), Image.LANCZOS).save("art/ui/icon_phone.png")
near = whole.crop((132, 132, 892, 892)).resize((S, S), Image.LANCZOS)
mask = Image.new("L", (S, S)); ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), 220, fill=255); near.putalpha(mask)
near.resize((256, 256), Image.LANCZOS).save("art/ui/icon.png")
