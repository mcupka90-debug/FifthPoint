#!/usr/bin/env python3
"""LEGACY authoring reference (pre-0.11.7). Do not run against the current release;
use build_proc_signatures.py for the six new signature atlases.

Private QA catalog from the actual original addon sprites, not concept mockups.
Pass a personal screenshot only if desired; the exported catalog uses a small
terrain-only crop and is not included in the redistributable player archive.
"""
from pathlib import Path
import argparse, math
from PIL import Image,ImageDraw,ImageFont
from reportlab.pdfgen import canvas
from reportlab.lib.utils import ImageReader
ROOT=Path(__file__).resolve().parents[1]
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
BOLD='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
SERIF='/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
W,H=1440,960
IN=ROOT/'FifthPoint/textures/identity'
GLYPHS=[
 ('Attacks & finishers','sinister_strike backstab shank ghostly ambush garrote hemorrhage mutilate eviscerate rupture deathmark expose_armor'.split()),
 ('Control & utility','blind gouge sap cheap_shot kidney_shot kick distract feint evasion sprint vanish stealth'.split()),
 ('Cooldowns & procs','prep premeditation cold snd flurry rush riposte remorseless poised venom boot_knife crusader'.split())]
SIGNATURES=[
 ('Reactive & weapon effects','riposte ghostly remorseless snd flurry rush'.split()),
 ('Cooldowns & combat effects','cold premeditation deathmark evasion vanish stealth'.split()),
 ('Proc & movement effects','poised venom boot_knife crusader sprint'.split())]
NAMES={'ghostly':'Ghostly Strike','deathmark':'Death Mark','prep':'Preparation','cold':'Cold Blood','snd':'Slice and Dice','flurry':'Blade Flurry','rush':'Adrenaline Rush','remorseless':'Remorseless Attacks'}
def title(k):return NAMES.get(k,k.replace('_',' ').title())
def font(n,b=False,s=False):return ImageFont.truetype(SERIF if s else BOLD if b else FONT,n)
def drawtext(d,xy,t,n=19,c='#ddd2bf',b=False,s=False,anchor=None):
    d.text(xy,t,fill=c,font=font(n,b,s),anchor=anchor)
def texture(k):
    return Image.open(IN/(k+'.tga')).convert('RGBA')
def paste(im,sprite,box,fit=True):
    x,y,w,h=box
    spr=sprite.copy()
    if fit: spr.thumbnail((w,h),Image.Resampling.LANCZOS)
    else: spr=spr.resize((w,h),Image.Resampling.LANCZOS)
    im.paste(spr,(x+(w-spr.width)//2,y+(h-spr.height)//2),spr)
def page(section,sub,pg):
    im=Image.new('RGB',(W,H),'#181b20');d=ImageDraw.Draw(im)
    d.rectangle((0,0,W,92),fill='#212329')
    d.rectangle((0,89,W,91),fill='#b88b4a')
    drawtext(d,(46,21),'FIFTH POINT',30,'#efcb8d',s=True)
    drawtext(d,(46,54),section.upper(),18,'#dcd5c7',b=True)
    drawtext(d,(W-46,45),sub,24,'#e5e0d7',anchor='rm')
    d.line((46,H-45,W-46,H-45),fill='#3c4246',width=1)
    drawtext(d,(46,H-28),'Actual addon base sprites • local glow omitted to demonstrate baseline contrast',16,'#a5a8aa')
    drawtext(d,(W-46,H-28),f'0.10.3 BETA  /  {pg:02}',16,'#a5a8aa',anchor='rs')
    return im,d
def tile(bg,w,h):
    return bg.resize((w,h),Image.Resampling.LANCZOS)
def glyph_page(section,keys,pg,light):
    im,d=page('Ability glyphs',section,pg)
    cw,ch=327,253; x0,y0=46,110;gap=10
    for i,k in enumerate(keys):
        x=x0+(i%4)*(cw+gap);y=y0+(i//4)*(ch+gap)
        d.rounded_rectangle((x,y,x+cw,y+ch),radius=8,fill='#25282d',outline='#3a3f45',width=1)
        drawtext(d,(x+13,y+12),title(k),21,'#f3d9ac',b=True)
        s=texture('glyph_'+k)
        d.rectangle((x+12,y+46,x+154,y+235),fill='#11151a')
        im.paste(tile(light,148,189),(x+166,y+46))
        paste(im,s,(x+18,y+52,130,130))
        paste(im,s,(x+174,y+52,132,130))
        paste(im,s,(x+59,y+183,48,48),fit=False)
        paste(im,s,(x+216,y+183,48,48),fit=False)
    return im
def sig_page(section,keys,pg,light):
    im,d=page('Signature auras',section,pg)
    cw,ch=440,385;x0,y0=48,110;gap=13
    for i,k in enumerate(keys):
        x=x0+(i%3)*(cw+gap);y=y0+(i//3)*(ch+gap)
        d.rounded_rectangle((x,y,x+cw,y+ch),radius=8,fill='#25282d',outline='#3a3f45')
        drawtext(d,(x+14,y+13),title(k),22,'#f3d9ac',b=True)
        s=texture('signature_'+k+'_side');t=texture('signature_'+k+'_top')
        d.rectangle((x+13,y+48,x+211,y+338),fill='#11151a')
        im.paste(tile(light,198,290),(x+229,y+48))
        for dx in (13,229):
            paste(im,s,(x+dx+48,y+53,102,202))
            paste(im,t,(x+dx+17,y+235,164,92))
        drawtext(d,(x+115,y+352),'SIDE / TOP • DARK',14,'#bfc4c5',anchor='ma')
        drawtext(d,(x+327,y+352),'SIDE / TOP • LIGHT',14,'#bfc4c5',anchor='ma')
    return im
def resource_page(pg,light):
    im,d=page('Resource HUD','Original combo diamonds • four orientations',pg)
    themes=ROOT/'FifthPoint/textures/resource'
    for i,name in enumerate(('Unified','Premeditation ready','Premeditation gained')):
        x=72+i*444;y=122
        d.rounded_rectangle((x,y,x+400,y+200),radius=8,fill='#25282d',outline='#3a3f45')
        drawtext(d,(x+18,y+16),name,22,'#f3d9ac',b=True)
        for j,state in enumerate(('on','off') if i<2 else ('purple','off')):
            sprite=Image.open(themes/('combo_'+state+'.tga')).convert('RGBA')
            if i:
                mask=Image.open(themes/'combo_premed.tga').convert('RGBA')
                tint=Image.new('RGBA',mask.size,(168,148,245,255) if i==1 or state=='purple' else (133,140,155,255));tint.putalpha(mask.getchannel('A').point(lambda a:round(a*(.72 if i==1 else .46))))
                sprite.alpha_composite(tint)
            paste(im,sprite,(x+55+j*178,y+62,92,116))
            drawtext(d,(x+101+j*178,y+179),state.upper(),15,'#bbbfc3',anchor='mm')
    drawtext(d,(72,355),'Curved resources follow the chosen placement',23,'#f3d9ac',b=True)
    for i,(name,angle) in enumerate((('BOTTOM',-math.pi/2),('TOP',math.pi/2),('LEFT',math.pi),('RIGHT',0))):
        x=52+i*344;y=410;cx=x+166;cy=y+197
        d.rounded_rectangle((x,y,x+333,y+428),radius=8,fill='#22262b',outline='#393e44')
        d.ellipse((cx-116,cy-116,cx+116,cy+116),outline='#545b61',width=2)
        d.ellipse((cx-11,cy-15,cx+11,cy+15),fill='#77746c')
        for j in range(5):
            phi=angle+(j-2)*.22
            px=cx+116*math.cos(phi);py=cy-116*math.sin(phi)
            state='purple' if j<2 else ('on' if j<3 else 'off')
            spr=Image.open(themes/('combo_'+state+'.tga')).convert('RGBA')
            spr=spr.rotate(math.degrees(phi)-90,resample=Image.Resampling.BICUBIC)
            paste(im,spr,(round(px-24),round(py-24),48,48))
        for j in range(24):
            phi=angle+(j-11.5)*.043
            r=139
            px=cx+r*math.cos(phi);py=cy-r*math.sin(phi)
            co='#c69c40' if j<16 else '#534637'
            d.ellipse((px-3,py-3,px+3,py+3),fill=co)
        drawtext(d,(cx,y+382),name,19,'#e1c590',b=True,anchor='mm')
    return im

def main():
    a=argparse.ArgumentParser()
    a.add_argument('--screenshot',type=Path)
    a.add_argument('--output',type=Path,required=True)
    a.add_argument('--preview-dir',type=Path)
    args=a.parse_args()
    if args.screenshot:
        bg=Image.open(args.screenshot).convert('RGB')
        # Far right terrain region excluding character, player names and HUD;
        # private screenshot is not part of release source archive.
        w,h=bg.size;light=bg.crop((int(w*.78),int(h*.03),int(w*.98),int(h*.30)))
    else: light=Image.new('RGB',(200,290),'#d0bfa5')
    pages=[]
    for section,keys in GLYPHS:pages.append(glyph_page(section,keys,len(pages)+1,light))
    for section,keys in SIGNATURES:pages.append(sig_page(section,keys,len(pages)+1,light))
    pages.append(resource_page(len(pages)+1,light))
    args.output.parent.mkdir(parents=True,exist_ok=True)
    c=canvas.Canvas(str(args.output),pagesize=(W,H))
    c.setTitle('FifthPoint — Icon-inspired artwork gallery')
    for i,im in enumerate(pages,1):
        if args.preview_dir:
            args.preview_dir.mkdir(exist_ok=True,parents=True)
            im.save(args.preview_dir/f'gallery_{i:02}.png')
        c.drawImage(ImageReader(im),0,0,W,H);c.showPage()
    c.save()
    print(f'{len(pages)} pages, 36 actual glyphs and 17 side/top aura designs: {args.output}')
if __name__=='__main__':main()
