#!/usr/bin/env python3
"""LEGACY authoring reference (pre-0.11.7). Do not run against the current release;
use build_proc_signatures.py for the six new signature atlases.

Build original FifthPoint spell-specific signature aura assets.

The three original, newly generated RGBA plates have each spell's side and top
composition independently painted. Public game icon URLs are documented as
visual references in signature_metadata.json; no source game icon is copied.
No image stretching; fit each cleaned sprite into a power-of-two canvas.
"""
from pathlib import Path
import argparse, json, hashlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

GROUPS = [
    ["riposte","ghostly","remorseless","snd","rush","premeditation"],
    ["deathmark","cold","flurry","evasion","vanish","stealth"],
    ["poised","venom","boot_knife","crusader","sprint"],
]
# Crops leave transparent gutters. Plate 2's first top is 2px across its
# ideal column division: shift that division 7px to avoid clipping either.
PALETTES = {
 "riposte":"#D68431", "ghostly":"#A05AD0", "remorseless":"#51B76A",
 "snd":"#E79C26", "rush":"#F1A73A", "premeditation":"#9952CD",
 "deathmark":"#E14F4D", "cold":"#52D6DC", "flurry":"#E88C32",
 "evasion":"#C9A35B", "vanish":"#96B5CD", "stealth":"#70B44F",
 "poised":"#57AFE3", "venom":"#68C963", "boot_knife":"#7094EE",
 "crusader":"#C279D8", "sprint":"#EBA844",
}

def clean(img):
    ary = np.array(img.convert("RGBA"))
    a = ary[:,:,3].astype(np.float32)
    # Atlas alpha is genuine. Suppress negligible source haze at low alpha,
    # leaving intentionally painted wisps with a smooth soft threshold.
    a *= np.clip((a-6.)/19., 0, 1)
    ary[:,:,3] = np.rint(a).astype('uint8')
    ary[ary[:,:,3] == 0,:3] = 0
    return Image.fromarray(ary, 'RGBA')

def box(img, size, margin):
    alpha = img.getchannel('A')
    bounds = alpha.point(lambda a: 255 if a >= 8 else 0).getbbox()
    if not bounds:
        raise ValueError("Empty sprite")
    l,t,r,b=bounds
    # Include two extra image pixels for soft antialiased edge.
    img=img.crop((max(0,l-2),max(0,t-2),min(img.width,r+2),min(img.height,b+2)))
    w,h=size
    scale=min((w-2*margin[0])/img.width,(h-2*margin[1])/img.height)
    target=img.resize((round(img.width*scale),round(img.height*scale)),Image.Resampling.LANCZOS)
    out=Image.new("RGBA",size)
    out.alpha_composite(target,((w-target.width)//2,(h-target.height)//2))
    arr=np.array(out)
    arr[arr[:,:,3]<=3]=0
    return Image.fromarray(arr,'RGBA')

def emission(img, max_alpha=176):
    c=np.array(img,dtype=np.float32)/255
    rgb=c[:,:,:3]; a=c[:,:,3]
    l=rgb @ np.array([.2126,.7152,.0722],dtype=np.float32)
    value=rgb.max(axis=2)
    # Restrained, local painted-material emission. Never fill the whole
    # silhouette or light unrelated empty raster space. No exterior halo.
    bright=(.55*l + .45*value)
    p=bright[a>.85]
    threshold=max(.48,float(np.quantile(p,.70))) if p.size else .55
    intensity=np.clip((bright-threshold)/(1-threshold),0,1)
    intensity=np.power(intensity,1.30)
    strength=np.rint(np.minimum(1, intensity)*a*max_alpha).astype('uint8')
    alpha=Image.fromarray(strength,'L').resize((img.width//2,img.height//2),Image.Resampling.LANCZOS)
    alpha=alpha.point(lambda x:0 if x<=2 else min(x,max_alpha))
    mask=Image.new("RGBA",alpha.size,(255,255,255,0)); mask.putalpha(alpha)
    return mask

def crop_tiles(src, group, group_number):
    assert src.mode=="RGBA"
    # All source plates have a narrow left arc row in y=30..590 and separate
    # shallow top arc row in y=620..950; their gutters are documented above.
    sx=src.width/1536; sy=src.height/1024
    for j,key in enumerate(group):
        for orient,y0,y1 in [('side',30,590),('top',620,950)]:
            x0=round(src.width*j/len(group));x1=round(src.width*(j+1)/len(group))
            if group_number==2 and orient=='top':
                if j==0:x1=round(263*sx)
                if j==1:x0=round(263*sx)
            tile=src.crop((x0,round(y0*sy),x1,round(y1*sy)))
            yield key,orient,tile

def validate(base,mask,orient):
    expected=(128,256) if orient=='side' else (256,128)
    assert base.mode=="RGBA" and base.size==expected
    assert mask.mode=="RGBA" and mask.size==(expected[0]//2, expected[1]//2)
    a=np.asarray(base)[:,:,3]; m=np.asarray(mask)
    assert a.max()>=200 and .04 < (a>32).mean() < .72
    assert (a[0,:]==0).all() and (a[-1,:]==0).all()
    assert (a[:,0]==0).all() and (a[:,-1]==0).all()
    assert not np.any(m[:,:,:3]!=255), 'mask RGB must be white'
    assert 8<m[:,:,3].max()<=176
    assert (m[:,:,3]>8).mean() < (a>8).mean()
    return dict(base_alpha_coverage=round(float((a>32).mean()),4),mask_alpha_peak=int(m[:,:,3].max()),mask_alpha_coverage=round(float((m[:,:,3]>8).mean()),4))

def tint_overlay(base,mask,hexcolor,alpha=.32):
    mask=mask.resize(base.size,Image.Resampling.BILINEAR)
    rgb=tuple(bytes.fromhex(hexcolor[1:]))
    layer=Image.new('RGBA',base.size,(*rgb,0));layer.putalpha(mask.getchannel('A').point(lambda x:round(x*alpha)))
    result=base.copy();result.alpha_composite(layer);return result

def qa(out, screenshot=None, dark=None):
    cols=3; cardw=408; cardh=205; jpg=Image.new("RGB",(cols*cardw,6*cardh),(20,23,29))
    pen=ImageDraw.Draw(jpg)
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',14)
    small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',11)
    bright = Image.open(screenshot).convert("RGB").crop((790,10,1010,220)) if screenshot else Image.new('RGB',(220,210),'#b6a48a')
    dusk=Image.open(dark).convert("RGB").crop((1410,540,1525,900)) if dark else Image.new('RGB',(220,210),'#343238')
    for i,k in enumerate(key for group in GROUPS for key in group):
        x=(i%cols)*cardw;y=(i//cols)*cardh
        pen.text((x+10,y+6),k.replace('_',' ').upper(),font=font,fill="#f7dec3")
        for j,bg in enumerate([bright,dusk]):
            tex=bg.resize((192,167),Image.Resampling.LANCZOS).convert("RGBA")
            for orient,center in [("side",(47,78)),("top",(138,86))]:
                name=f"signature_{k}_{orient}"
                base=Image.open(out/(name+'.tga')).convert("RGBA")
                mask=Image.open(out/(name+'_glow.tga')).convert("RGBA")
                sprite=tint_overlay(base,mask,PALETTES[k])
                # Render side at 124x62, top at 116x58.
                dims=(62,124) if orient=='side' else (116,58)
                sprite=sprite.resize(dims,Image.Resampling.LANCZOS)
                tex.alpha_composite(sprite,(center[0]-dims[0]//2,center[1]-dims[1]//2))
            jpg.paste(tex.convert('RGB'),(x+7+j*198,y+24))
        pen.text((x+15,y+192),"bright floor",font=small,fill="#bfc2c7")
        pen.text((x+211,y+192),"dark stone",font=small,fill="#bfc2c7")
    jpg.save(out/'signature-qa.png')

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--source',type=Path)
    parser.add_argument('--out',type=Path)
    parser.add_argument('--reference-map',type=Path,help='Optional spell-reference metadata JSON, no original icon files needed.')
    parser.add_argument('--screenshot',type=Path)
    parser.add_argument('--dark',type=Path)
    args=parser.parse_args()
    default_root=Path(__file__).parent
    source=args.source or default_root/'source'; out=args.out or default_root
    out.mkdir(exist_ok=True,parents=True)
    metadata=json.loads(args.reference_map.read_text()) if args.reference_map else {}
    records={}
    for i,group in enumerate(GROUPS,1):
        src_path=source/f"signature_atlas_{i:02d}.png"
        src=Image.open(src_path).convert('RGBA')
        for key,orient,tile in crop_tiles(src,group,i):
            dims=(128,256) if orient=='side' else (256,128)
            # Tall side / compact top geometry remains pleasant when manually
            # arranged into a circular HUD; never horizontally inflate art.
            margin=(6,6) if orient=='side' else (6,9)
            base=box(clean(tile),dims,margin)
            mask=emission(base)
            stats=validate(base,mask,orient)
            name=f"signature_{key}_{orient}"
            base_path=out/(name+'.tga');mask_path=out/(name+'_glow.tga')
            base.save(base_path);mask.save(mask_path)
            item={"generated_plate":src_path.name,"group":i,"orientation":orient,"size":list(base.size),
                  "glow_size":list(mask.size),"theme_color":PALETTES[key],**stats,
                  "base_sha256":hashlib.sha256(base_path.read_bytes()).hexdigest(),
                  "mask_sha256":hashlib.sha256(mask_path.read_bytes()).hexdigest()}
            if key in metadata:item.update({"reference":metadata[key]})
            records[name]=item
    (out/'signature_metadata.json').write_text(json.dumps(records,indent=2)+'\n')
    qa(out,args.screenshot,args.dark)
    print(f"Built {len(records)*2} TGAs from {len(records)} independently painted sprites. Validated RGBA sizes, transparent margins, and restrained emissive masks.")
if __name__=="__main__":main()
