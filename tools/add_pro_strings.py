"""Pro 月訂閱（NT$120／月，iOS StoreKit）介面字串，五語。免費改成每月次數，所以 me_ai_left / ai_quota 也改成「本月」。"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent / 'public' / 'data' / 'i18n'

S = {
'zh': dict(
    pro_title='品飲手帳 Pro', pro_sub='讓侍酒師一整個月都陪著你',
    pro_b1='每月 AI 額度大幅提高：例如約 800 次侍酒師提問，或約 1,300 次酒標辨識',
    pro_b2='酒標辨識、侍酒師問答、整理品飲描述共用額度，每期自動恢復',
    pro_b3='沒有廣告，記錄一樣只存在你的手機',
    pro_free_line='免費版每月：15 次酒標辨識、30 次提問、15 次整理描述',
    pro_price='{price}／月', pro_subscribe='訂閱 Pro', pro_restore='恢復購買',
    pro_legal='月訂閱，會自動續訂。費用從你的 Apple 帳號扣款；可隨時到「設定 → Apple 帳號 → 訂閱項目」取消，在本期結束前 24 小時以上取消，下一期就不會扣款。',
    pro_terms='使用條款（EULA）', pro_active='Pro 已啟用', pro_left='本期 AI 額度剩 {pct}%',
    pro_manage='管理訂閱', pro_upgrade='升級 Pro', pro_card_desc='更多 AI 額度，侍酒師隨時陪你',
    pro_failed='購買沒有完成，請稍後再試。', pro_none='沒有找到可以恢復的訂閱。', pro_restored='已恢復 Pro 訂閱',
    pro_thanks='謝謝訂閱！Pro 已啟用。', pro_pending='購買等待核准中（例如家長同意），核准後會自動啟用。',
    me_ai_left='本月 AI 剩餘次數', ai_quota='本月的免費 AI 次數用完了，下個月會恢復。',
    ai_quota_upsell='本月的免費 AI 次數用完了。升級 Pro 就能繼續使用。',
    ai_quota_pro='本期的 Pro AI 額度用完了，下一期開始會自動恢復。', ai_quota_day='今天的使用量已達上限，明天再試。'),
'en': dict(
    pro_title='Dram & Vine Pro', pro_sub='Keep your sommelier with you all month',
    pro_b1='A much bigger monthly AI allowance: for example about 800 sommelier questions, or about 1,300 label scans',
    pro_b2='Label scans, sommelier chats and note writing share the allowance, which refills every period',
    pro_b3='No ads, and your notes still stay on your phone',
    pro_free_line='Free each month: 15 label scans, 30 questions, 15 written notes',
    pro_price='{price} / month', pro_subscribe='Subscribe to Pro', pro_restore='Restore purchases',
    pro_legal='Monthly subscription that renews automatically. Payment is charged to your Apple Account. Cancel any time in Settings → Apple Account → Subscriptions at least 24 hours before the end of the current period to avoid being charged for the next one.',
    pro_terms='Terms of Use (EULA)', pro_active='Pro is active', pro_left='{pct}% of this period’s AI allowance left',
    pro_manage='Manage subscription', pro_upgrade='Upgrade to Pro', pro_card_desc='More AI, with your sommelier any time',
    pro_failed='The purchase didn’t go through. Please try again later.', pro_none='No subscription to restore was found.', pro_restored='Pro subscription restored',
    pro_thanks='Thanks for subscribing! Pro is now active.', pro_pending='The purchase is waiting for approval (for example Ask to Buy). Pro turns on once it is approved.',
    me_ai_left='AI uses left this month', ai_quota='You’ve used this month’s free AI allowance. It refills next month.',
    ai_quota_upsell='You’ve used this month’s free AI allowance. Upgrade to Pro to keep going.',
    ai_quota_pro='You’ve used this period’s Pro AI allowance. It refills when the next period starts.', ai_quota_day='Today’s usage limit has been reached. Please try again tomorrow.'),
'ja': dict(
    pro_title='テイスティング手帳 Pro', pro_sub='ソムリエが 1 か月ずっとそばに',
    pro_b1='毎月の AI 利用枠が大幅アップ：たとえばソムリエへの質問なら約 800 回、ラベル読み取りなら約 1,300 回',
    pro_b2='ラベル読み取り・ソムリエ・コメント作成で枠を共有し、期間ごとに自動で回復',
    pro_b3='広告なし。記録はこれまでどおり端末の中だけ',
    pro_free_line='無料版は毎月：ラベル読み取り 15 回、質問 30 回、コメント作成 15 回',
    pro_price='{price}／月', pro_subscribe='Pro に登録', pro_restore='購入を復元',
    pro_legal='月額サブスクリプションで、自動更新されます。お支払いは Apple アカウントに請求されます。「設定 → Apple アカウント → サブスクリプション」からいつでも解約でき、現在の期間が終わる 24 時間前までに解約すれば次の期間は請求されません。',
    pro_terms='利用規約（EULA）', pro_active='Pro 利用中', pro_left='今期の AI 利用枠 残り {pct}%',
    pro_manage='サブスクリプションを管理', pro_upgrade='Pro にアップグレード', pro_card_desc='AI をもっと。ソムリエにいつでも相談',
    pro_failed='購入が完了しませんでした。しばらくしてからもう一度お試しください。', pro_none='復元できるサブスクリプションが見つかりませんでした。', pro_restored='Pro を復元しました',
    pro_thanks='ご登録ありがとうございます！Pro が有効になりました。', pro_pending='購入は承認待ちです（「承認と購入のリクエスト」など）。承認されると自動で有効になります。',
    me_ai_left='今月の AI 残り回数', ai_quota='今月の無料 AI 回数を使い切りました。来月に回復します。',
    ai_quota_upsell='今月の無料 AI 回数を使い切りました。Pro にアップグレードすると続けて使えます。',
    ai_quota_pro='今期の Pro AI 利用枠を使い切りました。次の期間が始まると自動で回復します。', ai_quota_day='本日の利用上限に達しました。また明日お試しください。'),
'ko': dict(
    pro_title='테이스팅 노트 Pro', pro_sub='한 달 내내 곁에 있는 소믈리에',
    pro_b1='월간 AI 사용량이 크게 늘어요: 예를 들어 소믈리에 질문 약 800회, 또는 라벨 인식 약 1,300회',
    pro_b2='라벨 인식, 소믈리에, 시음 노트 정리가 사용량을 함께 쓰며 기간마다 자동으로 충전돼요',
    pro_b3='광고 없음. 기록은 지금처럼 휴대폰에만 저장돼요',
    pro_free_line='무료 버전은 매월: 라벨 인식 15회, 질문 30회, 노트 정리 15회',
    pro_price='{price} / 월', pro_subscribe='Pro 구독하기', pro_restore='구매 복원',
    pro_legal='월간 구독이며 자동으로 갱신됩니다. 요금은 Apple 계정으로 청구됩니다. 「설정 → Apple 계정 → 구독」에서 언제든지 취소할 수 있으며, 현재 기간이 끝나기 최소 24시간 전에 취소하면 다음 기간 요금이 청구되지 않습니다.',
    pro_terms='이용 약관(EULA)', pro_active='Pro 사용 중', pro_left='이번 기간 AI 사용량 {pct}% 남음',
    pro_manage='구독 관리', pro_upgrade='Pro로 업그레이드', pro_card_desc='더 많은 AI, 언제든 소믈리에와 함께',
    pro_failed='구매가 완료되지 않았어요. 잠시 후 다시 시도해 주세요.', pro_none='복원할 구독을 찾지 못했어요.', pro_restored='Pro 구독을 복원했어요',
    pro_thanks='구독해 주셔서 감사합니다! Pro가 활성화되었어요.', pro_pending='구매 승인을 기다리는 중이에요(예: 구매 요청). 승인되면 자동으로 활성화돼요.',
    me_ai_left='이번 달 AI 남은 횟수', ai_quota='이번 달 무료 AI 횟수를 모두 썼어요. 다음 달에 다시 충전돼요.',
    ai_quota_upsell='이번 달 무료 AI 횟수를 모두 썼어요. Pro로 업그레이드하면 계속 쓸 수 있어요.',
    ai_quota_pro='이번 기간 Pro AI 사용량을 모두 썼어요. 다음 기간이 시작되면 자동으로 충전돼요.', ai_quota_day='오늘 사용 한도에 도달했어요. 내일 다시 시도해 주세요.'),
'es': dict(
    pro_title='Dram & Vine Pro', pro_sub='Tu sumiller contigo todo el mes',
    pro_b1='Mucho más uso de IA al mes: por ejemplo unas 800 preguntas al sumiller o unas 1.300 lecturas de etiquetas',
    pro_b2='Lecturas de etiquetas, sumiller y redacción de notas comparten el saldo, que se renueva cada periodo',
    pro_b3='Sin anuncios, y tus notas siguen solo en tu teléfono',
    pro_free_line='Gratis cada mes: 15 lecturas de etiquetas, 30 preguntas y 15 notas redactadas',
    pro_price='{price} / mes', pro_subscribe='Suscribirme a Pro', pro_restore='Restaurar compras',
    pro_legal='Suscripción mensual con renovación automática. El pago se carga a tu cuenta de Apple. Cancela cuando quieras en Ajustes → Cuenta de Apple → Suscripciones al menos 24 horas antes de que termine el periodo actual para que no se cobre el siguiente.',
    pro_terms='Condiciones de uso (EULA)', pro_active='Pro activo', pro_left='Te queda el {pct}% del uso de IA de este periodo',
    pro_manage='Gestionar suscripción', pro_upgrade='Mejorar a Pro', pro_card_desc='Más IA, con tu sumiller cuando quieras',
    pro_failed='La compra no se completó. Inténtalo de nuevo más tarde.', pro_none='No se encontró ninguna suscripción para restaurar.', pro_restored='Suscripción Pro restaurada',
    pro_thanks='¡Gracias por suscribirte! Pro ya está activo.', pro_pending='La compra está pendiente de aprobación (por ejemplo, Solicitar la compra). Pro se activará cuando se apruebe.',
    me_ai_left='Usos de IA que quedan este mes', ai_quota='Has usado el saldo gratuito de IA de este mes. Se renueva el mes que viene.',
    ai_quota_upsell='Has usado el saldo gratuito de IA de este mes. Mejora a Pro para seguir.',
    ai_quota_pro='Has usado el saldo Pro de IA de este periodo. Se renueva al empezar el siguiente.', ai_quota_day='Se alcanzó el límite de uso de hoy. Inténtalo de nuevo mañana.'),
}

for lang, d in S.items():
    p = ROOT / f'{lang}.json'
    j = json.loads(p.read_text(encoding='utf-8'))
    j['ui'].update(d)
    p.write_text(json.dumps(j, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(lang, len(d))
