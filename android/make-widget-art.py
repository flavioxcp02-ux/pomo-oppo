#!/usr/bin/env python3
"""Draws the home-screen widget's art (res/drawable*/widget_<animal>_<mood>.xml) from the app's own scenes.

Run after changing the art or the light/dark palettes: python3 android/make-widget-art.py
Light mode uses OPPO; dark mode (drawable-night) uses COAL, the same as AUTO in the app.
"""
import json, os, sys

LIGHT, DARK = "oppo", "coal"
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(root, "windows/app/data.js")).read()
D = json.loads(src[src.index("=") + 1:].strip().rstrip(";"))
codes = {".": 0, "p": 1, "m": 2, "k": 3, "s": 4, "h": 5, "j": 6, "n": 7}
keys = ["", "p", "m", "k", "s", "h", "j", "n"]


def decode(rle, n):
    out, i = [], 0
    while i < len(rle):
        c = codes[rle[i]]; i += 1; num = ""
        while i < len(rle) and rle[i].isdigit():
            num += rle[i]; i += 1
        out += [c] * (int(num) if num else 1)
    return out[:n]


pal = {p["id"]: p for p in D["palettes"]}
res = os.path.join(root, "android/app/src/main/res")
os.makedirs(f"{res}/drawable-night", exist_ok=True)
n = 0
for animal in [p["id"] for p in D["pals"]]:  # every pal, Android-only ones included
    for mood in ["idle", "focus", "rest"]:
        for night in (False, True):
            sc = D["scenes"][f"{animal}-{mood}" + ("-dark" if night else "")]
            w, h = sc["w"], sc["h"]
            px = decode(sc["frames"][0], w * h)
            colors = pal[DARK if night else LIGHT]
            paths = {}
            for y in range(h):
                x = 0
                while x < w:
                    c = px[y * w + x]
                    if c in (0, 1):  # empty and paper stay transparent (the widget's background shows)
                        x += 1; continue
                    r = 1
                    while x + r < w and px[y * w + x + r] == c:
                        r += 1
                    paths.setdefault(c, []).append(f"M{x},{y}h{r}v1h-{r}z"); x += r
            body = "\n".join(f'    <path android:fillColor="#FF{colors[keys[c]][1:].upper()}" android:pathData="{"".join(d)}"/>'
                             for c, d in paths.items())
            name = f"widget_{animal}_{mood}.xml"
            with open(f"{res}/{'drawable-night' if night else 'drawable'}/{name}", "w") as f:
                f.write(f'''<?xml version="1.0" encoding="utf-8"?>
<!-- {animal} ({mood}) for the home-screen widget, generated from the app's own art by android/make-widget-art.py. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="192dp" android:height="96dp"
    android:viewportWidth="{w}" android:viewportHeight="{h}">
{body}
</vector>
''')
            n += 1
print(n, "drawables; dark:", DARK, pal[DARK]["p"], pal[DARK]["m"], pal[DARK]["k"], file=sys.stderr)
