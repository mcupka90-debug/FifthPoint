"""LEGACY 0.12.0 only, use build_centered_arcs.py for current designs.
Lossless-shape conversion of the approved painted crescent source plates.
Never straighten, re-warp, or reconstruct the painted silhouette. The side
uses the entire contiguous upper row artwork; the top is the same art rotated.
"""
from pathlib import Path
from hashlib import sha256
from PIL import Image,ImageDraw,ImageFont
import json,numpy as np
ROOT=Path(__file__).resolve().parents[1]
P=ROOT/'art-source';DEST=ROOT/'FifthPoint/textures/identity'
GROUPS=(('riposte','ghostly','remorseless'),('crusader','ghostly_garrote','ghostly_ambush'))
def crop(source,box):
    a=np.asarray(source.crop(box).convert('RGBA')).copy()
    al=a[:,:,3].astype(float)
    # Preserve the source alpha shape. Suppress only negligible background
    # noise and feather the bottom boundary between the two sheet rows.
    al*=np.clip((al-4)/18,0,1)
    al[-10:]*=np.linspace(1,0,10)[:,None]
    a[:,:,3]=np.rint(al).astype('uint8');a[a[:,:,3]==0]=0
    im=Image.fromarray(a,'RGBA')
    bb=im.getchannel('A').getbbox()
    assert bb
    im=im.crop(bb)
    scale=min(350/im.width,484/im.height)
    return im.resize((round(im.width*scale),round(im.height*scale)),Image.Resampling.LANCZOS)
def mask(im,key):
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
    src=[]
    for group,keys in enumerate(GROUPS,1):
        p=P/'proc-auras'/f'proc-0{group}.png';im=Image.open(p)
        for col,key in enumerate(keys):
            src.append((key,p,crop(im,(col*512,0,(col+1)*512,710))))
    # Restore the original approved gold/red dual-blade Slice and Dice
    # artwork. It is the active buff, not the readiness icon.
    p=P/'signature_atlas_01.png';src.append(('snd',p,crop(Image.open(p),(768,70,1024,640))))
    meta={};sides={}
    for key,source,art in src:
        canvas=Image.new('RGBA',(512,512));canvas.paste(art,(14,(512-art.height)//2))
        # Restrict the side logical viewport to 384x512. Rotate that exact
        # rectangle into a 512x384 top viewport, no warping or independent art.
        top=Image.new('RGBA',(512,512));top.paste(canvas.crop((0,0,384,512)).transpose(Image.Transpose.ROTATE_270),(0,0))
        sides[key]=canvas.crop((0,0,384,512))
        for orient,im in [('side',canvas),('top',top)]:
            stem=f'signature_{key}_{orient}'
            for suffix,texture in (('',im),('_glow',mask(im,key))):
                p=DEST/(stem+suffix+'.tga');texture.save(p);assets[p.relative_to(ROOT/'FifthPoint').as_posix()]=sha256(p.read_bytes()).hexdigest()
            meta[stem]={'source':source.relative_to(ROOT).as_posix(),'size':[512,512],'glow_size':[256,256],'viewport':[384,512] if orient=='side' else [512,384],'transform':'original whole arc; uniform resize, rotated for top','base_sha256':assets[f'textures/identity/{stem}.tga'],'mask_sha256':assets[f'textures/identity/{stem}_glow.tga']}
    assets_path.write_text(json.dumps(assets,indent=2,sort_keys=True)+'\n')
    (ROOT/'tools/signature_metadata.json').write_text(json.dumps(meta,indent=2)+'\n')
    p=ROOT/'tools/theme_manifest.json';m=json.loads(p.read_text());m['identity']={k:v for k,v in m['identity'].items() if not k.startswith('signature_')};m['identity'].update(meta);m['signatureSources']='tools/signature_metadata.json';m['rebuild']='tools/build_authored_arcs.py';p.write_text(json.dumps(m,indent=2)+'\n')
    print('Seven original curved side assets and rotated top counterparts, 512px base, 256px masks.')
if __name__=='__main__':run()
