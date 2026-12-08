# -*- coding: utf-8 -*-
"""逐神终焉 · 视差成品自检

对 assets/descent/parallax 的 far / middle / near 做一次体检，输出：
  - 过曝：>240（纯白截断）与 >200（大面积高光）占比
  - 死黑：<40 占比
  - 色数：是否仍守着调色板纪律
  - 近景遮挡：可站立带（地面线 ±60px、中间 50% 宽）里的 near 层覆盖率
  - 重复：21 个房间是否有两张图完全相同

用法：
  python check_parallax.py                    # 只体检
  python check_parallax.py --json out.json    # 另存机器可读结果
  python check_parallax.py --fix              # 额外输出压过高光的副本到 _graded/（不改原图）

阈值（当前按成品风格定的回归护栏，不是审美判据）：
  BLOWN_MAX = 4.00%   纯白占比上限
  BRIGHT_MAX = 22%    >200 占比上限
  DARK_MAX = 85%      <40 占比上限
用 --strict 可以切到更严的一套（0.3% / 12% / 85%）。
"""

import argparse
import hashlib
import json
import os

import numpy as np
from PIL import Image, ImageFilter

BLOWN_MAX = 4.00
BRIGHT_MAX = 22.0
DARK_MAX = 85.0

# 与 build_descent_parallax.py 的 FLOOR_LINES 保持一致（房间坐标系）
FLOOR_Y = {
    "01": 248, "02": 246, "03": 246, "04": 246, "05": 242, "06": 257,
    "07": 249, "08": 251, "09": 242, "10": 244, "11": 248, "12": 243,
    "B1": 271, "B2": 247, "E1": 241, "E2": 249, "E3": 273, "S3": 247,
}
BLEED = (192, 80)


def stats(rgb):
    a = np.asarray(rgb).astype(np.float32)
    lum = a.mean(axis=2)
    return {
        "blown": float((lum > 240).mean() * 100),
        "bright": float((lum > 200).mean() * 100),
        "dark": float((lum < 40).mean() * 100),
        "mean": float(lum.mean()),
    }


def near_cover(near, room):
    """近景层盖住可站立带的比例。"""
    if near is None:
        return 0.0
    floor = FLOOR_Y.get(room)
    if floor is None:
        return 0.0
    bx, by = BLEED
    y0 = by + floor - 60
    y1 = by + floor + 8
    x0 = bx + 160
    x1 = bx + 480
    alpha = np.asarray(near.getchannel("A"))
    band = alpha[max(0, y0):min(alpha.shape[0], y1), max(0, x0):min(alpha.shape[1], x1)]
    if band.size == 0:
        return 0.0
    return float((band > 8).mean() * 100)


def load(path):
    return Image.open(path).convert("RGBA" if path.endswith("near.png") or path.endswith("middle.png") else "RGB")


def compress_highlights(im, knee=0.72, top=0.93, gamma=0.78, sigma=14.0, floor=0.30):
    """只压大面积过曝，且只降不升。"""
    rgb = np.asarray(im.convert("RGB")).astype(np.float32) / 255.0
    lum = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    m = (lum > 0.80).astype(np.float32)
    if m.sum():
        blur = Image.fromarray((m * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(sigma))
        mask = np.clip((np.asarray(blur).astype(np.float32) / 255.0 - floor) / (1 - floor), 0, 1)
        t = np.clip((lum - knee) / (1 - knee), 0, 1)
        target = knee + (top - knee) * np.power(t, gamma)
        lum = np.minimum(lum, lum + (target - lum) * mask)
    ratio = np.where(lum > 1e-4, lum / np.maximum(rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32), 1e-4), 1.0)
    out = np.clip(rgb * ratio[..., None], 0, 1)
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                   "..", "assets", "descent", "parallax"))
    ap.add_argument("--json")
    ap.add_argument("--fix", action="store_true", help="把压过高光的副本写到 _graded/，不动原图")
    ap.add_argument("--strict", action="store_true", help="改用更严的高光阈值")
    args = ap.parse_args()
    global BLOWN_MAX, BRIGHT_MAX
    if args.strict:
        BLOWN_MAX, BRIGHT_MAX = 0.30, 12.0
    root = os.path.abspath(args.root)

    rooms = sorted(d for d in os.listdir(root) if os.path.exists(os.path.join(root, d, "far.png")))
    rows, problems, hashes = [], [], {}
    for room in rooms:
        far_p = os.path.join(root, room, "far.png")
        far = load(far_p)
        st = stats(far)
        with open(far_p, "rb") as fh:
            digest = hashlib.md5(fh.read()).hexdigest()
        hashes.setdefault(digest, []).append(room)
        near_p = os.path.join(root, room, "near.png")
        near = Image.open(near_p) if os.path.exists(near_p) else None
        cover = near_cover(near, room)
        colors = len(far.convert("RGB").getcolors(maxcolors=1 << 22) or [])
        rows.append({"room": room, "size": far.size, "blown": st["blown"], "bright": st["bright"],
                     "dark": st["dark"], "mean": st["mean"], "colors": colors, "near_cover": cover})
        if st["blown"] > BLOWN_MAX:
            problems.append(f"{room} 纯白 {st['blown']:.2f}% > {BLOWN_MAX}%")
        if st["bright"] > BRIGHT_MAX:
            problems.append(f"{room} 高光面积 {st['bright']:.1f}% > {BRIGHT_MAX}%")
        if st["dark"] > DARK_MAX:
            problems.append(f"{room} 死黑 {st['dark']:.1f}% > {DARK_MAX}%")
        if cover > 12:
            problems.append(f"{room} 近景压住可站立带 {cover:.0f}%")

    for digest, group in hashes.items():
        if len(group) > 1:
            problems.append("重复图：" + " == ".join(group))

    print(f"{'room':>4}  {'size':>9}  {'blown':>6}  {'bright':>6}  {'dark':>6}  {'colors':>6}  near")
    for r in rows:
        print(f"{r['room']:>4}  {r['size'][0]:>4}x{r['size'][1]:<4}  {r['blown']:>5.2f}%  "
              f"{r['bright']:>5.1f}%  {r['dark']:>5.1f}%  {r['colors']:>6}  {r['near_cover']:>4.0f}%")
    print("\n问题：" if problems else "\n没有触发阈值。")
    for p in problems:
        print("  -", p)

    if args.json:
        with open(args.json, "w", encoding="utf-8") as fh:
            json.dump({"rows": rows, "problems": problems}, fh, ensure_ascii=False, indent=2)

    if args.fix:
        out_dir = os.path.join(root, "_graded")
        for room in rooms:
            im = load(os.path.join(root, room, "far.png"))
            graded = compress_highlights(im)
            os.makedirs(os.path.join(out_dir, room), exist_ok=True)
            graded.save(os.path.join(out_dir, room, "far.png"))
        print(f"\n已输出副本到 {out_dir}（原图未改）")

    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())

