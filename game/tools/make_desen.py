"""Boya deseni: noise() için 256x256 rastgele sayı. Yeşil(x, y) = Kırmızı(x + 37, y + 17)."""
import numpy as np
from PIL import Image
r = np.random.default_rng(7).integers(0, 256, (256, 256), dtype=np.uint8)
g = np.roll(np.roll(r, -37, axis=1), -17, axis=0)
Image.fromarray(np.dstack([r, g, np.zeros_like(r)])).save("env/desen.png")
