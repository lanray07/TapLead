from pathlib import Path
import json,hashlib,zipfile
root=Path('artifacts/global-export')
locales=json.load(open('marketing/store-localizations.json',encoding='utf8'))
sets=[json.loads((root/'manifest.json').read_text(encoding='utf8'))]
assert len(sets[0]["assets"])==650
manifest=sets[0].copy()
manifest['assets']=[a for s in sets for a in s['assets']]
manifest['norwegian_capture']='https://github.com/lanray07/TapLead/actions/runs/52007013749'
manifest['gujarati_capture']='https://github.com/lanray07/TapLead/actions/runs/52008636191'
manifest['gujarati_commit']='9e02b25'
manifest['norwegian_commit']='936c981'
dims={'duo-inner':(2007,2853),'duo-outer':(1398,2034),'iphone-medium':(1206,2622),'universal-header-search':(5244,2950)}
assert len(set(x['file'] for x in manifest['assets']))==650
from PIL import Image
with zipfile.ZipFile('artifacts/TapLead-commitments-50.zip','w') as z:
 for loc in locales:
  assets=[a for a in manifest['assets'] if a['locale']==loc]
  assert len(assets)==13
  assert len(set(a['md5'] for a in assets))==13
  for a in assets:
   lang=loc if loc.startswith('zh') else 'nb' if loc=='no' else loc.split('-')[0]
   assert a['capture_ui_language']==lang
   p=root/a['file'];blob=p.read_bytes()
   assert hashlib.sha256(blob).hexdigest()==a['sha256'] and hashlib.md5(blob).hexdigest()==a['md5']
   with Image.open(p) as im:
    assert im.size==dims[a['placement']] and 'A' not in im.getbands() and 'transparency' not in im.info
    im.verify()
   z.write(p,a['file'])
Path('marketing/localized-assets/manifest.json').write_bytes((json.dumps(manifest,ensure_ascii=False,indent=2)+'\n').encode())
print('Verified 650 images')
