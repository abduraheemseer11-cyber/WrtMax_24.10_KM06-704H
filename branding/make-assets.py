#!/usr/bin/env python3
"""Regenerate all WrtMax logo/icon files from branding/logo.png (needs Pillow)."""
from pathlib import Path
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parent.parent
src = Image.open(root / "branding/logo.png").convert("RGBA")
big = src.resize((1024, 1024), Image.LANCZOS)
mask = Image.new("L", big.size, 0)
ImageDraw.Draw(mask).ellipse((4, 4, 1019, 1019), fill=255)
big.putalpha(mask)

def save(path, size):
    out = root / "files/www/luci-static" / path
    out.parent.mkdir(parents=True, exist_ok=True)
    img = big.resize((size, size), Image.LANCZOS)
    if out.suffix == ".ico":
        img.save(out, sizes=[(16, 16), (32, 32), (48, 48)])
    else:
        img.save(out, optimize=True)

save("wrtmax/logo.png", 256)
save("argon/favicon.ico", 48)
for s in (16, 32, 96):
    save(f"argon/icon/favicon-{s}x{s}.png", s)
save("argon/icon/android-icon-192x192.png", 192)
for s in (60, 72, 144):
    save(f"argon/icon/apple-icon-{s}x{s}.png", s)
save("argon/icon/ms-icon-144x144.png", 144)
