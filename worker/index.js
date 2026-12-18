// 品飲手帳 Dram & Vine — Cloudflare Worker：靜態檔 + AI 代理（Claude Haiku 5.5）
// 金鑰只放在 Worker secret ANTHROPIC_API_KEY，App 與網頁都不會拿到金鑰。
//   POST /api/scan   酒標照片 → 結構化酒款資料（JSON）
//   POST /api/ask    侍酒師問答（串流文字）
//   POST /api/write  依使用者的選擇整理成品飲描述（JSON）
//   GET  /api/quota  本月剩餘額度（免費：次數；Pro：本期 AI 額度百分比）
// 方案：免費每月 scan 15 / ask 30 / write 15；Pro 月訂閱 NT$120，每期 AI 成本上限 US$0.92（≈NT$30）。
// Pro 由 App 在 x-sub 標頭附上 StoreKit 2 簽章交易（JWS），worker/appstore.js 驗 Apple 憑證鏈。
import Anthropic from '@anthropic-ai/sdk';
import { Quota, quota, ipHash } from './quota.js';
import { verifyTransaction } from './appstore.js';
import { SCAN_SCHEMA, scanSystem, askSystem, writeSystem, WRITE_SCHEMA, langName } from './prompts.js';
export { Quota };

const MODEL = 'claude-haiku-5-5';
const PRICE_IN = 0.10 / 1e6, PRICE_OUT = 0.50 / 1e6;     // Haiku 5.5（prompt ≤100K tokens）
const CAPS = { scan: 15, ask: 30, write: 15, ip: 60, usd: 5 };   // 免費：每位使用者每月次數；每個 IP 每天次數；免費流量全站每天美元
const PRO = { usd: 0.92, daily: 300 };   // Pro：每個計費週期 AI 成本上限（NT$30 ÷ 32.5）；每天最多呼叫次數（防濫用）
const BUNDLE = 'com.austin410203.dramvine';
const PRO_PRODUCTS = ['com.austin410203.dramvine.pro.monthly', 'com.austin410203.dramvine.pro.yearly'];
const MONTH_MS = 365.25 / 12 * 86400e3;

const json = (o, status = 200) => new Response(JSON.stringify(o), { status, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } });
// Anthropic 錯誤的可讀摘要（狀態碼、類型、訊息），寫進 Cloudflare 日誌
const errInfo = e => ({ status: e?.status, type: e?.error?.error?.type || e?.name, msg: String(e?.error?.error?.message || e?.message || e).slice(0, 400) });
const usd = u => (u?.input_tokens || 0) * PRICE_IN + (u?.output_tokens || 0) * PRICE_OUT;

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (!url.pathname.startsWith('/api/')) return env.ASSETS.fetch(req);
    try {
      if (url.pathname === '/api/quota') return json(await quotaInfo(req, env));
    if (url.pathname === '/api/log' && req.method === 'POST') {
      console.warn('client_error', (await req.text()).slice(0, 600));
      return new Response(null, { status: 204 });
    }
      if (req.method !== 'POST') return json({ ok: false, error: 'method' }, 405);
      const body = await req.json().catch(() => null);
      if (!body) return json({ ok: false, error: 'bad_request' }, 400);
      const op = url.pathname.slice(5);
      if (!['scan', 'ask', 'write'].includes(op)) return json({ ok: false, error: 'not_found' }, 404);
      if (!env.ANTHROPIC_API_KEY) return json({ ok: false, error: 'no_key' }, 503);

      if (op === 'ask' && !askHistory(body)) return json({ ok: false, error: 'bad_request' }, 400);
      if (op === 'scan' && (!body.image || String(body.image).length > 2_500_000)) return json({ ok: false, error: 'bad_image' }, 400);
      const gate = await take(req, env, op);
      if (!gate.ok) return json({ ok: false, error: 'quota', detail: gate.error }, 429);
      const client = new Anthropic({ apiKey: env.ANTHROPIC_API_KEY });
      if (op === 'scan') return await scan(client, gate.charge, body);
      if (op === 'write') return await write(client, gate.charge, body);
      return await ask(client, gate.charge, body);
    } catch (e) {
      const info = errInfo(e);
      console.error('api_error', url.pathname, JSON.stringify(info));
      return json({ ok: false, error: 'upstream', detail: info.status || '' }, 502);
    }
  },
};

// Pro 訂閱：驗證 x-sub 標頭的 StoreKit 簽章交易，回傳這一期的計費鍵（同一個 isolate 內快取驗證結果）
const proCache = new Map();
export function proKey(tx, now = Date.now()) {
  // 月訂閱：每期（purchaseDate）一個鍵。年訂閱：同一期內再依購買後第幾個月切開，所以上限一樣是每月 US$0.92
  const n = tx.productId.endsWith('.yearly') ? Math.max(0, Math.floor((now - tx.purchaseDate) / MONTH_MS)) : 0;
  return `${tx.originalTransactionId}:${tx.purchaseDate}` + (n ? `:m${n}` : '');
}
async function proOf(req) {
  const jws = req.headers.get('x-sub');
  if (!jws || jws.length > 20000) return null;
  let tx = proCache.get(jws);
  if (!tx) {
    const v = await verifyTransaction(jws);
    if (v.error) { console.warn('sub_invalid', v.error); return null; }
    tx = v.tx;
    if (proCache.size > 500) proCache.clear();
    proCache.set(jws, tx);
  }
  if (tx.bundleId !== BUNDLE || !PRO_PRODUCTS.includes(tx.productId) || tx.revocationDate || !(tx.expiresDate > Date.now())) return null;
  return { key: proKey(tx), exp: tx.expiresDate };
}

async function quotaInfo(req, env) {
  if (!env.ANTHROPIC_API_KEY) return { ok: true, ai: false };
  const pro = await proOf(req);
  if (pro) {
    const r = await quota(env)({ op: 'peek', pro: pro.key });
    return { ok: true, ai: true, plan: 'pro', pct: Math.max(0, Math.round(100 - 100 * (r.usd || 0) / PRO.usd)), renews: pro.exp };
  }
  const uid = (req.headers.get('x-uid') || '').slice(0, 40);
  const r = await quota(env)({ op: 'peek', uid });
  return { ok: true, ai: true, plan: 'free', left: { scan: Math.max(0, CAPS.scan - (r.scan || 0)), ask: Math.max(0, CAPS.ask - (r.ask || 0)), write: Math.max(0, CAPS.write - (r.write || 0)) }, caps: { scan: CAPS.scan, ask: CAPS.ask, write: CAPS.write } };
}

async function take(req, env, op) {
  const pro = await proOf(req);
  const uid = (req.headers.get('x-uid') || 'anon').slice(0, 40);
  const r = await quota(env)({ op: 'take', kind: op, uid, pro: pro?.key, ip: await ipHash(req, 'dv:'), cap: CAPS[op], ipCap: CAPS.ip, usdCap: CAPS.usd, proUsd: PRO.usd, proDaily: PRO.daily });
  return { ...r, charge: u => quota(env)({ op: 'spend', usd: usd(u), pro: pro?.key }) };
}

// ---- 酒標辨識 -------------------------------------------------------------
async function scan(client, charge, body) {
  const img = String(body.image);
  const media = /^iVBOR/.test(img) ? 'image/png' : /^UklGR/.test(img) ? 'image/webp' : 'image/jpeg';
  const msg = await client.messages.create({
    model: MODEL,
    max_tokens: 1300,
    thinking: { type: 'disabled' },
    output_config: { effort: 'low', format: { type: 'json_schema', schema: SCAN_SCHEMA } },
    system: scanSystem(body.lang, body.drink),
    messages: [{ role: 'user', content: [
      { type: 'image', source: { type: 'base64', media_type: media, data: img } },
      { type: 'text', text: `Read this label and fill the JSON. Write descriptive text in ${langName(body.lang)}.` },
    ] }],
  });
  await charge(msg.usage);
  if (msg.stop_reason === 'refusal') return json({ ok: false, error: 'refusal' }, 200);
  const text = msg.content.find(b => b.type === 'text')?.text;
  let data; try { data = JSON.parse(text); } catch { return json({ ok: false, error: 'bad_output' }, 502); }
  fixGrade(data);
  return json({ ok: true, data, usage: msg.usage });
}

// 等級一律由估價中位數決定，避免模型給的等級和價格互相矛盾；門檻同 tools/add_grades.py 的大分類
export function fixGrade(d) {
  const lo = Math.round(d.price_low), hi = Math.round(d.price_high);
  if (d.drink === 'other' || !(lo > 0) || !(hi >= lo)) { d.price_low = d.price_high = 0; d.tier = 'unknown'; return d; }
  const mid = (lo + hi) / 2, [a, b] = d.drink === 'whisky' ? [70, 200] : [25, 90];
  d.tier = mid < a ? 'entry' : mid < b ? 'mid' : 'high';
  return d;
}

// ---- 品飲描述整理 ---------------------------------------------------------
async function write(client, charge, body) {
  const note = JSON.stringify(body.note || {}).slice(0, 6000);
  const msg = await client.messages.create({
    model: MODEL,
    max_tokens: 700,
    thinking: { type: 'disabled' },
    output_config: { effort: 'low', format: { type: 'json_schema', schema: WRITE_SCHEMA } },
    system: writeSystem(body.lang),
    messages: [{ role: 'user', content: note }],
  });
  await charge(msg.usage);
  if (msg.stop_reason === 'refusal') return json({ ok: false, error: 'refusal' }, 200);
  let data; try { data = JSON.parse(msg.content.find(b => b.type === 'text')?.text); } catch { return json({ ok: false, error: 'bad_output' }, 502); }
  return json({ ok: true, data });
}

// ---- 侍酒師問答（串流） ----------------------------------------------------
function askHistory(body) {
  let h = (Array.isArray(body.messages) ? body.messages : [])
    .filter(m => (m.role === 'user' || m.role === 'assistant') && typeof m.content === 'string' && m.content.trim())
    .map(m => ({ role: m.role, content: m.content.slice(0, 2000) }))
    .slice(-12);
  while (h.length && h[0].role !== 'user') h = h.slice(1);   // 截斷後開頭必須是使用者
  // 合併連續同角色的訊息（例如上一題失敗、只剩兩則使用者訊息）
  h = h.reduce((a, m) => { const l = a.at(-1); if (l && l.role === m.role) l.content += '\n\n' + m.content; else a.push({ ...m }); return a; }, []);
  return h.length && h.at(-1).role === 'user' ? h : null;
}

async function ask(client, charge, body) {
  const history = askHistory(body);

  const stream = client.messages.stream({
    model: MODEL,
    max_tokens: 1400,
    thinking: { type: 'disabled' },
    output_config: { effort: 'low' },
    system: askSystem(body.lang, String(body.context || '').slice(0, 3000), String(body.journal || '').slice(0, 9000)),
    messages: history,
  });
  const enc = new TextEncoder();
  const rs = new ReadableStream({
    async start(ctrl) {
      stream.on('text', t => ctrl.enqueue(enc.encode(t)));
      try {
        const final = await stream.finalMessage();
        await charge(final.usage);
        if (final.stop_reason === 'refusal') ctrl.enqueue(enc.encode('\n\n[[refusal]]'));
      } catch (e) {
        const info = errInfo(e);
        console.error('ask_error', JSON.stringify(info), 'roles', history.map(m => m.role).join(','));
        ctrl.enqueue(enc.encode(`\n\n[[error:${info.status || 'x'}]]`));
      }
      ctrl.close();
    },
  });
  return new Response(rs, { headers: { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store', 'x-content-type-options': 'nosniff' } });
}
