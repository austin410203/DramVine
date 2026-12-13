"""品飲手帳 App Store 上架（從鳥鳴圖譜複製；本機直接跑：ASC_KEY_PATH=keys/AuthKey_F9L9F86S76.p8 python scripts/asc_release.py prepare）
  一次只送審一款 App：submit 只有老闆指定這款、且帳號沒有別的 App 在審查時才跑
  status   列出這個開發者帳號所有 App 最新版本的狀態（確認一次只送審一個 App）
  prepare  填版本資料：繁中／英文名稱、副標題、描述、關鍵字、網址、版權、類別、價格免費、地區、審核聯絡與備註、
           選最新的 TestFlight build、上傳截圖（store/screenshots/<locale>/*.png）。重跑會覆寫文字；截圖已有就略過（REPLACE_SHOTS=1 會先刪掉重傳）。
  submit   完整版 IAP 送審，加入版本後送出。只有老闆說可以才跑。
年齡分級、內容版權、App 隱私標籤是法律聲明，由老闆在 App Store Connect 網頁填（store/OWNER_TODO.md）。
Env: ASC_KEY_ID, ASC_ISSUER_ID, ~/private_keys/AuthKey_<ASC_KEY_ID>.p8, BUNDLE"""
import hashlib, json, os, pathlib, sys, time, urllib.error, urllib.request
import jwt

KEY_ID = os.environ.get('ASC_KEY_ID', 'F9L9F86S76'); ISSUER = os.environ.get('ASC_ISSUER_ID', '69a6de98-2fa2-47e3-e053-5b8c7c11a4d1')
BUNDLE = os.environ.get('BUNDLE', 'com.austin410203.dramvine')
ROOT = 'https://api.appstoreconnect.apple.com'
_M = pathlib.Path('store/metadata.json')
META = json.loads(_M.read_text(encoding='utf-8')) if _M.exists() else {}


def token():
    kp = os.environ.get('ASC_KEY_PATH') or str(pathlib.Path.home() / 'private_keys' / f'AuthKey_{KEY_ID}.p8')
    key = pathlib.Path(kp).read_text()
    now = int(time.time())
    return jwt.encode({'iss': ISSUER, 'iat': now, 'exp': now + 1200, 'aud': 'appstoreconnect-v1'}, key,
                      algorithm='ES256', headers={'kid': KEY_ID, 'typ': 'JWT'})


def call(method, path, body=None, ok_fail=False):
    req = urllib.request.Request(path if path.startswith('http') else ROOT + path, method=method,
                                 data=json.dumps(body).encode() if body else None,
                                 headers={'Authorization': 'Bearer ' + token(), 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        msg = f'{method} {path} -> {e.code}: {e.read().decode()[:6000]}'
        if ok_fail:
            print('  ! ' + msg); return None
        sys.exit(msg)


def get_all(path):
    out, url = [], path
    while url:
        r = call('GET', url)
        out += r.get('data', [])
        url = r.get('links', {}).get('next')
    return out


def status():
    for a in get_all('/v1/apps?limit=200'):
        at = a['attributes']
        vs = call('GET', f"/v1/apps/{a['id']}/appStoreVersions?limit=3&fields[appStoreVersions]=versionString,appStoreState,createdDate")['data']
        st = ', '.join(f"{v['attributes']['versionString']}={v['attributes']['appStoreState']}" for v in vs) or '(no version)'
        subs = call('GET', f"/v1/reviewSubmissions?filter[app]={a['id']}&limit=3", ok_fail=True) or {'data': []}
        ss = ', '.join(f"{s['attributes'].get('state')}@{(s['attributes'].get('submittedDate') or '')[:16]}" for s in subs['data'])
        print(f"{at['name']} [{at['bundleId']}] {a['id']}: {st} | submissions: {ss or '-'}")
        if at['bundleId'] == BUNDLE:
            for p in (call('GET', f"/v1/apps/{a['id']}/inAppPurchasesV2?limit=20", ok_fail=True) or {'data': []})['data']:
                print('   IAP', p['attributes'].get('productId'), p['attributes'].get('state'))


def app_id():
    return call('GET', f'/v1/apps?filter[bundleId]={BUNDLE}')['data'][0]['id']


def editable_version(app):
    vs = call('GET', f'/v1/apps/{app}/appStoreVersions?filter[platform]=IOS&limit=5')['data']
    for v in vs:
        if v['attributes']['appStoreState'] in ('PREPARE_FOR_SUBMISSION', 'DEVELOPER_REJECTED', 'REJECTED', 'METADATA_REJECTED', 'INVALID_BINARY'):
            if META.get('version') and v['attributes']['versionString'] != META['version']:   # 被退的 1.0 直接改成 2.0（原生版）
                call('PATCH', f"/v1/appStoreVersions/{v['id']}", {'data': {'type': 'appStoreVersions', 'id': v['id'],
                    'attributes': {'versionString': META['version']}}})
                print('  version renamed', v['attributes']['versionString'], '->', META['version'])
                v['attributes']['versionString'] = META['version']
            return v
    return call('POST', '/v1/appStoreVersions', {'data': {'type': 'appStoreVersions',
        'attributes': {'platform': 'IOS', 'versionString': META['version']},
        'relationships': {'app': {'data': {'type': 'apps', 'id': app}}}}})['data']


def upload_shot(set_id, path):
    img = path.read_bytes()
    r = call('POST', '/v1/appScreenshots', {'data': {'type': 'appScreenshots', 'attributes': {'fileName': path.name, 'fileSize': len(img)},
        'relationships': {'appScreenshotSet': {'data': {'type': 'appScreenshotSets', 'id': set_id}}}}})
    for op in r['data']['attributes']['uploadOperations']:
        req = urllib.request.Request(op['url'], data=img[op['offset']:op['offset'] + op['length']], method=op['method'],
                                     headers={h['name']: h['value'] for h in op['requestHeaders']})
        urllib.request.urlopen(req).read()
    call('PATCH', f"/v1/appScreenshots/{r['data']['id']}", {'data': {'type': 'appScreenshots', 'id': r['data']['id'],
        'attributes': {'uploaded': True, 'sourceFileChecksum': hashlib.md5(img).hexdigest()}}})


def prepare():
    app = app_id(); print('app', app)
    # App 資訊：名稱、副標題、隱私權政策網址（每個語言）、類別
    info = [i for i in call('GET', f'/v1/apps/{app}/appInfos')['data'] if i['attributes'].get('appStoreState') != 'READY_FOR_SALE'][0]
    rels = {k: {'data': {'type': 'appCategories', 'id': META[k]}} for k in
            ('primaryCategory', 'primarySubcategoryOne', 'primarySubcategoryTwo', 'secondaryCategory') if META.get(k)}
    call('PATCH', f"/v1/appInfos/{info['id']}", {'data': {'type': 'appInfos', 'id': info['id'], 'relationships': rels}}, ok_fail=True)
    # 年齡分級、內容版權是法律聲明：只讀出來看，由老闆在網頁填（store/OWNER_TODO.md）
    ar = call('GET', f"/v1/appInfos/{info['id']}/ageRatingDeclaration", ok_fail=True)
    print('  age rating (owner fills in)', json.dumps((ar or {}).get('data', {}).get('attributes'), ensure_ascii=False))
    print('  content rights (owner fills in)', call('GET', f'/v1/apps/{app}')['data']['attributes'].get('contentRightsDeclaration'))
    have = {l['attributes']['locale']: l['id'] for l in call('GET', f"/v1/appInfos/{info['id']}/appInfoLocalizations")['data']}
    for loc, L in META['locales'].items():
        attrs = {'name': L['name'], 'subtitle': L['subtitle'], 'privacyPolicyUrl': L['privacyUrl']}
        if loc in have:
            call('PATCH', f'/v1/appInfoLocalizations/{have[loc]}', {'data': {'type': 'appInfoLocalizations', 'id': have[loc], 'attributes': attrs}}, ok_fail=True)
        else:
            call('POST', '/v1/appInfoLocalizations', {'data': {'type': 'appInfoLocalizations', 'attributes': {'locale': loc, **attrs},
                'relationships': {'appInfo': {'data': {'type': 'appInfos', 'id': info['id']}}}}}, ok_fail=True)
        print('  app info', loc)

    # 價格：免費（台灣為基準）；地區：全部（不含中國大陸）
    pts = get_all(f'/v1/apps/{app}/appPricePoints?filter[territory]=TWN&limit=200')
    free = next(p for p in pts if float(p['attributes']['customerPrice']) == 0)
    call('POST', '/v1/appPriceSchedules', {'data': {'type': 'appPriceSchedules', 'relationships': {
        'app': {'data': {'type': 'apps', 'id': app}}, 'baseTerritory': {'data': {'type': 'territories', 'id': 'TWN'}},
        'manualPrices': {'data': [{'type': 'appPrices', 'id': '${p0}'}]}}},
        'included': [{'type': 'appPrices', 'id': '${p0}', 'attributes': {'startDate': None},
                      'relationships': {'appPricePoint': {'data': {'type': 'appPricePoints', 'id': free['id']}}}}]}, ok_fail=True)
    print('  price free')
    terr = [t['id'] for t in get_all('/v1/territories?limit=200')]   # 全部列出，中國大陸設成不上架
    if not call('GET', f'/v1/apps/{app}/appAvailabilityV2', ok_fail=True):
        call('POST', '/v2/appAvailabilities', {'data': {'type': 'appAvailabilities', 'attributes': {'availableInNewTerritories': True},
            'relationships': {'app': {'data': {'type': 'apps', 'id': app}}, 'territoryAvailabilities': {'data': [
                {'type': 'territoryAvailabilities', 'id': f'${{t{k}}}'} for k in range(len(terr))]}}},
            'included': [{'type': 'territoryAvailabilities', 'id': f'${{t{k}}}', 'attributes': {'available': t != 'CHN'},
                          'relationships': {'territory': {'data': {'type': 'territories', 'id': t}}}} for k, t in enumerate(terr)]}, ok_fail=True)
        print('  availability', len(terr))

    # 版本：版權、build、各語言描述與截圖
    v = editable_version(app); vid = v['id']; print('  version', v['attributes']['versionString'], v['attributes']['appStoreState'])
    call('PATCH', f'/v1/appStoreVersions/{vid}', {'data': {'type': 'appStoreVersions', 'id': vid,
        'attributes': {'copyright': META['copyright'], 'releaseType': 'MANUAL', 'usesIdfa': False}}}, ok_fail=True)
    builds = call('GET', f'/v1/builds?filter[app]={app}&sort=-uploadedDate&limit=5&fields[builds]=version,processingState,uploadedDate')['data']
    vb = [x for x in builds if x['attributes']['processingState'] == 'VALID']
    pre = call('GET', f"/v1/builds?filter[app]={app}&filter[preReleaseVersion.version]={META['version']}&sort=-uploadedDate&limit=5&fields[builds]=version,processingState", ok_fail=True)
    b = next((x for x in (pre or {}).get('data', []) if x['attributes']['processingState'] == 'VALID'), None) or vb[0]
    call('PATCH', f'/v1/appStoreVersions/{vid}/relationships/build', {'data': {'type': 'builds', 'id': b['id']}}, ok_fail=True)
    print('  build', b['attributes']['version'])
    vl = {l['attributes']['locale']: l['id'] for l in call('GET', f'/v1/appStoreVersions/{vid}/appStoreVersionLocalizations')['data']}
    for loc, L in META['locales'].items():
        attrs = {k: L[k] for k in ('description', 'keywords', 'promotionalText', 'supportUrl', 'marketingUrl')}
        if L.get('whatsNew') and META['version'] != '1.0': attrs['whatsNew'] = L['whatsNew']   # 第一版不能填「新功能」
        if loc in vl:
            call('PATCH', f'/v1/appStoreVersionLocalizations/{vl[loc]}', {'data': {'type': 'appStoreVersionLocalizations', 'id': vl[loc], 'attributes': attrs}}, ok_fail=True)
        else:
            vl[loc] = call('POST', '/v1/appStoreVersionLocalizations', {'data': {'type': 'appStoreVersionLocalizations', 'attributes': {'locale': loc, **attrs},
                'relationships': {'appStoreVersion': {'data': {'type': 'appStoreVersions', 'id': vid}}}}})['data']['id']
        sets = {s['attributes']['screenshotDisplayType']: s['id'] for s in call('GET', f'/v1/appStoreVersionLocalizations/{vl[loc]}/appScreenshotSets')['data']}
        files = sorted(pathlib.Path(f'store/screenshots/{L["shots"]}').glob('*.png'))
        sid = sets.get('APP_IPHONE_67') or call('POST', '/v1/appScreenshotSets', {'data': {'type': 'appScreenshotSets', 'attributes': {'screenshotDisplayType': 'APP_IPHONE_67'},
            'relationships': {'appStoreVersionLocalization': {'data': {'type': 'appStoreVersionLocalizations', 'id': vl[loc]}}}}})['data']['id']
        old = call('GET', f'/v1/appScreenshotSets/{sid}/appScreenshots')['data']
        if old and os.environ.get('REPLACE_SHOTS') == '1':
            for o in old: call('DELETE', f"/v1/appScreenshots/{o['id']}", ok_fail=True)
            old = []
        if not old:
            for f in files: upload_shot(sid, f)
        print('  version text + screenshots', loc, len(files))
        ipad = sorted(pathlib.Path(f'store/screenshots/ipad/{L["shots"]}').glob('*.png'))   # iPad 13 吋（App 支援 iPad 就一定要）
        if ipad:
            pid = sets.get('APP_IPAD_PRO_3GEN_129') or call('POST', '/v1/appScreenshotSets', {'data': {'type': 'appScreenshotSets', 'attributes': {'screenshotDisplayType': 'APP_IPAD_PRO_3GEN_129'},
                'relationships': {'appStoreVersionLocalization': {'data': {'type': 'appStoreVersionLocalizations', 'id': vl[loc]}}}}})['data']['id']
            old = call('GET', f'/v1/appScreenshotSets/{pid}/appScreenshots')['data']
            if old and os.environ.get('REPLACE_SHOTS') == '1':
                for o in old: call('DELETE', f"/v1/appScreenshots/{o['id']}", ok_fail=True)
                old = []
            if not old:
                for f in ipad: upload_shot(pid, f)
            print('  ipad screenshots', loc, len(ipad))

    # 審核聯絡人與備註
    R = META.get('review') or {}
    if not R.get('email') and META.get('copyReviewContactFrom'):   # 沿用老闆在別的 App 填過的審核聯絡人
        other = call('GET', f"/v1/apps?filter[bundleId]={META['copyReviewContactFrom']}")['data'][0]['id']
        for ov in call('GET', f'/v1/apps/{other}/appStoreVersions?limit=3')['data']:
            od = call('GET', f"/v1/appStoreVersions/{ov['id']}/appStoreReviewDetail", ok_fail=True)
            if od and od.get('data') and od['data']['attributes'].get('contactEmail'):
                a = od['data']['attributes']
                R = {'firstName': a['contactFirstName'], 'lastName': a['contactLastName'], 'email': a['contactEmail'], 'phone': a['contactPhone']}
                break
    attrs = {'contactFirstName': R['firstName'], 'contactLastName': R['lastName'], 'contactEmail': R['email'], 'contactPhone': R['phone'],
             'demoAccountRequired': False, 'notes': pathlib.Path('store/review-notes.md').read_text(encoding='utf-8')[:3900]}
    rd = call('GET', f'/v1/appStoreVersions/{vid}/appStoreReviewDetail', ok_fail=True)
    if rd and rd.get('data'):
        call('PATCH', f"/v1/appStoreReviewDetails/{rd['data']['id']}", {'data': {'type': 'appStoreReviewDetails', 'id': rd['data']['id'], 'attributes': attrs}}, ok_fail=True)
    else:
        call('POST', '/v1/appStoreReviewDetails', {'data': {'type': 'appStoreReviewDetails', 'attributes': attrs,
            'relationships': {'appStoreVersion': {'data': {'type': 'appStoreVersions', 'id': vid}}}}}, ok_fail=True)
    print('  review details')
    print('prepared', vid)


def cancel():
    """撤回審核中的送審（版本會回到 DEVELOPER_REJECTED，可以換 build 再送）"""
    app = app_id()
    for x in call('GET', f'/v1/reviewSubmissions?filter[app]={app}&limit=10')['data']:
        st = x['attributes'].get('state'); print('submission', x['id'], st)
        if st in ('WAITING_FOR_REVIEW', 'IN_REVIEW', 'UNRESOLVED_ISSUES', 'READY_FOR_REVIEW'):
            r = call('PATCH', f"/v1/reviewSubmissions/{x['id']}", {'data': {'type': 'reviewSubmissions', 'id': x['id'], 'attributes': {'canceled': True}}}, ok_fail=True)
            print('  canceled ->', (r or {}).get('data', {}).get('attributes', {}).get('state'))
    status()


def submit():
    app = app_id(); v = editable_version(app)
    print('version', v['attributes']['versionString'], v['attributes']['appStoreState'])
    subs = call('GET', f'/v1/reviewSubmissions?filter[app]={app}&limit=10')['data']
    open_ = [x for x in subs if x['attributes'].get('state') in ('READY_FOR_REVIEW', 'UNRESOLVED_ISSUES')]
    sub = open_[0]['id'] if open_ else call('POST', '/v1/reviewSubmissions', {'data': {'type': 'reviewSubmissions', 'attributes': {'platform': 'IOS'},
        'relationships': {'app': {'data': {'type': 'apps', 'id': app}}}}})['data']['id']
    print('submission', sub, open_[0]['attributes']['state'] if open_ else 'new')
    items = call('GET', f'/v1/reviewSubmissions/{sub}/items?include=appStoreVersion', ok_fail=True) or {'data': []}
    if not any(((i.get('relationships') or {}).get('appStoreVersion') or {}).get('data', {}) and i['relationships']['appStoreVersion']['data']['id'] == v['id'] for i in items['data']):
        call('POST', '/v1/reviewSubmissionItems', {'data': {'type': 'reviewSubmissionItems', 'relationships': {
            'reviewSubmission': {'data': {'type': 'reviewSubmissions', 'id': sub}}, 'appStoreVersion': {'data': {'type': 'appStoreVersions', 'id': v['id']}}}}}, ok_fail=True)
    # 第一個非消耗型內購要跟版本一起送：版本先加進 reviewSubmission，再送內購
    for p in call('GET', f'/v1/apps/{app}/inAppPurchasesV2?limit=20')['data']:
        st = p['attributes'].get('state'); print('  IAP', p['attributes']['productId'], st)
        if st in ('READY_TO_SUBMIT', 'DEVELOPER_ACTION_NEEDED', 'REJECTED'):
            r = call('POST', '/v1/inAppPurchaseSubmissions', {'data': {'type': 'inAppPurchaseSubmissions',
                'relationships': {'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': p['id']}}}}}, ok_fail=True)
            print('    submitted' if r else '    NOT submitted')
    for i in (call('GET', f'/v1/reviewSubmissions/{sub}/items', ok_fail=True) or {'data': []})['data']:
        print('  item', i['id'], i['attributes'].get('state'))
        if i['attributes'].get('state') in ('REJECTED', 'UNRESOLVED_ISSUES') and not i['attributes'].get('resolved'):   # 被退的項目標成已處理才能重送
            r = call('PATCH', f"/v1/reviewSubmissionItems/{i['id']}", {'data': {'type': 'reviewSubmissionItems', 'id': i['id'], 'attributes': {'resolved': True}}}, ok_fail=True)
            print('    resolved' if r else '    resolve failed', (r or {}).get('data', {}).get('attributes'))
    r = call('PATCH', f'/v1/reviewSubmissions/{sub}', {'data': {'type': 'reviewSubmissions', 'id': sub, 'attributes': {'submitted': True}}}, ok_fail=True)
    print('RESULT', 'submitted' if r else 'NOT submitted', (r or {}).get('data', {}).get('attributes', {}).get('state'))


cmd = sys.argv[1] if len(sys.argv) > 1 else 'status'
{'status': status, 'prepare': prepare, 'submit': submit, 'cancel': cancel}[cmd]()
