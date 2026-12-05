# 品飲手帳 Pro 月訂閱 NT$120＋年訂閱 NT$990（從寄往遠方複製）：訂閱群組＋在地化、訂閱＋在地化、台灣 NT$120 為基準自動換算各地區、上架地區（不含中國大陸）、
# 審核截圖與備註。可重跑。本機：ASC_KEY_PATH=keys/AuthKey_F9L9F86S76.p8 python scripts/asc_iap_setup.py
import json, os, sys, time, urllib.request, urllib.error
import jwt

APP = '6831868104'
BASE_TERRITORY = 'TWN'
GROUP_NAMES = {'zh-Hant': '品飲手帳 Pro', 'en-US': 'Dram & Vine Pro', 'ja': 'テイスティング手帳 Pro', 'ko': '테이스팅 노트 Pro', 'es-ES': 'Dram & Vine Pro', 'es-MX': 'Dram & Vine Pro'}
PRODUCTS = [
    {'id': 'com.austin410203.dramvine.pro.monthly', 'name': 'Dram & Vine Pro Monthly', 'period': 'ONE_MONTH', 'price': 120,
     'note': 'store/iap-review-note.txt', 'loc': {
        'zh-Hant': ('品飲手帳 Pro（月訂閱）', '每月更多 AI 額度：酒標辨識、侍酒師問答、品飲描述'),
        'en-US': ('Dram & Vine Pro (monthly)', 'More monthly AI: label scans, sommelier, notes'),
        'ja': ('テイスティング手帳 Pro（月額）', '毎月の AI 枠を拡大：ラベル読み取り・ソムリエ・コメント'),
        'ko': ('테이스팅 노트 Pro (월간)', '월간 AI 사용량 확대: 라벨 인식, 소믈리에, 노트'),
        'es-ES': ('Dram & Vine Pro (mensual)', 'Más IA al mes: etiquetas, sumiller y notas'),
        'es-MX': ('Dram & Vine Pro (mensual)', 'Más IA al mes: etiquetas, sumiller y notas')}},
    {'id': 'com.austin410203.dramvine.pro.yearly', 'name': 'Dram & Vine Pro Yearly', 'period': 'ONE_YEAR', 'price': 990,
     'note': 'store/iap-review-note-yearly.txt', 'loc': {
        'zh-Hant': ('品飲手帳 Pro（年訂閱）', '一年份 Pro，比月訂閱省三成：每月更多 AI 額度'),
        'en-US': ('Dram & Vine Pro (yearly)', 'A year of Pro, about 30% off monthly'),
        'ja': ('テイスティング手帳 Pro（年額）', '1 年分の Pro、月額より約 3 割お得'),
        'ko': ('테이스팅 노트 Pro (연간)', '1년 Pro, 월간보다 약 30% 절약'),
        'es-ES': ('Dram & Vine Pro (anual)', 'Un año de Pro, un 30% menos que mensual'),
        'es-MX': ('Dram & Vine Pro (anual)', 'Un año de Pro, un 30% menos que mensual')}},
]
KEY_ID = os.environ.get('ASC_KEY_ID', 'F9L9F86S76').strip(); ISSUER = os.environ.get('ASC_ISSUER_ID', '69a6de98-2fa2-47e3-e053-5b8c7c11a4d1').strip()
P8 = open(os.environ['ASC_KEY_PATH']).read()


def call(method, path, body=None, ok404=False):
    tok = jwt.encode({'iss': ISSUER, 'iat': int(time.time()), 'exp': int(time.time()) + 900, 'aud': 'appstoreconnect-v1'},
                     P8, algorithm='ES256', headers={'kid': KEY_ID})
    url = path if path.startswith('http') else 'https://api.appstoreconnect.apple.com' + path
    req = urllib.request.Request(url, method=method, data=json.dumps(body).encode() if body else None,
                                 headers={'Authorization': 'Bearer ' + tok, 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        msg = e.read().decode()[:800]
        if ok404 and e.code in (404, 409):
            return {'error': e.code, 'msg': msg}
        sys.exit(f'{method} {path} -> {e.code}: {msg}')


def all_pages(path):
    out, url = [], path
    while url:
        r = call('GET', url)
        out += r.get('data', [])
        url = r.get('links', {}).get('next')
    return out


rel = lambda t, i: {'data': {'type': t, 'id': i}}

# 1. group
groups = call('GET', f'/v1/apps/{APP}/subscriptionGroups?limit=50')['data']
group = next((g for g in groups if g['attributes']['referenceName'] == 'Dram & Vine Pro'), None)
if not group:
    group = call('POST', '/v1/subscriptionGroups', {'data': {'type': 'subscriptionGroups',
        'attributes': {'referenceName': 'Dram & Vine Pro'}, 'relationships': {'app': rel('apps', APP)}}})['data']
    print('created group', group['id'])
have = {l['attributes']['locale'] for l in call('GET', f"/v1/subscriptionGroups/{group['id']}/subscriptionGroupLocalizations")['data']}
for loc, name in GROUP_NAMES.items():
    if loc not in have:
        call('POST', '/v1/subscriptionGroupLocalizations', {'data': {'type': 'subscriptionGroupLocalizations',
            'attributes': {'locale': loc, 'name': name}, 'relationships': {'subscriptionGroup': rel('subscriptionGroups', group['id'])}}})
        print('group localization', loc)

def setup(P):
    PRODUCT, BASE_PRICE, SUB_LOC = P['id'], P['price'], P['loc']
    # 2. subscription
    subs = call('GET', f"/v1/subscriptionGroups/{group['id']}/subscriptions")['data']
    sub = next((s for s in subs if s['attributes']['productId'] == PRODUCT), None)
    if not sub:
        sub = call('POST', '/v1/subscriptions', {'data': {'type': 'subscriptions', 'attributes': {
            'name': P['name'], 'productId': PRODUCT, 'subscriptionPeriod': P['period'], 'familySharable': False, 'reviewNote': open(P['note'], encoding='utf-8').read(), 'groupLevel': 1},
            'relationships': {'group': rel('subscriptionGroups', group['id'])}}})['data']
        print('created subscription', sub['id'])
    sid = sub['id']
    note = open(P['note'], encoding='utf-8').read()
    if sub['attributes'].get('reviewNote') != note:
        call('PATCH', f'/v1/subscriptions/{sid}', {'data': {'type': 'subscriptions', 'id': sid, 'attributes': {'reviewNote': note}}})
        print('review note updated')
    locs = {l['attributes']['locale']: l for l in call('GET', f'/v1/subscriptions/{sid}/subscriptionLocalizations')['data']}
    have = set(locs)
    for loc, (name, desc) in SUB_LOC.items():
        cur = locs.get(loc)
        if cur and (cur['attributes'].get('name'), cur['attributes'].get('description')) != (name, desc):
            call('PATCH', f"/v1/subscriptionLocalizations/{cur['id']}", {'data': {'type': 'subscriptionLocalizations', 'id': cur['id'],
                'attributes': {'name': name, 'description': desc}}})
            print('subscription localization updated', loc)
        if loc not in have:
            call('POST', '/v1/subscriptionLocalizations', {'data': {'type': 'subscriptionLocalizations',
                'attributes': {'locale': loc, 'name': name, 'description': desc}, 'relationships': {'subscription': rel('subscriptions', sid)}}})
            print('subscription localization', loc)

    # 3. availability: every territory except China mainland
    terr = [t['id'] for t in all_pages('/v1/territories?limit=200') if t['id'] != 'CHN']
    av = call('GET', f'/v1/subscriptions/{sid}/subscriptionAvailability', ok404=True)
    if 'error' in av or not av.get('data'):
        call('POST', '/v1/subscriptionAvailabilities', {'data': {'type': 'subscriptionAvailabilities',
            'attributes': {'availableInNewTerritories': False},
            'relationships': {'subscription': rel('subscriptions', sid), 'availableTerritories': {'data': [{'type': 'territories', 'id': t} for t in terr]}}}})
        print('availability set for', len(terr), 'territories')

    # 4. prices: base price in Taiwan, equalized for all 175 territories (CHN included even though it's not available), equalized everywhere else
    existing = all_pages(f'/v1/subscriptions/{sid}/prices?limit=200&include=territory')
    priced = {p['relationships']['territory']['data']['id'] for p in existing if p.get('relationships', {}).get('territory', {}).get('data')}
    if BASE_TERRITORY not in priced:
        points = all_pages(f'/v1/subscriptions/{sid}/pricePoints?filter[territory]={BASE_TERRITORY}&limit=200')
        base = next(p for p in points if float(p['attributes']['customerPrice']) == BASE_PRICE)
        eq = all_pages(f"/v1/subscriptionPricePoints/{base['id']}/equalizations?limit=200&include=territory")
        todo = [(BASE_TERRITORY, base['id'])] + [(e['relationships']['territory']['data']['id'], e['id']) for e in eq]
        n = 0
        for t, pp in todo:
            if t in priced:   # 中國也要有價格（只是不上架），否則網頁「加入審查」會報 You must add a subscription price、API 狀態卡在 MISSING_METADATA
                continue
            call('POST', '/v1/subscriptionPrices', {'data': {'type': 'subscriptionPrices',
                'attributes': {'preserveCurrentPrice': False},
                'relationships': {'subscription': rel('subscriptions', sid), 'subscriptionPricePoint': rel('subscriptionPricePoints', pp),
                                  'territory': rel('territories', t)}}})
            n += 1
        usd = next((e for e in eq if e['relationships']['territory']['data']['id'] == 'USA'), None)
        print(f'prices set for {n} territories; Taiwan NT${BASE_PRICE}' + (f", USA ${usd['attributes']['customerPrice']}" if usd else ''))
    print('subscription', PRODUCT, 'id', sid, 'state', call('GET', f'/v1/subscriptions/{sid}')['data']['attributes'].get('state'))

    # 5. 審核截圖（訂閱頁；store/iap_review.png，由 CI store-shots 的 en_8_paywall 產生）
    import hashlib, pathlib
    shot = pathlib.Path('store/iap_review.png')
    if shot.exists():
        cur = call('GET', f'/v1/subscriptions/{sid}/appStoreReviewScreenshot', ok404=True)
        if cur.get('data') and os.environ.get('REPLACE_SHOTS') == '1':
            call('DELETE', f"/v1/subscriptionAppStoreReviewScreenshots/{cur['data']['id']}"); cur = {}
        if not cur.get('data'):
            img = shot.read_bytes()
            r = call('POST', '/v1/subscriptionAppStoreReviewScreenshots', {'data': {'type': 'subscriptionAppStoreReviewScreenshots',
                'attributes': {'fileName': shot.name, 'fileSize': len(img)}, 'relationships': {'subscription': rel('subscriptions', sid)}}})
            for op in r['data']['attributes']['uploadOperations']:
                req = urllib.request.Request(op['url'], data=img[op['offset']:op['offset'] + op['length']], method=op['method'],
                                             headers={h['name']: h['value'] for h in op['requestHeaders']})
                urllib.request.urlopen(req).read()
            call('PATCH', f"/v1/subscriptionAppStoreReviewScreenshots/{r['data']['id']}", {'data': {'type': 'subscriptionAppStoreReviewScreenshots',
                'id': r['data']['id'], 'attributes': {'uploaded': True, 'sourceFileChecksum': hashlib.md5(img).hexdigest()}}})
            print('review screenshot uploaded')
        print('subscription state', call('GET', f'/v1/subscriptions/{sid}')['data']['attributes'].get('state'))


for P in PRODUCTS:
    if len(sys.argv) > 1 and sys.argv[1] not in P['id']:
        continue
    setup(P)
