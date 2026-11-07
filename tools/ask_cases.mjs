// 各種侍酒師對話情境（上下文、多輪、連續使用者訊息），檢查是否有錯誤
const base = process.env.BASE || 'http://127.0.0.1:5921';
const H = { 'content-type': 'application/json', 'x-uid': 'ask-cases' };
const cases = {
  ctx_entry: { messages: [{ role: 'user', content: '這個品種適合配什麼？' }], context: 'Encyclopedia entry (wine, grape): 卡本內蘇維濃 — Cabernet Sauvignon. 紅葡萄之王' },
  multi: { messages: [{ role: 'user', content: '泥煤味是怎麼來的？' }, { role: 'assistant', content: '泥煤是沼澤植物堆積而成的燃料…' }, { role: 'user', content: '那新手適合嗎？' }] },
  double_user: { messages: [{ role: 'user', content: '第一次喝威士忌該從哪裡開始？' }, { role: 'user', content: '預算一千元' }] },
  en: { lang: 'en', messages: [{ role: 'user', content: 'How long should I decant a young Barolo?' }] },
};
for (const [k, b] of Object.entries(cases)) {
  const t = Date.now();
  const r = await fetch(base + '/api/ask', { method: 'POST', headers: H, body: JSON.stringify({ lang: 'zh', ...b }) });
  const s = await r.text();
  console.log(k, r.status, Date.now() - t + 'ms', /\[\[error/.test(s) ? 'ERROR ' + s.slice(-40) : 'ok ' + s.slice(0, 50).replace(/\n/g, ' '));
}
