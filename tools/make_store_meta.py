"""產生 store/metadata.json（App Store 五語上架文案），並檢查 Apple 字數上限。
python tools/make_store_meta.py"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASE = 'https://dramvine.austin410203.workers.dev/legal'

L = {}
L['zh-Hant'] = dict(
    name='品飲手帳 Dram & Vine',
    subtitle='你的隨身 AI 侍酒師',
    keywords='品酒,紅酒,白酒,威士忌,葡萄酒,侍酒師,酒標,筆記,葡萄品種,產區,單一麥芽,配餐,醒酒,香氣,評分',
    promotionalText='拍下酒標，AI 幫你填好酒名、產區、品種；用拉桿和香氣標籤幾秒記完一杯。侍酒師還會讀你的手帳，推薦下一支你會喜歡的酒。',
    description='''品飲手帳是一本放在口袋裡的品酒筆記，加上一位隨時可以問的 AI 侍酒師。紅酒、白酒、威士忌都能記。

■ 隨身 AI 侍酒師
・牛排配什麼酒、這支要不要醒、單一麥芽和調和差在哪，直接問就好
・打開「參考我的手帳」，侍酒師會看你評過的酒和喜歡的香氣，推薦下一支、整理你的口味偏好
・在任何圖鑑條目或品飲記錄裡都能一鍵發問，侍酒師會接著那個主題回答

■ 拍酒標，自動填好
・拍下或選一張酒標照片，AI 讀出酒名、酒莊、年份、產區、品種或桶型、酒精濃度
・順便推測可能的香氣與口感，全部可以再手動修改

■ 幾秒記完一杯
・依 WSET 品飲架構設計：外觀顏色、香氣標籤、甜度／酸度／單寧／酒體／餘韻拉桿，每一格都有文字說明
・威士忌有自己的維度：果香、泥煤煙燻、辛香、酒體
・總評星等、會不會再買、配餐、價格、地點、自由筆記
・按一下，AI 把你點選的內容整理成一段通順的品飲描述

■ 手繪圖鑑：紅酒 27 篇、白酒 21 篇、威士忌 25 篇
・葡萄品種：卡本內蘇維濃、黑皮諾、夏多內、麗絲玲……
・產區：波爾多、勃根地、隆河、羅亞爾河、納帕谷、Islay、斯貝塞……
・基本功：品飲五步驟、讀懂酒標、適飲溫度、配餐原則、桶型與熟成
・每篇都有水彩插圖、風味輪廓與代表香氣

■ 你的手帳
・照片牆、搜尋、依種類篩選，每筆記錄都有風味雷達圖
・資料只存在你的手機裡，可以匯出備份、換手機再匯入

■ 免費與 Pro
・免費版每月：15 次酒標辨識、30 次侍酒師提問、15 次整理品飲描述
・品飲手帳 Pro（台灣年訂閱 NT$990／年，或月訂閱 NT$120／月）：每月 AI 額度大幅提高，例如約 800 次提問或約 1,300 次酒標辨識，三種功能共用、每月自動恢復
・訂閱會自動續訂，可隨時在 Apple 帳號的訂閱項目取消
不用註冊。免費版在圖鑑與手帳頁底部有一條小廣告，Pro 沒有廣告。
繁體中文、English、日本語、한국어、Español

本 App 僅供已達法定飲酒年齡者使用。飲酒過量，有害健康。
隱私權政策：%s/privacy
使用條款（Apple EULA）：https://www.apple.com/legal/internet-services/itunes/dev/stdeula/''' % BASE)

L['en-US'] = dict(
    name='Dram & Vine: Tasting Journal',
    subtitle='Your pocket AI sommelier',
    keywords='wine,whisky,whiskey,red,white,sommelier,label,scanner,notes,grape,region,scotch,malt,pairing,cellar',
    promotionalText='Snap a label and AI fills in the name, region and grape. Log a glass in seconds with sliders and aroma chips; your sommelier picks the next bottle from your journal.',
    description='''Dram & Vine is a tasting notebook for your pocket, with an AI sommelier you can ask anything. Log red wine, white wine and whisky.

YOUR POCKET AI SOMMELIER
- What goes with steak? Should I decant this? Single malt or blend? Just ask
- Turn on "Use my journal" and the sommelier looks at the bottles you rated and the aromas you loved to recommend your next bottle and sum up your taste
- Ask from any guide entry or tasting note and the sommelier picks up that topic

SNAP THE LABEL, FIELDS FILLED
- Take or choose a photo of a label and AI reads the name, producer, vintage, region, grape or cask, and ABV
- It also suggests likely aromas and structure, and you can edit everything

LOG A GLASS IN SECONDS
- Built on the WSET tasting approach: colour, aroma chips and sliders for sweetness, acidity, tannin, body and finish, each with a plain-language label
- Whisky has its own dimensions: fruit, peat smoke, spice and body
- Star rating, would-buy-again, food, price, place and free notes
- One tap and AI turns your picks into a readable tasting note

ILLUSTRATED GUIDE: 27 RED, 21 WHITE, 25 WHISKY ENTRIES
- Grapes: Cabernet Sauvignon, Pinot Noir, Chardonnay, Riesling and more
- Regions: Bordeaux, Burgundy, Rhône, Loire, Napa Valley, Islay, Speyside and more
- Basics: the five steps of tasting, reading a label, serving temperature, food pairing, casks and ageing
- Every entry has a watercolour illustration, a flavour profile and key aromas

YOUR JOURNAL
- Photo wall, search and filters, with a flavour radar for every note
- Your notes stay on your phone; export a backup and import it on a new phone

FREE AND PRO
- Free every month: 15 label scans, 30 sommelier questions and 15 written notes
- Dram & Vine Pro, yearly or monthly subscription: a much bigger monthly AI allowance (for example about 800 questions or about 1,300 label scans), shared by all three features and refilled every month
- The subscription renews automatically; cancel any time in your Apple Account subscriptions
No sign-up. The free version shows one small banner ad on the Guide and Journal screens; Pro has no ads.
繁體中文、English、日本語、한국어、Español

For people of legal drinking age only. Please drink responsibly.
Privacy Policy: %s/privacy
Terms of Use (Apple EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/''' % BASE)

L['ja'] = dict(
    name='テイスティング手帳 Dram & Vine',
    subtitle='ポケットにAIソムリエ',
    keywords='ワイン,ウイスキー,赤ワイン,白ワイン,ソムリエ,ラベル,記録,ノート,品種,産地,シングルモルト,ペアリング',
    promotionalText='ラベルを撮れば AI が銘柄・産地・品種を入力。スライダーと香りのタグで一杯を数秒で記録。ソムリエがあなたの手帳を読んで、次の一本を提案します。',
    description='''テイスティング手帳は、ポケットに入るテイスティングノートと、いつでも質問できる AI ソムリエのアプリです。赤ワイン、白ワイン、ウイスキーを記録できます。

■ ポケットに AI ソムリエ
・ステーキに合うワインは？デキャンタは必要？シングルモルトとブレンデッドの違いは？気軽に質問できます
・「手帳を参照」をオンにすると、あなたが評価したお酒や好きな香りをもとに、次の一本の提案や好みの分析をしてくれます
・図鑑の項目や記録からワンタップで質問でき、その話題の続きで答えます

■ ラベルを撮るだけで自動入力
・ラベルを撮影するか写真を選ぶと、AI が銘柄、生産者、ヴィンテージ、産地、品種や樽、アルコール度数を読み取ります
・香りや味わいの候補も提案。すべて手動で修正できます

■ 一杯を数秒で記録
・WSET のテイスティング手法をもとに設計：外観の色、香りのタグ、甘味・酸味・タンニン・ボディ・余韻のスライダー（各段階に言葉の説明つき）
・ウイスキーは果実味、ピートのスモーク、スパイス、ボディで記録
・星の評価、また買うか、料理、価格、場所、自由メモ
・ワンタップで、選んだ内容を AI が読みやすいテイスティングコメントにまとめます

■ 手描きの図鑑：赤ワイン 27、白ワイン 21、ウイスキー 25 項目
・品種：カベルネ・ソーヴィニヨン、ピノ・ノワール、シャルドネ、リースリングなど
・産地：ボルドー、ブルゴーニュ、ローヌ、ロワール、ナパ・ヴァレー、アイラ、スペイサイドなど
・基本：テイスティングの 5 ステップ、ラベルの読み方、適温、ペアリング、樽と熟成
・すべての項目に水彩イラスト、フレーバープロファイル、代表的な香り

■ あなたの手帳
・写真の一覧、検索、種類での絞り込み。記録ごとにフレーバーレーダー
・データは端末の中だけに保存。書き出してバックアップし、新しい端末で読み込めます

■ 無料版と Pro
・無料版は毎月：ラベル読み取り 15 回、ソムリエへの質問 30 回、コメント作成 15 回
・テイスティング手帳 Pro（年額または月額サブスクリプション）：毎月の AI 枠が大幅アップ。たとえば質問約 800 回、またはラベル読み取り約 1,300 回分を 3 つの機能で共有し、毎月回復
・自動更新。Apple アカウントのサブスクリプションからいつでも解約できます
登録不要。無料版は図鑑と手帳の画面下に小さなバナー広告が 1 つ表示されます。Pro は広告なし。
繁體中文、English、日本語、한국어、Español

お酒は法定年齢になってから。飲酒は適量を。
プライバシーポリシー：%s/privacy#ja
利用規約（Apple EULA）：https://www.apple.com/legal/internet-services/itunes/dev/stdeula/''' % BASE)

L['ko'] = dict(
    name='테이스팅 노트 Dram & Vine',
    subtitle='내 손안의 AI 소믈리에',
    keywords='와인,위스키,레드와인,화이트와인,소믈리에,라벨,기록,품종,산지,싱글몰트,페어링,시음',
    promotionalText='라벨을 찍으면 AI가 이름·산지·품종을 채워 줘요. 슬라이더와 향 태그로 한 잔을 몇 초 만에 기록하고, 소믈리에가 내 노트를 읽고 다음 병을 추천해요.',
    description='''테이스팅 노트는 주머니 속 시음 노트와 언제든 물어볼 수 있는 AI 소믈리에를 담은 앱입니다. 레드 와인, 화이트 와인, 위스키를 기록할 수 있어요.

■ 내 손안의 AI 소믈리에
・스테이크엔 어떤 와인? 디캔팅이 필요할까? 싱글 몰트와 블렌디드의 차이는? 편하게 물어보세요
・'내 노트 참고'를 켜면 내가 평가한 술과 좋아한 향을 바탕으로 다음 병을 추천하고 취향을 정리해 줘요
・도감 항목이나 기록에서 바로 질문하면 그 주제를 이어서 답해요

■ 라벨만 찍으면 자동 입력
・라벨을 찍거나 사진을 고르면 AI가 이름, 생산자, 빈티지, 산지, 품종이나 캐스크, 도수를 읽어요
・예상되는 향과 맛도 제안하며 모두 직접 고칠 수 있어요

■ 한 잔을 몇 초 만에
・WSET 시음 방식을 바탕으로 설계: 색, 향 태그, 당도·산도·타닌·바디·여운 슬라이더(단계마다 설명 포함)
・위스키는 과일향, 피트 스모크, 스파이스, 바디로 기록
・별점, 재구매 여부, 음식, 가격, 장소, 자유 메모
・한 번 누르면 AI가 고른 내용을 읽기 좋은 시음 노트로 정리해요

■ 손그림 도감: 레드 와인 27, 화이트 와인 21, 위스키 25개 항목
・품종: 카베르네 소비뇽, 피노 누아, 샤르도네, 리슬링 등
・산지: 보르도, 부르고뉴, 론, 루아르, 나파 밸리, 아일라, 스페이사이드 등
・기본기: 시음 5단계, 라벨 읽기, 적정 온도, 페어링, 캐스크와 숙성
・모든 항목에 수채화 일러스트, 풍미 프로필, 대표 향

■ 나의 노트
・사진 모아보기, 검색, 종류별 필터, 기록마다 풍미 레이더 차트
・데이터는 휴대폰에만 저장되며, 내보내기로 백업하고 새 휴대폰에서 가져올 수 있어요

■ 무료 버전과 Pro
・무료 버전은 매월: 라벨 인식 15회, 소믈리에 질문 30회, 노트 정리 15회
・테이스팅 노트 Pro 연간 또는 월간 구독: 월간 AI 사용량이 크게 늘어요(예: 질문 약 800회 또는 라벨 인식 약 1,300회). 세 기능이 함께 쓰고 매월 충전돼요
・자동 갱신되며 Apple 계정의 구독에서 언제든 취소할 수 있어요
가입 없음. 무료 버전은 도감과 노트 화면 아래에 작은 배너 광고가 하나 있어요. Pro는 광고 없음.
繁體中文、English、日本語、한국어、Español

법정 음주 연령 이상만 이용하세요. 지나친 음주는 건강에 해롭습니다.
개인정보 처리방침: %s/privacy#ko
이용 약관(Apple EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/''' % BASE)

ES = dict(
    name='Dram & Vine: Cuaderno de Cata',
    subtitle='Tu sumiller IA de bolsillo',
    keywords='vino,whisky,tinto,blanco,sumiller,etiqueta,notas,cata,uva,región,malta,maridaje,bodega',
    promotionalText='Fotografía la etiqueta y la IA rellena nombre, región y uva. Anota una copa en segundos y deja que tu sumiller elija la próxima botella según tu cuaderno.',
    description='''Dram & Vine es un cuaderno de cata de bolsillo con un sumiller IA al que puedes preguntar lo que quieras. Anota vino tinto, vino blanco y whisky.

TU SUMILLER IA DE BOLSILLO
- ¿Qué vino va con un chuletón? ¿Hay que decantarlo? ¿Single malt o blended? Solo pregunta
- Activa «Usar mi cuaderno» y el sumiller mira las botellas que puntuaste y los aromas que te gustaron para recomendarte la siguiente y resumir tu gusto
- Pregunta desde cualquier ficha de la guía o nota de cata y el sumiller sigue con ese tema

FOTOGRAFÍA LA ETIQUETA Y LISTO
- Haz o elige una foto de la etiqueta y la IA lee el nombre, la bodega, la añada, la región, la uva o la barrica y la graduación
- También sugiere aromas y estructura probables, y puedes editarlo todo

UNA COPA EN SEGUNDOS
- Basado en el método de cata WSET: color, aromas y controles de dulzor, acidez, tanino, cuerpo y final, cada uno con su descripción
- El whisky tiene sus propias dimensiones: fruta, humo de turba, especias y cuerpo
- Puntuación, ¿lo volverías a comprar?, comida, precio, lugar y notas libres
- Con un toque, la IA convierte lo que marcaste en una nota de cata bien redactada

GUÍA ILUSTRADA: 27 FICHAS DE TINTO, 21 DE BLANCO Y 25 DE WHISKY
- Uvas: Cabernet Sauvignon, Pinot Noir, Chardonnay, Riesling y más
- Regiones: Burdeos, Borgoña, Ródano, Loira, Napa Valley, Islay, Speyside y más
- Lo básico: los cinco pasos de la cata, leer una etiqueta, temperatura de servicio, maridaje, barricas y crianza
- Cada ficha tiene una acuarela, un perfil de sabor y sus aromas clave

TU CUADERNO
- Muro de fotos, búsqueda y filtros, con un radar de sabor en cada nota
- Tus notas se quedan en tu teléfono; exporta una copia e impórtala en un teléfono nuevo

GRATIS Y PRO
- Gratis cada mes: 15 lecturas de etiquetas, 30 preguntas al sumiller y 15 notas redactadas
- Suscripción anual o mensual Dram & Vine Pro: mucho más uso de IA al mes (por ejemplo unas 800 preguntas o unas 1.300 lecturas de etiquetas), compartido entre las tres funciones y renovado cada mes
- Se renueva automáticamente; cancélala cuando quieras en las suscripciones de tu cuenta de Apple
Sin registro. La versión gratuita muestra un pequeño banner en la guía y el cuaderno; Pro no tiene anuncios.
繁體中文、English、日本語、한국어、Español

Solo para personas con la edad legal para beber. Bebe con moderación.
Política de privacidad: %s/privacy#es
Condiciones de uso (Apple EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/''' % BASE)
L['es-ES'] = ES
L['es-MX'] = dict(ES, subtitle='Tu sumiller IA de bolsillo')

SHOTS = {'zh-Hant': 'zh', 'en-US': 'en', 'ja': 'ja', 'ko': 'ko', 'es-ES': 'es', 'es-MX': 'es'}
anchor = {'zh-Hant': 'zh', 'en-US': 'en', 'ja': 'ja', 'ko': 'ko', 'es-ES': 'es', 'es-MX': 'es'}
LIMITS = {'name': 30, 'subtitle': 30, 'keywords': 100, 'promotionalText': 170, 'description': 4000}
ok = True
WHATS = {   # 1.2 新功能說明（新版本必填）
 'zh-Hant': '圖鑑每個品種、產區和威士忌類型都加上入門、中階、高級三級的參考價和代表酒款，也能看官方分級制度與公開得獎紀錄。拍酒標時，AI 會一併估計這支酒的等級和參考價。',
 'en-US': 'Every grape, region and whisky style in the guide now shows typical prices and example bottles at three levels, plus official classifications and award winners. Label scans also estimate the bottle\'s level and typical price.',
 'ja': '図鑑の品種、産地、ウイスキーの種類に、入門・中級・高級の参考価格と代表的な銘柄を追加しました。公式の格付けと受賞歴も見られます。ラベルを読み取ると、AI がランクと参考価格も推定します。',
 'ko': '도감의 품종, 산지, 위스키 종류마다 입문·중급·고급 참고 가격과 대표 제품을 추가했어요. 공식 등급과 수상 기록도 볼 수 있어요. 라벨을 찍으면 AI가 등급과 참고 가격도 추정해요.',
 'es-ES': 'Cada uva, región y tipo de whisky de la guía muestra ahora precios orientativos y botellas de ejemplo en tres niveles, además de clasificaciones oficiales y premios. Al leer una etiqueta, la IA también estima el nivel y el precio.',
 'es-MX': 'Cada uva, región y tipo de whisky de la guía muestra ahora precios orientativos y botellas de ejemplo en tres niveles, además de clasificaciones oficiales y premios. Al leer una etiqueta, la IA también estima el nivel y el precio.',
}
WHATS['es-MX'] = WHATS['es-ES']
for loc, d in L.items():
    d['whatsNew'] = WHATS[loc]
    d['privacyUrl'] = f'{BASE}/privacy#{anchor[loc]}'
    d['supportUrl'] = f'{BASE}/support#{anchor[loc]}'
    d['marketingUrl'] = 'https://emptyoffice.app/'
    d['shots'] = SHOTS[loc]
    for k, n in LIMITS.items():
        size = len(d[k])   # Apple 以字元計（鳥鳴圖譜繁中關鍵字 >100 位元組也通過）
        if size > n: print('TOO LONG', loc, k, size, '>', n); ok = False
        if k == 'keywords' and size > 100: pass
    print(loc, {k: len(d[k]) for k in LIMITS})

meta = {
    'version': '1.2',
    'copyright': '2026 Empty Office',
    'primaryCategory': 'FOOD_AND_DRINK',
    'secondaryCategory': 'REFERENCE',
    'copyReviewContactFrom': 'com.austin410203.fognotes',
    'locales': L,
}
out = ROOT / 'store' / 'metadata.json'
out.parent.mkdir(exist_ok=True)
out.write_text(json.dumps(meta, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print('wrote', out, 'OK' if ok else 'FIX LIMITS')
