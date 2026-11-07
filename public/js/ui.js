// 共用小工具：跳脫、圖示、圖片佔位、星等、雷達圖、提示
export const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
export const $ = (sel, root = document) => root.querySelector(sel);
export const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];

const sv = (d, w = 24, extra = '') => `<svg viewBox="0 0 24 24" width="${w}" height="${w}" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" ${extra}>${d}</svg>`;
export const ICON = {
  explore: sv('<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H19v15H6.5A2.5 2.5 0 0 0 4 20.5z"/><path d="M4 20.5A2.5 2.5 0 0 0 6.5 23H19"/><path d="M11.5 7.2c-1.6 1.2-1.6 3.6 0 4.8 1.6-1.2 1.6-3.6 0-4.8z"/><path d="M11.5 12v2.6"/>'),
  journal: sv('<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M9 3v18"/><path d="M12 8h4M12 11.5h4"/>'),
  plus: sv('<path d="M12 5v14M5 12h14"/>', 24, 'stroke-width="2.2"'),
  ask: sv('<path d="M8 3h8l-.6 5.2A3.4 3.4 0 0 1 12 11.2a3.4 3.4 0 0 1-3.4-3L8 3z"/><path d="M12 11.2V17M9 17h6"/><path d="M15.5 14.5c1.9.2 3.5 1.3 3.5 3.2 0 1.6-1.2 2.8-2.7 3.1L17 22"/>'),
  me: sv('<circle cx="12" cy="8.5" r="3.6"/><path d="M4.5 20.5c1.2-3.6 4-5.3 7.5-5.3s6.3 1.7 7.5 5.3"/>'),
  back: sv('<path d="M15 5l-7 7 7 7"/>', 22, 'stroke-width="2.2"'),
  search: sv('<circle cx="11" cy="11" r="6.5"/><path d="M20 20l-4.3-4.3"/>', 18),
  camera: sv('<path d="M4 8.5A2.5 2.5 0 0 1 6.5 6H8l1.5-2h5L16 6h1.5A2.5 2.5 0 0 1 20 8.5v8A2.5 2.5 0 0 1 17.5 19h-11A2.5 2.5 0 0 1 4 16.5z"/><circle cx="12" cy="12.5" r="3.5"/>', 26),
  spark: sv('<path d="M12 3l1.7 4.8L18.5 9.5l-4.8 1.7L12 16l-1.7-4.8L5.5 9.5l4.8-1.7z"/><path d="M19 15l.7 1.8 1.8.7-1.8.7L19 20l-.7-1.8-1.8-.7 1.8-.7z"/>', 20),
  send: sv('<path d="M5 12l14-7-5 15-2.5-6.2z"/><path d="M11.5 13.8L19 5"/>', 20),
  bulb: sv('<path d="M9 18h6M10 21h4"/><path d="M12 3a6 6 0 0 0-3.6 10.8c.6.5 1 1.3 1 2.2h5.2c0-.9.4-1.7 1-2.2A6 6 0 0 0 12 3z"/>', 18),
  help: sv('<circle cx="12" cy="12" r="9"/><path d="M9.6 9.4a2.5 2.5 0 0 1 4.8 1c0 1.7-2.4 2.1-2.4 3.6"/><path d="M12 17.2v.1"/>', 14),
  edit: sv('<path d="M4 20h4L19 9l-4-4L4 16z"/><path d="M13.5 6.5l4 4"/>', 20),
  trash: sv('<path d="M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13"/>', 20),
  chev: sv('<path d="M9 5l7 7-7 7"/>', 16),
  food: sv('<path d="M7 3v8M5 3v4a2 2 0 0 0 4 0V3M7 11v10"/><path d="M17 3c-1.7 1.3-2.5 3.5-2.5 6.5H17V21"/>', 18),
  temp: sv('<path d="M10 14.5V5a2 2 0 0 1 4 0v9.5a4 4 0 1 1-4 0z"/><path d="M12 10v6"/>', 18),
  pin: sv('<path d="M12 21s-6.5-5.7-6.5-11a6.5 6.5 0 0 1 13 0C18.5 15.3 12 21 12 21z"/><circle cx="12" cy="10" r="2.3"/>', 18),
};

const STAR = '<svg viewBox="0 0 24 24"><path fill="currentColor" d="M12 2.8l2.8 5.9 6.4.8-4.7 4.4 1.2 6.4L12 17.2l-5.7 3.1 1.2-6.4L2.8 9.5l6.4-.8z"/></svg>';
const STAR_HALF = '<svg viewBox="0 0 24 24"><defs><linearGradient id="hs"><stop offset="50%" stop-color="currentColor"/><stop offset="50%" stop-color="currentColor" stop-opacity=".22"/></linearGradient></defs><path fill="url(#hs)" d="M12 2.8l2.8 5.9 6.4.8-4.7 4.4 1.2 6.4L12 17.2l-5.7 3.1 1.2-6.4L2.8 9.5l6.4-.8z"/></svg>';
const STAR_OFF = '<svg viewBox="0 0 24 24"><path fill="currentColor" opacity=".22" d="M12 2.8l2.8 5.9 6.4.8-4.7 4.4 1.2 6.4L12 17.2l-5.7 3.1 1.2-6.4L2.8 9.5l6.4-.8z"/></svg>';
export function stars(v) {
  let s = '';
  for (let i = 1; i <= 5; i++) s += v >= i ? STAR : v >= i - 0.5 ? STAR_HALF : STAR_OFF;
  return `<span class="stars">${s}</span>`;
}

// 條目圖片：img/e/<id>.webp；還沒生圖時顯示漸層＋首字母
export function pic(id, { drink = 'wine', label = '', cls = '', src } = {}) {
  const url = src === null ? null : src || `img/e/${id}.webp`;
  const g = esc((label || id).replace(/^[^A-Za-zÀ-ɏ一-鿿]+/, '').charAt(0).toUpperCase());
  return `<div class="ph ${drink === 'whisky' || drink === 'white' ? drink : ''} ${cls}"><span class="glyph">${g}</span>${url === null ? '' : `<img class="loading" src="${esc(url)}" alt="" loading="lazy" onload="this.classList.remove('loading');this.previousElementSibling.style.display='none'" onerror="this.remove()">`}</div>`;
}

// 手繪說明小圖示：img/i/<name>.webp
export const ico = (name, cls = '') => name ? `<img class="ico ${cls}" src="img/i/${esc(name)}.webp" alt="" aria-hidden="true" onerror="this.style.visibility='hidden'">` : '';

export function toast(msg, ms = 2200) {
  const app = document.getElementById('app');
  app.querySelectorAll('.toast').forEach(n => n.remove());
  const d = document.createElement('div');
  d.className = 'toast';
  d.textContent = msg;
  app.appendChild(d);
  setTimeout(() => d.remove(), ms);
}

// 風味雷達圖（值 0–5，0 = 未填）
export function radar(labels, values, color = 'var(--accent)') {
  const n = labels.length, cx = 150, cy = 128, R = 88;
  const pt = (i, r) => { const a = -Math.PI / 2 + (i * 2 * Math.PI) / n; return [cx + Math.cos(a) * r, cy + Math.sin(a) * r]; };
  let grid = '';
  for (let k = 1; k <= 5; k++) grid += `<polygon points="${labels.map((_, i) => pt(i, (R * k) / 5).join(',')).join(' ')}" fill="none" stroke="var(--line)" stroke-width="${k === 5 ? 1.2 : .8}"/>`;
  const axes = labels.map((_, i) => `<line x1="${cx}" y1="${cy}" x2="${pt(i, R)[0]}" y2="${pt(i, R)[1]}" stroke="var(--line)" stroke-width=".8"/>`).join('');
  const poly = values.map((v, i) => pt(i, (R * Math.max(0, v)) / 5).join(',')).join(' ');
  const txt = labels.map((l, i) => {
    const [x, y] = pt(i, R + 20);
    const anchor = Math.abs(x - cx) < 6 ? 'middle' : x > cx ? 'start' : 'end';
    return `<text x="${x}" y="${y + 4}" text-anchor="${anchor}">${esc(l)}</text>`;
  }).join('');
  const dots = values.map((v, i) => v > 0 ? `<circle cx="${pt(i, (R * v) / 5)[0]}" cy="${pt(i, (R * v) / 5)[1]}" r="3.2" fill="${color}"/>` : '').join('');
  return `<svg class="radar" viewBox="0 0 300 256">${grid}${axes}<polygon points="${poly}" fill="${color}" fill-opacity=".22" stroke="${color}" stroke-width="2" stroke-linejoin="round"/>${dots}${txt}</svg>`;
}

// 極簡 Markdown（侍酒師回覆用）：段落、項目符號、粗體
export function miniMd(s) {
  const lines = esc(s).split(/\n/);
  let out = '', list = false, para = [];
  const flush = () => { if (para.length) { out += `<p>${para.join('<br>')}</p>`; para = []; } };
  for (const raw of lines) {
    const l = raw.trim();
    const m = l.match(/^([-*•]|\d+[.)])\s+(.*)/);
    if (m) { flush(); if (!list) { out += '<ul>'; list = true; } out += `<li>${m[2]}</li>`; continue; }
    if (list) { out += '</ul>'; list = false; }
    if (!l) { flush(); continue; }
    para.push(l.replace(/^#+\s*/, ''));
  }
  flush(); if (list) out += '</ul>';
  return out.replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>');
}

export const fmtDate = (iso, lang) => {
  try { return new Date(iso + 'T00:00').toLocaleDateString({ zh: 'zh-TW', ja: 'ja-JP', ko: 'ko-KR', es: 'es-ES' }[lang] || 'en-US', { year: 'numeric', month: 'short', day: 'numeric' }); }
  catch { return iso; }
};
export const todayISO = () => { const d = new Date(); return new Date(d - d.getTimezoneOffset() * 6e4).toISOString().slice(0, 10); };
