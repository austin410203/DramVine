"""免費版 AdMob 橫幅（2026-12-14）介面字串，五語：移除廣告鈕、廣告隱私選項，免費／Pro 說明改成「免費版有廣告、Pro 沒有」。"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent / 'public' / 'data' / 'i18n'
S = {
'zh': dict(ad_remove='移除廣告', me_ad_privacy='廣告隱私選項', pro_b3='沒有廣告，記錄一樣只存在你的手機',
    pro_free_line='免費版每月：15 次酒標辨識、30 次提問、15 次整理描述（有廣告）', pro_card_desc='更多 AI 額度、沒有廣告，侍酒師隨時陪你'),
'en': dict(ad_remove='Remove ads', me_ad_privacy='Ad privacy options', pro_b3='No ads, and your notes still stay on your phone',
    pro_free_line='Free each month: 15 label scans, 30 questions, 15 written notes (with ads)', pro_card_desc='More AI and no ads, with your sommelier any time'),
'ja': dict(ad_remove='広告を消す', me_ad_privacy='広告のプライバシー設定', pro_b3='広告なし。記録はこれまでどおり端末の中だけ',
    pro_free_line='無料版は毎月：ラベル読み取り 15 回、質問 30 回、コメント作成 15 回（広告あり）', pro_card_desc='AI をもっと、広告なしで。ソムリエにいつでも相談'),
'ko': dict(ad_remove='광고 제거', me_ad_privacy='광고 개인정보 옵션', pro_b3='광고 없음. 기록은 지금처럼 휴대폰에만 저장돼요',
    pro_free_line='무료 버전은 매월: 라벨 인식 15회, 질문 30회, 노트 정리 15회 (광고 포함)', pro_card_desc='더 많은 AI, 광고 없이 언제든 소믈리에와 함께'),
'es': dict(ad_remove='Quitar anuncios', me_ad_privacy='Opciones de privacidad de anuncios', pro_b3='Sin anuncios, y tus notas siguen solo en tu teléfono',
    pro_free_line='Gratis cada mes: 15 lecturas de etiquetas, 30 preguntas y 15 notas redactadas (con anuncios)', pro_card_desc='Más IA y sin anuncios, con tu sumiller cuando quieras'),
}
for lang, kv in S.items():
    p = ROOT / f'{lang}.json'
    d = json.loads(p.read_text(encoding='utf-8'))
    d['ui'].update(kv)
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print('ok')
