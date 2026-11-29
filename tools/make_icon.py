# Regenerate app icons: python tools/make_icon.py assets/icons  (needs Pillow)
# Writes icon_main.png (192, legacy/desktop), icon_foreground.png + icon_background.png (432, Android adaptive)
import math, sys
from PIL import Image, ImageDraw, ImageFilter
out = sys.argv[1]
SS = 4  # supersample

def bg_layer(size):
    s = size*SS
    img = Image.new("RGBA", (s, s))
    d = ImageDraw.Draw(img)
    for y in range(s):  # vertical gradient: deep olive -> near black
        t = y / s
        c = (int(34-22*t), int(58-40*t), int(30-20*t), 255)
        d.line([(0, y), (s, y)], fill=c)
    return img

def fg_layer(size, scale):
    """Globe + target. `scale` = fraction of canvas the globe diameter uses."""
    s = size*SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = cy = s/2
    r = s*scale/2
    green = (110, 255, 140, 255)
    w = max(2, int(s*0.018))
    # glow disc
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([cx-r, cy-r, cx+r, cy+r], fill=(40, 160, 70, 120))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(s*0.03)))
    d = ImageDraw.Draw(img)
    d.ellipse([cx-r, cy-r, cx+r, cy+r], fill=(14, 40, 22, 255), outline=green, width=w)
    # meridians
    for k in (0.33, 0.70):
        rx = r*k
        d.ellipse([cx-rx, cy-r, cx+rx, cy+r], outline=green, width=max(2, w*2//3))
    d.line([(cx, cy-r), (cx, cy+r)], fill=green, width=max(2, w*2//3))
    # parallels
    for lat in (-0.5, 0.0, 0.5):
        y = cy + r*lat
        half = math.sqrt(max(0, r*r - (r*lat)**2))
        d.line([(cx-half, y), (cx+half, y)], fill=green, width=max(2, w*2//3))
    # red target on the globe (upper-right "city")
    tx, ty = cx + r*0.30, cy - r*0.22
    tr = r*0.34
    red = (255, 70, 50, 255)
    tw = int(s*0.028)
    d.ellipse([tx-tr, ty-tr, tx+tr, ty+tr], outline=(0, 0, 0, 200), width=tw+int(s*0.012))
    d.ellipse([tx-tr, ty-tr, tx+tr, ty+tr], outline=red, width=tw)
    gap, ext = tr*0.45, tr*1.45
    for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
        a = (tx+dx*gap, ty+dy*gap); b = (tx+dx*ext, ty+dy*ext)
        d.line([a, b], fill=(0, 0, 0, 200), width=tw+int(s*0.012))
        d.line([a, b], fill=red, width=tw)
    dot = tr*0.18
    d.ellipse([tx-dot, ty-dot, tx+dot, ty+dot], fill=red)
    return img

def save(img, size, name):
    img.resize((size, size), Image.LANCZOS).save(f"{out}/{name}")

# Adaptive: 432 canvas, safe zone is the centre 66% -> globe ~60%
save(fg_layer(432, 0.60), 432, "icon_foreground.png")
save(bg_layer(432), 432, "icon_background.png")
# Legacy / main icon: background + larger globe, rounded square
main = Image.alpha_composite(bg_layer(192), fg_layer(192, 0.80))
mask = Image.new("L", main.size, 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, main.size[0]-1, main.size[1]-1], radius=main.size[0]*0.18, fill=255)
main.putalpha(mask)
save(main, 192, "icon_main.png")
save(main, 512, "icon_preview_512.png")
