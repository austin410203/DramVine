# 白酒內容（2026-11-07 新增）：寫入 content.json，並輸出繁中待翻譯差異檔 _art/white_zh.json
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CP = os.path.join(ROOT, 'public/data/content.json')
ZP = os.path.join(ROOT, 'public/data/i18n/zh.json')

NEUTRAL = {
  "aromaGroups": [
    {"id": "wh_citrus", "color": "#d6b62a", "items": ["lemon", "lime", "grapefruit", "citrus"]},
    {"id": "wh_orchard", "color": "#8fae3a", "items": ["apple", "pear", "quince"]},
    {"id": "wh_stone", "color": "#e39a4d", "items": ["peach", "apricot", "nectarine"]},
    {"id": "wh_tropical", "color": "#e0a32b", "items": ["pineapple", "passion_fruit", "mango", "lychee", "melon"]},
    {"id": "wh_floral", "color": "#b493c6", "items": ["blossom", "honeysuckle", "rose", "jasmine"]},
    {"id": "wh_green", "color": "#6f9a45", "items": ["grass", "gooseberry", "green_pepper_leaf", "white_pepper"]},
    {"id": "wh_mineral", "color": "#8c9196", "items": ["wet_stone", "flint", "sea_salt"]},
    {"id": "wh_oak", "color": "#c29a5a", "items": ["butter", "vanilla", "toast", "almond"]},
    {"id": "wh_aged", "color": "#b07a2a", "items": ["honey", "marmalade", "petrol", "ginger"]},
  ],
  "structure": ["sweetness", "acidity", "body", "fruit", "alcohol", "finish"],
  "colors": [
    {"id": "w_pale", "hex": "#efe9b8"}, {"id": "w_lemon", "hex": "#e8d97a"},
    {"id": "w_gold", "hex": "#dcb448"}, {"id": "w_deepgold", "hex": "#c8902a"}, {"id": "w_amber", "hex": "#a86a22"},
  ],
  "sections": [
    {"id": "wh_basics", "items": ["white-serving", "white-styles", "sweet-wines"]},
    {"id": "wh_grapes", "items": ["chardonnay", "sauvignon-blanc", "riesling", "pinot-grigio", "chenin-blanc", "gewurztraminer", "viognier", "semillon", "albarino", "gruner-veltliner"]},
    {"id": "wh_regions", "items": ["chablis", "loire", "mosel", "alsace", "marlborough", "rias-baixas", "wachau", "sauternes"]},
  ],
}
G = lambda o, p, a, r, t: {"kind": "grape", "drink": "white", "origin": o, "profile": dict(zip(["sweetness", "acidity", "body", "fruit", "alcohol"], p)), "aromas": a, "related": r, "temp": t}
R = lambda o, r: {"kind": "region", "drink": "white", "origin": o, "related": r}
ENTRIES = {
  "white-serving": {"kind": "basic", "drink": "white", "stepIcons": ["thermometer", "ice_ball", "tulip_glass", "cork_bottle"]},
  "white-styles": {"kind": "basic", "drink": "white", "stepIcons": ["lemon", "wine_barrel", "cake", "balance"]},
  "sweet-wines": {"kind": "basic", "drink": "white", "stepIcons": ["clock", "grapes", "sun", "laurel"], "related": ["sauternes", "riesling", "semillon"]},
  "chardonnay": G("FR", [1, 3, 4, 3, 4], ["apple", "lemon", "butter", "vanilla", "toast", "peach"], ["chablis", "white-styles"], "10–13°C"),
  "sauvignon-blanc": G("FR", [1, 5, 2, 4, 3], ["grapefruit", "lime", "gooseberry", "grass", "passion_fruit"], ["loire", "marlborough"], "7–10°C"),
  "riesling": G("DE", [2, 5, 2, 4, 2], ["lime", "apple", "peach", "wet_stone", "petrol", "honey"], ["mosel", "alsace", "sweet-wines"], "7–10°C"),
  "pinot-grigio": G("IT", [1, 3, 2, 3, 3], ["pear", "lemon", "apple", "almond", "blossom"], ["alsace"], "7–10°C"),
  "chenin-blanc": G("FR", [2, 5, 3, 4, 3], ["quince", "apple", "honey", "pear", "blossom"], ["loire", "sweet-wines"], "8–11°C"),
  "gewurztraminer": G("FR", [2, 2, 4, 5, 4], ["lychee", "rose", "ginger", "peach", "honey"], ["alsace"], "8–11°C"),
  "viognier": G("FR", [1, 2, 4, 5, 4], ["apricot", "peach", "honeysuckle", "jasmine", "mango"], ["chardonnay"], "10–13°C"),
  "semillon": G("FR", [3, 3, 4, 3, 3], ["lemon", "honey", "marmalade", "apricot", "toast"], ["sauternes", "sweet-wines"], "8–12°C"),
  "albarino": G("ES", [1, 4, 2, 4, 3], ["lime", "grapefruit", "peach", "sea_salt", "blossom"], ["rias-baixas"], "7–10°C"),
  "gruner-veltliner": G("AT", [1, 4, 2, 3, 3], ["lime", "apple", "white_pepper", "green_pepper_leaf", "grass"], ["wachau"], "7–10°C"),
  "chablis": R("FR", ["chardonnay", "burgundy"]),
  "loire": R("FR", ["sauvignon-blanc", "chenin-blanc"]),
  "mosel": R("DE", ["riesling"]),
  "alsace": R("FR", ["riesling", "gewurztraminer", "pinot-grigio"]),
  "marlborough": R("NZ", ["sauvignon-blanc"]),
  "rias-baixas": R("ES", ["albarino"]),
  "wachau": R("AT", ["gruner-veltliner", "riesling"]),
  "sauternes": R("FR", ["semillon", "sauvignon-blanc", "sweet-wines"]),
}
NOTE_ICONS = {"風味": "nose", "產區": "map_pin", "等級": "laurel", "分級": "laurel", "風格": "tulip_glass", "土壤": "map_scroll", "知名": "chateau", "釀造": "wine_barrel", "品種": "grapes"}

ZH = {
 "ui": {
  "white": "白酒",
  "hero_white_title": "陽光、酸度與花果香",
  "hero_white_sub": "10 個品種 · 8 個產區 · 3 堂入門課",
  "sec_wh_basics": "入門", "sec_wh_grapes": "白葡萄品種", "sec_wh_regions": "經典產區",
  "help_look_white": "把杯子斜放在白紙前看顏色：年輕清爽的白酒偏水白、淡檸檬黃；橡木桶熟成、陳年或甜酒會轉為金黃到琥珀色。",
  "help_aroma_white": "白酒的香氣比較細，酒溫不要太冰。先找大方向：柑橘、蘋果梨、桃杏、熱帶水果、花香、青草、礦石？有沒有奶油、烤麵包（橡木桶）或蜂蜜（陳年）的味道？",
  "help_structure_white": "白酒沒有明顯單寧，重點是酸度與甜度的平衡：酸度看兩頰分泌唾液的程度；甜度看舌尖；酒體像比較水和牛奶的厚度；餘韻是吞下後風味停留多久。",
  "g_wh_citrus": "柑橘", "g_wh_orchard": "蘋果梨", "g_wh_stone": "核果", "g_wh_tropical": "熱帶水果", "g_wh_floral": "花香",
  "g_wh_green": "青草草本", "g_wh_mineral": "礦物", "g_wh_oak": "橡木與奶油", "g_wh_aged": "陳年與甜香",
  "c_w_pale": "水白", "c_w_lemon": "檸檬黃", "c_w_gold": "金黃", "c_w_deepgold": "深金", "c_w_amber": "琥珀"
 },
 "aromas": {"lemon": "檸檬", "lime": "萊姆", "grapefruit": "葡萄柚", "quince": "榲桲", "apricot": "杏桃", "nectarine": "油桃",
  "pineapple": "鳳梨", "passion_fruit": "百香果", "mango": "芒果", "lychee": "荔枝", "melon": "哈密瓜", "honeysuckle": "金銀花",
  "jasmine": "茉莉花", "gooseberry": "醋栗", "green_pepper_leaf": "番茄葉", "white_pepper": "白胡椒", "wet_stone": "濕石頭",
  "flint": "打火石", "butter": "奶油", "marmalade": "柑橘果醬", "petrol": "汽油味"},
 "countries": {"DE": "德國", "AT": "奧地利", "NZ": "紐西蘭"},
 "entries": {
  "white-serving": {"name": "白酒的適飲溫度", "sub": "Serving White Wine", "tagline": "冰過頭會喝不到香氣，太溫又顯得甜膩鬆散。",
   "intro": "白酒通常要冰著喝，但不是越冰越好。冰太低會把香氣鎖住，只剩酸；溫度太高則酒精與甜味變得明顯。依照酒的風格調整溫度，是喝好白酒最簡單的一步。",
   "steps": [{"h": "清爽型 7–10°C", "t": "白蘇維濃、麗絲玲、阿爾巴利諾等，冰箱冷藏約 2–3 小時，拿出來後再放幾分鐘。"},
             {"h": "冰桶快速降溫", "t": "冰塊加水再加一把鹽，約 15–20 分鐘就能把常溫白酒降到適飲溫度，比冷凍庫安全。"},
             {"h": "飽滿型 10–13°C", "t": "橡木桶熟成的夏多內、維歐尼耶，稍微不那麼冰，奶油與堅果香才會出來。用比紅酒杯小一點的鬱金香杯。"},
             {"h": "開瓶後保存", "t": "塞回瓶塞冷藏，約可保存 3–5 天。氣泡酒用專用瓶塞，1–3 天內喝完。"}],
   "tip": "在台灣的夏天，倒好的酒很快就變溫，每次少倒一點、瓶子放回冰桶。"},
  "white-styles": {"name": "白酒的四種風格", "sub": "Styles of White Wine", "tagline": "清爽、芳香、圓潤、甜美——先知道想喝哪一種。",
   "intro": "白酒的差異主要來自三件事：酸度、有沒有用橡木桶、殘糖多少。把它們組合起來，大致可以分成四種風格，點酒或買酒時用這四個詞，店員就能快速理解你的喜好。",
   "steps": [{"h": "清爽高酸型", "t": "不過桶、酸度明亮，帶柑橘與青草，例如白蘇維濃、阿爾巴利諾、夏布利。適合海鮮與沙拉。"},
             {"h": "飽滿過桶型", "t": "在橡木桶發酵或熟成，帶奶油、香草、烤麵包香，例如加州或勃根地的夏多內。適合奶油醬汁與烤雞。"},
             {"h": "甜型與半甜型", "t": "保留部分糖分，例如德國的 Spätlese 麗絲玲、索甸貴腐甜酒。適合辣菜、藍紋起司與甜點。"},
             {"h": "芳香型", "t": "花香果香特別濃郁，例如格烏茲塔明那、維歐尼耶。適合東南亞料理、咖哩。"}],
   "tip": "酒標寫 Trocken（德國）、Sec（法國）代表不甜；Halbtrocken、Demi-Sec 則是半甜。"},
  "sweet-wines": {"name": "甜白酒的秘密", "sub": "Late Harvest, Noble Rot & Ice Wine", "tagline": "晚摘、貴腐、冰酒——把葡萄的糖濃縮起來。",
   "intro": "好的甜白酒甜而不膩，靠的是高酸度撐住糖分。釀造的關鍵是讓葡萄裡的水分變少、糖分變濃，常見有三種方法。",
   "steps": [{"h": "晚摘 Late Harvest", "t": "讓葡萄留在樹上更久，糖分持續累積，德國稱 Spätlese、Auslese。"},
             {"h": "貴腐 Noble Rot", "t": "秋天的晨霧讓灰黴菌附著在葡萄上，吸走水分、帶來蜂蜜與杏桃乾的香氣，代表產區是索甸與匈牙利托凱。"},
             {"h": "冰酒 Ice Wine", "t": "等到零下 7°C 以下葡萄結冰才採收壓榨，只流出濃縮的甜汁，以德國、加拿大最有名。"},
             {"h": "怎麼喝", "t": "冰到 8–10°C，小杯慢慢喝。配鵝肝、藍紋起司或水果塔，也可以直接當甜點。"}],
   "tip": "甜白酒的酸度與糖分都高，開瓶後冷藏能放一到兩週。"},
  "chardonnay": {"name": "夏多內", "sub": "Burgundy, France", "tagline": "百變的白葡萄之王：從清爽的夏布利到奶油感的加州。",
   "intro": "全世界最受歡迎的白葡萄，原產於勃根地。本身香氣中性，所以非常能反映產區氣候與釀酒手法：涼爽產區帶青蘋果與檸檬，溫暖產區帶桃子與熱帶水果，經過橡木桶與乳酸發酵則有奶油、香草與烤麵包香。",
   "notes": [{"h": "風味特色", "t": "青蘋果、檸檬、水蜜桃；過桶後有奶油、香草、烤麵包與堅果。"},
             {"h": "代表產區", "t": "法國勃根地（夏布利、Meursault）、美國加州、澳洲 Margaret River、香檳區（白中白）。"}],
   "pairing": "奶油龍蝦、烤雞、焗烤海鮮、白醬義大利麵。", "tip": "香檳的「白中白」（Blanc de Blancs）就是 100% 夏多內釀的。"},
  "sauvignon-blanc": {"name": "白蘇維濃", "sub": "Loire, France", "tagline": "葡萄柚、百香果與剛割過的青草，清爽又奔放。",
   "intro": "源自法國羅亞爾河谷與波爾多，以明亮的高酸度與鮮明的香氣著稱，通常不過桶、趁年輕喝。紐西蘭馬爾堡的版本熱帶果香特別濃郁，讓它在全世界大受歡迎。",
   "notes": [{"h": "風味特色", "t": "葡萄柚、萊姆、百香果、醋栗、青草、番茄葉。"},
             {"h": "代表產區", "t": "法國 Sancerre、Pouilly-Fumé、紐西蘭馬爾堡、智利、南非。"}],
   "pairing": "山羊起司、生蠔、涼拌海鮮、蘆筍、越南菜。", "tip": "波爾多會把它和榭密雍混釀，連甜酒索甸也用它來提供酸度。"},
  "riesling": {"name": "麗絲玲", "sub": "Mosel, Germany", "tagline": "高酸、透明、能陳年，從極乾到極甜都迷人。",
   "intro": "德國最重要的白葡萄，被許多侍酒師視為最高貴的白葡萄品種。酸度極高、不過桶，能精準反映葡萄園的土壤。風格從不甜到甜都有，陳年後會發展出特殊的「汽油味」與蜂蜜香。",
   "notes": [{"h": "風味特色", "t": "萊姆、青蘋果、白桃、濕石頭；陳年後有汽油味、蜂蜜。"},
             {"h": "甜度等級", "t": "德國 Prädikat 等級：Kabinett → Spätlese → Auslese → BA → TBA，採收越晚越濃郁。"}],
   "pairing": "泰式料理、辣味炒菜、豬肉、鴨肉、壽司。", "tip": "酒標寫 Trocken 是不甜；看不懂甜度時，酒精度越低通常越甜。"},
  "pinot-grigio": {"name": "灰皮諾", "sub": "Pinot Grigio / Pinot Gris", "tagline": "義大利的清爽日常，阿爾薩斯的圓潤華麗。",
   "intro": "黑皮諾的變種，果皮帶粉灰色。在義大利東北部稱 Pinot Grigio，風格清爽、酸度適中、容易入口；在法國阿爾薩斯稱 Pinot Gris，酒體更飽滿，帶香料與蜂蜜感。",
   "notes": [{"h": "風味特色", "t": "西洋梨、檸檬、青蘋果、杏仁、白花。"},
             {"h": "代表產區", "t": "義大利 Friuli、Veneto、Alto Adige；法國阿爾薩斯；美國奧勒岡。"}],
   "pairing": "清蒸魚、海鮮義大利麵、沙拉、日式料理。", "tip": "想要清爽選義大利 Pinot Grigio，想要飽滿選阿爾薩斯 Pinot Gris。"},
  "chenin-blanc": {"name": "白梢楠", "sub": "Loire, France", "tagline": "榲桲與蜂蜜，從氣泡、不甜到貴腐甜酒都能釀。",
   "intro": "羅亞爾河谷中段的代表品種，酸度很高，因此能釀出各種風格：氣泡酒、不甜白酒、半甜到貴腐甜酒都有，而且非常耐陳放。南非是目前全世界種植最多的地方。",
   "notes": [{"h": "風味特色", "t": "榲桲、青蘋果、西洋梨、蜂蜜、白花，陳年後帶蜂蠟感。"},
             {"h": "代表產區", "t": "法國 Vouvray、Savennières、Saumur；南非 Swartland。"}],
   "pairing": "烤豬肉、鹹酥雞、咖哩、蘋果塔。", "tip": "Vouvray 的酒標可能寫 Sec（不甜）、Demi-Sec（半甜）或 Moelleux（甜）。"},
  "gewurztraminer": {"name": "格烏茲塔明那", "sub": "Alsace, France", "tagline": "荔枝與玫瑰的濃烈香氣，一聞就認得。",
   "intro": "名字中的 Gewürz 是德文的「香料」。粉紅色果皮、酸度偏低、酒體豐滿，香氣是所有葡萄中最好辨認的：荔枝、玫瑰與薑，非常適合搭配香料重的亞洲料理。",
   "notes": [{"h": "風味特色", "t": "荔枝、玫瑰、薑、水蜜桃、蜂蜜。"},
             {"h": "代表產區", "t": "法國阿爾薩斯、德國、義大利 Alto Adige、紐西蘭。"}],
   "pairing": "泰式綠咖哩、港式燒臘、印度菜、蒙斯特起司。", "tip": "盲飲時聞到明顯的荔枝香，八成就是它。"},
  "viognier": {"name": "維歐尼耶", "sub": "Rhône, France", "tagline": "杏桃、金銀花與飽滿的質地。",
   "intro": "北隆河孔德里約（Condrieu）的品種，曾在 1960 年代幾乎絕種，如今在世界各地復興。香氣濃郁芬芳、酸度偏低、酒體圓潤，有時也會少量加入希哈中一起發酵。",
   "notes": [{"h": "風味特色", "t": "杏桃、水蜜桃、金銀花、茉莉花、芒果。"},
             {"h": "代表產區", "t": "法國 Condrieu、Château-Grillet、美國加州、澳洲。"}],
   "pairing": "龍蝦、扇貝、雞肉咖哩、杏桃甜點。", "tip": "要趁年輕喝，香氣最奔放。"},
  "semillon": {"name": "榭密雍", "sub": "Bordeaux, France", "tagline": "貴腐甜酒的靈魂，也能釀出耐陳的乾白。",
   "intro": "波爾多的重要白葡萄，皮薄、容易感染貴腐菌，是索甸甜酒的主角。在澳洲 Hunter Valley 則釀成低酒精、不過桶的乾白酒，陳年十年後會出現驚人的蜂蜜與烤麵包香。",
   "notes": [{"h": "風味特色", "t": "檸檬、蜂蜜、柑橘果醬、杏桃、烤麵包。"},
             {"h": "代表產區", "t": "法國索甸、Pessac-Léognan；澳洲 Hunter Valley。"}],
   "pairing": "鵝肝、藍紋起司、水果塔（甜型）；烤魚（乾型）。", "tip": "常和白蘇維濃混釀：榭密雍給酒體，白蘇維濃給酸度。"},
  "albarino": {"name": "阿爾巴利諾", "sub": "Rías Baixas, Spain", "tagline": "大西洋海風裡的萊姆與海鹽。",
   "intro": "西班牙西北部加利西亞的代表品種，葡萄園靠近大西洋，常用棚架種植以避開潮濕。酸度明亮、帶柑橘與白桃，尾韻常有淡淡的鹹味，是搭配海鮮的最佳選擇之一。",
   "notes": [{"h": "風味特色", "t": "萊姆、葡萄柚、白桃、白花、海鹽。"},
             {"h": "代表產區", "t": "西班牙下海灣（Rías Baixas）；葡萄牙 Vinho Verde（稱 Alvarinho）。"}],
   "pairing": "生蠔、西班牙海鮮飯、炸花枝、鹽烤魚。", "tip": "冰到 8°C 左右，配台灣的熱炒海鮮也很對味。"},
  "gruner-veltliner": {"name": "綠維特林納", "sub": "Wachau, Austria", "tagline": "奧地利的招牌：萊姆、白胡椒與清脆的口感。",
   "intro": "奧地利種植最多的葡萄，風格從清爽易飲到濃郁耐陳都有。最大的特色是帶有白胡椒與青豆般的辛香，酸度清爽，非常百搭，連很難配酒的蘆筍、朝鮮薊都能搭。",
   "notes": [{"h": "風味特色", "t": "萊姆、青蘋果、白胡椒、番茄葉、青草。"},
             {"h": "代表產區", "t": "奧地利瓦豪、Kamptal、Kremstal。"}],
   "pairing": "維也納炸豬排、蘆筍、沙拉、越南春捲。", "tip": "瓦豪的等級 Steinfeder → Federspiel → Smaragd，酒體依序變飽滿。"},
  "chablis": {"name": "夏布利", "sub": "Chablis, France", "tagline": "石灰岩與牡蠣化石：最純粹的夏多內。",
   "intro": "勃根地最北邊的產區，氣候涼爽，土壤含有大量古代牡蠣化石的 Kimmeridgian 石灰岩。這裡的夏多內多半不過桶或只輕微過桶，酸度高、帶檸檬與礦石感，風格和加州夏多內完全不同。",
   "notes": [{"h": "分級", "t": "Petit Chablis → Chablis → Chablis Premier Cru → Chablis Grand Cru（7 塊特級園）。"},
             {"h": "風格", "t": "青蘋果、檸檬、濕石頭、海鹽；特級園陳年後帶蜂蜜與堅果。"}],
   "pairing": "生蠔、白酒蛤蜊、壽司、清蒸魚。", "tip": "「夏布利配生蠔」是最經典的餐酒搭配之一。"},
  "loire": {"name": "羅亞爾河谷", "sub": "Loire Valley, France", "tagline": "城堡之河，白蘇維濃與白梢楠的故鄉。",
   "intro": "沿著法國最長的河流延伸近千公里，被稱為「法國的花園」。上游 Sancerre、Pouilly-Fumé 以白蘇維濃聞名；中段 Vouvray、Savennières 是白梢楠的重鎮；下游 Muscadet 則以清爽的白酒搭配生蠔。",
   "notes": [{"h": "知名產區", "t": "Sancerre、Pouilly-Fumé、Vouvray、Savennières、Muscadet。"},
             {"h": "風格", "t": "清爽、高酸、礦物感，價格通常比勃根地親民。"}],
   "pairing": "山羊起司、淡水魚、生蠔、蔬菜料理。", "tip": "Pouilly-Fumé 常帶一點打火石般的煙燻礦物味。"},
  "mosel": {"name": "摩塞爾", "sub": "Mosel, Germany", "tagline": "世界最陡的葡萄園，板岩上的麗絲玲。",
   "intro": "德國西部沿著蜿蜒的摩塞爾河，葡萄園坡度可達 60 度以上，必須人工採收。藍色與紅色的板岩土壤吸熱又排水，釀出酒精度低、酸度高、極為細緻的麗絲玲。",
   "notes": [{"h": "風格", "t": "萊姆、青蘋果、白桃、板岩礦物感，從不甜到極甜都有。"},
             {"h": "知名村莊", "t": "Bernkastel、Piesport、Wehlen、Ürzig。"}],
   "pairing": "豬肉料理、德國香腸、川菜、壽司。", "tip": "許多摩塞爾麗絲玲只有 7–9% 酒精度，帶一點甜，很適合入門。"},
  "alsace": {"name": "阿爾薩斯", "sub": "Alsace, France", "tagline": "法德之間的童話小鎮，芳香白酒的天堂。",
   "intro": "位於法國東北、與德國相鄰，孚日山脈擋住了雨水，讓這裡成為法國最乾燥的產區之一。酒標通常直接標示品種，以麗絲玲、格烏茲塔明那、灰皮諾與蜜思嘉最為重要。",
   "notes": [{"h": "品種", "t": "四大貴族品種：麗絲玲、格烏茲塔明那、灰皮諾、蜜思嘉。"},
             {"h": "分級", "t": "Alsace AOC → Alsace Grand Cru（51 塊特級園）；甜酒有 VT（晚摘）與 SGN（貴腐）。"}],
   "pairing": "酸菜醃肉、洋蔥塔、蒙斯特起司、亞洲料理。", "tip": "阿爾薩斯的酒多用細長的笛型瓶，很好辨認。"},
  "marlborough": {"name": "馬爾堡", "sub": "Marlborough, New Zealand", "tagline": "讓全世界愛上白蘇維濃的地方。",
   "intro": "紐西蘭南島北端，日照充足、夜晚涼爽，日夜溫差大。1980 年代起，這裡的白蘇維濃以爆炸性的百香果、葡萄柚與青草香征服全世界，至今仍是紐西蘭最重要的產區。",
   "notes": [{"h": "風格", "t": "百香果、葡萄柚、萊姆、醋栗、青草，酸度明亮。"},
             {"h": "其他品種", "t": "黑皮諾與氣泡酒也越來越受到肯定。"}],
   "pairing": "海鮮沙拉、青醬料理、泰式涼拌、生魚片。", "tip": "大多使用旋轉瓶蓋，方便又能保留新鮮果香。"},
  "rias-baixas": {"name": "下海灣", "sub": "Rías Baixas, Spain", "tagline": "大西洋峽灣邊的綠色西班牙。",
   "intro": "位於西班牙西北角加利西亞，海岸線被許多峽灣切割，氣候涼爽多雨，和印象中炎熱的西班牙完全不同。葡萄常用花崗岩柱撐起的棚架種植，幾乎只種阿爾巴利諾。",
   "notes": [{"h": "風格", "t": "萊姆、白桃、白花、海鹽，清爽帶鹹。"},
             {"h": "子產區", "t": "Val do Salnés、O Rosal、Condado do Tea。"}],
   "pairing": "加利西亞章魚、生蠔、淡菜、烤沙丁魚。", "tip": "當地人最愛的搭配是水煮章魚佐紅椒粉。"},
  "wachau": {"name": "瓦豪", "sub": "Wachau, Austria", "tagline": "多瑙河畔石牆梯田的頂級白酒。",
   "intro": "奧地利多瑙河沿岸的世界文化遺產河谷，陡峭的石牆梯田上種植綠維特林納與麗絲玲。白天溫暖、夜晚有森林吹來的冷風，讓葡萄同時擁有成熟度與清爽酸度。",
   "notes": [{"h": "分級", "t": "Steinfeder（輕盈）→ Federspiel（中等）→ Smaragd（飽滿），Smaragd 名稱來自當地的綠色蜥蜴。"},
             {"h": "品種", "t": "綠維特林納與麗絲玲為主。"}],
   "pairing": "維也納炸豬排、烤雞、蘆筍、亞洲料理。", "tip": "Smaragd 等級的酒可以陳放十年以上。"},
  "sauternes": {"name": "索甸", "sub": "Sauternes, France", "tagline": "秋霧與貴腐菌釀出的金色甜酒。",
   "intro": "波爾多南部，Ciron 河與加龍河交會處的秋天晨霧，讓葡萄感染貴腐菌而濃縮乾縮。以榭密雍為主、白蘇維濃為輔，需要多次逐粒挑選採收，產量極低，是世界最著名的甜白酒。",
   "notes": [{"h": "風格", "t": "蜂蜜、杏桃乾、柑橘果醬、番紅花、烤杏仁，甜而有酸度支撐。"},
             {"h": "分級", "t": "1855 年分級中，Château d'Yquem 被列為獨一無二的「特等一級」。"}],
   "pairing": "鵝肝、藍紋起司、焦糖布丁、水果塔。", "tip": "冰到 8–10°C，一瓶 375 ml 半瓶就夠四五個人分享。"}
 }
}

if __name__ == '__main__':
    c = json.load(open(CP, encoding='utf-8'))
    c['aromaGroups']['white'] = NEUTRAL['aromaGroups']
    c['structure']['white'] = NEUTRAL['structure']
    c['colors']['white'] = NEUTRAL['colors']
    c['sections']['white'] = NEUTRAL['sections']
    for k, e in ENTRIES.items():
        tx = ZH['entries'][k]
        if tx.get('notes'):
            e['noteIcons'] = [next((v for kk, v in NOTE_ICONS.items() if kk in n['h']), 'map_scroll') for n in tx['notes']]
        if 'stepIcons' in e: assert len(e['stepIcons']) == len(tx['steps']), k
        c['entries'][k] = e
    c['icons'].update({'wh_step_look': 'tulip_glass', 'wh_step_basic': 'wine_label'})
    json.dump(c, open(CP, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
    z = json.load(open(ZP, encoding='utf-8'))
    for sec in ('ui', 'aromas', 'countries', 'entries'): z[sec].update(ZH[sec])
    json.dump(z, open(ZP, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
    json.dump(ZH, open(os.path.join(ROOT, '_art/white_zh.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
    # 檢查：所有香氣都有中文名
    ar = {a for gs in c['aromaGroups'].values() for g in gs for a in g['items']} | {a for e in c['entries'].values() for a in e.get('aromas', [])}
    print('entries', len(c['entries']), 'missing aromas', ar - set(z['aromas']))
