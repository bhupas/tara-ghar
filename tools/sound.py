"""Makes every sound file in audio/ from free recordings and a little maths. Run: "$PY" -I tools/sound.py <folder with the recordings> [name ...]"""
import sys
from pathlib import Path
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, lfilter, resample_poly

SR = 44100
AUDIO = Path(__file__).resolve().parents[1] / "audio"


def loudness(x, window=0.4, gate=True):
    """Loudness as the ear hears it (ITU BS.1770). gate=False gives the loudest moment instead of the average."""
    x = np.atleast_2d(x.T).T
    y = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585], x, axis=0)
    y = lfilter([1, -2, 1], [1, -1.99004745483398, .99007225036621], y, axis=0)
    size = int(window * SR)
    if len(y) < size:
        y = np.pad(y, ((0, size - len(y)), (0, 0)))
    total = np.cumsum(np.pad((y ** 2).sum(1), (1, 0)))
    step = size // 4
    power = (total[size::step] - total[:-size:step][: len(total[size::step])]) / size + 1e-12
    db = -0.691 + 10 * np.log10(power)
    if not gate:
        return db.max()
    loud = power[db > -70]
    loud = loud[-0.691 + 10 * np.log10(loud) > -0.691 + 10 * np.log10(loud.mean()) - 10]
    return -0.691 + 10 * np.log10(loud.mean())


def save(path, x, small=0.5):
    path.parent.mkdir(parents=True, exist_ok=True)
    x = np.clip(x, -1, 1).astype(np.float32)
    with sf.SoundFile(path, "w", SR, 1 if x.ndim == 1 else x.shape[1], format="OGG", subtype="VORBIS", compression_level=small) as f:
        for i in range(0, len(x), 8192):                # the encoder overflows its stack on long writes
            f.write(x[i:i + 8192])
