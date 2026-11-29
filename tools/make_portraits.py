# Regenerate briefing portraits: python tools/make_portraits.py assets/portraits  (needs Pillow)
# Stylised busts (no faces) so they read as silhouettes on the campaign briefing cards.
import sys
from PIL import Image, ImageDraw, ImageFilter
out = sys.argv[1]
W, H, SS = 220, 300, 4

def bust(main, dark, light, hat):
    w, h = W*SS, H*SS
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = w/2
    # rim glow behind the figure
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([cx-w*0.42, h*0.10, cx+w*0.42, h*0.95], fill=main[:3]+(90,))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(w*0.06)))
    d = ImageDraw.Draw(img)
    # shoulders / torso
    d.rounded_rectangle([cx-w*0.40, h*0.66, cx+w*0.40, h*1.05], radius=w*0.16, fill=dark)
    d.polygon([(cx-w*0.10, h*0.66), (cx+w*0.10, h*0.66), (cx, h*0.80)], fill=light)  # collar V
    # neck + head
    d.rectangle([cx-w*0.07, h*0.52, cx+w*0.07, h*0.68], fill=dark)
    hr = w*0.17
    hy = h*0.43
    d.ellipse([cx-hr, hy-hr*1.15, cx+hr, hy+hr*1.15], fill=dark)
    if hat == "beret":
        # beret: band hugging the skull, crown slouched to one side
        d.chord([cx-hr*1.02, hy-hr*1.25, cx+hr*1.02, hy+hr*0.25], 180, 360, fill=main)
        d.ellipse([cx-hr*1.45, hy-hr*1.40, cx+hr*0.70, hy-hr*0.45], fill=main)
        d.rectangle([cx-hr*1.02, hy-hr*0.55, cx+hr*1.02, hy-hr*0.40], fill=light)   # leather band
        d.ellipse([cx+hr*0.35, hy-hr*0.95, cx+hr*0.70, hy-hr*0.60], fill=light)     # badge
        # chest insignia
        d.polygon([(cx-w*0.26, h*0.78), (cx-w*0.18, h*0.74), (cx-w*0.10, h*0.78), (cx-w*0.18, h*0.86)], fill=main)
    else:
        # headset band + earcups + mic boom
        d.arc([cx-hr*1.15, hy-hr*1.45, cx+hr*1.15, hy+hr*0.6], 200, 340, fill=main, width=int(w*0.035))
        d.rounded_rectangle([cx-hr*1.30, hy-hr*0.35, cx-hr*0.85, hy+hr*0.45], radius=w*0.02, fill=main)
        d.rounded_rectangle([cx+hr*0.85, hy-hr*0.35, cx+hr*1.30, hy+hr*0.45], radius=w*0.02, fill=main)
        d.line([(cx-hr*1.05, hy+hr*0.35), (cx-hr*0.25, hy+hr*0.95)], fill=main, width=int(w*0.022))
        d.ellipse([cx-hr*0.38, hy+hr*0.82, cx-hr*0.12, hy+hr*1.08], fill=light)
        # radio waves
        for i, rr in enumerate((0.22, 0.30, 0.38)):
            box = [cx+w*0.18, h*0.70, cx+w*0.18+w*rr, h*0.70+w*rr]
            d.arc(box, 290, 350, fill=main[:3]+(255-i*60,), width=int(w*0.018))
    return img.resize((W, H), Image.LANCZOS)

bust((230, 172, 56, 255), (38, 30, 18, 255), (255, 214, 120, 255), "beret").save(f"{out}/commander.png")
bust((82, 184, 242, 255), (16, 30, 44, 255), (170, 225, 255, 255), "headset").save(f"{out}/hq.png")
