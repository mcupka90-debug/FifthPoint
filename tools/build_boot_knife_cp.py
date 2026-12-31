#!/usr/bin/env python3
"""Derive red Boot Knife CP sprites from the approved violet variants."""
import colorsys
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]/"FifthPoint/textures/resource"
for p in sorted(root.glob("*_purple.tga")):
    im=Image.open(p).convert("RGBA")
    out=[]
    for r,g,b,a in im.getdata():
        h,s,v=colorsys.rgb_to_hsv(r/255,g/255,b/255)
        if .57<h<.9 and s>.10:
            r,g,b=(round(k*255) for k in colorsys.hsv_to_rgb(.015,s,v))
        out.append((r,g,b,a))
    im.putdata(out)
    im.save(p.with_name(p.name.replace("_purple","_red")))
