"""Quita un fondo negro liso de una hoja de jugador (cuando no viene transparente).
Arma la silueta con los píxeles con color, rellena huecos y la ensancha el grosor del contorno negro."""
import sys, numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd
src, dst = sys.argv[1], sys.argv[2]
T = int(sys.argv[3]) if len(sys.argv) > 3 else 12
R = int(sys.argv[4]) if len(sys.argv) > 4 else 5
a = np.array(Image.open(src).convert("RGB"))
m = a.max(2).astype(int)
obj = nd.binary_opening(m > T, iterations=1)
lab, n = nd.label(obj)
tam = nd.sum(obj, lab, range(1, n + 1))
obj = np.isin(lab, [i + 1 for i, t in enumerate(tam) if t >= 150])
obj = nd.binary_closing(obj, iterations=3)
obj = nd.binary_fill_holes(obj)
yy, xx = np.mgrid[-R:R + 1, -R:R + 1]
obj = nd.binary_dilation(obj, structure=(xx * xx + yy * yy) <= R * R)
alfa = Image.fromarray((obj * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
out = Image.fromarray(a).convert("RGBA"); out.putalpha(alfa)
out.save(dst)
