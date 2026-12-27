"""Submit the explicitly authorized build 1020 and the two corrected Pro plans.

Reuse the current draft, preserve all pricing, and hold release for production readiness.
"""
import hashlib
import importlib.util
import json
import time
from pathlib import Path

spec = importlib.util.spec_from_file_location('metadata', Path(__file__).with_name('store-metadata.py'))
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)
api, listing = helper.api, helper.listing
APP = '6818982306'
VERSION = '19190b9a-9bcb-4393-8d33-2406f00f56da'
BUILD = 'a8bedb4b-080e-432a-ae00-a55d850c4209'
GROUP = '22439298'
PRODUCTS = {'6818996322': 'com.taplead.pro.monthly', '6818996808': 'com.taplead.pro.yearly'}
report = {'app_id': APP, 'version_id': VERSION, 'build': '1020', 'items': []}
Path('artifacts/storefront').mkdir(parents=True, exist_ok=True)

def save():
    Path('artifacts/storefront/corrected-submission-report.json').write_text(json.dumps(report, indent=2) + '\n')

def create(kind, relations, attributes=None):
    data = {'type': kind, 'relationships': {key: {'data': {'type': value[0], 'id': value[1]}} for key, value in relations.items()}}
    if attributes:
        data['attributes'] = attributes
    return api('/v1/' + kind, 'POST', {'data': data})['data']

assert api('/v1/apps/' + APP)['data']['attributes']['bundleId'] == 'com.TapLead.app'
version = api('/v1/appStoreVersions/' + VERSION + '?include=build')['data']
print('Version',version['attributes']['appStoreState'],version['attributes']['releaseType'],version['relationships']['build']['data'])
detail=api('/v1/appStoreVersions/'+VERSION+'/appStoreReviewDetail')['data']
print('Notes',detail['attributes']['notes'])
for b in listing('/v1/builds?filter[app]='+APP+'&filter[version]=1020'):
    print('Build',b['id'],b['attributes']['processingState'],b['attributes']['expired'],b['attributes'].get('usesNonExemptEncryption'))
for key,id in [('subscriptions',x) for x in PRODUCTS]+[('subscriptionGroups',GROUP)]:
    res=api('/v1/'+key+'/'+id+'?include=versions')
    print(key,id,res['data']['attributes'].get('state'),[(v['id'],v['attributes']) for v in res.get('included',[])])
for sub in listing('/v1/apps/'+APP+'/reviewSubmissions?limit=200'):
    print('Review',sub['id'],sub['attributes']['state'])
    if sub['attributes']['state'] not in ('COMPLETE','CANCELED'):
        for item in listing('/v1/reviewSubmissions/'+sub['id']+'/items?include=appStoreVersion,subscriptionVersion,subscriptionGroupVersion&limit=200'):
            print('Item',item['id'],item['attributes'],{k:v['data'] for k,v in item['relationships'].items() if v.get('data')})
