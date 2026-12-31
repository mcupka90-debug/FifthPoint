"""Re-run the release checks against a trusted FifthPoint source directory."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from hashlib import sha256
import sys, subprocess, re, shutil, tempfile, json
from xml.etree import ElementTree

def require(test, message):
    if not test:
        raise SystemExit(message)

tools = Path(__file__).resolve().parent
src = Path(sys.argv[1] if len(sys.argv)>1 else 'FifthPoint').resolve()
require(src.name == 'FifthPoint', 'Expected the FifthPoint directory')
lua = next((shutil.which(cmd) for cmd in ['lua5.1','texlua','lua5.4','lua'] if shutil.which(cmd)), None)
require(lua, 'Install a Lua interpreter or texlua')
toc = src / 'FifthPoint.toc'
text = toc.read_text(encoding='utf-8-sig')
require(text.splitlines()[0]=='## Interface: 16001','Review client API and update the test suite for a different client')
version = re.search(r'^## Version: ([0-9]+\.[0-9]+\.[0-9]+(?:-[a-zA-Z0-9.-]+)?)$', text, re.M).group(1)
require('## SavedVariablesPerCharacter: FifthPointDB, FifthPointPrefs' in text,'Check the two saved tables')
listed = [ln.strip().replace(chr(92),'/') for ln in text.splitlines() if ln.strip() and not ln.startswith('#')]
require(listed[0]=='Boot.lua' and listed[-1]=='Signals.lua','Check startup order')
require(len(set(listed))==len(listed),'Duplicate load entry')
for f in src.rglob('*'):
    require(not f.is_symlink(),'Symlinks are unsupported')
seen = {file.relative_to(src).as_posix() for file in src.rglob('*') if file.suffix in ('.xml','.lua')}
require(set(listed)==seen, 'Check the TOC entries against source files')
xml = ElementTree.parse(src/'FifthPoint.xml')
keys = {x.get('parentKey') for x in xml.iter()}
require({'fifthPointBar','durationBar','durationText'}<=keys, 'Check the aura template')
require(any(x.get('name')=='FifthPointAuraButtonTemplate' and x.get('virtual')=='true' for x in xml.iter()),'Missing virtual template')
code = '\n'.join((src/f).read_text(encoding='utf-8') for f in listed if f.endswith('.lua'))
require('Core.version="'+version+'"' in code, 'Align the boot and TOC version')
require('Core.expected=16001' in code, 'Unexpected build guard')
require(not re.search(r'\b(CastSpellByName|CastSpellByID|UseAction|PickupAction|TargetUnit|LootSlot|SetBinding|SetAttribute|RegisterStateDriver|SetParent|hooksecurefunc|COMBAT_LOG_EVENT_UNFILTERED|IsSpellInBook|VARIABLES_LOADED)\b',code), 'Review restricted or legacy symbols')
inventory=(src/'API-AUDIT.txt').read_text(encoding='utf-8')
calls=set(re.findall(r'\b(?:Settings|C_\w+)\.\w+|(?<!\.|:)\b[A-Z]\w+(?=\()',code))
events=set(re.findall(r'"([A-Z]+_[A-Z_]+)"',(src/'Signals.lua').read_text(encoding='utf-8')))
methods=set(re.findall(r':([A-Z]\w+)\(',code))-set(re.findall(r'function \w+:([A-Z]\w+)',code))
for key in calls|events|methods:
    require(re.search('^'+re.escape(key)+r'\s',inventory,re.M),'Review new API and document it in API-AUDIT.txt: '+key)
assets=json.loads((tools/'assets.json').read_text())
for path,checksum in assets.items():
    require(sha256((src/path).read_bytes()).hexdigest()==checksum, 'Review asset change: '+path)
# Every distributed media file is in the reviewed manifest; no legacy BLPs.
media={p.relative_to(src).as_posix() for p in src.rglob('*') if p.suffix.lower() in ('.tga','.blp','.ogg','.wav','.ttf')}
require(media==set(assets)-{'LICENSE','fonts/OFL.txt'}, 'Media manifest is incomplete or contains unreviewed files')
require(not any(p.endswith('.blp') for p in assets),'Legacy overlay files are not allowed')
font_paths={p for p in media if p.endswith('.ttf')}
require(font_paths=={'fonts/NotoSansDisplay-Regular.ttf','fonts/NotoSansDisplay-Bold.ttf','fonts/NotoSans-Regular.ttf','fonts/NotoSans-Bold.ttf'}, 'Check bundled localized font files')
require('SIL OPEN FONT LICENSE' in (src/'fonts/OFL.txt').read_text(encoding='utf-8'), 'Missing font license')
try:
    from fontTools.ttLib import TTFont
except ImportError:
    raise SystemExit('Install fonttools to verify the localized character maps')
required_chars=set(ord(c) for c in (src/'Locale.lua').read_text(encoding='utf-8') if ord(c)>127)
required_chars.update(map(ord,'áčďéěíňóřšťúůýžÁČĎÉĚÍŇÓŘŠŤÚŮÝŽäöüÄÖÜßẞ'))
for path in src.glob('Locale*.lua'):
    required_chars.update(ord(c) for c in path.read_text(encoding='utf-8') if ord(c)>127)
for path in font_paths:
    with TTFont(src/path) as font:
        require(required_chars<=set(font.getBestCmap()), 'Missing localized font character in '+path)

for path in media:
    if path.endswith('.tga'):
        data=(src/path).read_bytes()
        width,height=int.from_bytes(data[12:14],'little'),int.from_bytes(data[14:16],'little')
        require(data[16]==32 and (data[17]&15)==8 and width>0 and height>0 and width&(width-1)==0 and height&(height-1)==0, 'Invalid RGBA power-of-two TGA: '+path)
# Every visual that emits light has a UV-registered mask; combo_off is deliberately dark.
theme_tgas={name for name in media if name.startswith(('textures/identity/',)) and name.endswith('.tga')}
base_tgas={name for name in theme_tgas if not name.endswith('_glow.tga')}
expected_masks={name[:-4]+'_glow.tga' for name in base_tgas if not name.endswith('/combo_off.tga')}
require(theme_tgas-base_tgas==expected_masks,'Missing or unexpected localized glow mask')
identity={name for name in base_tgas if name.startswith('textures/identity/')}
glyphs={name for name in identity if '/glyph_' in name}
sides={name for name in identity if '/signature_' in name and name.endswith('_side.tga')}
tops={name for name in identity if '/signature_' in name and name.endswith('_top.tga')}
require(len(glyphs)==37 and len(sides)==6 and len(tops)==7 and len(identity)==50,
    'Identity gallery must contain 37 glyphs, 6 side and 7 top signatures')
require({name[:-9] for name in sides}|{'textures/identity/signature_boot_knife'}=={name[:-8] for name in tops},'Missing signature counterpart')
for name in sides|tops:
    header=(src/name).read_bytes()[:18]
    require((int.from_bytes(header[12:14],'little'),int.from_bytes(header[14:16],'little'))==(512,512),'Invalid authored arc: '+name)
resource={name for name in media if name.startswith('textures/resource/')}
require(resource=={f'textures/resource/{prefix}{suffix}.tga' for prefix in ('combo_','combo_orb_','combo_shank_') for suffix in ('on','off','on_glow','premed','premed_halo','purple','red')},'Unexpected or missing combo style assets')
halo={name for name in media if name.startswith('textures/halo/')}
require(halo=={f'textures/halo/halo_{shape}_{style}_{page}.tga' for shape in ('low','blade','ground','double') for style in ('thin','regular','bold') for page in ("base","native")},'Unexpected or missing Energy Halo atlas')
for name in halo:
    data=(src/name).read_bytes()
    expected=(512,128) if name.endswith('_base.tga') else (2048,512)
    require((int.from_bytes(data[12:14],'little'),int.from_bytes(data[14:16],'little'))==expected,'Invalid Energy Halo atlas geometry')
require(not any(name.startswith('textures/themes/') for name in media),'Legacy theme asset')
for name in expected_masks:
    base=(src/(name[:-9]+'.tga')).read_bytes()
    mask=(src/name).read_bytes()
    bw,bh=int.from_bytes(base[12:14],'little'),int.from_bytes(base[14:16],'little')
    mw,mh=int.from_bytes(mask[12:14],'little'),int.from_bytes(mask[14:16],'little')
    require(bw*mh==bh*mw and mw<=bw and mh<=bh,'Glow mask aspect/size mismatch: '+name)
files=['FifthPoint.toc']+listed+['CHANGELOG.txt','README.txt','README-csCZ.txt','README-deDE.txt','API-AUDIT.txt']+list(assets)
out=Path.cwd()/('FifthPoint-'+version+'.zip')
require(not out.exists(),'Move the existing output archive before building another copy.')
with tempfile.TemporaryDirectory() as work:
    package=Path(work)/'test.zip'
    with ZipFile(package,'w',compression=ZIP_DEFLATED,compresslevel=9) as z:
        for path in files:
            z.write(src/path, 'FifthPoint/'+path)
    with ZipFile(package) as z:
        require(z.testzip() is None and z.namelist()[0]=='FifthPoint/FifthPoint.toc','Bad package')
        z.extractall(work)
    for case in ('other','wrong','limited','reload','future','upgrade','global','namespace','fallback','both','legacy','details','saved080','saved090','bounds','light','ready','proc_auras','geometry','ui','all','minimap','minimap_nocursor','timers','fade','combo','newprocs','glow','native_secret','ringtimer','resource','premedstealth','boot_knife','rotation_removed','canvasguides','ghostlycombo','locale_cz','locale_cz_start','locale_de','locale_de_start','combo_styles','energy_halo','energy_halo_native','poison','halo_poison','profiles_ui','cdm_ui','cdm_integration','normal'):
        subprocess.run([lua,str(tools/'test.lua'),case],cwd=Path(work)/'FifthPoint',check=True)
    subprocess.run([lua,str(tools/'test_profiles.lua')],cwd=Path(work)/'FifthPoint',check=True)
    subprocess.run([lua,str(tools/'test_cdm.lua')],cwd=Path(work),check=True)
    shutil.copyfile(package,out)
print('Packaged',out.name,sha256(out.read_bytes()).hexdigest())
