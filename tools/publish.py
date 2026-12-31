"""Publish one verified release on explicit dispatch. Never print the token."""
import json, os, re, subprocess
from pathlib import Path
from zipfile import ZipFile

def prepare():
    project = os.environ.get('CF_PROJECT_ID','')
    notes = os.environ.get('CF_NOTES','').strip()
    if not re.fullmatch('[1-9][0-9]*',project) or not notes:
        raise SystemExit('Set a numeric CF_PROJECT_ID and enter public release notes.')
    files = list(Path('.').glob('FifthPoint-*.zip'))
    if len(files)!=1:
        raise SystemExit('Expected one player ZIP.')
    archive=files[0]
    with ZipFile(archive) as z:
        toc=z.read('FifthPoint/FifthPoint.toc').decode()
        version=re.search(r'^## Version: ([0-9]+\.[0-9]+\.[0-9]+(?:-beta)?)$',toc,re.M)
        if not version or toc.splitlines()[0]!='## Interface: 16001' or archive.name!='FifthPoint-'+version[1]+'.zip' or z.testzip():
            raise SystemExit('Only verified Forever 16001 release or beta builds are supported.')
    metadata={'changelog':notes,'changelogType':'text','displayName':'Fifth Point '+version[1],
              'releaseType':'beta' if version[1].endswith('-beta') else 'release','gameVersionNames':['1.60.1']}
    return 'https://wow.curseforge.com/api/projects/'+project+'/upload-file', archive, metadata

if __name__=='__main__':
    url,archive,metadata=prepare()
    token=os.environ.pop('CF_API_TOKEN','').strip()
    if not token or '\n' in token or '\r' in token:
        raise SystemExit('Missing or invalid CF_API_TOKEN.')
    result=subprocess.run(['curl','--fail','--silent','--show-error','--max-time','120',
        '--header','@-','--form-string','metadata='+json.dumps(metadata),
        '--form','file=@'+archive.name,url],input='X-Api-Token: '+token+'\n',
        text=True,stdout=subprocess.PIPE,check=True)
    file_id=json.loads(result.stdout).get('id')
    if not isinstance(file_id,int):
        raise SystemExit('No upload confirmation. Check the dashboard before retrying.')
    print('CurseForge file ID',file_id)
