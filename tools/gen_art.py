"""Generates all pixel art for Little Farm into ../art. Run: python tools/gen_art.py"""
import os, random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")
os.makedirs(OUT, exist_ok=True)

def c(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)
def new(w=16, h=16): return Image.new("RGBA", (w, h), (0, 0, 0, 0))
def save(im, name): im.save(os.path.join(OUT, name + ".png"))
def px(im, pts, col):
    for x, y in pts:
        if 0 <= x < im.width and 0 <= y < im.height: im.putpixel((x, y), c(col))
def rect(im, x, y, w, h, col): ImageDraw.Draw(im).rectangle([x, y, x + w - 1, y + h - 1], fill=c(col))

# ---------- ground ----------
def grass(name, seed, flower=False):
    r = random.Random(seed); im = new(); rect(im, 0, 0, 16, 16, "5fae3f")
    for _ in range(14): px(im, [(r.randrange(16), r.randrange(16))], "54a037")
    for _ in range(10): px(im, [(r.randrange(16), r.randrange(16))], "78c24f")
    for _ in range(3):
        x, y = r.randrange(1, 15), r.randrange(1, 14); px(im, [(x, y), (x, y + 1)], "3f8a2c")
    if flower:
        px(im, [(5, 6), (4, 7), (6, 7), (5, 8)], "ffffff"); px(im, [(5, 7)], "ffd23f")
    save(im, name)
grass("grass0", 1); grass("grass1", 2); grass("grass2", 3, True)

def soil(name, base, dark, light):
    im = new(); rect(im, 0, 0, 16, 16, base)
    for y in range(16):
        if y % 4 == 2: rect(im, 0, y, 16, 1, dark)
        if y % 4 == 3: rect(im, 0, y, 16, 1, light)
    px(im, [(3, 0), (11, 5), (7, 9), (14, 12)], dark)
    # soft outline so tilled patches read against grass
    for i in range(16): px(im, [(i, 0)], dark if name == "tilled" else dark)
    save(im, name)
soil("tilled", "9a6a3a", "7a4e26", "b07c48")
soil("wet", "6a4424", "4e3019", "7c5430")

for f in (0, 1):
    r = random.Random(10); im = new(); rect(im, 0, 0, 16, 16, "3f7fd0")
    for _ in range(5):
        x, y = r.randrange(0, 12), r.randrange(0, 16)
        x = (x + f * 3) % 13
        px(im, [(x, y), (x + 1, y), (x + 2, y)], "7fb5f0")
    for _ in range(6): px(im, [(r.randrange(16), r.randrange(16))], "3570c0")
    save(im, f"water{f}")

# ---------- tree (16x24) ----------
im = new(16, 24); d = ImageDraw.Draw(im)
rect(im, 6, 15, 4, 8, "6b4423"); rect(im, 6, 15, 1, 8, "553519"); rect(im, 5, 22, 6, 1, "553519")
d.ellipse([1, 1, 14, 17], fill=c("2f7a2b")); d.ellipse([2, 1, 12, 13], fill=c("3f9a38"))
d.ellipse([4, 3, 9, 8], fill=c("5cb84a"))
px(im, [(11, 12), (12, 11), (3, 13)], "2f7a2b")
save(im, "tree")

# ---------- buildings (48x48) ----------
def outline(im, col="2b1d2e"):
    src = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if src.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < im.width and 0 <= ny < im.height and src.getpixel((nx, ny))[3] > 0:
                        im.putpixel((x, y), c(col)); break

im = new(48, 48)
rect(im, 3, 20, 42, 27, "f0dcb0")                      # wall
for x in range(3, 45, 6): rect(im, x, 20, 1, 27, "d9c391")
rect(im, 3, 44, 42, 3, "b89968")                       # foundation
for i in range(18):                                    # roof
    rect(im, 1 + (i // 2) * 0 + 0, 2 + i, 46, 1, "c0453a" if i % 4 < 3 else "9e342c")
d = ImageDraw.Draw(im); d.polygon([(0, 20), (47, 20), (40, 3), (8, 3)], fill=c("c0453a"))
for i in range(4): rect(im, 8 - i * 2 if False else 2, 6 + i * 4, 44, 1, "9e342c")
rect(im, 19, 30, 10, 17, "6b4423"); rect(im, 20, 31, 8, 15, "8a5a2e"); px(im, [(26, 39), (26, 40)], "ffd23f")
for wx in (7, 34):
    rect(im, wx, 27, 8, 8, "6b4423"); rect(im, wx + 1, 28, 6, 6, "8fd0f0"); rect(im, wx + 3, 28, 1, 6, "6b4423")
rect(im, 8, 0, 6, 8, "7a6a5a")  # chimney
outline(im); save(im, "house")

im = new(48, 48)
rect(im, 3, 20, 42, 27, "c99a5b")
for y in range(20, 47, 4): rect(im, 3, y, 42, 1, "a87b40")
for x in range(2, 46, 6):                              # awning
    rect(im, x, 14, 3, 10, "e8e0d0"); rect(im, x + 3, 14, 3, 10, "d0453a")
rect(im, 2, 12, 44, 3, "a8332a")
rect(im, 6, 2, 36, 10, "6b4423"); rect(im, 7, 3, 34, 8, "e8c27a")   # sign
for sx in (11, 20, 29): px(im, [(sx, 5), (sx + 1, 5), (sx, 8), (sx + 1, 8), (sx + 2, 6), (sx + 2, 7)], "6b4423")
rect(im, 18, 28, 12, 19, "3a2a1c"); rect(im, 5, 36, 10, 8, "8a5a2e"); rect(im, 33, 36, 10, 8, "8a5a2e")
px(im, [(8, 34), (9, 34), (37, 33), (38, 33)], "d0453a")
outline(im); save(im, "shop")

# ---------- shipping bin ----------
im = new(); rect(im, 1, 5, 14, 10, "a8743a")
for y in (7, 10, 13): rect(im, 1, y, 14, 1, "7a5226")
rect(im, 0, 3, 16, 3, "c99a5b"); rect(im, 3, 4, 10, 1, "3a2a1c")
rect(im, 1, 5, 1, 10, "7a5226"); rect(im, 14, 5, 1, 10, "7a5226")
outline(im); save(im, "bin")

# ---------- player ----------
PL = {"K": "2b1d2e", "Y": "e8c458", "k": "c09a30", "S": "f2c49b", "R": "d0453a",
      "B": "3a6fc4", "D": "6b4423", "H": "5a3a22", "E": "2b1d2e"}
BASE = [
"................",
".....KKKKKK.....",
"....KYYYYYYK....",
"...KYYYYYYYYK...",
"..KkkkkkkkkkkK..",
"...KSSSSSSSSK...",
"...KSESSSSESK...",
"....KSSSSSSK....",
"...KRRRRRRRRK...",
"..KSRBBBBBBRSK..",
"..KSRBBBBBBRSK..",
"...KRBBBBBBRK...",
"....KBBBBBBK....",
"....KBBKKBBK....",
"....KDDKKDDK....",
"................"]
def sprite(rows, name):
    im = new()
    for y, row in enumerate(rows):
        assert len(row) == 16, (name, y)
        for x, ch in enumerate(row):
            if ch != ".": im.putpixel((x, y), c(PL[ch]))
    save(im, name)
sprite(BASE, "p_down")
up = list(BASE); up[5] = "...KHHHHHHHHK..."; up[6] = "...KHHHHHHHHK..."; up[7] = "....KHHHHHHK...."
sprite(up, "p_up")
side = list(BASE); side[6] = "...KSSSSSSESK..."; side[7] = "....KSSSSSSK...."
side[9] = "..KSRRBBBBRSK..."[:16].ljust(16, "."); side[10] = side[9]
sprite(side, "p_side")

# ---------- crops ----------
G, G2, G3 = "3f9a38", "5cb84a", "2f7a2b"
def crop_turnip(stage):
    im = new()
    if stage == 0: px(im, [(6, 13), (9, 14), (8, 12), (7, 14)], "5a3a22")
    elif stage == 1:
        px(im, [(8, 14), (8, 13), (8, 12), (7, 11), (9, 11), (6, 10), (10, 10)], G2); px(im, [(8, 11)], G)
    elif stage == 2:
        px(im, [(8, y) for y in range(8, 15)], G)
        px(im, [(7, 9), (6, 8), (5, 8), (9, 9), (10, 8), (11, 8), (6, 11), (5, 10), (10, 11), (11, 10)], G2)
    else:
        d = ImageDraw.Draw(im); d.ellipse([4, 9, 11, 15], fill=c("f4eef7")); d.ellipse([4, 9, 11, 12], fill=c("b66cc9"))
        px(im, [(5, 13), (6, 14)], "dcd0e0")
        px(im, [(8, 8), (7, 7), (9, 7), (6, 5), (5, 4), (10, 5), (11, 4), (8, 5), (8, 4), (8, 3)], G)
        px(im, [(7, 6), (9, 6), (6, 6), (10, 6)], G2)
    save(im, f"turnip_{stage}")
def crop_carrot(stage):
    im = new()
    if stage == 0: px(im, [(6, 13), (9, 13), (7, 14), (10, 14)], "5a3a22")
    elif stage == 1: px(im, [(8, 14), (8, 13), (7, 12), (9, 12), (8, 11)], G2)
    elif stage == 2:
        px(im, [(8, y) for y in range(9, 15)], G); px(im, [(6, 9), (7, 10), (10, 9), (9, 10), (5, 8), (11, 8)], G2)
    else:
        px(im, [(7, 13), (8, 13), (9, 13), (7, 14), (8, 14), (9, 14), (8, 15), (7, 12), (8, 12), (9, 12)], "ee8a22")
        px(im, [(8, 11), (8, 10), (7, 9), (9, 9), (6, 7), (5, 6), (8, 8), (8, 6), (8, 5), (10, 7), (11, 6)], G)
        px(im, [(7, 8), (9, 8), (6, 8), (10, 8)], G2)
    save(im, f"carrot_{stage}")
for s in range(4): crop_turnip(s); crop_carrot(s)

# more crops: wheat, potato, tomato, corn, pumpkin (stage 0 = seeds, 1 = sprout, 2 = growing, 3 = ripe)
def sprout(im, stage):
    if stage == 0: px(im, [(6, 13), (9, 14), (8, 12), (7, 14)], "5a3a22")
    else: px(im, [(8, 14), (8, 13), (8, 12), (7, 11), (9, 11), (6, 10), (10, 10)], G2); px(im, [(8, 11)], G)

def crop_wheat(stage):
    im = new()
    if stage < 2: sprout(im, stage)
    elif stage == 2:
        for x in (5, 8, 11): px(im, [(x, y) for y in range(7, 15)], G)
        px(im, [(4, 9), (6, 10), (7, 9), (9, 10), (10, 9), (12, 10)], G2)
    else:
        for x, top in ((5, 4), (8, 2), (11, 5)):
            px(im, [(x, y) for y in range(top + 3, 15)], "c9a23c")
            px(im, [(x, top), (x, top + 1), (x, top + 2), (x - 1, top + 1), (x + 1, top + 2), (x - 1, top + 3), (x + 1, top + 4)], "f2cf5a")
        px(im, [(4, 12), (6, 11), (9, 12), (10, 11)], "a8832a")
    save(im, f"wheat_{stage}")

def crop_potato(stage):
    im = new()
    if stage < 2: sprout(im, stage)
    elif stage == 2:
        d = ImageDraw.Draw(im); d.ellipse([3, 6, 12, 14], fill=c(G)); d.ellipse([4, 6, 9, 10], fill=c(G2))
        px(im, [(8, 14), (7, 14)], "5a3a22")
    else:
        d = ImageDraw.Draw(im); d.ellipse([3, 5, 12, 13], fill=c(G)); d.ellipse([4, 5, 8, 9], fill=c(G2))
        d.ellipse([2, 12, 7, 15], fill=c("b88a52")); d.ellipse([8, 12, 13, 15], fill=c("a8783f"))
        px(im, [(4, 13), (10, 13)], "7a5226")
    save(im, f"potato_{stage}")

def crop_tomato(stage):
    im = new()
    if stage < 2: sprout(im, stage)
    elif stage == 2:
        px(im, [(8, y) for y in range(6, 15)], G); px(im, [(6, 8), (7, 9), (10, 7), (9, 8), (5, 7), (11, 6), (6, 11), (10, 11)], G2)
        px(im, [(7, 10), (9, 12)], "e8d84a")
    else:
        px(im, [(8, y) for y in range(4, 15)], G)
        px(im, [(6, 6), (7, 7), (10, 5), (9, 6), (5, 5), (11, 4), (6, 10), (10, 9), (5, 9), (11, 8)], G2)
        for x, y in ((6, 8), (10, 7), (7, 12), (10, 11), (5, 11)):
            px(im, [(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)], "d83a2e"); px(im, [(x, y)], "f27a6a")
    save(im, f"tomato_{stage}")

def crop_corn(stage):
    im = new()
    if stage < 2: sprout(im, stage)
    elif stage == 2:
        px(im, [(8, y) for y in range(4, 15)], G)
        px(im, [(7, 6), (6, 5), (5, 4), (9, 8), (10, 7), (11, 6), (7, 10), (6, 9), (5, 8), (9, 12), (10, 11)], G2)
    else:
        px(im, [(8, y) for y in range(1, 15)], G3)
        px(im, [(7, 3), (6, 2), (5, 1), (9, 5), (10, 4), (11, 3), (7, 11), (6, 10), (5, 9), (9, 13), (10, 12), (11, 11)], G2)
        for y in (6, 7, 8, 9): px(im, [(9, y), (10, y)], "f2cf3a")
        px(im, [(10, 6), (9, 8)], "ffe680"); px(im, [(9, 5), (10, 5)], G)
        for y in (8, 9, 10): px(im, [(6, y), (7, y)], "f2cf3a")
        px(im, [(6, 8), (7, 10)], "ffe680"); px(im, [(6, 7), (7, 7)], G)
    save(im, f"corn_{stage}")

def crop_pumpkin(stage):
    im = new()
    if stage < 2: sprout(im, stage)
    elif stage == 2:
        px(im, [(4, 12), (5, 11), (6, 11), (7, 12), (8, 13), (9, 12), (10, 11), (11, 11), (12, 12)], G)
        px(im, [(5, 10), (6, 9), (5, 9), (10, 10), (11, 9), (10, 9)], G2)
        d = ImageDraw.Draw(im); d.ellipse([6, 12, 9, 14], fill=c("8fb838"))
    else:
        d = ImageDraw.Draw(im); d.ellipse([2, 6, 13, 15], fill=c("e8801a")); d.ellipse([5, 6, 10, 15], fill=c("f59a30"))
        px(im, [(5, 8), (5, 9), (5, 12), (5, 13), (10, 8), (10, 12), (10, 13), (10, 9)], "b85e10")
        px(im, [(7, 6), (8, 6), (7, 5), (8, 4)], "5a7a2a"); px(im, [(9, 5), (10, 4), (10, 5)], G)
    save(im, f"pumpkin_{stage}")
for s in range(4): crop_wheat(s); crop_potato(s); crop_tomato(s); crop_corn(s); crop_pumpkin(s)

# ---------- wild plants: 3 stages each (0 seedling, 1 leafy, 2 flowering = ready to forage) ----------
# darker greens so wild foliage reads against the grass
_SAVED = (G, G2, G3)
G, G2, G3 = "2a6e27", "38832f", "1f561e"
def flower(im, cx, cy, petal, center="ffd23f"):
    px(im, [(cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)], petal); px(im, [(cx, cy)], center)
def stem(im, x, y0, y1, col=G): px(im, [(x, y) for y in range(y0, y1 + 1)], col)

def wild_stage0(im):
    px(im, [(8, 14), (8, 13), (7, 12), (9, 12)], G2); px(im, [(7, 14), (9, 14)], "4a9a35")

def wild_turnip(stage):
    im = new()
    if stage == 0: wild_stage0(im)
    else:
        for x0, y0, x1, y1 in ((3, 13, 7, 10), (12, 13, 9, 10), (5, 14, 8, 12), (11, 14, 8, 12)):
            px(im, [(x0 + (x1 - x0) * i // 3, y0 + (y1 - y0) * i // 3) for i in range(4)], G2)
        px(im, [(8, 13), (8, 12), (7, 13), (9, 13)], G)
        if stage == 2:
            stem(im, 8, 5, 12)
            for x, y in ((8, 3), (5, 5), (11, 5), (6, 8), (10, 8)): flower(im, x, y, "e8d8f4", "b66cc9")
    save(im, f"wild_turnip_{stage}")

def wild_carrot(stage):
    im = new()
    if stage == 0: wild_stage0(im)
    else:
        for x in (6, 8, 10):
            stem(im, x, 11 if stage == 1 else 9, 14, G)
            px(im, [(x - 1, 11), (x + 1, 11), (x - 1, 13), (x + 1, 13)], G2)
        if stage == 2:
            stem(im, 8, 4, 9, G)
            for x, y in ((6, 3), (7, 2), (8, 2), (9, 2), (10, 3), (7, 4), (9, 4), (8, 3), (5, 4), (11, 4)): px(im, [(x, y)], "f4f4ee")
            px(im, [(8, 3)], "d86aa0")
    save(im, f"wild_carrot_{stage}")

def wild_wheat(stage):
    im = new()
    if stage == 0: wild_stage0(im)
    else:
        for x, top in ((4, 8), (6, 6), (8, 7), (10, 6), (12, 8)):
            stem(im, x, top if stage == 1 else top - 2, 14, G if stage == 1 else "8aa83a")
        if stage == 2:
            for x, top in ((4, 6), (6, 4), (8, 5), (10, 4), (12, 6)):
                px(im, [(x, top), (x, top + 1), (x - 1, top + 1), (x + 1, top + 2)], "c8b848"); px(im, [(x, top - 1)], "a89a8a")
    save(im, f"wild_wheat_{stage}")

def wild_potato(stage):
    im = new()
    if stage == 0: wild_stage0(im)
    else:
        d = ImageDraw.Draw(im); d.ellipse([3, 8, 12, 15], fill=c(G)); d.ellipse([4, 8, 9, 12], fill=c(G2))
        px(im, [(5, 10), (7, 11), (10, 10), (9, 13), (6, 13)], G3)
        if stage == 2:
            for x, y in ((5, 8), (10, 8), (8, 6), (7, 11), (11, 12)): flower(im, x, y, "f4eef7", "ffd23f")
    save(im, f"wild_potato_{stage}")

def wild_tomato(stage):
    im = new()
    if stage == 0: wild_stage0(im)
    else:
        stem(im, 8, 8 if stage == 1 else 5, 14)
        for x, y in ((6, 9), (10, 8), (5, 12), (11, 11)): px(im, [(x, y), (x + (1 if x < 8 else -1), y)], G2)
        px(im, [(7, 10), (9, 12)], G3)
        if stage == 2:
            for x, y in ((6, 5), (10, 6), (7, 8)): flower(im, x, y, "f2e24a", "d9a920")
            px(im, [(9, 10), (10, 10), (5, 12)], "d84a3a")
    save(im, f"wild_tomato_{stage}")

def wild_corn(stage):
    im = new()
    if stage == 0: wild_stage0(im)
    else:
        top = 8 if stage == 1 else 3
        stem(im, 8, top, 14, G3)
        for y in range(top + 2, 14, 3):
            px(im, [(7, y), (6, y - 1), (5, y - 1), (9, y + 1), (10, y), (11, y)], G2)
        if stage == 2:
            px(im, [(8, 1), (8, 2), (7, 2), (9, 2), (6, 3), (10, 3), (7, 1), (9, 1)], "d8c07a")
            px(im, [(9, 7), (9, 8), (10, 8)], "e8d86a")
    save(im, f"wild_corn_{stage}")

def wild_pumpkin(stage):
    im = new()
    if stage == 0: wild_stage0(im)
    else:
        px(im, [(3, 14), (4, 13), (5, 13), (6, 14), (7, 14), (8, 13), (9, 13), (10, 14), (11, 14), (12, 13)], G)
        d = ImageDraw.Draw(im)
        d.ellipse([3, 9, 7, 13], fill=c(G2)); d.ellipse([9, 8, 13, 12], fill=c(G2))
        px(im, [(5, 11), (11, 10)], G3)
        if stage == 2:
            d.polygon([(6, 3), (10, 3), (9, 8), (7, 8)], fill=c("f2b020")); px(im, [(8, 4), (8, 5), (8, 6)], "e8801a")
            stem(im, 8, 8, 12, G); px(im, [(4, 13), (3, 13)], "8fb838")
    save(im, f"wild_pumpkin_{stage}")

for _s in range(3):
    wild_turnip(_s); wild_carrot(_s); wild_wheat(_s); wild_potato(_s); wild_tomato(_s); wild_corn(_s); wild_pumpkin(_s)

G, G2, G3 = _SAVED

# ---------- icons ----------
im = new()
for i in range(10): px(im, [(3 + i, 13 - i), (4 + i, 13 - i)], "8a5a2e")
rect(im, 9, 2, 5, 3, "9aa4b0"); rect(im, 10, 5, 3, 1, "6c7684"); px(im, [(13, 4), (14, 4)], "c8d0d8")
outline(im); save(im, "icon_hoe")

im = new(); rect(im, 3, 6, 8, 8, "5c8fd6"); rect(im, 3, 6, 8, 2, "8fb8f0"); rect(im, 3, 13, 8, 1, "3a6aa8")
px(im, [(11, 8), (12, 7), (13, 6), (14, 5), (12, 8), (13, 7)], "5c8fd6"); px(im, [(14, 4), (15, 4)], "8fb8f0")
px(im, [(2, 7), (1, 8), (1, 9), (1, 10), (2, 11)], "3a6aa8"); rect(im, 5, 4, 4, 2, "3a6aa8")
outline(im); save(im, "icon_can")

def packet(name, col, mark):
    im = new(); rect(im, 3, 2, 10, 13, "e8d8b0"); rect(im, 3, 2, 10, 3, col)
    rect(im, 4, 7, 8, 6, "f5ecd0"); px(im, mark, col); outline(im); save(im, name)
packet("icon_turnip_seed", "b66cc9", [(7, 9), (8, 9), (7, 10), (8, 10), (7, 8), (8, 11)])
packet("icon_carrot_seed", "ee8a22", [(7, 8), (8, 8), (7, 9), (8, 9), (7, 10), (8, 10), (8, 11)])

packet("icon_wheat_seed", "d9b441", [(7, 8), (8, 8), (7, 9), (8, 10), (7, 11), (8, 11)])
packet("icon_potato_seed", "a8783f", [(6, 9), (7, 8), (8, 8), (9, 9), (9, 10), (8, 11), (7, 11), (6, 10)])
packet("icon_tomato_seed", "d83a2e", [(6, 9), (7, 8), (8, 8), (9, 9), (9, 10), (8, 11), (7, 11), (6, 10)])
packet("icon_corn_seed", "e8c42a", [(7, 8), (8, 8), (7, 9), (8, 9), (7, 10), (8, 10), (7, 11), (8, 11)])
packet("icon_pumpkin_seed", "e8801a", [(6, 9), (7, 8), (8, 8), (9, 9), (9, 10), (8, 11), (7, 11), (6, 10)])

# harvest icons
im = new()
for x, top in ((4, 3), (8, 1), (12, 3)):
    px(im, [(x, y) for y in range(top + 3, 14)], "c9a23c")
    px(im, [(x, top), (x, top + 1), (x, top + 2), (x - 1, top + 1), (x + 1, top + 2), (x - 1, top + 3), (x + 1, top + 4)], "f2cf5a")
rect(im, 3, 12, 11, 2, "8a5a2e"); outline(im); save(im, "icon_wheat")
im = new(); d = ImageDraw.Draw(im); d.ellipse([2, 5, 13, 14], fill=c("b88a52")); d.ellipse([3, 5, 9, 9], fill=c("cda06a"))
px(im, [(5, 10), (9, 8), (10, 11), (6, 12)], "7a5226"); outline(im); save(im, "icon_potato")
im = new(); d = ImageDraw.Draw(im); d.ellipse([2, 5, 13, 15], fill=c("d83a2e")); d.ellipse([4, 6, 7, 9], fill=c("f27a6a"))
px(im, [(7, 4), (8, 4), (9, 4), (6, 5), (10, 5), (8, 3), (8, 5)], G); outline(im); save(im, "icon_tomato")
im = new(); d = ImageDraw.Draw(im); d.ellipse([5, 1, 11, 14], fill=c("f2cf3a"))
for y in (3, 6, 9, 12): px(im, [(6, y), (8, y), (10, y)], "d9a920")
px(im, [(6, 4), (7, 5)], "ffe680")
d.polygon([(2, 14), (4, 6), (7, 11)], fill=c(G)); d.polygon([(14, 14), (12, 6), (9, 11)], fill=c(G2))
outline(im); save(im, "icon_corn")
im = new(); d = ImageDraw.Draw(im); d.ellipse([1, 5, 14, 15], fill=c("e8801a")); d.ellipse([5, 5, 10, 15], fill=c("f59a30"))
px(im, [(4, 8), (4, 12), (11, 8), (11, 12)], "b85e10"); px(im, [(7, 4), (8, 4), (8, 3), (8, 2)], "5a7a2a")
outline(im); save(im, "icon_pumpkin")

im = new(); d = ImageDraw.Draw(im); d.ellipse([3, 6, 12, 14], fill=c("f4eef7")); d.ellipse([3, 6, 12, 10], fill=c("b66cc9"))
px(im, [(8, 5), (7, 4), (9, 4), (6, 2), (10, 2), (8, 2)], G); outline(im); save(im, "icon_turnip")
im = new(); d = ImageDraw.Draw(im)
d.polygon([(4, 6), (11, 6), (8, 15)], fill=c("ee8a22")); px(im, [(6, 8), (8, 11)], "c46a10")
px(im, [(6, 5), (8, 5), (10, 5), (5, 3), (8, 3), (11, 3), (8, 4), (6, 4), (10, 4)], G); outline(im); save(im, "icon_carrot")

# axe: wooden handle with a steel head
im = new()
for i in range(10): px(im, [(3 + i, 13 - i), (4 + i, 13 - i)], "8a5a2e")
for y, x1 in ((1, 11), (2, 12), (3, 13), (4, 14), (5, 14), (6, 13), (7, 12)):
    rect(im, 8, y, x1 - 7, 1, "9aa4b0")
rect(im, 8, 7, 5, 1, "6c7684"); px(im, [(13, 3), (14, 4), (14, 5), (13, 6)], "c8d0d8")
outline(im); save(im, "icon_axe")

# wood: two stacked logs
im = new()
rect(im, 2, 9, 12, 4, "8a5a2e"); rect(im, 2, 9, 12, 1, "a8743c"); rect(im, 2, 12, 12, 1, "6a4220")
rect(im, 4, 5, 9, 4, "9a6a3a"); rect(im, 4, 5, 9, 1, "b8844c"); rect(im, 4, 8, 9, 1, "6a4220")
px(im, [(13, 10), (13, 11), (12, 10), (3, 6), (3, 7), (4, 6)], "d9b27a")
outline(im); save(im, "icon_wood")

# two-frame water strip used by the animated water tile in tilesets/ground.tres
strip = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
for i in (0, 1): strip.paste(Image.open(os.path.join(OUT, f"water{i}.png")), (16 * i, 0))
strip.save(os.path.join(OUT, "water.png"))

# ---------- tree growth stages + acorn ----------
im = new(); d = ImageDraw.Draw(im)  # sprout, 16x16, sits on the bottom of the tile
rect(im, 7, 10, 2, 5, "553519")
d.ellipse([3, 7, 8, 11], fill=c("2f7a2b")); d.ellipse([8, 5, 13, 9], fill=c("3f9a38"))
px(im, [(4, 8), (9, 6)], "5cb84a")
save(im, "tree_sprout")

im = new(); d = ImageDraw.Draw(im)  # young tree, 16x16
rect(im, 7, 9, 2, 6, "6b4423"); rect(im, 7, 9, 1, 6, "553519")
d.ellipse([3, 1, 12, 10], fill=c("2f7a2b")); d.ellipse([4, 1, 11, 8], fill=c("3f9a38"))
d.ellipse([5, 2, 8, 5], fill=c("5cb84a"))
save(im, "tree_young")

im = new(); d = ImageDraw.Draw(im)  # acorn icon
d.ellipse([4, 6, 11, 14], fill=c("b07a3a")); px(im, [(5, 9), (5, 10), (6, 11)], "d9a45a"); px(im, [(8, 14), (8, 13)], "8a5a2e")
rect(im, 4, 4, 8, 3, "6b4423"); rect(im, 5, 3, 6, 1, "6b4423"); px(im, [(6, 4), (7, 4)], "8a5a2e"); px(im, [(8, 2), (8, 1)], "553519")
outline(im); save(im, "icon_acorn")

# ---------- workshop (48x48) + placeable water source (16x16) ----------
im = new(48, 48); d = ImageDraw.Draw(im)
rect(im, 3, 18, 42, 29, "b98a52")                       # plank walls
for x in range(3, 45, 5): rect(im, x, 18, 1, 29, "8a5a2e")
rect(im, 3, 44, 42, 3, "6a4a28")                         # foundation
d.polygon([(0, 20), (24, 3), (47, 20)], fill=c("5b6678"))  # slate roof
d.polygon([(4, 20), (24, 7), (43, 20)], fill=c("6f7b90"))
for y in (11, 15): rect(im, 24 - (y - 3) * 23 // 17 + 2, y, ((y - 3) * 23 // 17) * 2 - 3, 1, "4a5466")
rect(im, 34, 1, 5, 9, "7a4e26"); rect(im, 34, 1, 5, 2, "553519")   # chimney
rect(im, 16, 28, 16, 19, "2b1d2e"); rect(im, 17, 29, 14, 18, "3d2a40")  # open door
rect(im, 20, 40, 8, 3, "6c7684"); rect(im, 22, 38, 4, 2, "9aa4b0"); rect(im, 21, 43, 6, 2, "4a5466")  # anvil
rect(im, 6, 26, 7, 7, "8fb8f0"); rect(im, 6, 26, 7, 1, "6a4a28"); rect(im, 6, 32, 7, 1, "6a4a28")      # window
rect(im, 9, 26, 1, 7, "6a4a28")
rect(im, 36, 26, 7, 7, "8fb8f0"); rect(im, 36, 26, 7, 1, "6a4a28"); rect(im, 36, 32, 7, 1, "6a4a28")
rect(im, 39, 26, 1, 7, "6a4a28")
px(im, [(24, 17), (24, 16), (23, 17), (25, 17)], "ffd23f")  # little lantern under the gable
save(im, "workshop")

im = new(); d = ImageDraw.Draw(im)  # water source: stone basin with a wooden spout
d.ellipse([1, 7, 14, 15], fill=c("6c7684")); d.ellipse([2, 7, 13, 13], fill=c("9aa4b0"))
d.ellipse([3, 8, 12, 12], fill=c("3f7fd0")); px(im, [(5, 9), (6, 9), (9, 10), (10, 10)], "7fb5f0")
rect(im, 7, 1, 2, 7, "8a5a2e"); rect(im, 7, 1, 5, 2, "6b4423"); px(im, [(11, 3), (11, 4)], "5c8fd6")
outline(im); save(im, "water_source")
print("art written to", os.path.abspath(OUT))

# ---------- boulder (16x16 world sprite), rock + pickaxe icons ----------
im = new(); d = ImageDraw.Draw(im)
d.ellipse([1, 4, 14, 15], fill=c("8a9099")); d.ellipse([2, 3, 11, 11], fill=c("a8aeb7"))
d.ellipse([4, 4, 8, 7], fill=c("c8ced6"))
px(im, [(10, 12), (11, 11), (12, 10), (12, 11), (9, 13)], "6c7280"); px(im, [(5, 10), (6, 11), (7, 12)], "767c88")
outline(im); save(im, "boulder")

im = new(); d = ImageDraw.Draw(im)
d.ellipse([3, 6, 13, 14], fill=c("8a9099")); d.ellipse([4, 6, 10, 11], fill=c("a8aeb7")); px(im, [(5, 7), (6, 7)], "d6dce4")
px(im, [(10, 12), (11, 11), (9, 13)], "6c7280")
outline(im); save(im, "icon_rock")

# pickaxe: wooden handle with a curved steel head
im = new()
for i in range(11): px(im, [(2 + i, 14 - i), (3 + i, 14 - i)], "8a5a2e")
for x, y in ((5, 2), (6, 2), (7, 2), (8, 2), (9, 2), (10, 3), (11, 3), (12, 4), (13, 5), (13, 6), (4, 3), (3, 4), (3, 5)):
    px(im, [(x, y)], "9aa4b0")
for x, y in ((6, 3), (7, 3), (8, 3), (9, 3), (11, 4), (12, 5)): px(im, [(x, y)], "6c7684")
px(im, [(7, 1), (8, 1)], "c8d0d8")
outline(im); save(im, "icon_pickaxe")

# ---------- task board (32x32): two posts, a cork board and pinned notes ----------
im = new(32, 32)
rect(im, 3, 14, 3, 17, "6b4423"); rect(im, 26, 14, 3, 17, "6b4423")
rect(im, 1, 2, 30, 20, "8a5a2e"); rect(im, 3, 4, 26, 16, "c99a5b")
for x, y, col in ((5, 6, "f4eed8"), (14, 5, "f4eed8"), (22, 7, "e8d890"), (7, 13, "e8d890"), (17, 12, "f4eed8")):
    rect(im, x, y, 7, 6, col); px(im, [(x + 3, y)], "d0453a")
    for ly in (2, 4): rect(im, x + 1, y + ly, 5, 1, "8a8a80")
outline(im); save(im, "board")
