"""Rebuild the approved 1.0 Five Point crest (Pillow)."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]
logo=Image.open(root/'art-source/branding/FifthPoint-Logo-100.png').convert('RGBA')
assert logo.getchannel('A').getextrema()==(0,255)
logo.resize((128,128),Image.Resampling.LANCZOS).save(root/'FifthPoint/textures/FifthPoint.tga')
logo.resize((400,400),Image.Resampling.LANCZOS).save(root/'docs/FifthPoint-400.png')
