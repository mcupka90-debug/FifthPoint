#!/usr/bin/env python3
"""Cut the actual approved Combo Points paintings into isolated HUD sprites.

Source boards are included in art-source/combo-painterly-approved. The original
gold, violet, red and empty paintings are used, not reconstructed/recolored.
The ready effect is separate: its luminous falloff is sampled from the revised
approved ready board; its masks follow the extracted silhouette exactly.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd

ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'art-source/combo-painterly-approved'
OUT=ROOT/'FifthPoint/textures/resource'
N=128
HALO_SCALE=1.32
board=Image.open(SRC/'ComboPoints.png').convert('RGB')
ready=np.asarray(Image.open(SRC/'Premed-Glow-Revised.png').convert('RGB')).astype(float)
STATE_NAMES=('off','on','purple','red')
# Each cut is strictly inside its art cell, excludes labels and panel borders.
# Final footprint matches the previous approved CP layout at the saved size.
ROWS=(
 ('combo_',145,365,60,120),
 ('combo_orb_',404,567,90,79),
 ('combo_shank_',602,821,60,114),
)
X=(375,626,878,1130)
def rgba(rgb,alpha):
    return Image.fromarray(np.dstack((np.clip(rgb,0,255),np.clip(alpha,0,255))).astype(np.uint8),'RGBA')
def extract(x,y0,y1,radius,height):
    rgb=np.asarray(board.crop((x-radius,y0,x+radius,y1))).astype(float)
    bg=np.median(np.concatenate([rgb[:,:6],rgb[:,-6:]],axis=1),axis=1)[:,None,:]
    diff=np.max(rgb-bg,axis=2)
    mask=nd.binary_closing(diff>9,iterations=1)
    lab,_=nd.label(mask);counts=np.bincount(lab.ravel());counts[0]=0
    mask=nd.binary_fill_holes(lab==counts.argmax())
    # Feather only the original silhouette's transition pixels. Dark gem
    # interior stays opaque. No dark background/shadow enters the sprite.
    alpha=nd.gaussian_filter(mask.astype(float),.55)
    alpha[alpha<.025]=0;alpha[alpha>.975]=1
    rgb=np.where(alpha[:,:,None]>0,
        (rgb-bg*(1-alpha[:,:,None]))/np.maximum(alpha[:,:,None],.025),0)
    ys,xs=np.where(mask)
    x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
    # Include alpha AA pixels when resampling; center the same silhouette
    # in the old square native canvas, with tip down in artwork coordinates.
    margin=2
    bbox=(x0-margin,y0-margin,x1+margin,y1+margin)
    scale=height/(y1-y0)
    w=round((bbox[2]-bbox[0])*scale);h=round((bbox[3]-bbox[1])*scale)
    cut=rgba(rgb,alpha*255).crop(bbox).resize((w,h),Image.Resampling.LANCZOS)
    sprite=Image.new('RGBA',(N,N));sprite.paste(cut,((N-w)//2,(N-h)//2))
    arr=np.array(sprite);arr[arr[:,:,3]==0,:3]=0
    return Image.fromarray(arr,'RGBA')

# The revised reference's Orb right edge has a clean horizontal radial profile
# free of text/adjacent art. Sample the *actual* photographed luminous falloff.
# Measure the saturated blue-violet impact above the local board color.
# Its white hot outline is treated separately from its broad colored halo.
distances=np.arange(0,32,dtype=float)
profile=np.mean(ready[478:491,485:517,2],axis=0)
background=np.median(ready[478:491,530:542,2])
profile=np.clip((profile-background)/(255-background),0,1)
profile=np.maximum.accumulate(profile[::-1])[::-1]
profile[-1]=0
# At final CP dimensions use the reference proportional width for all shapes;
# small game sprites benefit from a strong outer band, not a painted sticker.
def masks(on,prefix):
    a=np.asarray(on.getchannel('A')).astype(float)/255
    shape=a>.5
    inner=nd.distance_transform_edt(shape)
    outer=nd.distance_transform_edt(~shape)
    signed=np.where(shape,inner-.5,-outer+.5)
    # Subpixel-sized bright contour lies right on the rim, not the gem.
    # A thin dim gray form of the same outline marks unavailable.
    edge=np.exp(-((signed-.10)/1.60)**2)*255
    edge[np.abs(signed)>4.4]=0
    rgb=np.full((N,N,3),255.)
    rgba(rgb,edge).save(OUT/(prefix+'premed.tga'))
    # The halo has its own wider render quad so the outer glow cannot clip a
    # diamond or blade tip. Move the actual silhouette onto that same quad
    # then sample the approved reference falloff in exterior distance.
    wh=round(N/HALO_SCALE)
    shrunk=on.getchannel('A').resize((wh,wh),Image.Resampling.LANCZOS)
    a2=Image.new('L',(N,N));a2.paste(shrunk,((N-wh)//2,(N-wh)//2))
    ext=np.asarray(a2)>127
    do=nd.distance_transform_edt(~ext)
    # Orb profile is from a 150px painting; convert to final 128px footprint
    # and then halo's wider UV. Preserve more of the outer fade at actual scale.
    sourceD=np.maximum(0,(do-.5)*HALO_SCALE/.53)
    halo=np.interp(sourceD,distances,profile,left=profile[0],right=0)
    halo=np.where(ext,0,halo)*255
    # Exterior region only. Core stays exactly gold/violet/red/empty.
    rgba(rgb,halo).save(OUT/(prefix+'premed_halo.tga'))
    # Normal full-CP glow accent comes from the actual painted gold light.
    # Retain facets/metal detail rather than flooding the whole gem.
    luma=np.asarray(on).astype(float)[:,:,:3]@np.array([.2126,.7152,.0722])
    hot=np.clip((luma-120)/135,0,1)**1.4
    glow=nd.gaussian_filter(hot*a,1.3)*100
    glow=np.minimum(glow,a*100)
    rgba(rgb,glow).save(OUT/(prefix+'on_glow.tga'))

for prefix,y0,y1,radius,height in ROWS:
    for x,state in zip(X,STATE_NAMES):
        art=extract(x,y0,y1,radius,height)
        art.save(OUT/(prefix+state+'.tga'))
        if state=='on': masks(art,prefix)
