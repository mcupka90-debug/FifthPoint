#!/usr/bin/env python3
"""Unified painted-metal resource diamonds, procedural native sprite assets."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import distance_transform_edt
root=Path(__file__).resolve().parents[1]; out=root/'FifthPoint/textures/resource';out.mkdir(exist_ok=True)
W,H=64,128; K=4
rng=np.random.default_rng(814)
y,x=np.mgrid[0:H*K,0:W*K].astype(float);x/=K;y/=K

def shape(coords):
 im=Image.new('L',(W*K,H*K));ImageDraw.Draw(im).polygon([(int(a*K),int(b*K)) for a,b in coords],fill=255);return np.asarray(im)>0
outer=shape([(32,5),(40,28),(53,44),(40,66),(32,121),(24,66),(11,44),(24,28)])
inner=shape([(32,16),(36,32),(46,44),(35,65),(32,100),(29,65),(18,44),(28,32)])
left=shape([(32,5),(11,44),(24,66),(32,121),(30,63),(23,44)])
right=shape([(32,5),(53,44),(40,66),(32,121),(34,63),(41,44)])
edge=distance_transform_edt(outer)/K
noise=rng.normal(0,3,size=outer.shape)+2*np.sin(x*.9+y*.23)+1.4*np.sin(y*1.7+x*.2)

def rgba(rgb,alpha,size=(W,H)):
 ar=np.concatenate([np.clip(rgb,0,255),np.clip(alpha[...,None],0,255)],axis=2).astype('uint8');return Image.fromarray(ar,'RGBA').resize(size,Image.Resampling.LANCZOS)
light=0.7+0.3*np.sin(np.clip(y,0,120)/120*np.pi)
for lit in (False,True):
 rgb=np.zeros((*outer.shape,3));base=np.array([88,77,65] if not lit else [118,77,35]);rgb[outer]=base
 rgb[left]=[168,154,136] if not lit else [211,160,91];rgb[right]=[63,60,61] if not lit else [110,65,35]
 rgb[inner]=[35,34,37] if not lit else [166,78,25]
 if lit:
  core=inner & (x<32);rgb[core]=[238,151,66];core2=inner&(x>=32);rgb[core2]=[144,55,17]
  streak=shape([(32,19),(28,43),(30,51),(32,98),(34,62),(36,41)]);rgb[streak&inner]=[255,218,148]
 else:
  # The hollow grey metal frame retains the exact pointed shape.
  rgb[inner]=[27,28,30]
 rgb=rgb*light[...,None]+noise[...,None]
 rim=outer&(edge<1.1);rgb[rim]=[36,32,31] if not lit else [57,34,22]
 alpha=np.where(outer,255,0).astype(float)
 if not lit:alpha[inner]=0
 im=rgba(rgb,alpha);im.save(out/('combo_on.tga' if lit else 'combo_off.tga'))
# Local warm highlight mask; premask follows the edge of every point (incl. empty).
white=np.full((*outer.shape,3),255.);bright=inner & (abs(x-31)<4) & (y<99)
normal=(bright.astype(float)*170 + (outer & (edge>1.3)&(edge<2.8)).astype(float)*40)
rgba(white,normal,(32,64)).save(out/'combo_on_glow.tga')
# Narrow edge only, on a transparent texture. Neither version obscures point fill.
distOutside=distance_transform_edt(~outer)/K
halo=np.where(outer,np.exp(-((edge-1.6)/1.2)**2)*185,np.exp(-(distOutside/1.5)**2)*95)
halo=np.where((edge>4)|(distOutside>4),0,halo)
rgba(white,halo).save(out/'combo_premed.tga')
print('Built unified combo sprites, precise diamond silhouette and edge mask.')
# Additional bright violet halo is composited behind the actual diamonds.
# Its center is fully transparent; both filled and empty points stay legible.
ring=np.where(outer,0,np.exp(-((distOutside-1.6)/2.8)**2)*250)
ring=np.where(distOutside>8.5,0,ring)
rgba(white,ring).save(out/'combo_premed_halo.tga')

# Purple-filled Premeditation points retain the painted highlights, unlike
# simply multiplying the warm golden source with a blue vertex color.
from colorsys import rgb_to_hsv,hsv_to_rgb
src=Image.open(out/'combo_on.tga').convert('RGBA')
ar=np.array(src)
for j in range(ar.shape[0]):
 for i in range(ar.shape[1]):
  r,g,b,a=(int(v) for v in ar[j,i])
  if a:
   _,sat,val=rgb_to_hsv(r/255,g/255,b/255)
   ar[j,i,:3]=np.array(hsv_to_rgb(.72,min(.8,sat*.83+.10),val))*255
Image.fromarray(ar,'RGBA').save(out/'combo_purple.tga')
# Only original assets belong to this legacy generator. Alternates are
# already square-padded and generated separately by build_combo_styles.py.
for name in ('combo_on','combo_off','combo_on_glow','combo_premed','combo_premed_halo','combo_purple'):
 p=out/(name+'.tga')
 im=Image.open(p).convert('RGBA')
 side=im.height
 canvas=Image.new('RGBA',(side,side),(0,0,0,0))
 canvas.paste(im,((side-im.width)//2,0))
 canvas.save(p)
