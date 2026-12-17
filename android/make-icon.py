#!/usr/bin/env python3
"""Draws the Android app icon: Oppo's face with a tomato (a "pomodoro") on its head.

Run after changing the art: python3 android/make-icon.py [play-store-icon.png] [preview.png]
Writes the adaptive icon's layers and the plain launcher images; with a path, also the 512x512 Google Play icon.
"""
import os, struct, sys, zlib

W = H = 34
COLORS = {
    "k": "#6B2D28",  # outline, eyes
    "e": "#A44A3F",  # ears, dark fur (the app's ink)
    "w": "#FFFBE8",  # face
    "c": "#F0DDB8",  # face, shaded
    "b": "#F8A79B",  # blush, inner ears
    "n": "#EE6F73",  # nose
    "r": "#E5483F",  # tomato
    "d": "#BC3234",  # tomato, shaded
    "l": "#FFA08C",  # tomato, shine
    "g": "#5F9B4C",  # leaf
    "s": "#FFFFFF",  # shine in the eyes
}
BACKGROUND = "#FFC9A3"
g = [["."] * W for _ in range(H)]


def put(x, y, c):
    if 0 <= x < W and 0 <= y < H: g[y][x] = c


def both(x, y, c):
    put(x, y, c); put(W - 1 - x, y, c)


def oval(cx, cy, rx, ry, c, mirror=False, only=None):
    for y in range(H):
        for x in range(W):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1 and (only is None or g[y][x] in only):
                (both if mirror else put)(x, y, c)


def stamp(x0, y0, rows, mirror=False):
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".": (both if mirror else put)(x0 + x, y0 + y, c)


# Ears, then the head over them.
oval(6, 12, 5.4, 5.4, "k", True)
oval(6, 12, 4.4, 4.4, "e", True)
oval(6.3, 12.6, 2.6, 2.6, "b", True)
oval(16.5, 21, 15.4, 11.5, "k")
oval(16.5, 21, 14.4, 10.5, "w")
oval(16.5, 18.5, 15.5, 12, "W", only="w")
for y in range(H):
    for x in range(W):
        if g[y][x] == "w": g[y][x] = "c"
        if g[y][x] == "W": g[y][x] = "w"
# The dark fur on top, coming to a point between the eyes.
for y, half in {10: 9, 11: 9, 12: 8, 13: 6, 14: 4, 15: 3, 16: 2, 17: 1}.items():
    for x in range(17 - half, 17):
        if g[y][x] == "w": both(x, y, "e")
# Big shiny eyes (both shine on the same side), blush, nose and smile.
EYE = [".kkk.", "ksskk", "ksskk", "kkkkk", "kkksk", ".kkk."]
stamp(7, 18, EYE)
stamp(22, 18, EYE)
stamp(4, 24, [".bb.", "bbbb", ".bb."], True)
stamp(15, 23, ["nnnn", ".nn."])
stamp(13, 25, ["k..kk..k", ".kk..kk."])
# The tomato.
stamp(11, 2, [
    ".....gg.....",
    "..kkkggkkk..",
    ".kggggggggk.",
    "krrrggggrrdk",
    "krllrggrrrdk",
    "krlrrrrrrrdk",
    "krrrrrrrrddk",
    ".krrrrrrddk.",
    "..kkkkkkkk..",
])


def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def png(path, w, h, at):
    raw = b"".join(b"\0" + b"".join(bytes(at(x, y)) for x in range(w)) for y in range(h))
    def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def cell(x, y):
    """The color of one art pixel, or None."""
    c = g[y][x] if 0 <= x < W and 0 <= y < H else "."
    return None if c == "." else rgb(COLORS[c])


def plain(size, px, round_=0):
    """A full image: the background with the art in the middle, `px` image pixels per art pixel."""
    off = (size - W * px) / 2
    def at(x, y):
        if round_:
            dx, dy = max(round_ - x - .5, x + .5 - size + round_, 0), max(round_ - y - .5, y + .5 - size + round_, 0)
            if dx * dx + dy * dy > round_ * round_: return (0, 0, 0, 0)
        return (cell(int((x - off) // px), int((y - off) // px)) or rgb(BACKGROUND)) + (255,)
    return at


# The adaptive icon is 108dp and launchers may crop it to a 66-72dp circle.
SCALE = 1.85
OFF = (108 - W * SCALE) / 2


def vector(path, note, layers):
    out = ['<?xml version="1.0" encoding="utf-8"?>', f"<!-- {note} Drawn by android/make-icon.py. -->",
           '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp"',
           '    android:viewportWidth="108" android:viewportHeight="108">',
           f'    <group android:translateX="{OFF:g}" android:translateY="{OFF:g}" android:scaleX="{SCALE}" android:scaleY="{SCALE}">']
    for color, chars in layers:
        d = ""
        for y in range(H):
            x = 0
            while x < W:
                if g[y][x] in chars:
                    s = x
                    while x < W and g[y][x] in chars: x += 1
                    d += f"M{s},{y}h{x - s}v1h-{x - s}z"
                else: x += 1
        out.append(f'        <path android:fillColor="{color}" android:pathData="{d}"/>')
    open(path, "w").write("\n".join(out + ["    </group>", "</vector>", ""]))


if __name__ == "__main__":
    res = os.path.join(os.path.dirname(os.path.abspath(__file__)), "app/src/main/res")
    # A full silhouette goes first, so no hairlines show between neighboring colors.
    everything = "".join(COLORS)
    vector(f"{res}/drawable/ic_launcher_foreground.xml", "Oppo with a tomato on its head.",
           [(COLORS["k"], everything)] + [(v, k) for k, v in COLORS.items() if k != "k"])
    # Themed icons (Android 13+) use one color, so the light parts are left open.
    vector(f"{res}/drawable/ic_launcher_monochrome.xml", "The icon in one color, for themed icons.", [("#FF000000", "kednrg")])
    for name, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        png(f"{res}/mipmap-{name}/ic_launcher.png", size, size, plain(size, size * .86 / W, size * .2))
    if len(sys.argv) > 1: png(sys.argv[1], 512, 512, plain(512, 13))
    if len(sys.argv) > 2:  # large, as a circle the way phones crop it, small, and the one-color version
        big = plain(512, 13)
        def at(x, y):
            if x < 512: return big(x, y)
            x -= 512
            if y < 256:
                k = 256 / 72
                if (x - 128) ** 2 + (y - 128) ** 2 > 128 ** 2: return (240, 240, 240, 255)
                return (cell(int((x / k + 18 - OFF) // SCALE), int((y / k + 18 - OFF) // SCALE)) or rgb(BACKGROUND)) + (255,)
            y -= 256
            if x < 48 and y < 48: return plain(48, 48 * .86 / W)(x, y)
            ax, ay = (x - 60) // 5, (y - 40) // 5
            on = 0 <= ax < W and 0 <= ay < H and g[ay][ax] in "kednrg"
            return (40, 60, 90, 255) if on else (205, 220, 240, 255)
        png(sys.argv[2], 768, 512, at)
