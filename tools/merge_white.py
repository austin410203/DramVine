# 把 _art/white_<lang>.json 合併進 public/data/i18n/<lang>.json，並檢查結構與繁中一致
import json, sys, os
src = json.load(open('_art/white_zh.json', encoding='utf-8'))
def same(a, b, path=''):
    if isinstance(a, dict):
        assert isinstance(b, dict) and set(a) == set(b), f'{path} keys {set(a) ^ set(b)}'
        for k in a: same(a[k], b[k], path + '.' + k)
    elif isinstance(a, list):
        assert isinstance(b, list) and len(a) == len(b), f'{path} len'
        for i, (x, y) in enumerate(zip(a, b)): same(x, y, f'{path}[{i}]')
for lang in sys.argv[1:]:
    d = json.load(open(f'_art/white_{lang}.json', encoding='utf-8'))
    same(src, d)
    p = f'public/data/i18n/{lang}.json'
    t = json.load(open(p, encoding='utf-8'))
    for sec in ('ui', 'aromas', 'countries', 'entries'): t[sec].update(d[sec])
    json.dump(t, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
    print(lang, 'merged', len(t['entries']), 'entries', d['ui']['white'], '|', d['entries']['chardonnay']['name'])
