"""Submit the explicitly authorized build 1020 and the two corrected Pro plans.

Reuse the current draft, preserve all pricing, and hold release for production readiness.
"""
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
BUILD = '38d6aaca-65ef-445b-9d5f-898f4c458ed6'
GROUP = '22439298'
PRODUCTS = {'6818996322': 'com.taplead.pro.monthly', '6818996808': 'com.taplead.pro.yearly'}
report = {'app_id': APP, 'version_id': VERSION, 'build': '1020', 'items': []}
Path('artifacts/storefront').mkdir(parents=True, exist_ok=True)

def save():
    Path('artifacts/storefront/corrected-submission-report.json').write_text(json.dumps(report, indent=2) + '\n')

notes="""Hello App Review,

Thank you for the feedback under 4.3 and 4.2.6. We redesigned TapLead around a question independent consultants face after a meeting. What did I agree to do, what is the other person going to do, and what happened when we followed up?

In build 1020, Today opens with a two-sided agenda. Each commitment belongs to a specific connection and has an owner, action, meeting context and due date. Changing a deadline preserves the previous date. Completing an action requires a written record of the outcome and adds a timestamp. Before the next conversation, the consultant can review that person's open items and past outcomes together. These are private records on the device. TapLead does not message the other person or claim that they verified the outcome.

To try the redesign without an account
1. Choose Explore demo on the welcome screen. On Today, compare I owe this with Waiting on them. Open Confirm the meeting date to see the commitments for James Wilson.
2. Return to Today and choose Add commitment. Select Sarah Chen, enter an action and meeting note, choose who owes it and set a deadline. Save.
3. Open Commitments, find the new entry and edit its due date. Then choose Record completion, enter what happened and save. Review the outcome under that connection. Typed entry is available without Pro.

TapLead is my standalone product, developed under my own brand for my own account. It was not produced for a client. No other app on my account shares its code, artwork or contact workflow. The new agenda, connection history and completion records are part of the app itself. I tested this build on a physical iPhone via TestFlight.

To review both auto-renewable subscriptions, open Settings in TapLead, select TapLead Pro and scroll to Monthly and Annual. Both plans unlock the same Pro features. If prompted, use Sign in with Apple, then select the plan again and confirm in the Apple purchase sheet. Restore purchases is on the same screen. No separate TapLead password is required.

Card sharing uses QR codes and links. There is no NFC functionality or accessory requirement.

Thank you for reviewing the redesigned workflow."""
SUB='4efb9bc9-9605-4f0c-9402-5885df42c110'
def patch(kind,id,**values):
    api('/v1/'+kind+'/'+id,'PATCH',{'data':{'type':kind,'id':id,**values}})
def review():
    return api('/v1/reviewSubmissions/'+SUB)['data']['attributes']
def items():
    rows=listing('/v1/reviewSubmissions/'+SUB+'/items?include=appStoreVersion,subscriptionVersion,subscriptionGroupVersion&limit=200')
    assert len(rows)==4
    found={}
    for row in rows:
        rel=[v['data']['id'] for k,v in row['relationships'].items() if k in ('appStoreVersion','subscriptionVersion','subscriptionGroupVersion') and v.get('data')]
        assert len(rel)==1
        found[rel[0]]=row
    assert set(found)==expected
    return found
def version_info():
    return api('/v1/appStoreVersions/'+VERSION+'?include=build')['data']
def detail():
    return api('/v1/appStoreVersions/'+VERSION+'/appStoreReviewDetail')['data']
expected={VERSION}
assert api('/v1/apps/'+APP)['data']['attributes']['bundleId']=='com.TapLead.app'
assert SUB in [r['id'] for r in listing('/v1/apps/'+APP+'/reviewSubmissions?limit=200')]
for sid,pid in PRODUCTS.items():
    obj=api('/v1/subscriptions/'+sid+'?include=versions')
    assert obj['data']['attributes']['productId']==pid
    assert 'TapLead Pro' in obj['data']['attributes']['reviewNote']
    assert api('/v1/subscriptions/'+sid+'/appStoreReviewScreenshot')['data']['attributes']['assetDeliveryState']['state']=='COMPLETE'
    candidates=[v['id'] for v in obj['included'] if v['type']=='subscriptionVersions']
    assert len(candidates)==1
    expected.update(candidates)
    print('Verified',pid,candidates)
group=api('/v1/subscriptionGroups/'+GROUP+'?include=versions')
expected.update(v['id'] for v in group['included'] if v['type']=='subscriptionGroupVersions')
assert len(expected)==4
build=api('/v1/builds/'+BUILD+'?include=app,preReleaseVersion')
a=build['data']['attributes']
assert build['data']['relationships']['app']['data']['id']==APP
assert any(v['type']=='preReleaseVersions' and v['attributes']['version']=='1.0.0' for v in build['included'])
assert a['version']=='1020' and a['processingState']=='VALID' and not a['expired'] and a['usesNonExemptEncryption'] is False
version=version_info()
assert version['attributes']['versionString']=='1.0.0' and version['attributes']['releaseType']=='MANUAL'
def territory_status():
    key=api('/v1/apps/'+APP+'/appAvailabilityV2')['data']['id']
    rows=listing('/v2/appAvailabilities/'+key+'/territoryAvailabilities?include=territory&limit=200')
    result={row['relationships']['territory']['data']['id']:row for row in rows}
    assert len(result)==len(rows) and 'CHN' in result
    print('Availability',len(result),sum(bool(r['attributes']['available']) for r in rows),'CHN',result['CHN']['attributes'],flush=True)
    return result
before=territory_status()
current=items()
state=review()['state']
print('Before',state,version['attributes']['appStoreState'])
if state in ('UNRESOLVED_ISSUES','READY_FOR_REVIEW'):
    if version['relationships']['build']['data']['id']!=BUILD:
        assert version['relationships']['build']['data']['id']=='5b7fe41a-8227-4b1c-8aba-c45d8eb3d858'
        patch('appStoreVersions',VERSION,relationships={'build':{'data':{'type':'builds','id':BUILD}}})
    assert version_info()['relationships']['build']['data']['id']==BUILD
    print('Selected 1020')
    if detail()['attributes']['notes'].strip()!=notes.strip():
        assert detail()['attributes']['notes'].startswith('Build 1016')
        patch('appStoreReviewDetails',detail()['id'],attributes={'notes':notes})
    assert detail()['attributes']['notes'].strip()==notes.strip()
    print('Verified redesign review notes')
    def others(rows):
        return {k:(v['id'],v['attributes']['available']) for k,v in rows.items() if k!='CHN'}
    assert len(others(before))==174 and all(flag for _,flag in others(before).values())
    china=before['CHN']
    assert china['type']=='territoryAvailabilities'
    if china['attributes']['available']:
        patch('territoryAvailabilities',china['id'],attributes={'available':False})
    for _ in range(12):
        after=territory_status()
        assert others(before)==others(after)
        if after['CHN']['attributes']['available'] is False:break
        time.sleep(5)
    assert after['CHN']['attributes']['available'] is False
    print('Verified mainland China excluded and 174 other territories unchanged',flush=True)
    if items()[VERSION]['attributes']['state']=='REJECTED':
        patch('reviewSubmissionItems',current[VERSION]['id'],attributes={'resolved':True})
    for _ in range(20):
        current=items()
        states=[i['attributes']['state'] for i in current.values()]
        print('Review items',states)
        if all(x=='READY_FOR_REVIEW' for x in states):break
        time.sleep(2)
    assert all(x=='READY_FOR_REVIEW' for x in states)
    if review()['state'] in ('READY_FOR_REVIEW','UNRESOLVED_ISSUES'):
        patch('reviewSubmissions',SUB,attributes={'submitted':True})
for _ in range(30):
    result=review()
    print('Submission',SUB,result['state'],result.get('submittedDate'),flush=True)
    if result['state'] in ('WAITING_FOR_REVIEW','IN_REVIEW'):break
    time.sleep(3)
assert result['state'] in ('WAITING_FOR_REVIEW','IN_REVIEW')
assert version_info()['relationships']['build']['data']['id']==BUILD and version_info()['attributes']['releaseType']=='MANUAL'
assert detail()['attributes']['notes'].strip()==notes.strip()
final=territory_status()
assert {k for k,v in final.items() if not v['attributes']['available']}=={'CHN'} and len(final)==175
report.update(submission_id=SUB,state=result['state'],submitted_date=result['submittedDate'],release_type='MANUAL',items={k:v['attributes']['state'] for k,v in items().items()})
save()
print('Confirmed',report)
