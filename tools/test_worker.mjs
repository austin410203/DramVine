// Worker 單元測試（不需要金鑰）：攔截 api.anthropic.com，檢查送出的請求格式，並回傳假的 Messages API 回應。
// 執行：node tools/test_worker.mjs
import worker, { Quota } from '../worker/index.js';

const sent = [];
const realFetch = globalThis.fetch;
globalThis.fetch = async (input, init = {}) => {
  const url = typeof input === 'string' ? input : input.url;
  if (!url.includes('api.anthropic.com')) return realFetch(input, init);
  const body = JSON.parse(typeof init.body === 'string' ? init.body : await new Response(init.body).text());
  sent.push({ url, headers: init.headers, body });
  const usage = { input_tokens: 1200, output_tokens: 300 };
  if (body.stream) {
    const ev = (t, d) => `event: ${t}\ndata: ${JSON.stringify({ type: t, ...d })}\n\n`;
    const sse = ev('message_start', { message: { id: 'm1', type: 'message', role: 'assistant', model: body.model, content: [], stop_reason: null, usage: { input_tokens: 900, output_tokens: 1 } } })
      + ev('content_block_start', { index: 0, content_block: { type: 'text', text: '' } })
      + ev('content_block_delta', { index: 0, delta: { type: 'text_delta', text: '牛排可以搭配 **Cabernet Sauvignon**' } })
      + ev('content_block_delta', { index: 0, delta: { type: 'text_delta', text: '，單寧會被油脂柔化。' } })
      + ev('content_block_stop', { index: 0 })
      + ev('message_delta', { delta: { stop_reason: 'end_turn' }, usage: { output_tokens: 40 } })
      + ev('message_stop', {});
    return new Response(sse, { headers: { 'content-type': 'text/event-stream' } });
  }
  const isScan = body.messages[0].content?.[0]?.type === 'image';
  const text = isScan
    ? JSON.stringify({ drink: 'wine', name: 'Château Test', producer: 'Château Test', vintage: '2019', age: '', country: '法國', region: 'Pauillac', grape: 'Cabernet Sauvignon, Merlot', style: '', cask: '', abv: '13.5', aromas: ['blackcurrant', 'cedar'], structure: { sweetness: 1, acidity: 3, tannin: 4, body: 4, alcohol: 3, finish: 4, fruit: 3, smoke: 1, spice: 2 }, color: 'ruby', description: '測試', confidence: 'high' })
    : JSON.stringify({ text: '寶石紅色澤，聞到黑醋栗與雪松。' });
  return Response.json({ id: 'm2', type: 'message', role: 'assistant', model: body.model, content: [{ type: 'text', text }], stop_reason: 'end_turn', usage });
};

// 假的 Durable Object
const store = new Map();
const storage = { get: async k => store.get(k), put: async (k, v) => { if (typeof k === 'object') for (const [a, b] of Object.entries(k)) store.set(a, b); else store.set(k, v); }, deleteAll: async () => store.clear(),
  delete: async k => { for (const x of [].concat(k)) store.delete(x); }, list: async ({ prefix }) => new Map([...store].filter(([k]) => k.startsWith(prefix))) };
const dobj = new Quota({ storage });
const env = {
  ANTHROPIC_API_KEY: 'sk-test',
  ASSETS: { fetch: () => new Response('asset') },
  QUOTA: { idFromName: () => 'g', get: () => ({ fetch: (u, i) => dobj.fetch(new Request(u, i)) }) },
};
const call = (path, body) => worker.fetch(new Request('https://x' + path, { method: body ? 'POST' : 'GET', headers: { 'content-type': 'application/json', 'x-uid': 'u1' }, body: body && JSON.stringify(body) }), env);

let fail = 0;
const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fail++; };

const tiny = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
let r = await call('/api/scan', { image: tiny, lang: 'zh', drink: 'wine' });
let j = await r.json();
ok(r.status === 200 && j.ok && j.data.name === 'Château Test', 'scan returns parsed JSON');
let b = sent.at(-1).body;
ok(b.model === 'claude-haiku-5-5', 'model is claude-haiku-5-5');
ok(b.output_config?.format?.type === 'json_schema' && b.output_config.effort === 'low', 'structured output + effort low');
ok(b.thinking?.type === 'disabled', 'thinking disabled');
ok(b.messages[0].content[0].source.media_type === 'image/png', 'image media type detected');
ok(!('temperature' in b), 'no sampling params');
const schema = b.output_config.format.schema;
ok(schema.required.length === Object.keys(schema.properties).length && schema.additionalProperties === false, 'schema strict (all required, no extra props)');
ok(schema.properties.aromas.items.enum.includes('peat_smoke') && schema.properties.color.enum.includes('amber'), 'schema enums from content.json');

r = await call('/api/write', { lang: 'en', note: { drink: 'Red wine', aromas: ['Blackcurrant'] } });
j = await r.json();
ok(j.ok && j.data.text.length > 0, 'write returns text');

r = await call('/api/ask', { lang: 'zh', messages: [{ role: 'user', content: '牛排配什麼？' }], context: '' });
const txt = await r.text();
ok(r.headers.get('content-type').startsWith('text/plain') && txt.includes('Cabernet') && txt.includes('柔化'), 'ask streams text: ' + JSON.stringify(txt));
ok(sent.at(-1).body.stream === true, 'ask uses stream');

r = await call('/api/ask', { lang: 'zh', messages: [{ role: 'assistant', content: 'hi' }] });
ok(r.status === 400, 'ask rejects history not starting with user');

r = await call('/api/quota');
j = await r.json();
ok(j.ai && j.plan === 'free' && j.left.scan === 14 && j.left.ask === 29 && j.left.write === 14, 'free monthly quota counts per user: ' + JSON.stringify(j.left));

for (let i = 0; i < 14; i++) await call('/api/scan', { image: tiny, lang: 'zh' });
r = await call('/api/scan', { image: tiny, lang: 'zh' });
ok(r.status === 429 && (await r.json()).detail === 'cap_user', 'free monthly scan cap enforced (15)');

// 假的 x-sub（不是 Apple 簽章）→ 當成免費使用者，不會拿到 Pro
r = await worker.fetch(new Request('https://x/api/quota', { headers: { 'x-uid': 'u2', 'x-sub': 'aaa.bbb.ccc' } }), env);
j = await r.json();
ok(j.plan === 'free' && j.left.scan === 15, 'forged subscription is ignored');

// Pro 計費週期：依實際成本累計，到 US$0.92 就擋
const q = m => dobj.fetch(new Request('https://quota/', { method: 'POST', body: JSON.stringify({ day: new Date().toISOString().slice(0, 10), month: new Date().toISOString().slice(0, 7), ...m }) })).then(x => x.json());
const P = { op: 'take', pro: 'tx1:111', ip: 'ipx', proUsd: 0.92, proDaily: 300 };
ok((await q(P)).ok, 'pro take allowed');
await q({ op: 'spend', pro: 'tx1:111', usd: 0.5 });
ok((await q({ op: 'peek', pro: 'tx1:111' })).usd === 0.5, 'pro spend accumulates');
await q({ op: 'spend', pro: 'tx1:111', usd: 0.43 });
ok((await q(P)).error === 'cap_pro', 'pro cap (NT$30) enforced');
ok((await q({ ...P, pro: 'tx1:222' })).ok, 'new billing period resets pro budget');
{
  const { proKey } = await import('../worker/index.js');
  const pd = Date.UTC(2026, 0, 15), D = 86400e3;
  const m = { originalTransactionId: 'o1', purchaseDate: pd, productId: 'com.austin410203.dramvine.pro.monthly' };
  const y = { ...m, productId: 'com.austin410203.dramvine.pro.yearly' };
  ok(proKey(m, pd + 200 * D) === `o1:${pd}`, 'monthly key = billing period');
  ok(proKey(y, pd + 10 * D) === `o1:${pd}`, 'yearly month 0 key');
  ok(proKey(y, pd + 40 * D) === `o1:${pd}:m1` && proKey(y, pd + 340 * D) === `o1:${pd}:m11`, 'yearly key changes every month (cap resets monthly)');
}

r = await worker.fetch(new Request('https://x/api/scan', { method: 'POST', body: '{}' }), { ...env, ANTHROPIC_API_KEY: '' });
ok(r.status === 503 && (await r.json()).error === 'no_key', 'no key → 503 no_key');

console.log(fail ? `${fail} failed` : 'all passed');
process.exit(fail ? 1 : 0);
