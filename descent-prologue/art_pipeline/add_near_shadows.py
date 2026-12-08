# -*- coding: utf-8 -*-
"""给近景层 near.png 补接触阴影。

游戏里 near.png 是压在最前面的遮挡层，但生成时没有画脚下阴影，柱子看起来是"插进地里"的。
这个脚本按每一列的"最低不透明像素"找出每个道具的落脚线和接触宽度，在它下面画一条 9px 的软阴影，
再把原 near 叠回阴影之上（阴影在道具后面）。

用法：
  python add_near_shadows.py            # 处理 assets/descent/parallax 下所有 near.png
  python add_near_shadows.py --dry-run  # 只报告，不写
  python add_near_shadows.py --root <dir>

处理过的房间记录在 parallax/_near_shadow.json，重复运行会跳过（防叠加变黑）。
重跑 build_descent_parallax.py 之后需要再跑一次本脚本。
"""

import argparse
import json
import os

import numpy as np
from PIL import Image, ImageDraw

SHADOW_H = 9
OUTER = (12, 13, 20, 40)
INNER = (12, 13, 20, 84)
MARKER = "_near_shadow.json"
JUMP = 14      # 落脚线突变阈值（px）
GAP = 6        # 列断开阈值（px）


def contact_shadow(width):
    shade = Image.new("RGBA", (max(width, 3), SHADOW_H))
    pen = ImageDraw.Draw(shade)
    pen.ellipse((0, 0, width - 1, 8), fill=OUTER)
    pen.ellipse((2, 1, width - 3, 6), fill=INNER)
    return shade


def segments(bottom):
    """把"最低不透明像素"变化平缓的连续列分成一段，每段对应一个道具。"""
    runs, start, ref = [], None, None
    for x, y in enumerate(bottom):
        if y < 0:
            if start is not None:
                runs.append((start, x - 1))
                start, ref = None, None
            continue
        if start is None:
            start, ref = x, y
            continue
        if abs(int(y) - int(ref)) > JUMP:
            runs.append((start, x - 1))
            start, ref = x, y
        else:
            ref = ref * 0.9 + y * 0.1
    if start is not None:
        runs.append((start, len(bottom) - 1))
    # 合并被小空隙切开的同一根柱子
    merged = []
    for run in runs:
        if merged and run[0] - merged[-1][1] <= GAP:
            merged[-1] = (merged[-1][0], run[1])
        else:
            merged.append(run)
    return [(a, b) for a, b in merged if b - a >= 8]


def ground(near, floor_limit=None):
    alpha = np.asarray(near.getchannel("A"))
    mask = alpha > 8
    h, w = mask.shape
    bottom = np.full(w, -1, dtype=np.int32)
    for x in range(w):
        col = np.nonzero(mask[:, x])[0]
        if col.size:
            bottom[x] = col[-1]

    shadows = Image.new("RGBA", near.size)
    drawn = 0
    for x0, x1 in segments(bottom):
        foot = int(np.median(bottom[x0:x1 + 1])) + 1
        if floor_limit is not None and foot < floor_limit:
            continue
        width = x1 - x0 + 1
        if width < 10 or foot < 12:
            continue
        shadows.alpha_composite(contact_shadow(width), (x0, foot - 4))
        drawn += 1
    shadows.alpha_composite(near)
    return shadows, drawn


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                   "..", "assets", "descent", "parallax"))
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()
    root = os.path.abspath(args.root)
    marker_path = os.path.join(root, MARKER)
    done = {}
    if os.path.exists(marker_path):
        with open(marker_path, encoding="utf-8") as fh:
            done = json.load(fh)

    rooms = sorted(d for d in os.listdir(root)
                   if os.path.exists(os.path.join(root, d, "near.png")))
    for room in rooms:
        if done.get(room, {}).get("version") == 1:
            continue
        path = os.path.join(root, room, "near.png")
        near = Image.open(path).convert("RGBA")
        out, drawn = ground(near)
        print(f"{room:>3}  shadows={drawn}")
        if args.dry_run:
            continue
        out.save(path)
        done[room] = {"version": 1, "shadows": drawn}

    if not args.dry_run:
        with open(marker_path, "w", encoding="utf-8") as fh:
            json.dump(done, fh, ensure_ascii=False, indent=2, sort_keys=True)


if __name__ == "__main__":
    main()
