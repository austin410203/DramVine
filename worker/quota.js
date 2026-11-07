// AI 用量上限（SQLite Durable Object，單一 global 實例）。
//   免費：每位使用者（App 隨機 uid）每月 scan/ask/write 次數上限，月初（UTC）歸零
//   Pro 訂閱：每個計費週期（originalTransactionId × 這期的 purchaseDate）依實際 token 成本累計美元，到上限就停
//   另外：每個 IP 每天次數上限、免費流量全站每天美元上限（Pro 不受全站上限影響，他們有付費）
export const today = () => new Date().toISOString().slice(0, 10);
export const month = () => new Date().toISOString().slice(0, 7);
const json = o => new Response(JSON.stringify(o), { headers: { 'content-type': 'application/json' } });

export function quota(env) {
  const stub = env.QUOTA.get(env.QUOTA.idFromName('global'));
  return async msg => {
    try { return await (await stub.fetch('https://quota/', { method: 'POST', body: JSON.stringify({ day: today(), month: month(), ...msg }) })).json(); }
    catch { return { ok: false, error: 'quota' }; }
  };
}

export async function ipHash(req, salt) {
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(salt + (req.headers.get('CF-Connecting-IP') || 'local')));
  return [...new Uint8Array(d).slice(0, 8)].map(b => b.toString(16).padStart(2, '0')).join('');
}

export class Quota {
  constructor(state) { this.s = state.storage; }

  // 換日刪掉舊的 d: 鍵、換月刪掉舊的 m: 鍵；p:（Pro 週期）在最後使用 35 天後刪除
  async roll(m) {
    const s = this.s;
    if ((await s.get('day')) !== m.day) {
      const old = [...(await s.list({ prefix: 'd:' })).keys()].filter(k => !k.startsWith(`d:${m.day}:`));
      for (let i = 0; i < old.length; i += 128) await s.delete(old.slice(i, i + 128));
      await s.delete(['usd', 'calls']);   // 舊版（每日全部清空）留下的鍵
      for (const pre of ['u:', 'i:']) { const ks = [...(await s.list({ prefix: pre })).keys()]; for (let i = 0; i < ks.length; i += 128) await s.delete(ks.slice(i, i + 128)); }
      const cut = Date.now() - 35 * 86400e3;   // 最後一次使用後 35 天（本期結束後不久）刪除
      const pro = [...(await s.list({ prefix: 'p:' })).entries()].filter(([, v]) => (v?.t || 0) < cut).map(([k]) => k);
      for (let i = 0; i < pro.length; i += 128) await s.delete(pro.slice(i, i + 128));
      await s.put('day', m.day);
    }
    if ((await s.get('month')) !== m.month) {
      const old = [...(await s.list({ prefix: 'm:' })).keys()].filter(k => !k.startsWith(`m:${m.month}:`));
      for (let i = 0; i < old.length; i += 128) await s.delete(old.slice(i, i + 128));
      await s.put('month', m.month);
    }
  }

  async fetch(req) {
    const m = await req.json();
    const s = this.s;
    await this.roll(m);
    const D = `d:${m.day}:`, M = `m:${m.month}:`;

    if (m.op === 'spend') {   // 每次呼叫完依實際 token 記帳
      const k = D + (m.pro ? 'usd_pro' : 'usd');
      const puts = { [k]: ((await s.get(k)) || 0) + (+m.usd || 0) };
      if (m.pro) { const p = (await s.get('p:' + m.pro)) || { usd: 0 }; puts['p:' + m.pro] = { usd: p.usd + (+m.usd || 0), t: Date.now() }; }
      await s.put(puts);
      return json({ ok: true });
    }
    if (m.op === 'peek') {
      if (m.pro) { const p = (await s.get('p:' + m.pro)) || { usd: 0 }; return json({ ok: true, usd: p.usd }); }
      const [scan, ask, write] = await Promise.all(['scan', 'ask', 'write'].map(k => s.get(`${M}u:${m.uid}:${k}`)));
      return json({ ok: true, scan: scan || 0, ask: ask || 0, write: write || 0 });
    }
    if (m.op === 'stats') return json({ ok: true, usd: (await s.get(D + 'usd')) || 0, usdPro: (await s.get(D + 'usd_pro')) || 0, calls: (await s.get(D + 'calls')) || 0 });

    // op === 'take'：檢查後先記一次呼叫
    const i = D + 'i:' + m.ip;
    const [ni, calls] = [(await s.get(i)) || 0, (await s.get(D + 'calls')) || 0];
    if (m.pro) {
      const p = (await s.get('p:' + m.pro)) || { usd: 0 };
      if (p.usd >= m.proUsd) return json({ ok: false, error: 'cap_pro' });
      const pd = D + 'pd:' + m.pro, npd = (await s.get(pd)) || 0;
      if (npd >= m.proDaily) return json({ ok: false, error: 'cap_pro_day' });
      await s.put({ [pd]: npd + 1, [D + 'calls']: calls + 1 });
      return json({ ok: true });
    }
    const u = `${M}u:${m.uid}:${m.kind}`, nu = (await s.get(u)) || 0;
    if (((await s.get(D + 'usd')) || 0) >= m.usdCap) return json({ ok: false, error: 'cap_global' });
    if (nu >= m.cap) return json({ ok: false, error: 'cap_user' });
    if (ni >= m.ipCap) return json({ ok: false, error: 'cap_ip' });
    await s.put({ [u]: nu + 1, [i]: ni + 1, [D + 'calls']: calls + 1 });
    return json({ ok: true, used: nu + 1 });
  }
}
