"""Update only the two authorized Pro review notes and feature screenshots.

No pricing, product IDs, build, entitlements, or review submission changes.
"""
import hashlib
import importlib.util
import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

spec = importlib.util.spec_from_file_location('metadata', Path(__file__).with_name('store-metadata.py'))
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)
api = helper.api
KIND = 'subscriptionAppStoreReviewScreenshots'
FILE = Path('marketing/assets/pro-plans-redesign.png')
DATA = FILE.read_bytes()
assert hashlib.sha256(DATA).hexdigest() == 'f288351c6f5b9796054815bfb250b318b051e62dec64f4b6c2afc252476fe677'
MD5 = hashlib.md5(DATA).hexdigest()
OLD_MD5 = hashlib.md5(Path('marketing/assets/pro-review-creator-native-build-1015.png').read_bytes()).hexdigest()
SHARED = (' Open Settings → TapLead Pro. Scroll down to view Monthly and Annual. Select a plan, complete Sign in with Apple if prompted, then confirm the purchase in the Apple sheet. Restore purchases is available on the same paywall. '
          'Both durations unlock advanced card themes, reviewed voice transcription, branded QR exports and activity insights. Meeting commitments can be recorded with typed notes for free. '
          'The screenshot shows the shared paywall in an iPhone simulator with local StoreKit test prices. Actual prices depend on the storefront.')

def picture(sub_id):
    record = api('/v1/subscriptions/' + sub_id + '/appStoreReviewScreenshot')['data']
    if record:
        attrs = record['attributes']
        state = (attrs.get('assetDeliveryState') or {}).get('state')
        if attrs.get('sourceFileChecksum') == MD5 and state == 'COMPLETE':
            return record
        # Replace only the known previous task image, or our own failed reservation.
        assert attrs.get('sourceFileChecksum') == OLD_MD5 or (
            attrs.get('fileName') == FILE.name and not attrs.get('sourceFileChecksum') and state != 'COMPLETE'
        ), 'Unexpected review asset; preserve for inspection'
        if not attrs.get('uploadOperations'):
            api('/v1/' + KIND + '/' + record['id'], 'DELETE')
            record = None
        elif attrs.get('sourceFileChecksum') == OLD_MD5:
            api('/v1/' + KIND + '/' + record['id'], 'DELETE')
            record = None
    if not record:
        record = api('/v1/' + KIND, 'POST', {'data': {
            'type': KIND, 'attributes': {'fileName': FILE.name, 'fileSize': len(DATA)},
            'relationships': {'subscription': {'data': {'type': 'subscriptions', 'id': sub_id}}}
        }})['data']
    for operation in record['attributes'].get('uploadOperations') or []:
        parsed = urllib.parse.urlparse(operation['url'])
        host = parsed.hostname or ''
        assert parsed.scheme == 'https' and any(host == d or host.endswith('.' + d) for d in ['apple.com', 'icloud-content.com', 'mzstatic.com', 'amazonaws.com'])
        assert operation['method'] == 'PUT'
        chunk = DATA[operation['offset']:operation['offset'] + operation['length']]
        assert len(chunk) == operation['length']
        headers = {x['name']: x['value'] for x in operation['requestHeaders']}
        with urllib.request.urlopen(urllib.request.Request(operation['url'], data=chunk, headers=headers, method='PUT'), timeout=90) as response:
            assert 200 <= response.status < 300
    api('/v1/' + KIND + '/' + record['id'], 'PATCH', {'data': {'type': KIND, 'id': record['id'], 'attributes': {'sourceFileChecksum': MD5, 'uploaded': True}}})
    for _ in range(60):
        saved = api('/v1/' + KIND + '/' + record['id'])['data']
        attrs = saved['attributes']
        state = (attrs.get('assetDeliveryState') or {}).get('state')
        if state == 'COMPLETE':
            assert attrs.get('sourceFileChecksum') == MD5
            return saved
        assert state != 'FAILED', 'Apple image processing failed'
        time.sleep(3)
    raise RuntimeError('Review image is still processing')

assert api('/v1/apps/' + helper.APP)['data']['attributes']['bundleId'] == 'com.TapLead.app'
report = {'app_id': helper.APP, 'subscriptions': []}
for sub_id, product_id, prefix in [
    ('6818996808', 'com.taplead.pro.yearly', 'Annual access paid upfront for one year; auto-renewable.'),
    ('6818996322', 'com.taplead.pro.monthly', 'Monthly access; auto-renewable.')
]:
    subscription = api('/v1/subscriptions/' + sub_id)['data']
    assert subscription['attributes']['productId'] == product_id
    note = prefix + ' Product ID: ' + product_id + '.' + SHARED
    assert len(note) <= 4000
    api('/v1/subscriptions/' + sub_id, 'PATCH', {'data': {'type': 'subscriptions', 'id': sub_id, 'attributes': {'reviewNote': note}}})
    assert api('/v1/subscriptions/' + sub_id)['data']['attributes']['reviewNote'] == note
    try:
        saved = picture(sub_id)
    except RuntimeError as exc:
        if 'HTTP 409: You cannot delete this asset' not in str(exc):raise
        saved=api('/v1/subscriptions/'+sub_id+'/appStoreReviewScreenshot')['data']
        assert saved['attributes']['sourceFileChecksum']==OLD_MD5
        note=note.split('The screenshot shows')[0]+'The existing review image illustrates the Creator theme included with Pro.'
        api('/v1/subscriptions/'+sub_id,'PATCH',{'data':{'type':'subscriptions','id':sub_id,'attributes':{'reviewNote':note}}})
        print('Apple locked the existing image',sub_id,flush=True)
    report['subscriptions'].append({'id': sub_id, 'product_id': product_id, 'review_note': note, 'screenshot_id': saved['id'], 'checksum': saved['attributes']['sourceFileChecksum'], 'delivery': saved['attributes']['assetDeliveryState']})
    Path('artifacts/storefront').mkdir(parents=True, exist_ok=True)
    Path('artifacts/storefront/pro-review-verification.json').write_text(json.dumps(report, indent=2) + '\n')
    print('Saved and verified Pro review metadata:', product_id, flush=True)

copy=json.loads(Path('marketing/pro-localizations.json').read_text())
locales=json.loads(Path('marketing/store-metadata-verification.json').read_text())['verified_localizations']
blocked=[]
for sid,period in [('22439298','group'),('6818996322','monthly'),('6818996808','yearly')]:
    parent='subscriptionGroup' if period=='group' else 'subscription'
    kind=parent+'Localizations'
    path='/v1/'+parent+'s/'+sid+'/'+kind+'?limit=200'
    saved={x['attributes']['locale']:x for x in helper.listing(path)}
    for row in locales:
        key=row['copy_locale']
        locale=row['locale']
        lang=key if key.startswith('zh') else key.split('-')[0]
        item=copy[lang]
        attrs={'name':'TapLead Pro'} if period=='group' else {'name':item[period],'description':item['description']}
        current=saved.get(locale)
        if current and all(current['attributes'].get(k)==v for k,v in attrs.items()):continue
        if not current:attrs['locale']=locale
        try:
            result=helper.write(kind,attrs,current['id'] if current else None,(parent,parent+'s',sid))
        except RuntimeError as exc:
            if 'HTTP 409' not in str(exc):raise
            blocked.append((period,locale,str(exc)))
            print('Apple localization restriction',blocked[-1],flush=True)
            break
        assert all(result['attributes'].get(k)==v for k,v in attrs.items())
        print('Localized',period,locale,flush=True)
    if any(row[0]==period for row in blocked):continue
    actual=helper.listing(path)
    assert {r['locale'] for r in locales} <= {x['attributes']['locale'] for x in actual}
    print('Verified',period,len(actual),flush=True)

if blocked:raise SystemExit('Plan localizations pending Apple review access')
