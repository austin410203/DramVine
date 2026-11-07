"""把 ChatGPT 生成的網格圖切成各條目圖片。
用法：python tools/cut_sheets.py G1 [G2 ...]   （讀 _art/raw/<KEY>.png，寫 public/img/e/<id>.webp）
網格線位置用「接縫偵測」：在等分位置附近 ±6% 範圍找顏色變化最大的直線，避免 AI 沒有畫得剛好等分。
"""
import sys, os
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from art_prompts import SHEETS

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, '_art', 'raw')
OUT = os.path.join(ROOT, 'public', 'img', 'e')
SPECIAL = {'hero-wine': 'hero-wine', 'hero-whisky': 'hero-whisky', 'hero-white': 'hero-white', 'empty': 'empty', 'sommelier': 'sommelier'}


def seam(arr, axis, guess, span):
    """在 guess±span 內找最像分隔線的位置（相鄰像素差最大的那條線）。"""
    a = arr.astype(np.float32)
    if axis == 0:   # 垂直線：比較相鄰欄
        diff = np.abs(np.diff(a, axis=1)).mean(axis=(0, 2))
    else:           # 水平線：比較相鄰列
        diff = np.abs(np.diff(a, axis=0)).mean(axis=(1, 2))
    lo, hi = max(1, guess - span), min(len(diff) - 1, guess + span)
    win = diff[lo:hi]
    i = int(np.argmax(win))
    # 差異不明顯就用等分位置
    return lo + i + 1 if win[i] > np.median(diff) * 3 else guess


def cut(key):
    cols, rows, wide, ids, _ = SHEETS[key]
    src = next(os.path.join(RAW, key + e) for e in ('.png', '.webp', '.jpg') if os.path.exists(os.path.join(RAW, key + e)))
    im = Image.open(src).convert('RGB')
    W, H = im.size
    arr = np.asarray(im)
    xs = [0] + [seam(arr, 0, round(W * c / cols), int(W * .06)) for c in range(1, cols)] + [W]
    ys = [0] + [seam(arr, 1, round(H * r / rows), int(H * .06)) for r in range(1, rows)] + [H]
    os.makedirs(OUT, exist_ok=True)
    for i, eid in enumerate(ids):
        r, c = divmod(i, cols)
        x0, x1, y0, y1 = xs[c], xs[c + 1], ys[r], ys[r + 1]
        ix, iy = int((x1 - x0) * .012) + 2, int((y1 - y0) * .012) + 2   # 內縮，避開接縫
        tile = im.crop((x0 + ix, y0 + iy, x1 - ix, y1 - iy))
        name = SPECIAL.get(eid, eid)
        dst = os.path.join(ROOT, 'public', 'img', name + '.webp') if eid in SPECIAL else os.path.join(OUT, name + '.webp')
        tile.save(dst, 'WEBP', quality=84, method=6)
        print(f'{key} -> {name} {tile.size}')
    print('seams x', xs, 'y', ys)


if __name__ == '__main__':
    for k in sys.argv[1:]:
        cut(k)
