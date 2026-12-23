"""Validate diagnostic colors from real player screenshots."""
from pathlib import Path
import sys
from PIL import Image

for i, name in enumerate(("NES", "SNES", "N64")):
    with Image.open(Path(sys.argv[1] + str(i) + ".png")) as shot:
        frame = shot.convert("RGB").resize((100, 100))
    hits = 0
    for y in range(20, 80):
        for x in range(30, 70):
            r, g, b = frame.getpixel((x, y))
            hits += (g > 160 and g > max(r, b)+55,
                     r > 170 and max(g, b) < 70,
                     b > 110 and b > max(r, g)+65)[i]
    if hits >= 1200:
        print(f"PASS {name} diagnostic color ({hits}/2400)")
    elif i == 2:
        print("::warning::N64 experimental - missing blue diagnostic frame")
    else:
        sys.exit(f"Missing {name} diagnostic frame ({hits}/2400)")
