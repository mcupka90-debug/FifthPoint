#!/usr/bin/env python3
"""Final game asset grading: saturate material and preserve crisp pigment edges."""
from pathlib import Path
import sys
import numpy as np
from scipy import ndimage as ndi
from PIL import Image,ImageFilter
sys.path.insert(0,str(Path(__file__).parent));from build_identity import emission
root=Path(__file__).resolve().parents[1]/'FifthPoint/textures/identity'
for key,tone in {'ghostly':(61,24,85),'backstab':(59,28,25),'rupture':(73,23,21),'expose_armor':(29,40,83)}.items():
 p=root/f'glyph_{key}.tga';im=Image.open(p).convert('RGBA');a=np.array(im,dtype=float);rgb=a[:,:,:3];alpha=a[:,:,3]/255
 lum=rgb@np.array([.2126,.7152,.0722]);gain=np.interp(lum,[0,80,150,240,255],[.92,.88,.79,.87,.96])
 # Preserve brightest specular edge while darker broad metal reads on sand.
 saturation=1.16;graded=np.clip(lum[...,None]+(rgb-lum[...,None])*saturation,0,255)*gain[...,None]
 # Tight pigment-colored bevel adjacent to the existing silhouette, not a shadow.
 boundary=ndi.maximum_filter(alpha,size=5)*.8
 edge=np.maximum(0,boundary-alpha)
 final=np.maximum(alpha,boundary*.88);combined=(graded*alpha[...,None]+np.array(tone)*edge[...,None])/np.maximum(alpha+edge,.001)[...,None]
 result=np.zeros_like(a);result[:,:,:3]=combined;result[:,:,3]=final*255;result[result[:,:,3]<3]=0
 out=Image.fromarray(np.round(result).astype('uint8'),'RGBA');out.save(p);emission(out).save(root/f'glyph_{key}_glow.tga')
 print(key)
