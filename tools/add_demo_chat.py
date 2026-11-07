"""商店截圖用的示範對話（iOS 啟動參數 --demochat 會讀 ui.demo_chat：[問, 答, 問, 答]），並修正 ask_sub 漏掉白酒。"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent / 'public' / 'data' / 'i18n'

CHAT = {
    'zh': [
        '根據我的手帳，推薦下一支酒',
        '你給聖朱里安那支波爾多 **4.5 星**，最愛黑醋栗、雪松和菸草；Sancerre 的高酸度也很合你。\n\n下一支可以試試：\n- **納帕谷卡本內蘇維濃**：一樣有黑醋栗和雪松，果味更成熟，單寧比較圓潤\n- **托斯卡尼 Bolgheri**：卡本內＋梅洛混釀，多了一點香草和皮革\n\n開瓶前 1 小時醒酒，16–18°C 最好喝。',
        '那 Islay 威士忌呢？',
        '你給 Kildalton 10 年 4 星，泥煤煙燻 5 分。想換個方向可以選 **雪莉桶熟成的 Islay**：煙燻還在，多了乾果和可可的甜，收尾更長。',
    ],
    'en': [
        'Recommend my next bottle based on my journal',
        'You gave the Saint-Julien Bordeaux **4.5 stars** and loved its blackcurrant, cedar and tobacco, and the bright acidity of your Sancerre suited you too.\n\nTry next:\n- **Napa Valley Cabernet Sauvignon**: the same blackcurrant and cedar, riper fruit and rounder tannins\n- **Bolgheri, Tuscany**: a Cabernet–Merlot blend with a touch of vanilla and leather\n\nDecant it an hour ahead and serve at 16–18°C.',
        'And for Islay whisky?',
        'You rated Kildalton 10 at 4 stars with smoke at 5/5. For a change, try a **sherry-cask Islay**: the peat smoke stays, with added dried fruit and cocoa sweetness and a longer finish.',
    ],
    'ja': [
        '手帳をもとに次の一本を提案して',
        'サン・ジュリアンのボルドーに **4.5 つ星**。カシス、杉、タバコの香りがお気に入りで、サンセールの高い酸もお好みのようです。\n\n次の一本におすすめ：\n- **ナパ・ヴァレーのカベルネ・ソーヴィニヨン**：同じカシスと杉の香りに、より熟した果実味とまろやかなタンニン\n- **トスカーナのボルゲリ**：カベルネとメルローのブレンドで、バニラとレザーのニュアンス\n\n1 時間前にデキャンタージュして、16〜18°C でどうぞ。',
        'アイラのウイスキーなら？',
        'キルダルトン 10 年は 4 つ星、スモーク 5/5 でしたね。気分を変えるなら **シェリー樽熟成のアイラ** を。ピートのスモークはそのままに、ドライフルーツやカカオの甘さが加わり、余韻も長くなります。',
    ],
    'ko': [
        '내 노트를 바탕으로 다음 술을 추천해 줘',
        '생쥘리앵 보르도에 **별 4.5개**를 주셨고 블랙커런트, 삼나무, 담배 향을 특히 좋아하셨어요. 상세르의 높은 산도도 잘 맞으셨고요.\n\n다음으로 추천해요:\n- **나파 밸리 카베르네 소비뇽**: 같은 블랙커런트와 삼나무 향에 더 잘 익은 과일 맛, 부드러운 타닌\n- **토스카나 볼게리**: 카베르네와 메를로 블렌드로 바닐라와 가죽 향이 더해져요\n\n1시간 전에 디캔팅하고 16–18°C로 즐기세요.',
        '아일라 위스키라면요?',
        '킬달턴 10년에 별 4개, 스모키함 5/5를 주셨죠. 색다르게 **셰리 캐스크 숙성 아일라**를 추천해요. 피트 스모크는 그대로, 건과일과 코코아의 단맛이 더해지고 여운이 길어요.',
    ],
    'es': [
        'Recomiéndame la próxima botella según mi cuaderno',
        'Le diste **4,5 estrellas** al burdeos de Saint-Julien y te encantaron su grosella negra, cedro y tabaco; la acidez viva de tu Sancerre también te gustó.\n\nPrueba ahora:\n- **Cabernet Sauvignon de Napa Valley**: la misma grosella negra y cedro, fruta más madura y taninos más redondos\n- **Bolgheri, Toscana**: un coupage de Cabernet y Merlot con un toque de vainilla y cuero\n\nDecántalo una hora antes y sírvelo a 16–18 °C.',
        '¿Y un whisky de Islay?',
        'Le diste 4 estrellas a Kildalton 10 con el ahumado en 5/5. Para cambiar, prueba un **Islay de barrica de jerez**: mantiene el humo de turba y suma frutos secos, cacao y un final más largo.',
    ],
}
SUB = {'zh': '關於紅酒、白酒、威士忌的任何問題都可以問', 'ja': 'ワインやウイスキーのことなら何でも聞いてください'}

for lang, chat in CHAT.items():
    p = ROOT / f'{lang}.json'
    d = json.loads(p.read_text(encoding='utf-8'))
    d['ui']['demo_chat'] = chat
    if lang in SUB: d['ui']['ask_sub'] = SUB[lang]
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(lang, 'ok')
