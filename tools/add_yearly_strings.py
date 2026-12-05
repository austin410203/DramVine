"""Pro 年訂閱（NT$990）介面字串，五語。訂閱頁改成「年／月」二選一；年訂閱的 AI 額度一樣每月恢復，所以「每期」改成「每月」。"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent / 'public' / 'data' / 'i18n'
S = {
'zh': dict(pro_yearly='年訂閱', pro_monthly='月訂閱', pro_price_year='{price}／年', pro_per_month='每月約 {price}', pro_save='省 {pct}%',
    pro_b2='酒標辨識、侍酒師問答、整理品飲描述共用額度，每月自動恢復（年訂閱也是每月恢復）',
    pro_left='本月 AI 額度剩 {pct}%', ai_quota_pro='本月的 Pro AI 額度用完了，下個月會自動恢復。',
    pro_legal='訂閱會自動續訂（年訂閱每年、月訂閱每月）。費用從你的 Apple 帳號扣款；可隨時到「設定 → Apple 帳號 → 訂閱項目」取消，在本期結束前 24 小時以上取消，下一期就不會扣款。'),
'en': dict(pro_yearly='Yearly', pro_monthly='Monthly', pro_price_year='{price} / year', pro_per_month='About {price} a month', pro_save='Save {pct}%',
    pro_b2='Label scans, sommelier chats and note writing share the allowance, which refills every month (on the yearly plan too)',
    pro_left='{pct}% of this month’s AI allowance left', ai_quota_pro='You’ve used this month’s Pro AI allowance. It refills next month.',
    pro_legal='Subscriptions renew automatically (yearly plan every year, monthly plan every month). Payment is charged to your Apple Account. Cancel any time in Settings → Apple Account → Subscriptions at least 24 hours before the end of the current period to avoid being charged for the next one.'),
'ja': dict(pro_yearly='年額', pro_monthly='月額', pro_price_year='{price}／年', pro_per_month='月あたり約 {price}', pro_save='{pct}% お得',
    pro_b2='ラベル読み取り・ソムリエ・コメント作成で枠を共有し、毎月自動で回復（年額プランも毎月回復）',
    pro_left='今月の AI 枠 残り {pct}%', ai_quota_pro='今月の Pro AI 枠を使い切りました。来月に自動で回復します。',
    pro_legal='サブスクリプションは自動更新されます（年額は毎年、月額は毎月）。料金は Apple アカウントに請求されます。「設定 → Apple アカウント → サブスクリプション」で、現在の期間が終わる 24 時間前までに解約すれば次の期間は請求されません。'),
'ko': dict(pro_yearly='연간', pro_monthly='월간', pro_price_year='{price} / 년', pro_per_month='월 약 {price}', pro_save='{pct}% 절약',
    pro_b2='라벨 인식, 소믈리에, 노트 작성이 사용량을 함께 쓰며 매월 자동으로 충전돼요(연간 플랜도 매월)',
    pro_left='이번 달 AI 사용량 {pct}% 남음', ai_quota_pro='이번 달 Pro AI 사용량을 모두 썼어요. 다음 달에 자동으로 충전돼요.',
    pro_legal='구독은 자동으로 갱신돼요(연간 플랜은 매년, 월간 플랜은 매월). 요금은 Apple 계정으로 청구돼요. 현재 기간이 끝나기 24시간 전까지 설정 → Apple 계정 → 구독에서 취소하면 다음 기간 요금이 청구되지 않아요.'),
'es': dict(pro_yearly='Anual', pro_monthly='Mensual', pro_price_year='{price} / año', pro_per_month='Unos {price} al mes', pro_save='Ahorra un {pct}%',
    pro_b2='Etiquetas, sumiller y notas comparten el saldo, que se renueva cada mes (también en el plan anual)',
    pro_left='Queda un {pct}% del saldo de IA de este mes', ai_quota_pro='Has usado el saldo de IA Pro de este mes. Se renueva el mes que viene.',
    pro_legal='Las suscripciones se renuevan automáticamente (la anual cada año, la mensual cada mes). El pago se carga en tu cuenta de Apple. Cancela cuando quieras en Ajustes → Cuenta de Apple → Suscripciones al menos 24 horas antes de que termine el periodo actual para que no se cobre el siguiente.'),
}
for lang, kv in S.items():
    p = ROOT / f'{lang}.json'
    d = json.loads(p.read_text(encoding='utf-8'))
    u = d['ui'] if 'ui' in d else d
    u.update(kv)
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print('ok')
