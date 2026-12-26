"""Assign verified localized product page and search artwork, retaining the previous library images."""
import runpy, os, time, json, hashlib, urllib.request, urllib.parse
from pathlib import Path
ctx=runpy.run_path('scripts/store-screenshots.py')
api,listing,app,root=[ctx[k] for k in ('api','listing','APP','ROOT')]
assert api('/v1/apps/'+app)['data']['attributes']['bundleId']=='com.TapLead.app'
library=api('/v1/apps/'+app+'/assetLibrary')['data']['id']
kinds=['PRODUCT_PAGE_HEADER_ASSET','APP_STORE_SEARCH_RESULTS_ASSET']
images=listing('/v1/appAssetLibraries/'+library+'/images?filter[category]=CREATIVE_ASSETS&limit=200')
def upload(asset):
    data=(root/asset['file']).read_bytes()
    assert hashlib.sha256(data).hexdigest()==asset['sha256']
    name='Commitments-'+asset['sha256'][:24]
    found=[i for i in images if i['attributes'].get('referenceName')==name]
    if found:img=found[0]
    else:
        img=ctx['helper'].write('appAssetLibraryImages',{'category':'CREATIVE_ASSETS','fileName':name+'.png','fileSize':len(data),'referenceName':name},None,('assetLibrary','appAssetLibraries',library))
        images.append(img)
    path='/v1/appAssetLibraryImages/'+img['id']
    if img['attributes']['state']=='AWAITING_UPLOAD':
        ops=img['attributes'].get('uploadOperations') or api(path)['data']['attributes']['uploadOperations']
        assert ops
        for op in ops:
            u=urllib.parse.urlparse(op['url'])
            assert u.scheme=='https' and any(u.hostname==d or u.hostname.endswith('.'+d) for d in ['apple.com','icloud-content.com','mzstatic.com','amazonaws.com'])
            assert op['method']=='PUT'
            chunk=data[op['offset']:op['offset']+op['length']]
            assert len(chunk)==op['length']
            with urllib.request.urlopen(urllib.request.Request(op['url'],data=chunk,headers={h['name']:h['value'] for h in op['requestHeaders']},method='PUT'),timeout=90) as response:assert response.status//100==2
        ctx['helper'].write('appAssetLibraryImages',{'uploaded':True},img['id'])
    for _ in range(60):
        img['attributes']=api(path)['data']['attributes']
        state=img['attributes']['state']
        if state in ('COMPLETE','PREPARE_FOR_SUBMISSION','READY_FOR_REVIEW','ACCEPTED','APPROVED','ACTIVE','READY'):
            assert img['attributes']['fileSize']==len(data)
            return img['id']
        if state!='UPLOAD_COMPLETE':raise RuntimeError('Creative status '+state+str(img['attributes'].get('stateDetails')))
        time.sleep(2)
    raise RuntimeError('Processing did not finish')
def assign(row,image):
    loc=row['version_localization_id']
    def read():
        items=listing('/v1/appStoreVersionLocalizations/'+loc+'/placements?include=image&filter[placementType]='+','.join(kinds))
        return {x['attributes']['placementType']:x for x in items if x['attributes'].get('placementGroup')=='DEFAULT_PROFILE'}
    def place(kind,asset):
        return api('/v1/appAssetLibraryPlacements','POST',{'data':{'type':'appAssetLibraryPlacements','attributes':{'placementType':kind,'placementGroup':'DEFAULT_PROFILE'},'relationships':{'image':{'data':{'type':'appAssetLibraryImages','id':asset}},'appStoreVersionLocalization':{'data':{'type':'appStoreVersionLocalizations','id':loc}}}}})
    for kind in kinds:
        old=read().get(kind)
        if old:
            original=old['relationships']['image']['data']['id']
            if original==image:continue
            api('/v1/appAssetLibraryPlacements/'+old['id'],'DELETE')
        try:place(kind,image)
        except Exception:
            if old and kind not in read():place(kind,original)
            raise
    final=read()
    assert all(final[k]['relationships']['image']['data']['id']==image and final[k]['attributes']['state']!='FAILED' for k in kinds)
    return {k:final[k]['id'] for k in kinds}
report={}
for row in ctx['localizations']:
    locale=row['copy_locale']
    if os.environ['TAPLEAD_ASSET_LOCALE'] not in ('all',locale):continue
    asset=next(x for x in ctx['manifest'] if x['locale']==locale and x['placement']=='universal-header-search')
    image=upload(asset)
    report[locale]={'image':image,'placements':assign(row,image)}
    Path('artifacts/storefront').mkdir(parents=True,exist_ok=True)
    Path('artifacts/storefront/creatives.json').write_text(json.dumps(report,indent=2))
    print('Verified header and search',locale,flush=True)

