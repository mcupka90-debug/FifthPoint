#!/usr/bin/env python3
"""LEGACY authoring reference (pre-0.11.7). Do not run against the current release;
use build_proc_signatures.py for the six new signature atlases.

Build the approved hand-painted fused Ghostly opener sprites.

The six original paintings are independent, with genuine transparent alpha.
Keep the original proportions and the existing runtime texture names so
previous artwork choices, positions, ring settings and timers survive.
"""
from pathlib import Path
from PIL import Image
import numpy as np
from hashlib import sha256
import json
from build_signatures import clean,box,emission,validate
from build_identity import validate as validate_file
root=Path(__file__).resolve().parents[1]
src=root/'art-source/ghostly-fused-openers.png'
out=root/'FifthPoint/textures/identity'
atlas=Image.open(src)
assert atlas.mode=='RGBA' and atlas.size==(1536,1024)
# Explicit gutters measured from the approved art, not equal-width slicing.
cols=((0,500),(500,900),(900,1536))
rows=((0,500),(500,1024))
sizes=((256,256),(128,256),(256,128))
margins=((12,12),(7,12),(12,7))
shapes=('glyph','side','top')
manifest=json.loads((root/'tools/assets.json').read_text())
records={}
for i,opener in enumerate(('garrote','ambush')):
    for j,shape in enumerate(shapes):
        x0,x1=cols[j];y0,y1=rows[i]
        crop=clean(atlas.crop((x0,y0,x1,y1)))
        a=np.asarray(crop)[:,:,3]
        # All six have their own clear separation; reject accidental clipping.
        assert not (a[0,:]>32).any() and not (a[-1,:]>32).any()
        assert not (a[:,0]>32).any() and not (a[:,-1]>32).any()
        base=box(crop,sizes[j],margins[j])
        mask=emission(base)
        # Keep the pulsing Ghostly light on its violet blade and purple
        # material. Do not recolor the red wire or amber slash with violet.
        rgb=np.asarray(base,dtype=np.float32)[:,:,:3]/255
        r,g,b=rgb[:,:,0],rgb[:,:,1],rgb[:,:,2]
        violet=np.clip((b-g-.025)/.16,0,1)*np.clip((b-r*.72)/.18,0,1)
        select=Image.fromarray(np.rint(violet*255).astype('uint8'),'L').resize(mask.size,Image.Resampling.LANCZOS)
        mm=np.asarray(mask.getchannel('A'),dtype=np.float32)*np.asarray(select,dtype=np.float32)/255
        mm[mm<3]=0
        mask.putalpha(Image.fromarray(np.rint(mm).astype('uint8'),'L'))
        stem='glyph_ghostly_'+opener if shape=='glyph' else 'signature_ghostly_'+opener+'_'+shape
        bp=out/(stem+'.tga');mp=out/(stem+'_glow.tga')
        base.save(bp);mask.save(mp)
        bs=validate_file(bp,sizes[j]);ms=validate_file(mp,(sizes[j][0]//2,sizes[j][1]//2),True)
        assert ms['alphaCoverage']<bs['alphaCoverage'] and ms['maxAlpha']>8
        if shape!='glyph': validate(base,mask,shape)
        records[stem]={'source':'art-source/ghostly-fused-openers.png','crop':[x0,y0,x1,y1],
                        'base':bs,'glow':ms,'description':'Approved fused motif, violet-only localized glow'}
        for p in (bp,mp):
            manifest[p.relative_to(root/'FifthPoint').as_posix()]=sha256(p.read_bytes()).hexdigest()
(root/'tools/assets.json').write_text(json.dumps(manifest,indent=2,sort_keys=True)+'\n')
(root/'tools/opener_metadata.json').write_text(json.dumps(records,indent=2)+'\n')
print(f'Validated {len(records)} individual paintings and their aligned white emission masks.')
