"""等級與參考價（1.2，2026-12-18）：寫入 content.json（tiers / ladders / awards / fx）與五語介面字串。可重跑。
- tiers：入門／中階／高級三級，價格是 750 ml（威士忌 700–750 ml）全球零售大約範圍，單位美元；high 為 None 表示「以上」。
  這是本 App 的分級，不是官方評等。錨點是 2026-12 查到的公開售價，其餘為編輯估計，所以介面一律寫「約」並附說明。
- ladders：官方或公會的分級制度（低→高），專有名詞不翻譯。
- awards：公開比賽結果。不放 Parker、Wine Spectator 等付費酒評的分數。
錨點與來源：store/PRICE_SOURCES.md
"""
import json, pathlib
R = pathlib.Path(__file__).resolve().parent.parent / 'public' / 'data'
# 入門(低,高,代表酒) | 中階 | 高級
T = {
# 紅葡萄
'cabernet-sauvignon': [(10,25,'Casillero del Diablo','Columbia Crest'),(25,90,"Jordan",'Montes Alpha'),(90,None,"Stag's Leap Wine Cellars",'Opus One')],
'merlot': [(10,25,'Columbia Crest','Blackstone'),(25,80,'Duckhorn','Northstar'),(80,None,'Masseto','Petrus')],
'pinot-noir': [(12,30,'Louis Jadot Bourgogne','Cono Sur'),(30,100,'Gevrey-Chambertin Village','Felton Road'),(100,None,'Vosne-Romanée Premier Cru','Chambertin Grand Cru')],
'syrah': [(10,25,'Yellow Tail Shiraz','Penfolds Koonunga Hill'),(25,90,'Saint-Joseph','Cornas'),(90,None,'Hermitage','Penfolds Grange')],
'grenache': [(10,25,'Côtes du Rhône','Campo de Borja'),(25,80,'Gigondas','Châteauneuf-du-Pape'),(80,None,'Château Rayas',"Álvaro Palacios L'Ermita")],
'tempranillo': [(10,25,'Rioja Crianza','Campo Viejo'),(25,90,'Rioja Reserva','Ribera del Duero'),(90,None,'Vega Sicilia Unico','Pingus')],
'sangiovese': [(10,25,'Chianti','Morellino di Scansano'),(25,70,'Chianti Classico Riserva','Rosso di Montalcino'),(70,None,'Brunello di Montalcino','Tignanello')],
'nebbiolo': [(18,35,'Langhe Nebbiolo',"Nebbiolo d'Alba"),(35,100,'Barbaresco','Barolo'),(100,None,'Gaja Barbaresco','Giacomo Conterno Monfortino')],
'malbec': [(8,22,'Alamos','Trapiche'),(22,70,'Catena Alta','Achaval-Ferrer'),(70,None,'Catena Zapata Adrianna','Viña Cobos')],
'zinfandel': [(10,22,'Bogle Old Vine','Ravenswood'),(22,60,'Ridge Lytton Springs','Seghesio'),(60,None,'Turley','Martinelli Jackass Hill')],
'cabernet-franc': [(12,25,'Chinon','Saumur-Champigny'),(25,70,'Bourgueil','Catherine & Pierre Breton'),(70,None,'Clos Rougeard','Château Cheval Blanc')],
'gamay': [(10,20,'Beaujolais','Beaujolais-Villages'),(20,45,'Morgon','Fleurie'),(45,None,'Marcel Lapierre Cuvée Marcel','Yvon Métras')],
# 紅酒產區
'bordeaux': [(12,30,'Mouton Cadet','Bordeaux Supérieur'),(30,120,'Cru Bourgeois','Saint-Émilion Grand Cru'),(120,None,'Château Margaux','Château Lafite Rothschild')],
'burgundy': [(18,40,'Bourgogne Pinot Noir','Bourgogne Hautes-Côtes'),(40,130,'Gevrey-Chambertin','Pommard'),(130,None,'Chambertin Grand Cru','Romanée-Conti')],
'rhone': [(10,25,'Guigal Côtes du Rhône','Côtes du Rhône Villages'),(25,90,'Gigondas','Châteauneuf-du-Pape'),(90,None,'Côte-Rôtie','Hermitage')],
'rioja': [(10,25,'Campo Viejo','Crianza'),(25,70,'La Rioja Alta Viña Ardanza','Reserva'),(70,None,'La Rioja Alta 904','CVNE Imperial Gran Reserva')],
'tuscany': [(10,28,'Chianti','Rosso di Toscana'),(28,90,'Chianti Classico Riserva','Brunello di Montalcino'),(90,None,'Sassicaia','Ornellaia')],
'piedmont': [(12,35,"Barbera d'Asti",'Langhe Nebbiolo'),(35,100,'Produttori del Barbaresco','Barolo'),(100,None,'Gaja','Giacomo Conterno')],
'napa': [(20,45,'Robert Mondavi','Louis M. Martini'),(45,120,'Frog\'s Leap','Stag\'s Leap Artemis'),(120,None,'Opus One','Screaming Eagle')],
'barossa': [(10,25,'Jacob\'s Creek','Peter Lehmann'),(25,90,'Torbreck The Struie','St Hallett Blackwell'),(90,None,'Henschke Hill of Grace','Torbreck RunRig')],
'mendoza': [(8,22,'Alamos','Trapiche'),(22,70,'Catena Alta','Zuccardi Q'),(70,None,'Catena Zapata Adrianna','Zuccardi Finca Piedra Infinita')],
'chile': [(8,20,'Casillero del Diablo','Cono Sur'),(20,70,'Montes Alpha','Marques de Casa Concha'),(70,None,'Don Melchor','Almaviva')],
# 白葡萄
'chardonnay': [(10,25,'Mâcon-Villages','Kendall-Jackson'),(25,90,'Chablis Premier Cru','Chateau Montelena'),(90,None,'Meursault Premier Cru','Montrachet Grand Cru')],
'sauvignon-blanc': [(10,22,'Kim Crawford','Villa Maria'),(22,60,'Cloudy Bay','Sancerre'),(60,None,'Didier Dagueneau','Château Haut-Brion Blanc')],
'riesling': [(10,25,'Dr. Loosen Dr. L','Chateau Ste. Michelle'),(25,80,'Joh. Jos. Prüm Kabinett','Alsace Grand Cru'),(80,None,'Trimbach Clos Ste. Hune','Egon Müller Scharzhofberger')],
'pinot-grigio': [(8,18,'Cavit','Ecco Domani'),(18,40,'Santa Margherita','Alsace Pinot Gris'),(40,None,'Jermann','Zind-Humbrecht Grand Cru')],
'chenin-blanc': [(10,22,'Ken Forrester Petit','Vouvray'),(22,60,'Savennières','Domaine Huet'),(60,None,'Nicolas Joly Coulée de Serrant','Clos Rougeard Brézé')],
'gewurztraminer': [(12,25,'Hugel','Alsace AOC'),(25,60,'Alsace Grand Cru','Cantina Tramin Nussbaumer'),(60,None,'Vendanges Tardives','Sélection de Grains Nobles')],
'viognier': [(10,25,'Yalumba Y Series',"Pays d'Oc"),(25,70,'Yalumba The Virgilius','Condrieu'),(70,None,'Guigal La Doriane','Château-Grillet')],
'semillon': [(10,25,'Bordeaux Blanc','Peter Lehmann'),(25,70,'Tyrrell\'s Vat 1','Pessac-Léognan Blanc'),(70,None,'Château Climens','Château d\'Yquem')],
'albarino': [(12,22,'Burgáns','Martín Códax'),(22,45,'Pazo Señorans','Do Ferreiro'),(45,None,'Do Ferreiro Cepas Vellas','Pazo Señorans Selección de Añada')],
'gruner-veltliner': [(10,22,'Grüner Veltliner Steinfeder','Laurenz V.'),(22,50,'Federspiel','Schloss Gobelsburg'),(50,None,'Smaragd','F.X. Pichler')],
# 白酒產區
'chablis': [(18,35,'Petit Chablis','Chablis'),(35,90,'Chablis Premier Cru','William Fèvre'),(90,None,'Chablis Grand Cru','Raveneau')],
'loire': [(10,25,'Muscadet','Touraine Sauvignon'),(25,70,'Sancerre','Pouilly-Fumé'),(70,None,'Didier Dagueneau Silex','Clos Rougeard')],
'mosel': [(12,28,'Dr. Loosen','Gutsriesling'),(28,90,'Joh. Jos. Prüm Spätlese','Große Lage GG'),(90,None,'Egon Müller Scharzhofberger','Trockenbeerenauslese')],
'alsace': [(12,28,'Trimbach','Hugel Classic'),(28,80,'Alsace Grand Cru','Zind-Humbrecht'),(80,None,'Trimbach Clos Ste. Hune','Sélection de Grains Nobles')],
'marlborough': [(10,20,'Kim Crawford','Villa Maria'),(20,45,'Cloudy Bay','Greywacke'),(45,None,'Cloudy Bay Te Koko','Dog Point Section 94')],
'rias-baixas': [(12,22,'Martín Códax','Burgáns'),(22,45,'Pazo Señorans','Do Ferreiro'),(45,None,'Do Ferreiro Cepas Vellas','Zárate El Palomar')],
'wachau': [(15,28,'Steinfeder','Domäne Wachau'),(28,60,'Federspiel','Domäne Wachau Smaragd'),(60,None,'F.X. Pichler','Prager Smaragd')],
'sauternes': [(20,45,'Sauternes AOC','Barsac'),(45,120,'Château Guiraud','Château Suduiraut'),(120,None,'Château Climens','Château d\'Yquem')],
# 威士忌類型
'single-malt-scotch': [(35,70,'Glenfiddich 12','Laphroaig 10'),(70,200,'Lagavulin 16','Macallan 12 Sherry Oak'),(200,None,'Glenfiddich 21','Macallan 18 Sherry Oak')],
'blended-scotch': [(15,40,'Johnnie Walker Black Label','Chivas Regal 12'),(40,130,'Johnnie Walker Gold Label','Chivas Regal 18'),(130,None,'Johnnie Walker Blue Label','Royal Salute 21')],
'bourbon': [(18,40,'Buffalo Trace',"Maker's Mark"),(40,120,'Woodford Reserve Double Oaked',"Blanton's"),(120,None,"Michter's 10",'Pappy Van Winkle')],
'rye': [(22,40,'Rittenhouse','Bulleit Rye'),(40,120,'Pikesville','WhistlePig 10'),(120,None,'WhistlePig 15',"Michter's 10 Rye")],
'irish': [(20,45,'Jameson','Bushmills Original'),(45,130,'Redbreast 12','Green Spot'),(130,None,'Redbreast 21','Midleton Very Rare')],
'japanese': [(30,80,'Suntory Toki','Nikka From The Barrel'),(80,250,'Hibiki Japanese Harmony','Yamazaki 12'),(250,None,'Yamazaki 18','Hibiki 21')],
'taiwanese': [(50,90,'Kavalan Classic','Omar Bourbon Cask'),(90,200,'Kavalan Solist Ex-Bourbon','Omar Cask Strength'),(200,None,'Kavalan Solist Vinho Barrique','Kavalan Solist Amontillado')],
'canadian': [(12,35,'Canadian Club','Crown Royal'),(35,90,'Lot No. 40','Pike Creek'),(90,None,'Crown Royal 18','Canadian Club 40')],
# 蘇格蘭產區
'speyside': [(35,70,'Glenfiddich 12','The Glenlivet 12'),(70,200,'Macallan 12 Sherry Oak','Aberlour A\'bunadh'),(200,None,'Macallan 18','Glenfarclas 25')],
'highlands': [(35,70,'Glenmorangie Original','Old Pulteney 12'),(70,200,'Dalmore 15','Oban 14'),(200,None,'Dalmore 18','Glendronach 21')],
'islay': [(45,75,'Laphroaig 10','Ardbeg 10'),(75,200,'Lagavulin 16','Ardbeg Corryvreckan'),(200,None,'Bowmore 21','Laphroaig 25')],
'lowlands': [(35,65,'Auchentoshan American Oak','Glenkinchie 12'),(65,180,'Auchentoshan Three Wood','Bladnoch 14'),(180,None,'Auchentoshan 21','Rosebank')],
'campbeltown': [(50,80,'Glen Scotia Double Cask','Kilkerran 12'),(80,220,'Springbank 10','Springbank 15'),(220,None,'Springbank 18','Springbank 21')],
'islands': [(40,80,'Talisker 10','Highland Park 12'),(80,220,'Talisker Distillers Edition','Highland Park 15'),(220,None,'Talisker 18','Highland Park 21')],
}
L = {
 'medoc': ('Médoc 1855', ['Cinquième Cru','Quatrième Cru','Troisième Cru','Deuxième Cru','Premier Cru']),
 'stem': ('Saint-Émilion 2022', ['Grand Cru Classé','Premier Grand Cru Classé','Premier Grand Cru Classé A']),
 'bourg': ('Bourgogne', ['Régionale','Village','Premier Cru','Grand Cru']),
 'rhone': ('Côtes du Rhône', ['Côtes du Rhône','Côtes du Rhône Villages','Crus']),
 'rioja': ('Rioja', ['Crianza','Reserva','Gran Reserva']),
 'cc': ('Chianti Classico', ['Annata','Riserva','Gran Selezione']),
 'beauj': ('Beaujolais', ['Beaujolais','Beaujolais-Villages','Crus du Beaujolais']),
 'chablis': ('Chablis', ['Petit Chablis','Chablis','Chablis Premier Cru','Chablis Grand Cru']),
 'vdp': ('VDP', ['Gutswein','Ortswein','Erste Lage','Große Lage']),
 'prad': ('Prädikatswein', ['Kabinett','Spätlese','Auslese','Beerenauslese','Trockenbeerenauslese']),
 'als': ('Alsace', ['Alsace','Alsace Grand Cru']),
 'saut': ('Sauternes & Barsac 1855', ['Deuxième Cru','Premier Cru','Premier Cru Supérieur']),
 'wach': ('Vinea Wachau', ['Steinfeder','Federspiel','Smaragd']),
}
LU = {'bordeaux':['medoc','stem'],'burgundy':['bourg'],'pinot-noir':['bourg'],'chardonnay':['bourg'],'rhone':['rhone'],'rioja':['rioja'],'tempranillo':['rioja'],
 'tuscany':['cc'],'sangiovese':['cc'],'gamay':['beauj'],'chablis':['chablis'],'mosel':['vdp','prad'],'riesling':['vdp','prad'],'alsace':['als'],
 'sauternes':['saut'],'semillon':['saut'],'wachau':['wach'],'gruner-veltliner':['wach']}
W = "World's Best Single Malt · World Whiskies Awards"; J = 'No. 1 · Judgment of Paris'
A = {
 'single-malt-scotch':[(2026,'Bowmore 21 Sherry Oak Cask',W),(2025,'The GlenAllachie 12',W),(2021,'The GlenAllachie 10 Cask Strength Batch 4',W)],
 'speyside':[(2025,'The GlenAllachie 12',W),(2021,'The GlenAllachie 10 Cask Strength Batch 4',W),(2017,'Craigellachie 31',W)],
 'highlands':[(2016,'Old Pulteney Vintage 1989',W)],
 'islay':[(2026,'Bowmore 21 Sherry Oak Cask',W),(2013,'Ardbeg Galileo',W),(2010,'Ardbeg Corryvreckan',W)],
 'islands':[(2009,'Highland Park 21',W),(2007,'Talisker 18',W)],
 'japanese':[(2020,'Hakushu 25',W),(2018,'Hakushu 25',W),(2012,'Yamazaki 25',W),(2011,'Yamazaki 1984',W),(2008,'Yoichi 1987',W)],
 'taiwanese':[(2015,'Kavalan Solist Vinho Barrique',W)],
 'irish':[(2019,'Teeling 24 Vintage Reserve',W)],
 'napa':[(1976,"Stag's Leap Wine Cellars Cabernet Sauvignon 1973",J),(1976,'Chateau Montelena Chardonnay 1973',J)],
 'cabernet-sauvignon':[(1976,"Stag's Leap Wine Cellars Cabernet Sauvignon 1973",J)],
 'chardonnay':[(1976,'Chateau Montelena Chardonnay 1973',J)],
}
c = json.loads((R/'content.json').read_text(encoding='utf-8'))
want = {i for i, e in c['entries'].items() if e['kind'] not in ('basic', 'cask')}
assert want == set(T), (want ^ set(T))
for i, e in c['entries'].items():
    for k in ('tiers','ladders','awards'): e.pop(k, None)
    if i in T:
        t = T[i]
        assert t[0][1] == t[1][0] and t[1][1] == t[2][0], i   # 三級價格首尾相接
        e['tiers'] = [{'id': n, 'low': x[0], **({'high': x[1]} if x[1] else {}), 'ex': list(x[2:])} for n, x in zip(('entry','mid','high'), t)]
    if i in LU: e['ladders'] = [{'name': L[k][0], 'steps': L[k][1]} for k in LU[i]]
    if i in A: e['awards'] = [{'year': y, 'name': n, 'org': o} for y, n, o in A[i]]
# 美元 → 各語言顯示幣別的概算匯率（只用來顯示「約」價）
c['fx'] = {'zh': {'sym': 'NT$', 'rate': 32}, 'en': {'sym': 'US$', 'rate': 1}, 'ja': {'sym': '¥', 'rate': 155}, 'ko': {'sym': '₩', 'rate': 1450}, 'es': {'sym': 'US$', 'rate': 1}}
(R/'content.json').write_text(json.dumps(c, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')

K = ['grade_title','tier_entry','tier_mid','tier_high','price_about','price_up','price_note','ladder_title','ladder_hint','award_title','f_tier','f_official','f_ref','ref_note','scan_grade_hint']
S = {
'zh': ['等級與參考價','入門','中階','高級','約 {a}–{b}','約 {a} 以上','一瓶（700–750 ml）的零售大約價格，會因年份、地區、稅和通路而不同。三個等級是本 App 依價位整理的，不是官方評等。','官方分級','由低到高','公開得獎紀錄','等級','官方分級','參考價','AI 依酒標估計，僅供參考，請以實際售價為準。','也會估計等級和參考價。'],
'en': ['Level & typical price','Entry','Mid-range','Premium','About {a}–{b}','About {a} and up','Rough retail price for one bottle (700–750 ml). It varies with vintage, country, tax and shop. The three levels are our own, based on price, not an official rating.','Official classification','Lowest to highest','Award winners','Level','Classification','Typical price','AI estimate from the label. Check the actual price before you buy.','It also estimates the level and typical price.'],
'ja': ['ランクと参考価格','入門','中級','高級','約 {a}〜{b}','約 {a} 以上','1 本（700〜750 ml）のおおよその小売価格です。ヴィンテージ、国、税、店によって変わります。3 段階のランクは価格をもとに当アプリがまとめたもので、公式の評価ではありません。','公式の格付け','下位から上位へ','受賞歴','ランク','公式格付け','参考価格','ラベルをもとにした AI の推定です。実際の価格をご確認ください。','ランクと参考価格も推定します。'],
'ko': ['등급과 참고 가격','입문','중급','고급','약 {a}–{b}','약 {a} 이상','한 병(700–750 ml)의 대략적인 소매가예요. 빈티지, 나라, 세금, 판매처에 따라 달라요. 세 등급은 가격을 기준으로 앱에서 나눈 것이며 공식 평가가 아니에요.','공식 등급','낮은 등급부터','수상 기록','등급','공식 등급','참고 가격','라벨을 보고 AI가 추정한 값이에요. 실제 가격을 확인하세요.','등급과 참고 가격도 추정해요.'],
'es': ['Nivel y precio orientativo','Básico','Medio','Alto','Unos {a}–{b}','Desde unos {a}','Precio aproximado por botella (700–750 ml). Cambia según la añada, el país, los impuestos y la tienda. Los tres niveles son nuestros, según el precio; no son una valoración oficial.','Clasificación oficial','De menor a mayor','Premios','Nivel','Clasificación','Precio orientativo','Estimación de la IA a partir de la etiqueta. Comprueba el precio real.','También estima el nivel y el precio orientativo.'],
}
for lang, v in S.items():
    assert len(v) == len(K), lang
    p = R/'i18n'/f'{lang}.json'; d = json.loads(p.read_text(encoding='utf-8'))
    kv = dict(zip(K, v)); hint = kv.pop('scan_grade_hint')
    d['ui'].update(kv)
    if hint not in d['ui']['ai_scan_hint']: d['ui']['ai_scan_hint'] = d['ui']['ai_scan_hint'].rstrip() + ('' if lang in ('zh','ja') else ' ') + hint
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print('ok', len(T))
