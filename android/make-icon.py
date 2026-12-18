#!/usr/bin/env python3
"""Draws the Android app icon, the Pomo Oppo logo: Oppo hugging a tomato (a "pomodoro").

Run after changing the art: python3 android/make-icon.py [play-store-icon.png] [preview.png]
Writes the adaptive icon's layers and the plain launcher images; with a path, also the 512x512 Google Play icon.
"""
import os, struct, sys, zlib

ART = [
    "........kkkk......................",
    "........kkkk......................",
    "......kkppkkkkkkkkkk..kkkk........",
    "......kkppkkkkkkkkkk..kkkk........",
    "......kkppkkggggggggkkppppkk......",
    "......kkppkkggggggggkkppppkk......",
    "........kkwwggggwwwwkkppppkk......",
    "........kkwwggggwwwwkkppppkk......",
    "......kkwwwwggwwwwwwwwkkkk........",
    "......kkwwwwggwwwwwwwwkkkk........",
    "......kkwwwwwwwwwwwwwwwwkk........",
    "......kkkkwwwwwwkkwwwwwwkk........",
    "......kkkkwwwwwwkkwwwwwwkk........",
    "......kkkkwwwwwwkkwwwwwwkk........",
    "......kkwwwwwwwwwwwwwwggggkk......",
    "......kkwwwwwwwwwwwwwwggggkk......",
    "......kkppwwwwwwwwwwggggggggkk....",
    "......kkppwwwwwwwwwwggggggggkk....",
    "....kkllkkkkkkkkggggggggggggkk....",
    "....kkllkkkkkkkkggggggggggggkk....",
    "..kkllllllllrrrrkkggggggggggggkk..",
    "..kkllllllllrrrrkkggggggggggggkk..",
    "kkrrrrllrrrrrrkkppggkkggggggggkk..",
    "kkrrrrllrrrrrrkkppggkkggggggggkk..",
    "kkrrssrrrrrrrrkkkkkkggggggggggkk..",
    "kkrrssrrrrrrrrkkkkkkggggggggggkk..",
    "kkrrrrrrrrrrrrrrddkkggggggggggkk..",
    "kkrrrrrrrrrrrrrrddkkggggggggggkk..",
    "kkrrrrrrrrrrrrddddkkggggggggggkk..",
    "kkrrrrrrrrrrrrddddkkggggggggggkk..",
    "..kkrrrrrrrrddddkkppppggggkkppppkk",
    "..kkrrrrrrrrddddkkppppggggkkppppkk",
    "....kkddddddddkkkkkkkkkkkk..kkppkk",
    "....kkddddddddkkkkkkkkkkkk..kkppkk",
    "......kkkkkkkk..............kkppkk",
    "......kkkkkkkk..............kkppkk",
    "..................kkkkkkkkkkppkk..",
    "..................kkkkkkkkkkppkk..",
    "..................kkppppppppkk....",
    "..................kkppppppppkk....",
    "....................kkkkkkkk......",
    "....................kkkkkkkk......",
]
W, H = len(ART[0]), len(ART)
COLORS = {
    "k": "#000000",  # outline, eye
    "w": "#FFFFFF",  # face
    "g": "#BEBEBE",  # fur
    "p": "#F6B1B4",  # ears, hands, tail
    "r": "#EA4335",  # tomato
    "d": "#C83028",  # tomato, shaded
    "s": "#F68270",  # tomato, shine
    "l": "#5A9E4C",  # leaf
}
BACKGROUND = "#FDF7EB"
g = ART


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
    left, top = (size - W * px) / 2, (size - H * px) / 2
    def at(x, y):
        if round_:
            dx, dy = max(round_ - x - .5, x + .5 - size + round_, 0), max(round_ - y - .5, y + .5 - size + round_, 0)
            if dx * dx + dy * dy > round_ * round_: return (0, 0, 0, 0)
        return (cell(int((x - left) // px), int((y - top) // px)) or rgb(BACKGROUND)) + (255,)
    return at


# The adaptive icon is 108dp and launchers may crop it to a 66-72dp circle.
SCALE = 1.35
LEFT, TOP = (108 - W * SCALE) / 2, (108 - H * SCALE) / 2


def vector(path, note, layers):
    out = ['<?xml version="1.0" encoding="utf-8"?>', f"<!-- {note} Drawn by android/make-icon.py. -->",
           '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp"',
           '    android:viewportWidth="108" android:viewportHeight="108">',
           f'    <group android:translateX="{LEFT:g}" android:translateY="{TOP:g}" android:scaleX="{SCALE}" android:scaleY="{SCALE}">']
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
    vector(f"{res}/drawable/ic_launcher_foreground.xml", "Oppo hugging a tomato.",
           [(COLORS["k"], everything)] + [(v, k) for k, v in COLORS.items() if k != "k"])
    # Themed icons (Android 13+) use one color, so the light parts are left open.
    vector(f"{res}/drawable/ic_launcher_monochrome.xml", "The icon in one color, for themed icons.", [("#FF000000", "krd")])
    for name, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        png(f"{res}/mipmap-{name}/ic_launcher.png", size, size, plain(size, size * .8 / H, size * .2))
    if len(sys.argv) > 1: png(sys.argv[1], 512, 512, plain(512, 9))
    if len(sys.argv) > 2:  # large, as a circle the way phones crop it, small, and the one-color version
        big = plain(512, 9)
        def at(x, y):
            if x < 512: return big(x, y)
            x -= 512
            if y < 256:
                k = 256 / 72
                if (x - 128) ** 2 + (y - 128) ** 2 > 128 ** 2: return (240, 240, 240, 255)
                return (cell(int((x / k + 18 - LEFT) // SCALE), int((y / k + 18 - TOP) // SCALE)) or rgb(BACKGROUND)) + (255,)
            y -= 256
            if x < 48 and y < 48: return plain(48, 48 * .8 / H)(x, y)
            ax, ay = (x - 50) // 4, (y - 60) // 4
            on = 0 <= ax < W and 0 <= ay < H and g[ay][ax] in "krd"
            return (40, 60, 90, 255) if on else (205, 220, 240, 255)
        png(sys.argv[2], 768, 512, at)
