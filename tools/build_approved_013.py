#!/usr/bin/env python3
"""Build original FifthPoint 0.13 glyphs and signatures from approved boards.

Each source crop is the precise approved illustration, not AI redrawn.
RGB concept plate is de-matted into straight alpha, keeping painted
metal facets and subtle translucent smoke. Runtime image geometry and
UV-registered glow masks match the existing 0.12 renderer.
Run `python tools/build_approved_013.py` from source checkout; optional
`--boards /path/to/visual-review` restages all original approved crops.
"""
from pathlib import Path
from hashlib import sha256
import argparse, json
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from scipy import ndimage as ndi
from build_identity import normalize, emission, validate, smooth
from build_centered_arcs import viewport, glow
ROOT=Path(__file__).resolve().parents[1]
P=ROOT/'art-source/approved-013'
D=ROOT/'FifthPoint/textures/identity'
QA=ROOT/'tools/theme_qa'
BOARD_CROPS={}
def addrow(board,keys,yl,yh,W):
    for i,k in enumerate(keys):
        if not k:continue
        # margins not clipped: complete source cell width, excluding only board captions.
        BOARD_CROPS['glyph_'+k]=(board,[round(i*W/len(keys)),yl,round((i+1)*W/len(keys)),yh])
def addarc(key,orient,board,box):
    BOARD_CROPS[f'signature_{key}_{orient}']=(board,list(box))
a='FifthPoint-01-Attacks.png'
addrow(a,['ambush','backstab','shank','sinister_strike','mutilate'],0,320,1983)
addrow(a,['hemorrhage','eviscerate','rupture','expose_armor','snd'],386,698,1983)
a='FifthPoint-02-Procs.png'
addrow(a,['ghostly','ghostly_ambush','ghostly_garrote','riposte','remorseless'],0,315,1983)
addrow(a,[None,'cold','deathmark','flurry','rush'],382,694,1983)
a='FifthPoint-03-Control.png'
addrow(a,['blind','cheap_shot','gouge'],0,318,1308)
addrow(a,['kidney_shot','kick','sap'],391,692,1308)
addrow(a,['distract','feint','evasion'],771,1065,1308)
a='FifthPoint-04-Stealth-Utility.png'
addrow(a,['stealth','vanish','sprint'],0,329,1312)
addrow(a,['premeditation','prep','poised'],394,710,1312)
addrow(a,['boot_knife','venom','garrote'],780,1088,1312)
a='FifthPoint-Distinct-Parenthesis-Auras-1.png'
for key,side,top in (
 ('ghostly',(44,20,249,540),(282,136,617,242)),
 ('riposte',(745,20,956,540),(978,136,1328,245)),
 ('ghostly_ambush',(46,578,244,1103),(280,675,618,802)),
 ('remorseless',(745,578,940,1103),(980,683,1328,803))):
    addarc(key,'side',a,side);addarc(key,'top',a,top)
a='FifthPoint-Distinct-Parenthesis-Auras-2.png'
for key,side,top in (
 ('snd',(43,31,242,680),(225,108,590,251)),
 ('ghostly_garrote',(1269,32,1491,681),(1459,96,1839,246))):
    addarc(key,'side',a,side);addarc(key,'top',a,top)
addarc('boot_knife','top',a,(687,88,1193,256))

def extract_matte(img,kind,stem):
    """Estimate charcoal matte from the darker surrounding samples. Preserve
    light/colored smoke via a low alpha threshold; fill small internal dark
    facets but leave open crescent centers, spaces between blades and wisps."""
    rgb=np.array(img.convert('RGB'),dtype=np.float32);h,w,_=rgb.shape
    yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
    X=xx/max(1,w-1);Y=yy/max(1,h-1)
    # Calculate robust locally fitted dark plate. Board has mild vignette.
    border=(xx<7)|(xx>=w-7)|(yy<7)|(yy>=h-7)
    lower=(rgb.max(2)<np.quantile(rgb.max(2),.37)+1.5)
    sample=border&lower
    if sample.sum()<90:sample=lower
    design=np.stack([X,Y,X*Y,X*X,Y*Y,np.ones_like(X)],axis=-1)
    med=np.median(rgb[sample],axis=0)
    coeff=np.linalg.lstsq(design[sample],rgb[sample],rcond=None)[0]
    bg=np.clip(design@coeff,med-9,med+9)
    diff=rgb-bg
    # Channel maximum is especially useful for purple, red and green wisps
    # which are optically strong but can have low average luminance.
    strength=np.maximum(np.max(np.abs(diff),axis=2)*.82,np.sqrt((diff*diff).mean(2)))
    delta=np.max(rgb-bg,axis=2)
    s=smooth(strength,4.,100. if kind=='signature' else 48.)
    if kind=='signature':
        # Electrosmoke is emissive/translucent, not dark cloth. Recover the
        # brighter source pigment when applied to a pale field.
        s=np.maximum(s,np.clip(delta/255.,0.,1.))
    # Suppress near-neutral matte residuals, keeping truly colored smoke.
    sat=(rgb.max(2)-rgb.min(2))-(bg.max(2)-bg.min(2))
    faint=smooth(delta,4.,16.)*smooth(sat,4.,17.)
    s=np.maximum(s,faint*.44)
    seed=(strength>15.)&(delta>9)
    seed=ndi.binary_closing(seed,iterations=2 if kind=='signature' else 4)
    labs,n=ndi.label(seed)
    sizes=np.bincount(labs.ravel());sizes[0]=0
    kept=sizes[labs]>max(5,int(w*h*.000025))
    vicinity=ndi.binary_dilation(kept,iterations=6 if kind=='signature' else 5)
    a=s*vicinity
    if kind=='signature':
        # One continuous authored arc only. Detached letters and fragments
        # of neighboring top crops must not survive the source crop. Keep
        # tiny smoke filaments only near the main silhouette.
        main_label=1+int(np.argmax(sizes[1:]))
        close_to_main=ndi.distance_transform_edt(labs!=main_label)<max(12,h*.035,w*.035)
        a*=close_to_main
    holes=ndi.binary_fill_holes(kept)&~kept
    hlabels,_=ndi.label(holes);counts=np.bincount(hlabels.ravel());counts[0]=0
    small=(counts[hlabels]>0)&(counts[hlabels]<max(100,kept.sum()*.16))
    if kind=='glyph':
        a=np.maximum(a,ndi.gaussian_filter(small.astype(np.float32),.6))
    else:
        a=np.maximum(a,ndi.gaussian_filter((small&close_to_main).astype(np.float32),.6)*.65)
    # Strong black objects should not become see-through just because they
    # share the charcoal matte. Only enclosed dark facets are filled above.
    if stem in ('signature_remorseless_side','signature_remorseless_top'):
        # The approved icon includes an actual solid gravestone, unlike
        # the surrounding smoke. Keep its dark interior opaque. Coordinates
        # refer to the unscaled approved crop and stay inside the stone.
        poly=[(67,238),(83,210),(99,206),(117,213),(125,236),(112,267),(92,282),(77,268)] if stem.endswith('_side') else [(126,51),(141,34),(155,32),(173,44),(167,65),(156,76),(140,76),(127,67)]
        pm=Image.new('L',(w,h));ImageDraw.Draw(pm).polygon(poly,fill=255)
        a=np.maximum(a,ndi.gaussian_filter(np.asarray(pm,dtype=np.float32)/255,1.))
    a=np.where(a>.022,a,0.)
    # Exact edge unmatting: if composite returns to dark plate it recreates
    # the source image, while no opaque dark plate appears on pale terrain.
    fg=np.clip((rgb-bg*(1-a[:,:,None]))/np.maximum(.075,a[:,:,None]),0,255)
    fg=np.where(a[:,:,None]>.007,fg,0.)
    art=Image.fromarray(np.round(np.dstack((fg,a*255))).astype('uint8'),'RGBA')
    bb=art.getchannel('A').point(lambda x:255 if x>8 else 0).getbbox()
    if not bb:raise ValueError('empty approved art')
    l,t,r,b=bb
    return art.crop((max(0,l-2),max(0,t-2),min(w,r+2),min(h,b+2)))

def hashfile(path):return sha256(path.read_bytes()).hexdigest()
def stage(boards):
    P.mkdir(exist_ok=True,parents=True)
    for stem,(name,box) in BOARD_CROPS.items():
        src=Image.open(boards/name).convert('RGB')
        src.crop(box).save(P/(stem+'.png'))
    # No Crusader cell is staged, archived or built by the new workflow.

def build():
    meta={};srcs=ROOT/'tools/identity_sources.json';entries=json.loads(srcs.read_text());entries.pop('crusader',None)
    glyphs={k for k in BOARD_CROPS if k.startswith('glyph_')}
    auth_arc={}
    manifest=ROOT/'tools/theme_manifest.json';m=json.loads(manifest.read_text())
    m['identity']={k:v for k,v in m['identity'].items() if not k.startswith(('signature_','glyph_'))}
    for path in D.glob('glyph_crusader*.tga'):path.unlink()
    for path in D.glob('signature_*.tga'):path.unlink()
    for stem,(board,box) in BOARD_CROPS.items():
        source=P/(stem+'.png')
        art=extract_matte(Image.open(source), 'glyph' if stem.startswith('glyph_') else 'signature',stem)
        if stem.startswith('glyph_'):
            key=stem[6:]
            tex=normalize(art,(256,256));mask=emission(tex)
            entry=entries.setdefault(key,{'spellName':key.replace('_',' ').title(),'identityPalette':'violet','identityPaletteRGB':[.7,.3,.88]})
            if key in ('ghostly_ambush','ghostly_garrote'):
                entry.update({'referenceSpellIDs':[14278,8676 if key.endswith('ambush') else 703],'activeSpellID':1329326,'assetUse':'approved original fused artwork; no Blizzard icon pixels included'})
            entry.update({'artSource':('approved-013/'+stem+'.png'),'approvedConcept':True,'approvedBoard':board,'boardCrop':box})
            for obsolete in ('sourceCrop','atlasGrid','atlasCell'):entry.pop(obsolete,None)
            size=(256,256);ms=(128,128)
        else:
            key,orient=stem[len('signature_'):].rsplit('_',1)
            tex=viewport(art,orient);mask=glow(tex,key)
            size=(512,512);ms=(256,256)
        fn=D/(stem+'.tga');mp=D/(stem+'_glow.tga')
        tex.save(fn);mask.save(mp)
        stats=validate(fn,size);mstats=validate(mp,ms,True)
        assert mstats['alphaCoverage']<stats['alphaCoverage'],stem
        meta[stem]={'source':source.relative_to(ROOT).as_posix(),'approved_board':board,'board_crop':box,'source_sha256':hashfile(source),'base':stats,'glow':mstats}
        if stem.startswith('signature_'):
            auth_arc[stem]=dict(meta[stem],size=list(size),glow_size=list(ms),viewport=[384,512] if orient=='side' else [512,192],transform='original approved board motif extracted to straight alpha; independent authored cell; uniform scale only; no rotation',base_sha256=stats['sha256'],mask_sha256=mstats['sha256'])
        else:
            meta[stem].update({'referenceSpellID':entry.get('spellID'),'palette':entry.get('identityPalette')})
    # Ensure no unrelated compatibility artwork remains in runtime identity.
    expected={f'{name}{suffix}.tga' for name in BOARD_CROPS for suffix in ('','_glow')}
    assert expected=={p.name for p in D.glob('*.tga')},'Unexpected or missing runtime art'
    assert len(glyphs)==37 and len(auth_arc)==13
    srcs.write_text(json.dumps(entries,indent=2,ensure_ascii=False)+'\n')
    (ROOT/'tools/signature_metadata.json').write_text(json.dumps(auth_arc,indent=2)+'\n')
    opener={k:(auth_arc[k] if k in auth_arc else meta[k]) for k in meta if ('ghostly_ambush' in k or 'ghostly_garrote' in k)}
    (ROOT/'tools/opener_metadata.json').write_text(json.dumps(opener,indent=2)+'\n')
    m['identity'].update(meta);m['signatureSources']='tools/signature_metadata.json';m['identitySources']='tools/identity_sources.json';m['rebuild']='tools/build_approved_013.py';m['artwork']='Exact independently authored 0.13 approved glyph/parenthesis board motifs, isolated from preview matte; original artwork, no Blizzard icon pixels.'
    m.pop('postProcess',None);manifest.write_text(json.dumps(m,indent=2)+'\n')
    # Preserve all unrelated hashed media (resource HUD, energy, poison,
    # fonts, sound). Only the changed identity file entries are replaced.
    p=ROOT/'tools/assets.json';assets=json.loads(p.read_text());assets={k:v for k,v in assets.items() if not k.startswith('textures/identity/')}
    for f in D.glob('*.tga'):assets[f.relative_to(ROOT/'FifthPoint').as_posix()]=hashfile(f)
    p.write_text(json.dumps(assets,indent=2,sort_keys=True)+'\n')
    print(f'Validated {len(glyphs)} glyphs, {len(auth_arc)} signature textures, {len(expected)} runtime TGA files. Identity decoded size {sum(f.stat().st_size for f in D.glob("*.tga"))/2**20:.1f} MiB.')

def review():
    QA.mkdir(exist_ok=True,parents=True)
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',14);big=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',18)
    keys=[k for k in BOARD_CROPS if k.startswith('glyph_')]
    def draw_sprite(im,key,pos,size):
        s=Image.open(D/(key+'.tga')).convert('RGBA');s=s.resize(size,Image.Resampling.LANCZOS);im.paste(s,pos,s)
    for ix in range(0,len(keys),20):
        ks=keys[ix:ix+20];rows=(len(ks)+4)//5
        sheet=Image.new('RGB',(1100,rows*208+42),'#24252a');d=ImageDraw.Draw(sheet);d.text((12,8),f'0.13 APPROVED GLYPHS / runtime TGA base / 33 & 48 px / {ix//20+1}',font=big,fill='#e8dfcb')
        for i,key in enumerate(ks):
            x=i%5*220;y=i//5*208+40
            d.text((x+110,y+4),key[6:].replace('_',' ').upper(),font=font,fill='white',anchor='mt')
            for j,bg in enumerate(('#17191e','#b9ac8f')):
                X=x+3+j*109; Y=y+25
                d.rectangle((X,Y,X+104,Y+178),fill=bg)
                draw_sprite(sheet,key,(X+1,Y+4),(102,102));draw_sprite(sheet,key,(X+8,Y+116),(33,33));draw_sprite(sheet,key,(X+50,Y+110),(48,48))
        sheet.save(QA/f'FifthPoint-013-Glyphs-{ix//20+1}.png')
    aura_keys=list(dict.fromkeys(k[len('signature_'):].rsplit('_',1)[0] for k in BOARD_CROPS if k.startswith('signature_')))
    sheet=Image.new('RGB',(1230,len(aura_keys)*245+42),'#24252a');d=ImageDraw.Draw(sheet);d.text((12,8),'0.13 APPROVED AURAS / actual renderer viewport / dark and light',font=big,fill='#e8dfcb')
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
    sheet.save(QA/'FifthPoint-013-Auras.png')

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--boards',type=Path);args=parser.parse_args()
    if args.boards:stage(args.boards)
    build()
    # The 0.13.1 Gouge standalone alpha revision is replayed after the
    # original approved-board base build, preserving all other artwork.
    from build_gouge_0131 import build as build_gouge
    build_gouge();review()
if __name__=='__main__':main()
