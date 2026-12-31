#!/usr/bin/env python3
"""LEGACY 0.11.x authoring only; use build_authored_arcs.py now.
Six approved proc-only signature effects, authored side and top plates.
Radius/thickness atlas: texture coordinates select closest normalized chord/(2R)
and thickness. The live HUD always anchors to actual shared radius. No Blizzard
icon bitmap is used in the distributed art. Source art is transparent RGBA.
"""
from pathlib import Path
from hashlib import sha256
import json, math
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter1d
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[1];DEST=ROOT/'FifthPoint/textures/identity'; SOURCE=ROOT/'art-source/proc-auras'
KEYS=[('riposte','ghostly','remorseless'),('crusader','ghostly_garrote','ghostly_ambush')]
CURVES=(0,.15,.30,.45,.57,.70,.82,.94)
THICK=(.25,.5,.75,1,1.25,1.5,1.75,2)
TILE=256;PAD=4;CONTENT=TILE-2*PAD; LONG=1.10;RADIAL=.94

def clean_crop(im,key,orient,col):
    arr=np.array(im.crop((col*512,151 if orient=='side' else 738,(col+1)*512,713 if orient=='side' else 1008)).convert('RGBA'),dtype=np.float32)
    # The upper row sketches also show a separate contextual top accent above
    # y=151. Crop only the side art, then feather the source cut to prevent seams.
    a=arr[:,:,3]; a*=np.clip((a-5)/24,0,1)
    if orient=='side':a[:22]*=np.linspace(0,1,22)[:,None];a[-18:]*=np.linspace(1,0,18)[:,None]
    a[:,:4]=0;a[:,-4:]=0
    arr[:,:,3]=a
    if orient=='top':arr=arr.transpose(1,0,2)
    a=arr[:,:,3]; yy,xx=np.where(a>12);assert len(yy)>0,key
    arr=arr[max(0,yy.min()-3):yy.max()+4,max(0,xx.min()-5):xx.max()+6]
    a=arr[:,:,3];h,w=a.shape
    weight=(a/255)**1.65
    den=weight.sum(1); center=(weight*np.arange(w)[None,:]).sum(1)/np.maximum(den,1e-6)
    valid=np.flatnonzero(den>.08);center=np.interp(np.arange(h),valid,center[valid]);center=gaussian_filter1d(center,max(1,h/65))
    yy,xx=np.where(a>65);local=np.abs(xx-center[yy]);band=max(1,float(np.percentile(local,99)))
    # Refuse the old broad sticker look: radial half-width of strongly painted art
    # defaults to at most 14% of the chord (42px at 150); wisps can be softer.
    source_scale=max(h/1.05,band/.14)
    pre=arr.copy();pre[:,:,:3]*=pre[:,:,3:4]/255
    return pre,center,source_scale

def render(pre,center,scale,orient,c,aspect):
    N=CONTENT;grid=(np.arange(N)+.5)/N-.5
    gx,gy=np.meshgrid(grid,grid)
    inward,tangent=(gx*RADIAL,gy*LONG) if orient=='side' else (gy*RADIAL,gx*LONG)
    if c==0:
        t=tangent+.5;dr=inward
    else:
        radius=1/(2*c);theta=np.arctan2(tangent,radius-inward);half=math.asin(c)
        t=(theta+half)/(2*half);dr=radius-np.hypot(radius-inward,tangent)
    h,w=pre.shape[:2];sy=t*(h-1);cx=np.interp(np.clip(sy,0,h-1),np.arange(h),center)
    sx=cx+dr*scale/aspect
    coords=np.stack([sy,sx]);rgba=np.stack([map_coordinates(pre[:,:,i],coords,order=1,mode='constant',cval=0,prefilter=False) for i in range(4)],2)
    rgba[(t<0)|(t>1)]=0
    # Smooth a 2px normalized longitudinal tip so the crop cannot leave a harsh edge.
    edge=np.clip(np.minimum(t,1-t)*60,0,1);rgba*=edge[...,None]
    alpha=rgba[:,:,3]/255;rgb=np.clip(rgba[:,:,:3]/np.maximum(alpha[:,:,None],.0001),0,255)
    out=np.dstack([rgb,rgba[:,:,3]]).astype(np.uint8);out[out[:,:,3]<=2]=0
    return Image.fromarray(out,'RGBA')

def emission(img,key):
    v=np.asarray(img,dtype=np.float32)/255;rgb=v[:,:,:3];a=v[:,:,3]
    l=rgb@np.array([.2126,.7152,.0722]);bright=(.55*l+.45*rgb.max(2));f=np.clip((bright-.55)/.45,0,1)**1.3
    if key in ('ghostly_garrote','ghostly_ambush'):
        # Violet-only emission: the red barbs and gold cut retain their colour.
        r,g,b=rgb[:,:,0],rgb[:,:,1],rgb[:,:,2]
        f*=np.clip((b-g-.025)/.16,0,1)*np.clip((b-r*.72)/.18,0,1)
    alpha=Image.fromarray(np.rint(f*a*165).astype(np.uint8),'L').resize((CONTENT//2,CONTENT//2),Image.Resampling.LANCZOS)
    mask=Image.new('RGBA',alpha.size,(255,255,255,0));mask.putalpha(alpha.point(lambda x:0 if x<=2 else x));return mask

def run():
    prev=json.loads((ROOT/'tools/signature_metadata.json').read_text());meta={};assets=json.loads((ROOT/'tools/assets.json').read_text());assets={k:v for k,v in assets.items() if not k.startswith('textures/identity/signature_')}
    for old in DEST.glob('signature_*.tga'):old.unlink()
    for group,keys in enumerate(KEYS,1):
        plate=Image.open(SOURCE/f'proc-0{group}.png');assert plate.mode=='RGBA' and plate.size==(1536,1024)
        for col,key in enumerate(keys):
            for orient in ('side','top'):
                stem=f'signature_{key}_{orient}';pre,center,scale=clean_crop(plate,key,orient,col)
                base=Image.new('RGBA',(TILE*len(CURVES),TILE*len(THICK)));mask=Image.new('RGBA',(TILE*len(CURVES)//2,TILE*len(THICK)//2),(255,255,255,0))
                for j,aspect in enumerate(THICK):
                    for i,c in enumerate(CURVES):
                        tile=render(pre,center,scale,orient,c,aspect);assert tile.getchannel('A').getextrema()[1]>100,(key,orient,c,aspect)
                        base.paste(tile,(i*TILE+PAD,j*TILE+PAD));mask.paste(emission(tile,key),(i*TILE//2+PAD//2,j*TILE//2+PAD//2))
                for img,suffix in ((base,''),(mask,'_glow')):
                    p=DEST/(stem+suffix+'.tga');img.save(p);assets[p.relative_to(ROOT/'FifthPoint').as_posix()]=sha256(p.read_bytes()).hexdigest()
                entry=prev.get(stem,{})
                meta[stem]={'source':f'art-source/proc-auras/proc-0{group}.png','reference':entry.get('reference',{}),'orientation':orient,'size':list(base.size),'glow_size':list(mask.size),'tile':TILE,'pad':PAD,'curvature':CURVES,'thickness':THICK,'chord_canvas':LONG,'radial_canvas':RADIAL,'base_sha256':assets[f'textures/identity/{stem}.tga'],'mask_sha256':assets[f'textures/identity/{stem}_glow.tga']}
                print(key,orient,flush=True)
    (ROOT/'tools/assets.json').write_text(json.dumps(assets,indent=2,sort_keys=True)+'\n');(ROOT/'tools/signature_metadata.json').write_text(json.dumps(meta,indent=2)+'\n')
    # Remove stale metadata entries for retired signature assets, but leave all
    # base 38 glyph and resource metadata unchanged.
    manifest=ROOT/'tools/theme_manifest.json';m=json.loads(manifest.read_text());m['identity']={k:v for k,v in m['identity'].items() if not k.startswith('signature_')};m['identity'].update(meta);m['signatureSources']='tools/signature_metadata.json';m['rebuild']='tools/build_proc_signatures.py (proc auras), tools/build_identity.py (historical glyph art)';manifest.write_text(json.dumps(m,indent=2)+'\n')
    print('12 base atlases and 12 registered glow atlases built')
if __name__=='__main__':run()
