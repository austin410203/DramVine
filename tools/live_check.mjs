// 實測本機 dev server 的 AI 端點（需要 .dev.vars 金鑰）：node tools/live_check.mjs [wine.jpg whisky.jpg]
import fs from 'fs';
const base = process.env.BASE || 'http://127.0.0.1:5921';
const H = { 'content-type': 'application/json', 'x-uid': 'live-check' };
const files = process.argv.slice(2).length ? process.argv.slice(2) : ['_art/test/wine.jpg', '_art/test/whisky.jpg'];
for (const f of files) {
  const t = Date.now();
  const r = await fetch(base + '/api/scan', { method: 'POST', headers: H, body: JSON.stringify({ image: fs.readFileSync(f).toString('base64'), lang: 'zh' }) });
  const j = await r.json();
  console.log(`\n== scan ${f} ${r.status} ${Date.now() - t}ms`, JSON.stringify(j.usage || j.error));
  console.log(JSON.stringify(j.data, null, 1));
}
let t = Date.now();
let r = await fetch(base + '/api/ask', { method: 'POST', headers: H, body: JSON.stringify({ lang: 'zh', messages: [{ role: 'user', content: '第一次喝威士忌該從哪裡開始？' }] }) });
console.log(`\n== ask ${r.status} ${Date.now() - t}ms\n` + await r.text());
t = Date.now();
r = await fetch(base + '/api/write', { method: 'POST', headers: H, body: JSON.stringify({ lang: 'zh', note: { drink: '紅酒', name: 'Château Léoville du Marquis 2016', color: '石榴紅', aromas: ['黑醋栗', '雪松', '菸草', '香草'], structure: { 酸度: '中高', 單寧: '明顯', 酒體: '飽滿', 餘韻: '稍長' }, rating: 4, userNotes: '醒酒一小時後比較柔' } }) });
console.log(`\n== write ${r.status} ${Date.now() - t}ms`, JSON.stringify(await r.json()));
r = await fetch(base + '/api/quota', { headers: H });
console.log('\n== quota', JSON.stringify(await r.json()));
