#!/usr/bin/env python3
"""Approved alternate combo point sprites and localized alpha masks.

Rebuilds Orb/Shank Blade only; original diamond textures remain byte-identical.
"""
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt
from pathlib import Path
import numpy as np, math
out=Path(__file__).resolve().parents[1]/"FifthPoint/textures/resource"
out.mkdir(parents=True,exist_ok=True)
K=4; N=128; S=N*K
y,x=np.mgrid[0:S,0:S].astype(float);x/=K;y/=K
rng=np.random.default_rng(814)
noise=rng.normal(0,2.1,(S,S))+1.8*np.sin(x*.8+y*.22)
# Shape coordinates point inward/up, silhouette is fully isolated and can rotate.
# Direct silhouette traced from the supplied Shank blade reference.
# Blade tip is top-right in the reference; rotate into the native inward orientation.
ref=[(626,273),(390,706),(383,663),(347,632),(320,674),(291,741),(272,700),(137,766),(188,659),(194,647),(133,631),(202,580),(233,554),(211,532)]
# Axis passes through tip and the actual blade's tail.
theta=math.atan2(626-137,766-273)
def raw(p):
 x,y=p
 return (x*math.cos(theta)+y*math.sin(theta),-x*math.sin(theta)+y*math.cos(theta))
xs,ys=zip(*(raw(t) for t in ref));sc=110/(max(ys)-min(ys))
mx=(min(xs)+max(xs))/2
def transform(pts):
 return [(64+(raw(p)[0]-mx)*sc,9+(raw(p)[1]-min(ys))*sc) for p in pts]
shapes=[
 ("01","ORB","Circular gem",[(64+37*math.cos(t*math.pi/48),64+37*math.sin(t*math.pi/48)) for t in range(96)],[(64,27),(76,29),(88,37),(100,54),(101,64),(97,81),(86,94),(76,99),(64,101),(64,64)],[(55,33),(43,46),(40,62),(44,75)]),
 ("02","SHANK BLADE","Reference blade",transform(ref),transform([(626,273),(390,706),(383,663),(347,632),(320,674),(291,741),(272,700),(137,766),(306,572),(428,455)]),transform([(608,295),(425,468),(306,572),(157,739)]))
]
def polygon(pts):
 im=Image.new('L',(S,S)); ImageDraw.Draw(im).polygon([(round(a*K),round(b*K)) for a,b in pts],fill=255)
 return np.array(im)>0
def emit(name,p,facet,ridge):
 outer=polygon(p); face=polygon(facet)&outer
 edge=distance_transform_edt(outer)/K
 rim=outer&(edge<1.6); inner=outer&(edge>4)
 stroke=Image.new('L',(S,S));ImageDraw.Draw(stroke).line([(round(a*K),round(b*K)) for a,b in ridge],fill=255,width=6)
 rid=(np.array(stroke)/255.)*(inner)
 light=(.82+.18*np.sin(np.clip(y,0,127)/127*np.pi))
 for state in ('on','purple','off'):
  if state=='on':
   base=np.array([139,65,21]); bright=np.array([224,143,58]); dark=np.array([145,64,18]); high=np.array([255,221,158]); metal=np.array([92,56,31])
  elif state=='purple':
   base=np.array([79,39,148]);bright=np.array([157,99,235]);dark=np.array([84,40,164]);high=np.array([218,179,255]);metal=np.array([61,38,96])
  else:
   base=np.array([91,83,77]);bright=np.array([153,143,131]);dark=np.array([81,77,75]);high=np.array([191,180,167]);metal=np.array([63,61,60])
  rgb=np.zeros((S,S,3));rgb[outer]=base;rgb[face]=dark;rgb[outer&~face]=bright
  rgb[rim]=metal
  if name=='SHANK BLADE':
   ridgeglow=(np.exp(-abs(x-64)/5)*.24)*inner
   if state!='off':rgb=rgb*(1-ridgeglow[:,:,None])+high*ridgeglow[:,:,None]
  if state!='off':rgb=rgb*(1-rid[:,:,None]*.88)+high*rid[:,:,None]*.88
  if name=='ORB' and state!='off':
   shine=np.exp(-(((x-53)/17)**2+((y-48)/19)**2))*0.72
   rgb=rgb*(1-shine[:,:,None])+high*shine[:,:,None]
  rgb=rgb*light[:,:,None]+noise[:,:,None]
  alpha=np.where(outer,255,0)
  if state=='off':alpha=np.where(inner,0,alpha)
  ar=np.dstack((np.clip(rgb,0,255),alpha)).astype('uint8')
  im=Image.fromarray(ar,'RGBA').resize((N,N),Image.Resampling.LANCZOS)
  # Existing Combo.lua radialUV expects its native tip to face DOWN.
  # Approved preview sprites face up: rotate the approved pixels 180 degrees,
  # preserving the actual artwork and all transparent square padding.
  prefix='combo_orb_' if name=='ORB' else 'combo_shank_'
  im.transpose(Image.Transpose.ROTATE_180).save(out/(prefix+state+'.tga'))
 # Match the existing localized glow architecture (no extra static outline).
 distOutside=distance_transform_edt(~outer)/K
 core=inner & (np.abs(x-64)<7)
 if name=='ORB':
  core=inner & (((x-53)/15)**2+((y-48)/17)**2<1)
 normal=core.astype(float)*170+(outer & (edge>1.3)&(edge<2.8)).astype(float)*40
 edgeMask=np.where(outer,np.exp(-((edge-1.6)/1.2)**2)*185,np.exp(-(distOutside/1.5)**2)*95)
 edgeMask=np.where((edge>4)|(distOutside>4),0,edgeMask)
 halo=np.where(outer,0,np.exp(-((distOutside-1.6)/2.8)**2)*250)
 halo=np.where(distOutside>8.5,0,halo)
 for suffix,alpha in [('on_glow',normal),('premed',edgeMask),('premed_halo',halo)]:
  white=np.full((S,S,3),255,dtype='uint8')
  ar=np.dstack((white,np.clip(alpha,0,255).astype('uint8')))
  Image.fromarray(ar,'RGBA').resize((N,N),Image.Resampling.LANCZOS).transpose(Image.Transpose.ROTATE_180).save(out/(prefix+suffix+'.tga'))
for _,name,_,pts,facet,ridge in shapes:emit(name,pts,facet,ridge)
