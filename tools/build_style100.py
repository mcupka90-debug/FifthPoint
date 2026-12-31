#!/usr/bin/env python3
"""Build FifthPoint 1.0 approved painted Rogue identity art.

Uses the exact user-approved original transparent glyphs and crops of the
painted parenthesis aura boards. The aura source boards were preview RGB;
their matte is removed into straight alpha, preserving the original art
without re-rendering. The 0.13.1 engine's power-of-two canvases and normalized
UVs are unchanged. Existing saved positions, shape options and radius
settings require no graphics migration.

Normal rebuild uses only art-source/approved-100. Optional --review-dir
restages originals from the approved visual review directory. Asset hashes
are regenerated at the release level, not in this individual art builder.
"""
from pathlib import Path
from hashlib import sha256
import argparse, json, shutil
import numpy as np
from scipy import ndimage as ndi
from PIL import Image,ImageDraw,ImageFont
from build_identity import normalize,emission,validate,smooth
from build_centered_arcs import viewport,glow
ROOT=Path(__file__).resolve().parents[1]
P=ROOT/'art-source/approved-100'
D=ROOT/'FifthPoint/textures/identity'
QA=ROOT/'tools/theme_qa'
GROUPS=[
 ['ambush','backstab','shank','sinister_strike','mutilate','hemorrhage','eviscerate','rupture','expose_armor','snd'],
 ['ghostly','ghostly_ambush','ghostly_garrote','riposte','remorseless','cold','deathmark','flurry','rush'],
 ['blind','cheap_shot','gouge','kidney_shot','kick','sap','distract','feint','evasion'],
 ['stealth','vanish','sprint','premeditation','prep','poised','boot_knife','venom','garrote']]
KEYS=sum(GROUPS,[])
AURAS={}
def addarc(key,orient,board,box):AURAS[f'signature_{key}_{orient}']=(board,list(box))
a='FifthPoint-Rogue-Warlock-Style-Auras-01.png'
for key,side,top in (
 ('ghostly',(60,9,240,548),(265,131,622,252)),
 ('riposte',(752,9,935,548),(950,137,1305,251)),
 ('ghostly_ambush',(56,560,239,1110),(258,665,635,803)),
 ('ghostly_garrote',(750,557,935,1110),(950,680,1310,800))):
    addarc(key,'side',a,side);addarc(key,'top',a,top)
a='FifthPoint-Rogue-Warlock-Style-Auras-02.png'
for key,side,top in (
 ('remorseless',(166,8,368,510),(493,108,985,251)),
 ('snd',(142,510,363,1113),(492,557,980,686))):
    addarc(key,'side',a,side);addarc(key,'top',a,top)
addarc('boot_knife','top',a,(493,837,980,962))
def hashfile(path):return sha256(path.read_bytes()).hexdigest()
def write(path,data):path.write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')

def stage(review):
    P.mkdir(exist_ok=True,parents=True)
    for k in KEYS:shutil.copyfile(review/'assets'/f'{k}.png',P/f'glyph_{k}.png')
    for stem,(name,box) in AURAS.items():
        im=Image.open(review/name).convert('RGB')
        im.crop(box).save(P/(stem+'.png'))

def arc_matte(img,stem):
    """Infer original dark matte from surrounding pixels. A low-intensity
    luminous wisp remains translucent on pale terrain; opaque blade, hand
    and gravestone details retain their painted body and contrast."""
    rgb=np.array(img.convert('RGB'),dtype=np.float32);h,w,_=rgb.shape
    yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
    X=xx/max(1,w-1);Y=yy/max(1,h-1)
    border=(xx<7)|(xx>=w-7)|(yy<7)|(yy>=h-7)
    lower=(rgb.max(2)<np.quantile(rgb.max(2),.37)+1.5)
    sample=border&lower
    if sample.sum()<90:sample=lower
    design=np.stack([X,Y,X*Y,X*X,Y*Y,np.ones_like(X)],axis=-1)
    med=np.median(rgb[sample],axis=0)
    coeff=np.linalg.lstsq(design[sample],rgb[sample],rcond=None)[0]
    bg=np.clip(design@coeff,med-7,med+7)
    diff=rgb-bg
    delta=np.max(diff,axis=2)
    strength=np.maximum(np.max(np.abs(diff),axis=2)*.82,np.sqrt((diff*diff).mean(2)))
    # Physically meaningful straight alpha: a faint saturated colored line
    # over dark charcoal is likely luminous smoke, not an opaque dark patch.
    # Preserve the source's perceived brightness after unmatting.
    a=np.maximum(np.clip(delta/190.,0.,1.),smooth(strength,11.,113.))*smooth(delta,3.,11.)
    seed=(strength>15.)&(delta>9)
    seed=ndi.binary_closing(seed,iterations=2)
    labs,n=ndi.label(seed)
    sizes=np.bincount(labs.ravel());sizes[0]=0
    kept=sizes[labs]>max(5,int(w*h*.000025))
    vicinity=ndi.binary_dilation(kept,iterations=9)
    # No adjacent title lettering or stray neighbor crop pixels: the
    # coherent shape must be connected to the primary painted stroke.
    main=1+int(np.argmax(sizes[1:]))
    near=ndi.distance_transform_edt(labs!=main)<max(16,h*.04,w*.04)
    a*=vicinity&near
    # Wisps have genuine transparent openings between painted ribbons.
    # Never fill these with the charcoal source matte (it creates black
    # islands on pale ground). Solidity is restored only inside the actual
    # known opaque stone material below.
    # Dark weathered central stone is opaque material; the green ribbons
    # outside it are translucent. Interior polygons stay strictly inside
    # the actual source motif (no external backing).
    if stem in ('signature_remorseless_side','signature_remorseless_top'):
        # Source crops are [166,8,368,510] and [493,108,985,251].
        # Side: small gravestone below green fingers; top: same headstone.
        poly=([(59,270),(70,258),(86,249),(107,258),(122,280),(116,309),(99,331),(85,325),(67,306)]
               if stem.endswith('_side') else [(232,73),(249,63),(266,62),(284,74),(290,99),(279,119),(258,121),(235,108)])
        pm=Image.new('L',(w,h));ImageDraw.Draw(pm).polygon(poly,fill=255)
        a=np.maximum(a,ndi.gaussian_filter(np.asarray(pm,dtype=np.float32)/255,1.2))
    a=np.where(a>.022,a,0.)
    fg=np.clip((rgb-bg*(1-a[:,:,None]))/np.maximum(.05,a[:,:,None]),0,255)
    fg=np.where(a[:,:,None]>.007,fg,0.)
    art=Image.fromarray(np.round(np.dstack((fg,a*255))).astype('uint8'),'RGBA')
    bb=art.getchannel('A').point(lambda x:255 if x>8 else 0).getbbox()
    if not bb:raise ValueError('empty approved art')
    l,t,r,b=bb
    return art.crop((max(0,l-2),max(0,t-2),min(w,r+2),min(h,b+2)))

def glyph_art(source):
    ar=np.array(Image.open(source).convert('RGBA'));a=ar[:,:,3]
    assert (a<8).mean()>.09 and a.min()==0
    ar[a<=3]=0
    return Image.fromarray(ar,'RGBA')

def build():
    meta={};arc_meta={};srcs=ROOT/'tools/identity_sources.json';entries=json.loads(srcs.read_text());entries.pop('crusader',None)
    for f in D.glob('glyph_crusader*.tga'):f.unlink()
    for f in D.glob('signature_*.tga'):f.unlink()
    for i,group in enumerate(GROUPS,1):
        for k in group:
            stem='glyph_'+k;source=P/(stem+'.png');art=glyph_art(source)
            tex=normalize(art,(256,256));mask=emission(tex)
            base_path=D/(stem+'.tga');mask_path=D/(stem+'_glow.tga')
            tex.save(base_path);mask.save(mask_path)
            bs=validate(base_path,(256,256));gs=validate(mask_path,(128,128),True)
            assert gs['alphaCoverage']<bs['alphaCoverage'],stem
            entry=entries[k]
            entry.update({'artSource':source.relative_to(ROOT/'art-source').as_posix(),'approvedConcept':True,'approvedBoard':f'FifthPoint-Rogue-Warlock-Style-0{i}.png','assetUse':'user-approved original painted interpretation of actual Forever Rogue spell motif; no Blizzard icon pixels'})
            for obsolete in ('sourceCrop','atlasGrid','atlasCell','boardCrop','previousArtSource','artRevision'):entry.pop(obsolete,None)
            meta[stem]={'source':source.relative_to(ROOT).as_posix(),'approved_board':entry['approvedBoard'],'source_sha256':hashfile(source),'base':bs,'glow':gs,'referenceSpellID':entry.get('spellID'),'palette':entry.get('identityPalette'),'transform':'true-alpha source, centered uniform scale, original RGB; registered half-size localized glow'}
    for stem,(board,box) in AURAS.items():
        source=P/(stem+'.png');key,orient=stem[len('signature_'):].rsplit('_',1)
        art=arc_matte(Image.open(source),stem)
        tex=viewport(art,orient);mask=glow(tex,key)
        base_path=D/(stem+'.tga');mask_path=D/(stem+'_glow.tga')
        tex.save(base_path);mask.save(mask_path)
        bs=validate(base_path,(512,512));gs=validate(mask_path,(256,256),True)
        assert gs['alphaCoverage']<bs['alphaCoverage'],stem
        meta[stem]={'source':source.relative_to(ROOT).as_posix(),'approved_board':board,'board_crop':box,'source_sha256':hashfile(source),'base':bs,'glow':gs}
        arc_meta[stem]=dict(meta[stem],size=[512,512],glow_size=[256,256],viewport=[384,512] if orient=='side' else [512,192],transform='exact user-approved painted parenthesis or top-only arch; unmatte and uniform scale only; identical normalized UV registration',base_sha256=bs['sha256'],mask_sha256=gs['sha256'])
    expected={f'{name}{suffix}.tga' for name in meta for suffix in ('','_glow')}
    assert expected=={p.name for p in D.glob('*.tga')},'Unexpected or missing runtime art'
    assert len(KEYS)==37 and len(AURAS)==13 and len(expected)==100
    write(srcs,entries);write(ROOT/'tools/signature_metadata.json',arc_meta)
    opener={k:(arc_meta[k] if k in arc_meta else meta[k]) for k in meta if ('ghostly_ambush' in k or 'ghostly_garrote' in k)}
    write(ROOT/'tools/opener_metadata.json',opener)
    manifest=ROOT/'tools/theme_manifest.json';m=json.loads(manifest.read_text())
    m['identity']={k:v for k,v in m['identity'].items() if not k.startswith(('signature_','glyph_'))}
    m['identity'].update(meta);m['signatureSources']='tools/signature_metadata.json';m['identitySources']='tools/identity_sources.json'
    m['rebuild']='tools/build_style100.py'
    m['artwork']='Exact independently authored 1.0 approved original Warlock-style Rogue glyphs and thin parenthesis/top painted auras; no Blizzard icon pixels.'
    m.pop('postProcess',None);write(manifest,m)
    print(f'Validated {len(KEYS)} glyphs, {len(AURAS)} arc assets, {len(expected)} runtime TGA files. Identity decoded {sum(f.stat().st_size for f in D.glob("*.tga"))/2**20:.1f} MiB.')

def review():
    QA.mkdir(exist_ok=True,parents=True)
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',14);big=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',18)
    for ix in range(0,len(KEYS),20):
        ks=KEYS[ix:ix+20];rows=(len(ks)+4)//5
        sheet=Image.new('RGB',(1100,rows*208+42),'#24252a');d=ImageDraw.Draw(sheet);d.text((12,8),f'1.0 APPROVED GLYPHS / actual TGA base / 33 & 48 px / {ix//20+1}',font=big,fill='#e8dfcb')
        for i,k in enumerate(ks):
            x=i%5*220;y=i//5*208+40
            d.text((x+110,y+4),k.replace('_',' ').upper(),font=font,fill='white',anchor='mt')
            pic=Image.open(D/('glyph_'+k+'.tga')).convert('RGBA')
            for j,bg in enumerate(('#17191e','#b9ac8f')):
                X=x+3+j*109; Y=y+25
                d.rectangle((X,Y,X+104,Y+178),fill=bg)
                for pos,size in [((X+1,Y+4),102),((X+8,Y+116),33),((X+50,Y+110),48)]:
                    spr=pic.resize((size,size),Image.Resampling.LANCZOS);sheet.paste(spr,pos,spr)
        sheet.save(QA/f'FifthPoint-100-Glyphs-{ix//20+1}.png')
    aura_keys=list(dict.fromkeys(k[len('signature_'):].rsplit('_',1)[0] for k in AURAS))
    sheet=Image.new('RGB',(1230,len(aura_keys)*245+42),'#24252a');d=ImageDraw.Draw(sheet);d.text((12,8),'1.0 APPROVED AURAS / actual renderer viewport / dark and light',font=big,fill='#e8dfcb')
    for i,k in enumerate(aura_keys):
        y=i*245+40
        d.text((6,y+3),k.replace('_',' ').upper(),font=font,fill='white')
        for j,bg in enumerate(('#15171b','#b9ac8f')):
            x=4+j*615
            d.rectangle((x,y+24,x+607,y+242),fill=bg)
            for orient,view,xy,display in [('side',(0,0,384,512),(x+34,y+33),(150,200)),('top',(0,0,512,192),(x+238,y+75),(126,47))]:
                f=D/f'signature_{k}_{orient}.tga'
                if not f.exists():continue
                pic=Image.open(f).convert('RGBA').crop(view).resize(display,Image.Resampling.LANCZOS);sheet.paste(pic,xy,pic)
                d.text((xy[0]+display[0]+8,xy[1]+display[1]//2),orient.upper(),font=font,fill='#e2d7bf' if j==0 else '#44392b')
    sheet.save(QA/'FifthPoint-100-Auras.png')

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--review-dir',type=Path);args=parser.parse_args()
    if args.review_dir:stage(args.review_dir)
    build();review()
if __name__=='__main__':main()
