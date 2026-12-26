"""The title page's banner: the app's rear view of nine N4, its background carried on to the left."""
import pathlib
import numpy as np
from PIL import Image
I = pathlib.Path(__file__).parent / "img"
a = np.asarray(Image.open(I / "N4-behind.png").convert("RGB")).astype(float)[90:1350, 12:-12]
h, w, _ = a.shape
W = round(h * 210 / 94)
col = a[:, :6].mean(1, keepdims=True)
col = np.apply_along_axis(lambda v: np.convolve(np.pad(v, 60, "edge"), np.ones(121) / 121, "valid"), 0, col[:, 0])[:, None]
out = np.repeat(col, W, 1)
k = np.clip(np.arange(w) / 230, 0, 1)[None, :, None]; k = k * k * (3 - 2 * k)
out[:, W - w:] = out[:, W - w:] * (1 - k) + a * k
rng = np.random.default_rng(1)
Image.fromarray(np.clip(out + rng.uniform(-.5, .5, out.shape), 0, 255).round().astype("uint8")).save(I / "hero.png")
