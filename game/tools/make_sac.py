"""Kafa resmindeki boyalı saçın yerini ayırır: models/insan/<ad>_tel.png (256x256 gri). Kullanım: python -I tools/make_sac.py ad ..."""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage as N
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "insan", "")
for who in sys.argv[1:]:
    a = np.asarray(Image.open(D + f"{who}_{who}_head.jpg").convert("RGB").resize((512, 512), Image.LANCZOS)).astype(float) / 255
    y, x = np.mgrid[0:512, 0:512] / 512
    ten = np.median(a[(abs(x - .5) < .06) & (y > .12) & (y < .22)], axis=0)            # alın
    lum = N.gaussian_filter(a @ [.3, .55, .15], 3)
    k = np.clip((ten @ [.3, .55, .15] * .78 - lum) / .12, 0, 1)
    k[y > .5] = 0                                                                     # ağız içi, göz
    yuz = (abs(x - .5) < .15) & (y > .18); k[yuz] = 0                                  # kaş, göz, dudak, sakal
    for s in (.25, .75): k[((x - s) / .065) ** 2 + ((y - .35) / .085) ** 2 < 1] = 0    # kulak
    k[(y > .30) & (abs(x - .5) < .2)] = 0
    dolu = N.binary_fill_holes(N.binary_closing(np.pad(a.sum(2) > .05, 24), iterations=8))[24:-24, 24:-24]; k *= N.binary_erosion(dolu, iterations=2, border_value=1)
    k[N.binary_opening(k > .5, iterations=5) < 1] *= .0
    k = N.gaussian_filter(k, 2.5)
    Image.fromarray((k * 255).astype("uint8")).resize((256, 256), Image.LANCZOS).save(D + f"{who}_tel.png", optimize=True)
