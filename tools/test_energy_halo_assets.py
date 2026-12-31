#!/usr/bin/env python3
"""Verify the disk atlas pixels, transparent margins and exact full composite."""
from pathlib import Path
from PIL import Image
import numpy as np
from build_energy_halo_styles import OUT, W, H, N, PX, PY, COLS, TILE_W, TILE_H, styles, widths, composite

def check(style,thickness):
    stem=f'halo_{style}_{thickness}'
    small=Image.open(OUT/f'{stem}_base.tga')
    atlas=Image.open(OUT/f'{stem}_native.tga')
    assert small.mode==atlas.mode=='RGBA'
    assert small.size==(512,128) and atlas.size==(2048,512)
    empty=small.crop((PX,PY,PX+W,PY+H))
    full=small.crop((PX+256,PY,PX+256+W,PY+H))
    counts=np.zeros((H,W),np.uint8)
    for i in range(N):
        x=i%COLS*TILE_W+PX;y=i//COLS*TILE_H+PY
        rgba=np.array(atlas.crop((x,y,x+W,y+H)))
        assert np.any(rgba[:,:,3]>10),f'Empty slice {stem}: {i}'
        counts+=(rgba[:,:,3]>0)
    assert counts.max()==1,stem+' overlapping alpha slices'
    assert np.array_equal(np.array(composite(style,thickness,0)),np.array(empty))
    assert np.array_equal(np.array(composite(style,thickness,1)),np.array(full))
    # Neither the U ends nor ordinary crescent segments touch tile borders.
    for im in [empty,full]:
        alpha=np.array(im)[:,:,3]
        assert max(alpha[0].max(),alpha[-1].max(),alpha[:,0].max(),alpha[:,-1].max())<=5
    # Compare warm gold signal; it must increase steadily with live fraction.
    def golden(im):
        a=np.array(im,dtype=np.float32)
        return np.sum(np.maximum(a[:,:,0]-a[:,:,2]-24,0)*a[:,:,3]/255)
    curves=[golden(composite(style,thickness,f)) for f in (0,.25,.5,.65,.8,1)]
    assert all(a<b for a,b in zip(curves,curves[1:])),(stem,curves)
    return int(np.count_nonzero(np.array(full)[:,:,3]>25))

for style in styles:
    counts=[check(style,t) for t in widths]
    assert counts[0]<counts[1]<counts[2],(style,counts)
print('Energy Halo art: 12 variants, transparent margins, thickness and progress, 384 nonempty/disjoint slices, exact full/empty reconstruction verified.')
