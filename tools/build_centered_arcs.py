"""Generate production textures from the seven user-approved independent designs.
Each approved transparent sheet has two distinct painted cells per spell.
No rewarping, mirroring side into top, or reconstruction from multiple motifs.
"""
from pathlib import Path
from hashlib import sha256
from PIL import Image
import numpy as np
from scipy.ndimage import label, find_objects, median_filter
import json
ROOT=Path(__file__).resolve().parents[1]
P=ROOT/'art-source/centered-arcs'
DEST=ROOT/'FifthPoint/textures/identity'
SHEETS={'riposte-ghostly':('riposte','ghostly'),
        'remorseless-crusader':('remorseless','crusader'),
        'ambush-snd':('ghostly_ambush','snd'),
        'garrote':('ghostly_garrote',)}
def clean_cell(im,orient):
    a=np.asarray(im.convert('RGBA')).copy()
    al=a[:,:,3].astype(float)
    al*=np.clip((al-4)/18,0,1)
    a[:,:,3]=np.rint(al).astype('uint8');a[a[:,:,3]==0]=0
    im=Image.fromarray(a,'RGBA')
    bb=im.getchannel('A').getbbox()
    assert bb
    a=np.array(im.crop(bb))
    # A few reference-guide glints survived extraction near the terminal
    # wisps. Remove only tiny nearly-white isolated components at the ends,
    # leaving all central metal details and silver wire knots intact.
    h,w=a.shape[:2];rgb=a[:,:,:3].astype(int)
    tip=np.zeros((h,w),bool)
    if orient=='side':tip[:int(h*.18)]=True;tip[int(h*.82):]=True
    else:tip[:,:int(w*.13)]=True;tip[:,int(w*.87):]=True
    white=tip & (rgb.min(2)>160) & ((rgb.max(2)-rgb.min(2))<55) & (a[:,:,3]>28)
    labs,n=label(white)
    replace=np.zeros_like(white)
    for i,sl in enumerate(find_objects(labs),1):
        if sl is None:continue
        region=labs[sl]==i
        if region.sum()<=max(14,(max(h,w)/70)**2) and max(region.shape)<max(h,w)/30:
            replace[sl]|=region
    if replace.any():
        for c in range(4):
            med=median_filter(a[:,:,c],size=7)
            a[:,:,c][replace]=med[replace]
    a[a[:,:,3]==0]=0
    return Image.fromarray(a,'RGBA')
def viewport(art,orient):
    # Side and top are independent; uniform scale only. Centered on the
    # appropriate axis before entering the game (not at an off-axis tip).
    cw,ch=(384,512) if orient=='side' else (512,192)
    scale=min((cw-24)/art.width,(ch-24)/art.height)
    im=art.resize((round(art.width*scale),round(art.height*scale)),Image.Resampling.LANCZOS)
    tex=Image.new('RGBA',(512,512))
    x=12 if orient=='side' else (cw-im.width)//2
    y=(ch-im.height)//2
    tex.paste(im,(x,y))
    return tex
def glow(im,key):
    v=np.asarray(im,dtype=np.float32)/255
    rgb=v[:,:,:3];a=v[:,:,3]
    l=rgb@np.array([.2126,.7152,.0722]);bright=.55*l+.45*rgb.max(2)
    f=np.clip((bright-.55)/.45,0,1)**1.3
    if key in ('ghostly_garrote','ghostly_ambush'):
        r,g,b=rgb[:,:,0],rgb[:,:,1],rgb[:,:,2]
        f*=np.clip((b-g-.025)/.16,0,1)*np.clip((b-r*.72)/.18,0,1)
    alpha=Image.fromarray(np.rint(f*a*165).astype(np.uint8),'L').resize((256,256),Image.Resampling.LANCZOS)
    out=Image.new('RGBA',(256,256),(255,255,255,0));out.putalpha(alpha.point(lambda x:0 if x<=2 else x));return out
def run():
    assets_path=ROOT/'tools/assets.json';assets=json.loads(assets_path.read_text())
    assets={k:v for k,v in assets.items() if not k.startswith('textures/identity/signature_')}
    for p in DEST.glob('signature_*.tga'):p.unlink()
    meta={}
    for name,keys in SHEETS.items():
        p=P/(name+'.png');im=Image.open(p).convert('RGBA');w,h=im.size
        for row,key in enumerate(keys):
            for col,orient in enumerate(('side','top')):
                box=(col*w//2,row*h//len(keys),(col+1)*w//2,(row+1)*h//len(keys))
                art=clean_cell(im.crop(box),orient)
                tex=viewport(art,orient);stem=f'signature_{key}_{orient}'
                for suffix,img in (('',tex),('_glow',glow(tex,key))):
                    f=DEST/(stem+suffix+'.tga');img.save(f);assets[f.relative_to(ROOT/'FifthPoint').as_posix()]=sha256(f.read_bytes()).hexdigest()
                meta[stem]={'source':p.relative_to(ROOT).as_posix(),'approved_reference':f'art-source/centered-arcs/approved-{name}.png','source_cell':box,'size':[512,512],'glow_size':[256,256],'viewport':[384,512] if orient=='side' else [512,192],'transform':'uniform scale of independent authored cell; no rotation','base_sha256':assets[f'textures/identity/{stem}.tga'],'mask_sha256':assets[f'textures/identity/{stem}_glow.tga']}
    assets_path.write_text(json.dumps(assets,indent=2,sort_keys=True)+'\n')
    (ROOT/'tools/signature_metadata.json').write_text(json.dumps(meta,indent=2)+'\n')
    p=ROOT/'tools/theme_manifest.json';m=json.loads(p.read_text());m['identity']={k:v for k,v in m['identity'].items() if not k.startswith('signature_')};m['identity'].update(meta);m['signatureSources']='tools/signature_metadata.json';m['rebuild']='tools/build_centered_arcs.py';p.write_text(json.dumps(m,indent=2)+'\n')
    print('14 independent centered high-resolution assets and UV-registered glow masks')
if __name__=='__main__':run()
