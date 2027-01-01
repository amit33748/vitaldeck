"""Draws the app icon: an amber load trace on a graphite tile. Writes app.ico and app.png beside this file."""
from pathlib import Path
from PIL import Image, ImageDraw

TILE, EDGE, GRID, TRACE, FILL = (31, 28, 25), (74, 68, 60), (53, 49, 43), (240, 166, 58), (86, 62, 31)
SIZES = [16, 20, 24, 32, 40, 48, 64, 128, 256]
# The trace, as fractions of the tile.
POINTS = [(0.14, 0.64), (0.30, 0.64), (0.41, 0.28), (0.55, 0.74), (0.66, 0.46), (0.86, 0.46)]


def draw(size):
    big = size * 8
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    pen = ImageDraw.Draw(image)
    inset = big * 0.03
    pen.rounded_rectangle([inset, inset, big - inset, big - inset], radius=big * 0.22, fill=TILE,
                          outline=EDGE, width=max(8, big // 64))
    if size >= 40:  # grid lines turn to noise on small icons
        for y in (0.28, 0.46, 0.64):
            pen.line([(big * 0.14, big * y), (big * 0.86, big * y)], fill=GRID, width=big // 96)
    trace = [(x * big, y * big) for x, y in POINTS]
    base = big * 0.82
    pen.polygon(trace + [(trace[-1][0], base), (trace[0][0], base)], fill=FILL)
    width = int(big * (0.11 if size <= 24 else 0.075))
    pen.line(trace, fill=TRACE, width=width, joint="curve")
    for x, y in (trace[0], trace[-1]):
        pen.ellipse([x - width / 2, y - width / 2, x + width / 2, y + width / 2], fill=TRACE)
    return image.resize((size, size), Image.LANCZOS)


here = Path(__file__).parent
frames = [draw(s) for s in SIZES]
frames[-1].save(here / "app.ico", sizes=[(s, s) for s in SIZES], append_images=frames[:-1])
frames[-1].save(here / "app.png")
print("wrote", here / "app.ico")
