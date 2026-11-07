// 呼叫自家 Worker 的 AI 端點。伺服器沒設金鑰（no_key）時改用示範資料，方便先檢視流程。
import { getLang, ui, entry } from './i18n.js';

const uid = (() => {
  try {
    let u = localStorage.getItem('dv.uid');
    if (!u) { u = crypto.randomUUID(); localStorage.setItem('dv.uid', u); }
    return u;
  } catch { return 'anon'; }
})();
const H = { 'content-type': 'application/json', 'x-uid': uid };

// 手機端錯誤回報（只送錯誤代碼與瀏覽器資訊，不含照片或個人資料）
export function report(where, err) {
  try {
    const msg = String(err?.code || err?.message || err).slice(0, 300);
    console.warn('[dv]', where, msg);
    navigator.sendBeacon?.('/api/log', new Blob([JSON.stringify({ where, msg, ua: navigator.userAgent.slice(0, 160) })], { type: 'application/json' }));
  } catch {}
}

export class AIError extends Error { constructor(code) { super(code); this.code = code; } }

async function post(path, body) {
  let r;
  try { r = await fetch(path, { method: 'POST', headers: H, body: JSON.stringify(body) }); }
  catch { throw new AIError('network'); }
  const j = await r.json().catch(() => null);
  if (!j) throw new AIError(r.status === 404 ? 'no_server' : 'upstream');
  if (!j.ok) throw new AIError((j.error || 'upstream') + (j.detail ? '_' + j.detail : ''));
  return j.data;
}

export async function quotaLeft() {
  try { const r = await fetch('/api/quota', { headers: H }); return await r.json(); } catch { return { ok: false }; }
}

// 酒標辨識：image = base64 JPEG
export async function scanLabel(image, drink) {
  try { return { data: await post('/api/scan', { image, drink, lang: getLang() }), demo: false }; }
  catch (e) {
    if (e.code === 'no_key' || e.code === 'no_server') return { data: demoScan(drink), demo: true };
    throw e;
  }
}

export async function writeNote(note) {
  try { return { text: (await post('/api/write', { note, lang: getLang() })).text, demo: false }; }
  catch (e) {
    if (e.code === 'no_key' || e.code === 'no_server') return { text: null, demo: true };
    throw e;
  }
}

// 侍酒師：串流文字，onText(累積字串)
export async function askStream(messages, context, onText, journal = '') {
  let r;
  try { r = await fetch('/api/ask', { method: 'POST', headers: H, body: JSON.stringify({ messages, context, journal, lang: getLang() }) }); }
  catch { throw new AIError('network'); }
  if (!r.ok) {
    const j = await r.json().catch(() => ({}));
    if (j.error === 'no_key' || r.status === 404) { const s = demoAnswer(); onText(s); return { text: s, demo: true }; }
    throw new AIError(j.error || 'upstream');
  }
  const rd = r.body.getReader(), dec = new TextDecoder();
  let s = '';
  for (;;) {
    const { done, value } = await rd.read();
    if (done) break;
    s += dec.decode(value, { stream: true });
    onText(s.replace(/\n*\[\[(error[^\]]*|refusal)\]\]\s*$/, ''));
  }
  const em = s.match(/\[\[error(?::(\w+))?\]\]\s*$/);
  if (em) throw new AIError('upstream_' + (em[1] || ''));
  return { text: s.replace(/\n*\[\[(error[^\]]*|refusal)\]\]\s*$/, ''), demo: false };
}

export function aiErrorText(e) {
  return String(e?.code || '').startsWith('quota') ? ui('ai_quota') : `${ui('ai_error')}（${e?.code || e?.message || '?'}）`;
}

// ---- 示範資料 ----
function demoScan(drink) {
  if (drink === 'whisky') return {
    drink: 'whisky', name: 'Demo Glen 12', producer: 'Dram & Vine Demo Distillery', vintage: '', age: '12', country: '', region: 'Speyside',
    grape: '', style: 'Single Malt Scotch', cask: 'Ex-Bourbon & Sherry', abv: '43',
    aromas: ['honey', 'apple', 'vanilla', 'raisin', 'oak'], color: 'amber',
    structure: { sweetness: 4, fruit: 4, smoke: 1, spice: 2, body: 3, finish: 3, acidity: 3, tannin: 3, alcohol: 3 },
    description: `${ui('ai_demo')} · ${entry('speyside').tagline}`, confidence: 'low',
  };
  return {
    drink: 'wine', name: 'Demo Estate Réserve', producer: 'Dram & Vine Demo Winery', vintage: '2019', age: '', country: '', region: 'Bordeaux',
    grape: 'Cabernet Sauvignon, Merlot', style: '', cask: '', abv: '13.5',
    aromas: ['blackcurrant', 'black_cherry', 'cedar', 'vanilla', 'tobacco'], color: 'ruby',
    structure: { sweetness: 1, acidity: 3, tannin: 4, body: 4, alcohol: 3, finish: 4, fruit: 3, smoke: 1, spice: 2 },
    description: `${ui('ai_demo')} · ${entry('bordeaux').tagline}`, confidence: 'low',
  };
}
const demoAnswer = () => `${ui('ai_nokey')}\n\n${entry('how-to-taste').intro}`;
