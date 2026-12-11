#!/usr/bin/env python3
"""シミュレータのスクリーンショットで、画面が出ているかを確認する。

- 上部がほぼ単色＝中身が描かれていない（起動直後に落ちて真っ白）を検出
- 画面全体に横一直線の濃い帯＝下タブが縦いっぱいに伸びている（build 13 の不具合）を検出
"""

import sys

try:
    from PIL import Image
except Exception as error:  # noqa: BLE001
    print("画面チェックはスキップ（pillow なし）", error)
    sys.exit(0)

image = Image.open(sys.argv[1]).convert("RGB")
width, height = image.size
pixels = image.load()

top = image.crop((0, 0, width, int(height * 0.65)))
colors = top.getcolors(maxcolors=400000) or []
print(f"screenshot: {width}x{height} top 65% distinct colors: {len(colors)}")

full_rows = [y for y in range(height) if all(sum(pixels[x, y]) < 520 for x in range(0, width, 4))]

ok = True
if len(colors) < 40:
    print("画面チェック: FAIL（上部がほぼ単色＝中身が描かれていない）")
    ok = False
if not full_rows or full_rows[0] < height * 0.70:
    print("画面チェック: FAIL（タブバーが画面全体に伸びている可能性）")
    ok = False
if ok:
    print(f"画面チェック: PASS（タブバー上端 y={full_rows[0]} / 画面高 {height}）")
sys.exit(0 if ok else 1)
