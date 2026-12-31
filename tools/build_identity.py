#!/usr/bin/env python3
"""LEGACY authoring reference (pre-0.11.7). Do not run against the current release;
use build_proc_signatures.py for the six new signature atlases.

Build original FifthPoint 1.0 identity glyphs and verify complete media.

Artwork inputs live in art-source and are original concept plates only. Private
game-icon reference thumbnails are NOT required or distributed; source URLs
and exact Forever spell IDs are documented in tools/identity_sources.json.

Reproduce glyphs:
  python tools/build_identity.py --root .
Reproduce signatures from original plates independently:
  python tools/build_signatures.py --source art-source --out asset-staging/signatures --reference-map tools/identity_sources.json
  python tools/build_identity.py --root . --signature-stage asset-staging/signatures

The optional --screenshot parameter accepts a local pale game-terrain picture
for QA, never embedded in addon/runtime assets. Pillow, numpy, scipy.
"""
from pathlib import Path
import argparse, json, hashlib, subprocess, sys, shutil
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy import ndimage as ndi

KEYS='sinister_strike backstab shank ghostly ambush garrote hemorrhage mutilate eviscerate rupture deathmark expose_armor blind gouge sap cheap_shot kidney_shot kick distract feint evasion sprint vanish stealth prep premeditation cold snd flurry rush riposte remorseless poised venom boot_knife crusader'.split()
SIGNATURES='riposte ghostly remorseless snd rush premeditation deathmark cold flurry evasion vanish stealth poised venom boot_knife crusader sprint'.split()
THEMES=('Horde','Alliance','Neutral')
COMBO=('combo_on.tga','combo_off.tga','combo_on_glow.tga')
def hashfile(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def smooth(a,lo,hi):
    t=np.clip((a-lo)/(hi-lo),0.,1.);return t*t*(3.-2.*t)
def rgba_atlas(tile):
    """Isolate an original painted asset from true-alpha or flat neutral plate.
    True-alpha source art: retain pigment and edge, reject haze. Opaque source:
    locally fit smooth neutral background from surrounding border, extract by
    pixelwise color difference, retain enclosed metal/cloth details, mask in
    alpha and decontaminate only the original matte edge."""
    ar=np.array(tile.convert('RGBA'),dtype=np.float32);rgb=ar[:,:,:3];a=ar[:,:,3];h,w=a.shape
    if (a<12).mean()>.04 and a.min()<10:
        af=a*smooth(a,6.,25.)
        # Discard faint broad mist or source canvas wash; leave painted wisps.
        af=np.where(af>3.,af,0.)
        ar[:,:,3]=af;ar[af==0,:3]=0.
        return Image.fromarray(np.round(ar).astype('uint8'),'RGBA')
    yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
    X=xx/max(1,w-1);Y=yy/max(1,h-1)
    border=(xx<8)|(xx>w-9)|(yy<8)|(yy>h-9)
    samples=rgb[border];median=np.median(samples,axis=0)
    # A softly varying source matte (including accepted charcoal preview)
    # is inferred only from neutral border pixels, not painted elements.
    near=np.max(np.abs(samples-median),axis=1)<16.
    if near.sum()>35:
        design=np.stack([X,Y,np.ones_like(X)],axis=-1)
        coeff=np.linalg.lstsq(design[border][near],samples[near],rcond=None)[0]
        bg=design@coeff
        bg=np.clip(bg,median-11,median+11)
    else:bg=np.broadcast_to(median,rgb.shape)
    diff=np.sqrt(((rgb-bg)**2).mean(axis=-1))
    # Strong contrast and local edge paint. Mild opacity allows real smoke,
    # fabric and magical wisps but does not permit opaque rectangular matte.
    contrast=smooth(diff,10.,35.)
    seed=(diff>25.)
    seed=ndi.binary_closing(seed,iterations=1)
    labels,_=ndi.label(seed)
    sizes=np.bincount(labels.ravel());sizes[0]=0
    kept=sizes[labels]>6
    vicinity=ndi.binary_dilation(kept,iterations=4)
    af=contrast*vicinity
    # Keep dark metal facets inside a filled outline, but not large airy
    # openings between slashes and inside crescent symbols.
    holes=ndi.binary_fill_holes(kept)&~kept
    hlabels,_=ndi.label(holes);counts=np.bincount(hlabels.ravel());counts[0]=0
    small=(counts[hlabels]>0)&(counts[hlabels]<max(100,kept.sum()*.19))
    af=np.maximum(af,ndi.gaussian_filter(small.astype(np.float32),.6))
    af=np.where(af>.019,af,0.)
    # Unmatte original antialiased edge; unlike glow, pixel alpha owns the
    # visual boundary. There is deliberately no artificial black outline.
    fg=np.clip((rgb-bg*(1-af[:,:,None]))/np.maximum(.24,af[:,:,None]),0,255)
    fg=np.where(af[:,:,None]>.007,fg,0.)
    return Image.fromarray(np.round(np.dstack((fg,af*255))).astype('uint8'),'RGBA')
def normalize(im,dims=(256,256)):
    bbox=im.getchannel('A').point(lambda p:255 if p>8 else 0).getbbox()
    if not bbox:raise ValueError('empty art after matte removal')
    l,t,r,b=bbox;im=im.crop((max(0,l-2),max(0,t-2),min(im.width,r+2),min(im.height,b+2)))
    w,h=dims;scale=min((w-24)/im.width,(h-24)/im.height)
    target=im.resize((max(1,round(im.width*scale)),max(1,round(im.height*scale))),Image.Resampling.LANCZOS)
    out=Image.new('RGBA',dims);out.alpha_composite(target,((w-target.width)//2,(h-target.height)//2))
    arr=np.array(out);arr[arr[:,:,3]<=3]=0
    return Image.fromarray(arr,'RGBA')
def emission(im):
    """Restrained, local normal-BLEND intensity overlay, not broad bloom.
    Same normalized UV, half-resolution RGBA white."""
    ar=np.array(im,dtype=np.float32)/255.;rgb=ar[:,:,:3];a=ar[:,:,3]
    l=rgb@np.array([.2126,.7152,.0722],dtype=np.float32)
    value=rgb.max(axis=-1);chroma=value-rgb.min(axis=-1)
    p=.53*l+.47*value
    opaque=p[a>.8];threshold=max(.46,float(np.quantile(opaque,.72))) if opaque.size else .54
    strength=smooth(p,threshold,.98)*a
    # Colorful paint accents can contribute at modest strength, metallic
    # edges stronger. No light appears outside the original sprite.
    accent=smooth(chroma,.35,.72)*smooth(value,.50,.92)*a*.18
    final=np.maximum(strength,accent);alpha=np.rint(np.minimum(.68,final*.68)*255).astype('uint8')
    g=Image.fromarray(alpha,'L').resize((im.width//2,im.height//2),Image.Resampling.LANCZOS)
    g=g.point(lambda p:0 if p<=2 else min(p,174))
    out=Image.new('RGBA',g.size,(255,255,255,0));out.putalpha(g);return out
def tile_source(im,entry):
    if 'sourceCrop' in entry:return im.crop(tuple(entry['sourceCrop']))
    col,row=entry['atlasCell'];cols,rows=entry['atlasGrid']
    # Cells include transparent gutters. Specific regenerated tiles may
    # have a custom sourceCrop to preserve their silhouette exactly.
    return im.crop((round(col*im.width/cols),round(row*im.height/rows),round((col+1)*im.width/cols),round((row+1)*im.height/rows)))
def validate(path,dim,mask=False):
    im=Image.open(path);ar=np.array(im);data=path.read_bytes()
    assert im.mode=='RGBA' and im.size==dim,(path,im.mode,im.size,dim)
    assert data[2]==2 and data[16]==32,(path,'TGA header')
    a=ar[:,:,3];assert a.min()==0 and a.max()>7,(path,'alpha')
    assert (a[0,:]==0).all() and (a[-1,:]==0).all() and (a[:,0]==0).all() and (a[:,-1]==0).all(),(path,'transparent gutters')
    assert (a==0).mean()>.08,(path,'empty transparent negative space')
    if mask:
        assert (ar[:,:,:3]==255).all(),path
        assert a.max()<=176,path
    return {'size':list(dim),'alphaCoverage':round(float((a>8).mean()),4),'maxAlpha':int(a.max()),'sha256':hashfile(path)}
def composite_tint(base,mask,rgb,alpha=.27):
    color=tuple(round(c*255) for c in rgb)
    layer=Image.new('RGBA',base.size,(*color,0));layer.putalpha(mask.getchannel('A').resize(base.size,Image.Resampling.BILINEAR).point(lambda x:round(x*alpha)))
    result=base.copy();result.alpha_composite(layer);return result
def style_qa(root,entries,screenshot=None,available=False):
    path=root/'FifthPoint/textures/identity';q=root/'tools/theme_qa';q.mkdir(exist_ok=True,parents=True)
    font=lambda n:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',n)
    bold=lambda n:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',n)
    keys=[k for k in KEYS if (path/f'glyph_{k}.tga').exists()]
    if screenshot:
        # Pale Salt Flats terrain cropped away from the character/UI, solely QA.
        shot=Image.open(screenshot).convert('RGB');bg=shot.crop((int(shot.width*.79),int(shot.height*.17),int(shot.width*.98),int(shot.height*.44)))
    else:bg=Image.new('RGB',(180,160),'#dcc8b3')
    # Two combined gallery plates: medium icon + accurate 33/48 texture pixel test.
    for index in range(0,len(keys),18):
        ks=keys[index:index+18];cols=6;cw=218;ch=212;rows=(len(ks)+cols-1)//cols
        img=Image.new('RGB',(cols*cw,rows*ch+52),'#20242c');d=ImageDraw.Draw(img)
        d.text((img.width//2,11),f'FIFTH POINT — SPELL IDENTITY GALLERY {index//18+1}',font=bold(22),fill='#f3d9b7',anchor='mt')
        for i,k in enumerate(ks):
            x=i%cols*cw;y=i//cols*ch+50;name=entries[k]['spellName']
            d.text((x+cw//2,y+5),name,font=bold(13),anchor='mt',fill='#f6ead7')
            base=Image.open(path/f'glyph_{k}.tga').convert('RGBA');mask=Image.open(path/f'glyph_{k}_glow.tga').convert('RGBA')
            sprite=composite_tint(base,mask,entries[k]['identityPaletteRGB'])
            panel=Image.new('RGBA',(cw-10,108),'#3b3d42');s=sprite.resize((106,106),Image.Resampling.LANCZOS);panel.alpha_composite(s,((panel.width-106)//2,1))
            img.paste(panel.convert('RGB'),(x+5,y+24))
            for z,kind in enumerate(('pale','dark')):
                bgp=(bg.resize((104,59),Image.Resampling.LANCZOS) if kind=='pale' else Image.new('RGB',(104,59),'#252731')).convert('RGBA')
                for ix,size in enumerate((33,48)):
                    small=sprite.resize((size,size),Image.Resampling.LANCZOS);cx=25 if ix==0 else 76
                    bgp.alpha_composite(small,(cx-size//2,(59-size)//2))
                img.paste(bgp.convert('RGB'),(x+5+z*104,y+136))
            d.text((x+57,y+199),'pale • 33/48 px',font=font(10),anchor='mt',fill='#d2c2aa')
            d.text((x+163,y+199),'dark • 33/48 px',font=font(10),anchor='mt',fill='#d2c2aa')
        img.save(q/f'Identity-Glyphs-{index//18+1:02}.png')

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--root',type=Path,default=Path(__file__).resolve().parents[1])
    parser.add_argument('--signature-stage',type=Path)
    parser.add_argument('--screenshot',type=Path)
    parser.add_argument('--available',action='store_true',help='Temporary QA: build only existing plate files; no manifest/pruning')
    args=parser.parse_args();root=args.root.resolve()
    identity=root/'FifthPoint/textures/identity';identity.mkdir(exist_ok=True,parents=True)
    art=root/'art-source';entries=json.loads((root/'tools/identity_sources.json').read_text())
    sourcecache={};records={}
    for k in KEYS:
        e=entries[k];plate=art/e['artSource']
        if not plate.exists() and args.available:continue
        if not plate.exists():raise FileNotFoundError(plate)
        if plate not in sourcecache:sourcecache[plate]=Image.open(plate).convert('RGBA')
        crop=tile_source(sourcecache[plate],e)
        base=normalize(rgba_atlas(crop));mask=emission(base)
        fn=identity/f'glyph_{k}.tga';mp=identity/f'glyph_{k}_glow.tga'
        base.save(fn);mask.save(mp)
        stats=validate(fn,(256,256));ms=validate(mp,(128,128),True)
        assert ms['alphaCoverage']<stats['alphaCoverage'],k
        records[fn.stem]={'source':e['artSource'],'referenceSpellID':e['spellID'],'palette':e['identityPalette'],'base':stats,'glow':ms}
    style_qa(root,entries,args.screenshot,args.available)
    if args.available:
        print(f'Partial review only: {len(records)*2} glyph files. No manifest or deletion.');return
    if args.signature_stage:
        stage=args.signature_stage.resolve()
        for source in stage.glob('signature_*.tga'):shutil.copyfile(source,identity/source.name)
        if (stage/'signature_metadata.json').exists():shutil.copyfile(stage/'signature_metadata.json',root/'tools/signature_metadata.json')
        if (stage/'signature-qa.png').exists():shutil.copyfile(stage/'signature-qa.png',root/'tools/theme_qa/Identity-Signatures.png')
    # Every precise runtime mapping must resolve to original base + mask.
    expected={f'glyph_{k}{suffix}.tga' for k in KEYS for suffix in ('','_glow')}
    for k in SIGNATURES:
        for orient,dim in (('side',(128,256)),('top',(256,128))):
            stem=f'signature_{k}_{orient}'
            expected|={stem+'.tga',stem+'_glow.tga'}
            stats=validate(identity/(stem+'.tga'),dim)
            ms=validate(identity/(stem+'_glow.tga'),(dim[0]//2,dim[1]//2),True)
            assert ms['alphaCoverage']<stats['alphaCoverage'],stem
            records[stem]={'palette':entries[k]['identityPalette'],'base':stats,'glow':ms}
    assert set(p.name for p in identity.glob('*.tga'))==expected,'unexpected/missing identity sprites'
    assert len(expected)==140 and len(records)==70
    # New resource assets have a single style. Rebuild them and apply
    # the final contrast grade to the four requested glyphs.
    for script in ('build_combo.py','build_timer.py','refine_contrast.py'):
        subprocess.run([sys.executable,str(root/'tools'/script)],check=True)
    for key in ('ghostly','backstab','rupture','expose_armor'):
        stem='glyph_'+key
        records[stem]['base']=validate(identity/(stem+'.tga'),(256,256))
        records[stem]['glow']=validate(identity/(stem+'_glow.tga'),(128,128),True)
    combo={}
    for p in (root/'FifthPoint/textures/resource').glob('*.tga'):
        combo[p.relative_to(root/'FifthPoint').as_posix()]={'size':list(Image.open(p).size),'sha256':hashfile(p)}
    # Regenerate release media manifest from actual runtime files. There is
    # no game-icon bitmap anywhere in this source or the player archive.
    media={}
    for p in (root/'FifthPoint').rglob('*'):
        if p.is_file() and (p.suffix.lower() in ('.tga','.ogg','.blp') or p.name=='LICENSE'):
            media[p.relative_to(root/'FifthPoint').as_posix()]=hashfile(p)
    assert len([p for p in media if p.startswith('textures/identity/')])==140
    assert len([p for p in media if p.startswith('textures/resource/')])==17
    (root/'tools/assets.json').write_text(json.dumps(dict(sorted(media.items())),indent=2)+'\n')
    (root/'tools/theme_manifest.json').write_text(json.dumps({'artwork':'One spell-specific identity set, original painted interpretations of familiar icon color/motif; no Blizzard icon bitmap pixels included.','identity':records,'unifiedResource':combo,'identitySources':'tools/identity_sources.json','signatureSources':'tools/signature_metadata.json','artSourceDirectory':'art-source','rebuild':'tools/build_identity.py and tools/build_signatures.py'},indent=2)+'\n')
    print(f'Validated 140 identity assets ({len(KEYS)} glyph + {len(SIGNATURES)} side/top signatures, each with a registered half-size white mask) and 17 unified resource/timer assets. {len(media)} hashed runtime media files.')

if __name__=='__main__':main()
