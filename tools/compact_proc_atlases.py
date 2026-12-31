"""LEGACY 0.11.x authoring only; use build_authored_arcs.py now.
Loss-of-detail-free 248px proc tiles, smaller pages and near-lossless RGB.
Only redundant intermediate thickness rows are removed. Runtime interpolates
radial geometry between retained rows. No image is downsampled; alpha is exact.
"""
from pathlib import Path
from hashlib import sha256
from PIL import Image
import numpy as np,json
ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'FifthPoint/textures/identity'
def run():
    assets_path=ROOT/'tools/assets.json'; assets=json.loads(assets_path.read_text())
    meta_path=ROOT/'tools/signature_metadata.json'; meta=json.loads(meta_path.read_text())
    errors=[]
    for stem,entry in list(meta.items()):
        if stem.endswith('_wide'):continue
        for suffix in ('','_glow'):
            path=DEST/(stem+suffix+'.tga')
            image=Image.open(path).convert('RGBA')
            assert image.height==image.width==2048//(2 if suffix else 1)
            tile=image.height//8
            rows=[0,1,3,5,7]
            arr=np.asarray(image)
            main=np.concatenate([arr[i*tile:(i+1)*tile] for i in rows[:4]])
            wide=arr[7*tile:8*tile].copy()
            if not suffix:
                for a in (main,wide):
                    old=a[:,:,:3].copy()
                    # 6-bit channel precision, round to nearest. Alpha/geometry
                    # are byte-identical; maximum channel error is only 2/255.
                    a[:,:,:3]=np.clip(((old.astype(np.uint16)+2)//4)*4,0,255).astype(np.uint8)
                    a[a[:,:,3]==0]=0
                    errors.append(int(np.abs(old.astype(int)-a[:,:,:3].astype(int))[a[:,:,3]>0].max()))
            for a,outstem in ((main,stem),(wide,stem+'_wide')):
                p=DEST/(outstem+suffix+'.tga')
                Image.fromarray(a,'RGBA').save(p)
                assets[p.relative_to(ROOT/'FifthPoint').as_posix()]=sha256(p.read_bytes()).hexdigest()
        base=entry.copy();base.update(size=[2048,1024],glow_size=[1024,512],thickness=[.25,.5,1,1.5])
        wide=entry.copy();wide.update(size=[2048,256],glow_size=[1024,128],thickness=[2])
        for k,m in ((stem,base),(stem+'_wide',wide)):
            m['base_sha256']=assets[f'textures/identity/{k}.tga'];m['mask_sha256']=assets[f'textures/identity/{k}_glow.tga'];meta[k]=m
    assert max(errors)<=2,errors
    assets_path.write_text(json.dumps(assets,indent=2,sort_keys=True)+'\n');meta_path.write_text(json.dumps(meta,indent=2)+'\n')
    p=ROOT/'tools/theme_manifest.json';m=json.loads(p.read_text());m['identity']={k:v for k,v in m['identity'].items() if not k.startswith('signature_')};m['identity'].update(meta);m['rebuild']='tools/build_proc_signatures.py then tools/compact_proc_atlases.py';p.write_text(json.dumps(m,indent=2)+'\n')
    print('24 compact base and 24 UV-matched glow pages; max visible RGB error',max(errors))
if __name__=='__main__':run()
