#!/usr/bin/env python3
import json
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Brouwplanner/Assets.xcassets"
SIZE = 1024


def write_png(path, pixels):
    raw = b"".join(b"\x00" + bytes(pixels[y * SIZE * 3:(y + 1) * SIZE * 3]) for y in range(SIZE))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main():
    icon_dir = ASSETS / "AppIcon.appiconset"
    accent_dir = ASSETS / "AccentColor.colorset"
    icon_dir.mkdir(parents=True, exist_ok=True)
    accent_dir.mkdir(parents=True, exist_ok=True)
    pixels = bytearray(SIZE * SIZE * 3)
    for y in range(SIZE):
        for x in range(SIZE):
            index = (y * SIZE + x) * 3
            ratio = (x + y) / (2 * (SIZE - 1))
            pixels[index] = int(222 - 42 * ratio)
            pixels[index + 1] = int(145 - 55 * ratio)
            pixels[index + 2] = int(45 - 20 * ratio)

    def blend(x, y, color):
        if 0 <= x < SIZE and 0 <= y < SIZE:
            index = (y * SIZE + x) * 3
            pixels[index:index + 3] = bytes(color)

    def rectangle(box, color, radius=0):
        x0, y0, x1, y1 = box
        for y in range(max(0, y0), min(SIZE, y1)):
            for x in range(max(0, x0), min(SIZE, x1)):
                if radius:
                    cx = min(max(x, x0 + radius), x1 - radius - 1)
                    cy = min(max(y, y0 + radius), y1 - radius - 1)
                    if (x - cx) ** 2 + (y - cy) ** 2 > radius ** 2:
                        continue
                blend(x, y, color)

    def circle(cx, cy, radius, color, inner=0):
        for y in range(max(0, cy - radius), min(SIZE, cy + radius + 1)):
            for x in range(max(0, cx - radius), min(SIZE, cx + radius + 1)):
                distance = (x - cx) ** 2 + (y - cy) ** 2
                if inner ** 2 <= distance <= radius ** 2:
                    blend(x, y, color)

    dark = (76, 43, 24)
    beer = (255, 190, 45)
    foam = (255, 250, 232)
    circle(710, 590, 190, dark, 112)
    rectangle((205, 280, 710, 865), dark, 62)
    rectangle((250, 345, 665, 820), beer, 30)
    rectangle((205, 280, 710, 390), dark, 55)
    rectangle((235, 300, 680, 385), foam, 35)
    for cx, cy, radius in [(275, 295, 75), (385, 250, 95), (505, 270, 90), (620, 235, 82), (675, 320, 65)]:
        circle(cx, cy, radius, foam)
    for cx, cy, radius in [(340, 480, 18), (520, 440, 13), (430, 610, 20), (580, 690, 16), (320, 740, 12), (500, 780, 10)]:
        circle(cx, cy, radius, (255, 221, 105))
    rectangle((250, 820, 665, 850), (221, 139, 28), 12)
    write_png(icon_dir / "AppIcon.png", pixels)

    (ASSETS / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
    (icon_dir / "Contents.json").write_text(json.dumps({
        "images": [{"filename": "AppIcon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
        "info": {"author": "xcode", "version": 1},
    }, indent=2) + "\n")
    (accent_dir / "Contents.json").write_text(json.dumps({
        "colors": [{"idiom": "universal", "color": {"color-space": "srgb", "components": {"alpha": "1.000", "blue": "0.180", "green": "0.560", "red": "0.870"}}}],
        "info": {"author": "xcode", "version": 1},
    }, indent=2) + "\n")
    print(f" Gegenereerd: {ASSETS}".strip())


if __name__ == "__main__":
    main()
