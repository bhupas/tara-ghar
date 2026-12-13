"""Rajan's bicycle: the player's (tools/bike.py) in faded red, without basket, rack and mudguards. Run from the project root."""
import sys; sys.path.insert(0, 'tools')
lines = open('tools/bike.py', encoding='utf8').read().split('\n'); start = lambda text: next(i for i, line in enumerate(lines) if line.startswith(text))
del lines[start('B = np.array'):start('fender(h')]; del lines[start('for x in np.linspace(-.07'):start('ball(f, ')]
text = '\n'.join(lines)
for a, b in (('(.035, .10, .075)', '(.40, .040, .032)'), ('(.16, .065, .025)', '(.62, .56, .46)'), ('fender(f', '#'), ('fender(h', '#'), ('art/models/bike.glb', 'art/models/people/rajan_bike.glb')): assert a in text, a; text = text.replace(a, b)
exec(text)
