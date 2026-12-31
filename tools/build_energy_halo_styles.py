#!/usr/bin/env python3
"""FifthPoint approved painted Energy Halo converted to native-compatible atlases.

All shapes/colors are from the checked-in 0/100-percent review crops (including
the superseding Ground Sweep). Remove each card's dark matte, align references,
then vary thickness radially about the painted arc. No game data consulted.
The source crops are immutable; the fill masks are disjoint, and the 100-percent
thumbnail is the exact composite shown by both runtime paths.
"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from scipy.ndimage import map_coordinates, grey_closing

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'FifthPoint/textures/halo'
SOURCE=ROOT/'art-source/energy-halo-painted'
QA=ROOT/'tools/theme_qa'
W,H=236,100;S=3
TILE_W,TILE_H=256,128;COLS,ROWS=8,4
PX,PY=10,14;N=32
# Geometry calibrated to each painted crop, then normalized to same width.
# bbox at 0/100, canonical painted height, ellipse centre+axes for radial warp.
# The shallow originals retain their profile; the new Ground Sweep retains
# a taller lower U silhouette and its rays instead of recreating old flat art.
styles={
 'low':((13,10,435,84),(7,9,440,85),39,(118,61,109,23),194,-14),
 'blade':((22,11,433,116),(12,10,436,117),57,(118,48,105,34),215,-35),
 'ground':((8,19,442,220),(14,18,441,220),78,(118,38,105,47),222,-42),
 'double':((19,13,439,106),(8,13,440,105),51,(118,51,106,32),211,-31),
}
widths={'thin':.72,'regular':1.,'bold':1.33}

def unmatte(path,style):
    rgb=np.asarray(Image.open(path).convert('RGB'),dtype=np.float32)
    bg=np.median(rgb[:6],axis=(0,1))
    delta=rgb-bg
    positive=np.max(delta,axis=2);negative=np.max(-delta,axis=2)
    # Card compression/texture produces 1-3 level noise. Preserve weak
    # brush details when chromatic/bright, without importing flat matte.
    signal=np.maximum(positive,negative)
    mask=np.clip((signal-2.6)/3.8,0,1)
    # Favor opaque painted structural metal, but keep dim rays and soft
    # highlight edges translucent. Negative pixels form real dark borders.
    pos_alpha=np.clip((positive-2)/28,0,1)**.78
    neg_alpha=np.clip((negative-2)/np.max(bg),0,1)**1.25
    if style=='ground':
        yy,xx=np.mgrid[:rgb.shape[0],:rgb.shape[1]]
        r=np.sqrt(((xx-rgb.shape[1]/2)/210)**2+((yy-68)/139)**2)
        # Keep radial rays softly feathered inside the metal rim.
        softness=np.clip((.97-r)/.22,0,1)
        # Opacity for rays is calibrated below rather than using opaque
        # ring material extraction.
    alpha=np.maximum(pos_alpha,neg_alpha)*mask
    # Close tiny holes inside painted metal, preserving the original
    # shading rather than turning dim highlights into transparency.
    body=grey_closing(alpha,size=(5,5))
    alpha=np.maximum(alpha,.87*body)
    # Minimum opacity that can reproduce original pixel over the matte.
    min_a=np.max(np.where(delta>=0,delta/(255-bg),-delta/np.maximum(bg,1)),axis=2)
    alpha=np.maximum(alpha,min_a*mask)
    if style=='ground':
        ray_alpha=np.maximum(min_a*mask,(positive/150).clip(0,.35)*mask)
        # Rays are light, never an opaque dark spoke on beige scenery.
        alpha=alpha*(1-softness)+ray_alpha*softness
    premult=np.clip(delta+bg*alpha[:,:,None],0,255*alpha[:,:,None])
    return np.dstack((premult,alpha*255))

def align(premult,box,height):
    x0,y0,x1,y1=box
    # Leave margins for thickness warps and avoid edge clipping at Bold.
    yy,xx=np.mgrid[:H*S,:W*S].astype(np.float32)
    xx=(xx+.5)/S;yy=(yy+.5)/S
    sx=x0+(xx-10)*(x1-x0)/216
    sy=y0+(yy-(86-height))*(y1-y0)/height
    return np.stack([map_coordinates(premult[:,:,ch],[sy,sx],order=1,mode='constant',cval=0) for ch in range(4)],axis=2)

def thickness_warp(img,factor,ellipse):
    if factor==1:return img
    cx,cy,rx,ry=ellipse
    y,x=np.mgrid[:H*S,:W*S].astype(np.float32);x=(x+.5)/S;y=(y+.5)/S
    r=np.sqrt(((x-cx)/rx)**2+((y-cy)/ry)**2)
    # The displacement is local to the radius of the crafted rim. Interior
    # spokes keep their natural reach; exterior glow does not snap to edges.
    influence=np.exp(-((r-1)/.32)**2)
    mapped=r+(r-1)*(1/factor-1)*influence
    scale=np.where(r>1.e-6,mapped/np.maximum(r,1.e-6),1)
    sx=(cx+(x-cx)*scale)*S-.5;sy=(cy+(y-cy)*scale)*S-.5
    return np.stack([map_coordinates(img[:,:,ch],[sy,sx],order=1,mode='constant',cval=0) for ch in range(4)],axis=2)

def materialize(img):
    # Downsample premultiplied samples, avoiding dark/purple card fringes.
    down=np.stack([np.asarray(Image.fromarray(img[:,:,ch].astype(np.float32),mode='F').resize((W,H),Image.Resampling.LANCZOS)) for ch in range(4)],axis=2)
    a=np.clip(down[:,:,3],0,255)
    rgb=np.where(a[:,:,None]>0,down[:,:,:3]*255/np.maximum(a[:,:,None],.01),0)
    rgba=np.round(np.dstack((np.clip(rgb,0,255),a))).astype(np.uint8)
    rgba[rgba[:,:,3]==0]=0
    return Image.fromarray(rgba,'RGBA')

def art(style,factor):
    b0,b1,height,ellipse,start,end=styles[style]
    track=materialize(thickness_warp(align(unmatte(SOURCE/f'{style}_0.png',style),b0,height),factor,ellipse))
    fill=materialize(thickness_warp(align(unmatte(SOURCE/f'{style}_100.png',style),b1,height),factor,ellipse))
    cx,cy,rx,ry=ellipse
    y,x=np.mgrid[:H,:W]
    a=np.degrees(np.arctan2((y+.5-cy)/ry,(x+.5-cx)/rx))
    a=np.where(a<-90,a+360,a)
    progress=np.clip((start-a)/(start-end),0,1)
    return track,np.asarray(fill),progress

def tile(atlas,img,index):
    atlas.paste(img,((index%COLS)*TILE_W+PX,(index//COLS)*TILE_H+PY))
def sheet():return Image.new('RGBA',(COLS*TILE_W,ROWS*TILE_H))
def build(style,name,factor):
    base,full,progress=art(style,factor)
    small=Image.new('RGBA',(512,128))
    tile(small,base,0)
    fullArt=base.copy();fullArt.alpha_composite(Image.fromarray(full,'RGBA'))
    tile(small,fullArt,1)
    small.save(OUT/f'halo_{style}_{name}_base.tga')
    atlas=sheet()
    index=np.minimum(N-1,np.floor(progress*N).astype(int))
    reassembled=np.zeros_like(full)
    for i in range(N):
        rgba=np.where((index==i)[:,:,None],full,0).astype(np.uint8)
        reassembled+=rgba
        tile(atlas,Image.fromarray(rgba,'RGBA'),i)
    # Non-overlapping alpha masks reconstruct the full authored fill exactly.
    assert np.array_equal(reassembled,full)
    atlas.save(OUT/f'halo_{style}_{name}_native.tga')

def composite(style,thickness,fraction):
    base=Image.open(OUT/f'halo_{style}_{thickness}_base.tga').crop((PX,PY,PX+W,PY+H))
    atlas=Image.open(OUT/f'halo_{style}_{thickness}_native.tga').convert("RGBA")
    for i in range(N):
        alpha=np.clip(fraction*N-i,0,1)
        if alpha<=0:break
        x=i%COLS*TILE_W+PX;y=i//COLS*TILE_H+PY
        tile_img=atlas.crop((x,y,x+W,y+H))
        if alpha<1:tile_img.putalpha(tile_img.getchannel('A').point(lambda a:round(a*alpha)))
        base.alpha_composite(tile_img)
    return base

def qa():
    # QA renders the exact extracted player texture with engine-equivalent
    # per-slice opacity at actual HUD size, plus a small 144x61 check.
    font=ImageFont.load_default(size=15)
    for thickness in widths:
        out=Image.new("RGB",(1320,1135),(14,14,18));d=ImageDraw.Draw(out)
        d.text((20,14),f'PAINTED ENERGY HALO / {thickness.upper()} / actual 236x100 and small 144x61',font=font,fill="#f3d9ac")
        for row,style in enumerate(styles):
            y=40+row*270;d.text((20,y),style.upper(),font=font,fill="#f3d9ac")
            for j,fraction in enumerate((0,.65,1)):
                x=20+j*432
                d.text((x+120,y),f'{round(fraction*100)}%',font=font,fill="#f3d9ac")
                comp=composite(style,thickness,fraction)
                for k,bg in enumerate(((26,23,33),(179,158,129))):
                    b=Image.new("RGBA",(410,117),bg+(255,))
                    b.alpha_composite(comp,(15,0))
                    b.alpha_composite(comp.resize((144,61),Image.Resampling.LANCZOS),(253,29))
                    out.paste(b.convert("RGB"),(x,y+20+k*123))
        out.save(QA/f'FifthPoint-100-EnergyHalo-{thickness}.png',optimize=True)

if __name__=='__main__':
    OUT.mkdir(exist_ok=True,parents=True);QA.mkdir(exist_ok=True,parents=True)
    for style in styles:
        for name,factor in widths.items():
            build(style,name,factor)
    qa()
    print('Painted Energy Halo: four styles, three thicknesses, 24 atlases with identical public/native masks verified.')
