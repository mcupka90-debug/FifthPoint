"""Extract the approved 3C ampoule from its presentation sheet as a game texture.
Preserve the painted pixels; transparency removes only the neutral preview matte.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

root = Path(__file__).resolve().parents[1]
board = Image.open(root/'art-source/poison-3c-approved-board.png').convert('RGB')
# Upper-right glyph, excluding its small thumbnail and the separate 3C label.
crop = board.crop((1128, 64, 1363, 374))
rgb = np.array(crop).astype(np.float32)
# Flat presentation matte, measured at the crop border. Remove the label at
# upper left; this area does not overlap the glyph's right slanting cap.
rgb[:37,:47] = (18,22,29)
bg = np.array([18,22,29], dtype=np.float32)
diff = np.max(np.abs(rgb-bg),axis=2)
mask = Image.fromarray((diff>10).astype(np.uint8)*255)
# Preserve internal dark steel and glass areas surrounded by opaque painted art.
# Closing subpixel gaps before flooding keeps the interior continuous.
closed=mask.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
ImageDraw.floodfill(closed,(0,0),128)
solid = np.array(closed) != 128
# Antialias the outside edge without carrying the dark presentation matte.
alpha=np.clip((diff-3)/12,0,1)
alpha[solid]=1
edge=np.array(Image.fromarray((solid*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)))>0
alpha[~edge]=0
unmatte=np.clip((rgb-bg*(1-alpha[...,None]))/np.maximum(alpha[...,None],.01),0,255)
rgba=np.concatenate((unmatte,alpha[...,None]*255),axis=2).astype(np.uint8)
im=Image.fromarray(rgba,'RGBA')
im=im.crop(im.getchannel('A').getbbox())
im.thumbnail((248,248),Image.Resampling.LANCZOS)
out=Image.new('RGBA',(256,256))
out.paste(im,((256-im.width)//2,(256-im.height)//2))
path=root/'FifthPoint/textures/poison/ampoule_3c.tga'
path.parent.mkdir(exist_ok=True)
out.save(path)
# Transparent master for reuse at HUD scale (PNG is not shipped to players).
im.save(root/'art-source/poison-ampoule-3c.png')
