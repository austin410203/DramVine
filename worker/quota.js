// 每日上限（SQLite Durable Object，免費方案可用）。改自 HeroMom worker/kit/quota.js。
// 依「使用者 × 功能」、IP、全站美元預算計數，UTC 換日清空。
export const today = () => new Date().toISOString().slice(0, 10);
const json = o => new Response(JSON.stringify(o), { headers: { 'content-type': 'application/json' } });

export function quota(env) {
  const stub = env.QUOTA.get(env.QUOTA.idFromName('global'));
  return async msg => {
    try { return await (await stub.fetch('https://quota/', { method: 'POST', body: JSON.stringify({ day: today(), ...msg }) })).json(); }
    catch { return { ok: false, error: 'quota' }; }
  };
}

export async function ipHash(req, salt) {
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(salt + (req.headers.get('CF-Connecting-IP') || 'local')));
  return [...new Uint8Array(d).slice(0, 8)].map(b => b.toString(16).padStart(2, '0')).join('');
}

export class Quota {
  constructor(state) { this.s = state.storage; }
  async fetch(req) {
    const m = await req.json();
    const s = this.s;
    if ((await s.get('day')) !== m.day) { await s.deleteAll(); await s.put('day', m.day); }
    if (m.op === 'spend') { await s.put('usd', ((await s.get('usd')) || 0) + (+m.usd || 0)); return json({ ok: true }); }
    if (m.op === 'peek') return json({ ok: true, scan: (await s.get(`u:${m.uid}:scan`)) || 0, ask: (await s.get(`u:${m.uid}:ask`)) || 0 });
    if (m.op === 'stats') return json({ ok: true, usd: (await s.get('usd')) || 0, calls: (await s.get('calls')) || 0 });
    const u = `u:${m.uid}:${m.kind}`, i = 'i:' + m.ip;
    const [nu, ni, spent, calls] = [(await s.get(u)) || 0, (await s.get(i)) || 0, (await s.get('usd')) || 0, (await s.get('calls')) || 0];
    if (spent >= m.usdCap) return json({ ok: false, error: 'cap_global' });
    if (nu >= m.cap) return json({ ok: false, error: 'cap_user' });
    if (ni >= m.ipCap) return json({ ok: false, error: 'cap_ip' });
    await s.put({ [u]: nu + 1, [i]: ni + 1, calls: calls + 1 });
    return json({ ok: true, used: nu + 1 });
  }
}
