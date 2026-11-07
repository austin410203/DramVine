"""App Store 截圖加標題（五語，6.9 吋 1320×2868）。
輸入：_art/store_raw/<lang>_<n>_<key>.png（CI ios.yml mode=store-shots 的 artifact ios-sim/ci-out/store/）
輸出：store/screenshots/<lang>/<n>_<key>.png（metadata.json 的 "shots" 指到這些資料夾）
字型：中日用霞鶩文楷 TC（BirdsongAtlas/design/fonts），英西用 Georgia，韓文用 Malgun Gothic。
python tools/store_shots.py"""
import pathlib
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
RAW = ROOT / '_art' / 'store_raw'
OUT = ROOT / 'store' / 'screenshots'
LX = ROOT.parent / 'BirdsongAtlas' / 'design' / 'fonts'
W, H, TOP, SCALE = 1320, 2868, 560, 0.84

SHOTS = [
    ('1_ask', {
        'zh': ('你的隨身 AI 侍酒師', '讀過你的手帳，推薦下一支你會喜歡的酒'),
        'en': ('Your pocket AI sommelier', 'It reads your journal and picks your next bottle'),
        'ja': ('ポケットに AI ソムリエ', 'あなたの手帳を読んで、次の一本を提案'),
        'ko': ('내 손안의 AI 소믈리에', '내 노트를 읽고 다음 병을 추천해요'),
        'es': ('Tu sumiller IA de bolsillo', 'Lee tu cuaderno y elige tu próxima botella')}),
    ('4_record', {
        'zh': ('拍酒標，AI 自動填好', '拉桿與香氣標籤，幾秒記完一杯'),
        'en': ('Snap the label, AI fills it in', 'Sliders and aroma chips: a glass in seconds'),
        'ja': ('ラベルを撮れば AI が入力', 'スライダーと香りのタグで、一杯を数秒で記録'),
        'ko': ('라벨을 찍으면 AI가 입력', '슬라이더와 향 태그로 몇 초 만에 기록'),
        'es': ('Foto a la etiqueta y la IA la rellena', 'Controles y aromas: una copa en segundos')}),
    ('2_explore', {
        'zh': ('紅酒、白酒、威士忌手繪圖鑑', '73 篇品種、產區與品飲基本功'),
        'en': ('An illustrated guide to wine and whisky', '73 entries on grapes, regions and tasting basics'),
        'ja': ('ワインとウイスキーの手描き図鑑', '品種・産地・テイスティングの基本 73 項目'),
        'ko': ('와인과 위스키 손그림 도감', '품종, 산지, 시음 기본기 73개 항목'),
        'es': ('Guía ilustrada de vino y whisky', '73 fichas de uvas, regiones y cata')}),
    ('3_entry', {
        'zh': ('一頁看懂一個品種', '風味輪廓、代表香氣、產區與配餐'),
        'en': ('Understand a grape in one page', 'Flavour profile, key aromas, regions and food'),
        'ja': ('ひとつの品種を 1 ページで', 'フレーバープロファイル、香り、産地、料理'),
        'ko': ('한 페이지로 이해하는 품종', '풍미 프로필, 대표 향, 산지와 음식'),
        'es': ('Entiende una uva en una página', 'Perfil de sabor, aromas, regiones y maridaje')}),
    ('5_note', {
        'zh': ('每一杯都有自己的風味雷達', '照片、評分與筆記，一眼看懂'),
        'en': ('A flavour radar for every glass', 'Photo, rating and notes at a glance'),
        'ja': ('一杯ごとのフレーバーレーダー', '写真、評価、メモがひと目でわかる'),
        'ko': ('잔마다 풍미 레이더', '사진, 평점, 메모를 한눈에'),
        'es': ('Un radar de sabor para cada copa', 'Foto, puntuación y notas de un vistazo')}),
    ('6_journal', {
        'zh': ('你的品飲手帳', '只存在你的手機裡，可以匯出備份'),
        'en': ('Your tasting journal', 'Stays on your phone, with export for backup'),
        'ja': ('あなたのテイスティング手帳', 'データは端末の中だけ。書き出しでバックアップ'),
        'ko': ('나의 테이스팅 노트', '휴대폰에만 저장, 내보내기로 백업'),
        'es': ('Tu cuaderno de catas', 'Se queda en tu teléfono; exporta una copia')}),
    ('7_whisky', {
        'zh': ('從 Islay 泥煤到雪莉桶', '威士忌產區、風格與桶型一次讀懂'),
        'en': ('From Islay peat to sherry casks', 'Whisky regions, styles and casks explained'),
        'ja': ('アイラのピートからシェリー樽まで', 'ウイスキーの産地・スタイル・樽を解説'),
        'ko': ('아일라 피트부터 셰리 캐스크까지', '위스키 산지, 스타일, 캐스크를 한 번에'),
        'es': ('De la turba de Islay al jerez', 'Regiones, estilos y barricas de whisky')}),
    ('8_paywall', {
        'zh': ('免費開始，想多用就升級 Pro', '每月更多 AI 額度，隨時可取消'),
        'en': ('Start free, upgrade when you want more', 'A bigger monthly AI allowance; cancel any time'),
        'ja': ('無料で始めて、もっと使うなら Pro', '毎月の AI 枠を拡大、いつでも解約できます'),
        'ko': ('무료로 시작하고 더 쓰고 싶으면 Pro', '월간 AI 사용량 확대, 언제든 취소 가능'),
        'es': ('Empieza gratis y mejora cuando quieras', 'Más IA al mes; cancela cuando quieras')}),
]


def font(lang, bold, size):
    if lang == 'ko':
        return ImageFont.truetype('C:/Windows/Fonts/' + ('malgunbd.ttf' if bold else 'malgun.ttf'), size)
    if lang in ('en', 'es'):
        return ImageFont.truetype('C:/Windows/Fonts/' + ('georgiab.ttf' if bold else 'georgia.ttf'), size)
    return ImageFont.truetype(str(LX / f"LXGWWenKaiTC-{'Bold' if bold else 'Regular'}.ttf"), size)


def compose(raw, lang, title, sub, out):
    bg = Image.new('RGB', (W, H)); d = ImageDraw.Draw(bg)
    for y in range(H):   # 酒紅到深褐（和 App 的年齡確認、我的頁面同色系）
        t = y / H
        d.line([(0, y), (W, y)], fill=(int(92 - 62 * t), int(30 - 16 * t), int(42 - 26 * t)))
    for txt, size, bold, y, col in ((title, 86, True, 190, (247, 227, 191)), (sub, 48, False, 330, (217, 192, 160))):
        f = font(lang, bold, size); w = d.textlength(txt, font=f)
        if w > W - 120:
            f = font(lang, bold, int(size * (W - 120) / w)); w = d.textlength(txt, font=f)
        d.text(((W - w) / 2, y), txt, font=f, fill=col)
    d.rounded_rectangle([(W / 2 - 50, 450), (W / 2 + 50, 458)], 4, fill=(200, 160, 100))
    im = Image.open(raw).convert('RGB')
    sw, sh = int(W * SCALE), int(H * SCALE)
    im = im.resize((sw, sh), Image.LANCZOS)
    x, y = (W - sw) // 2, TOP
    mask = Image.new('L', (sw, sh), 0); ImageDraw.Draw(mask).rounded_rectangle([(0, 0), (sw, sh)], 70, fill=255)
    shadow = Image.new('L', (W, H), 0); ImageDraw.Draw(shadow).rounded_rectangle([(x, y + 24), (x + sw, y + sh + 24)], 70, fill=160)
    bg.paste((8, 3, 4), (0, 0), shadow.filter(ImageFilter.GaussianBlur(34)))
    bg.paste(im, (x, y), mask)
    bg.save(out, optimize=True)


for lang in ('zh', 'en', 'ja', 'ko', 'es'):
    od = OUT / lang; od.mkdir(parents=True, exist_ok=True)
    for f in od.glob('*.png'): f.unlink()
    for i, (key, tx) in enumerate(SHOTS, 1):
        src = RAW / f'{lang}_{key}.png'
        if not src.exists(): print('missing', src); continue
        compose(src, lang, *tx[lang], od / f"{i}_{key.split('_', 1)[1]}.png")
print('done')
