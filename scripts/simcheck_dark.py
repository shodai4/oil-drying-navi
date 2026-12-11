#!/usr/bin/env python3
"""端末がダークモードでも地色が暗くならないか（build 15 の再発防止）。"""

import sys

try:
    from PIL import Image
except Exception as error:  # noqa: BLE001
    print("ダークモードチェックはスキップ（pillow なし）", error)
    sys.exit(0)

image = Image.open(sys.argv[1]).convert("RGB")
width, height = image.size
pixels = image.load()
samples = [
    pixels[x, y]
    for x in (6, width // 2, width - 6)
    for y in (int(height * 0.45), int(height * 0.75), int(height * 0.95))
]
average = sum(sum(pixel) / 3 for pixel in samples) / len(samples)
print(f"dark average brightness: {average:.1f}")
if average < 200:
    print("ダークモードチェック: FAIL（背景が暗くなる）")
    sys.exit(1)
print("ダークモードチェック: PASS")
