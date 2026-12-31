#!/usr/bin/env python3
"""Build the revised three-dimensional Gouge glyph and UV-registered glow.

Only the Gouge base texture, mask and their metadata are changed.
The authored transparent source is retained alongside the approved 0.13 art.
"""
from pathlib import Path
from hashlib import sha256
import json
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from build_identity import normalize,emission,validate,smooth
ROOT=Path(__file__).resolve().parents[1]
P=ROOT/'art-source/approved-013'
D=ROOT/'FifthPoint/textures/identity'
QA=ROOT/'tools/theme_qa'
SOURCE=P/'glyph_gouge_0131.png'
ORIGINAL=P/'glyph_gouge.png'

def hashfile(path):return sha256(path.read_bytes()).hexdigest()
def read(path):return json.loads(path.read_text())
def write(path,data):path.write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')

def build():
    art=Image.open(SOURCE).convert('RGBA')
    raw=np.array(art,dtype=np.float32)
    assert raw[:,:,3].min()==0 and (raw[:,:,3]<8).mean()>.15,'transparent source required'
    # Preserve solid material and paint contours, clearing only exceptionally
    # low alpha matte noise outside the glyph. No RGB chroma key or flattening.
    raw[:,:,3]*=smooth(raw[:,:,3],4.,22.)
    raw[raw[:,:,3]<=3]=0
    art=Image.fromarray(np.round(raw).astype('uint8'),'RGBA')
    tex=normalize(art,(256,256));mask=emission(tex)
    base_path=D/'glyph_gouge.tga';mask_path=D/'glyph_gouge_glow.tga'
    tex.save(base_path);mask.save(mask_path)
    stats=validate(base_path,(256,256));glow_stats=validate(mask_path,(128,128),True)
    assert glow_stats['alphaCoverage'] < stats['alphaCoverage']
    source_rel=SOURCE.relative_to(ROOT).as_posix()
    revision={'source':source_rel,'source_sha256':hashfile(SOURCE),'base':stats,'glow':glow_stats,'referenceSpellID':11286,'palette':'red','revision':'0.13.1 requested stronger beveled steel, depth, crimson slash; independent original transparent artwork', 'previous_source':ORIGINAL.relative_to(ROOT).as_posix(),'transform':'true alpha cleaned and uniform centered scale; no distortion; same normalized UV localized glow'}
    p=ROOT/'tools/identity_sources.json';data=read(p);entry=data['gouge']
    entry.update({'artSource':SOURCE.relative_to(ROOT/'art-source').as_posix(),'previousArtSource':ORIGINAL.relative_to(ROOT/'art-source').as_posix(),'artRevision':'0.13.1 red/steel dimensional Gouge glyph'})
    entry.pop('sourceCrop',None)
    write(p,data)
    p=ROOT/'tools/theme_manifest.json';m=read(p);m['identity']['glyph_gouge']=revision
    m['rebuild']='tools/build_approved_013.py (includes tools/build_gouge_0131.py)'
    write(p,m)
    p=ROOT/'tools/assets.json';m=read(p)
    for f in (base_path,mask_path):m[f.relative_to(ROOT/'FifthPoint').as_posix()]=hashfile(f)
    write(p,dict(sorted(m.items())))
    print('Gouge revised:',stats,glow_stats)

def qa():
    from build_approved_013 import extract_matte
    QA.mkdir(exist_ok=True,parents=True)
    old=normalize(extract_matte(Image.open(ORIGINAL),'glyph','glyph_gouge'))
    current=Image.open(D/'glyph_gouge.tga').convert('RGBA')
    related=[('Gouge 0.13.0',old),('Gouge 0.13.1',current),('Rupture',Image.open(D/'glyph_rupture.tga').convert('RGBA')),('Ambush',Image.open(D/'glyph_ambush.tga').convert('RGBA'))]
    W,H=880,590;sheet=Image.new('RGB',(W,H),'#21252a');d=ImageDraw.Draw(sheet)
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',14);big=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',21)
    d.text((W//2,13),'FIFTH POINT — GOUGE / 0.13.1 revision',font=big,fill='#e8dfcb',anchor='mt')
    for i,(name,s) in enumerate(related):
        x=i*220
        d.text((x+110,53),name,font=font,fill='white',anchor='mt')
        for j,bg in enumerate(('#17191e','#b9ac8f')):
            y=76+j*251
            d.rectangle((x+3,y,x+216,y+245),fill=bg)
            bigview=s.resize((166,166),Image.Resampling.LANCZOS);sheet.paste(bigview,(x+27,y+4),bigview)
            for k,size in enumerate((33,48)):
                mini=s.resize((size,size),Image.Resampling.LANCZOS);sheet.paste(mini,(x+37+k*100,y+198-size//2),mini)
                d.text((x+53+k*105,y+228),f'{size}px',font=font,fill='#b9ac8f' if j==0 else '#44392b',anchor='mt')
    sheet.save(QA/'FifthPoint-0131-Gouge.png')
if __name__=='__main__':build();qa()
