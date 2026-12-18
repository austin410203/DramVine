// 品飲手帳 Dram & Vine — 主程式：外殼、路由、圖鑑、手帳、我的
import { setLang, getLang, ui, aroma, country, entry, LANGS } from './i18n.js';
import { allNotes, getNote, delNote, exportAll, importAll } from './db.js';
import { esc, $, $$, ICON, pic, stars, toast, radar, fmtDate, ico } from './ui.js';
import { quotaLeft } from './api.js';
import { openRecord } from './record.js';
import { renderAsk } from './ask.js';

export const S = { content: null, drink: 'wine', jFilter: 'all', jSort: 'recent', jQuery: '', q: '' };
const LS = {
  get: (k, d) => { try { return localStorage.getItem('dv.' + k) ?? d; } catch { return d; } },
  set: (k, v) => { try { localStorage.setItem('dv.' + k, v); } catch {} },
};
export { LS };

const app = document.getElementById('app');
let screen = null, lastMain = '#/explore', scrollMem = {};

async function boot() {
  [S.content] = await Promise.all([fetch('data/content.json').then(r => r.json()), setLang(LS.get('lang', 'auto'))]);
  S.drink = LS.get('drink', 'wine');
  document.documentElement.dataset.drink = S.drink;
  document.title = `${ui('appName')} · ${ui('tagline')}`;
  window.addEventListener('hashchange', route);
  if (LS.get('age') !== 'ok') return ageGate();
  route();
}

// ---------------- 年齡確認 ----------------
function ageGate() {
  app.innerHTML = `<div class="gate"><div>
    <img class="mark" src="img/sommelier.webp" alt="" onerror="this.style.visibility='hidden'">
    <h1>${esc(ui('appName'))}</h1><div class="en">Dram &amp; Vine</div><div class="tagline">${esc(ui('tagline'))}</div>
    <h2>${esc(ui('age_title'))}</h2><p>${esc(ui('age_sub'))}</p>
    <button class="btn primary" data-a="yes">${esc(ui('age_yes'))}</button>
    <button class="btn ghost" data-a="no">${esc(ui('age_no'))}</button>
    <div class="warn">${esc(ui('warn'))}</div></div></div>`;
  app.onclick = e => {
    const a = e.target.closest('[data-a]')?.dataset.a;
    if (a === 'yes') { LS.set('age', 'ok'); app.onclick = null; app.innerHTML = ''; route(); }
    if (a === 'no') $('.gate p', app).textContent = ui('age_blocked');
  };
}

// ---------------- 路由 ----------------
function parse() {
  const h = location.hash || '#/explore';
  const [path, qs] = h.slice(1).split('?');
  const parts = path.split('/').filter(Boolean);
  return { h, name: parts[0] || 'explore', id: parts[1] ? decodeURIComponent(parts[1]) : null, q: new URLSearchParams(qs || '') };
}

export function go(h) { if (location.hash !== h) location.hash = h; else route(); }

async function route() {
  const r = parse();
  if (r.name === 'record') {
    if (!screen) await renderMain('#/explore');
    return openRecord({ id: r.id, from: r.q.get('from'), drink: r.q.get('drink') || S.drink, onClose: target => {
      if (target) location.replace(target); else history.length > 1 ? history.back() : go(lastMain);
    } });
  }
  closeSheets();
  await renderMain(r.h);
}

function closeSheets() { $$('.sheet', app).forEach(s => s.remove()); }

async function renderMain(h) {
  const r = (location.hash || '#/explore') === h ? parse() : (() => { const [p, qs] = h.slice(1).split('?'); const ps = p.split('/').filter(Boolean); return { h, name: ps[0], id: ps[1], q: new URLSearchParams(qs || '') }; })();
  if (screen) scrollMem[screen.dataset.h] = screen.scrollTop;
  const el = document.createElement('div');
  el.className = 'screen';
  el.dataset.h = r.h;
  const tab = { explore: 'explore', e: 'explore', journal: 'journal', n: 'journal', ask: 'ask', me: 'me' }[r.name] || 'explore';
  if (['explore', 'journal', 'ask', 'me'].includes(r.name)) lastMain = r.h;
  document.documentElement.dataset.drink = S.drink;
  const views = { explore: viewExplore, e: viewEntry, journal: viewJournal, n: viewNote, ask: renderAsk, me: viewMe };
  await (views[r.name] || viewExplore)(el, r);
  el.classList.add(r.name === 'e' || r.name === 'n' ? 'push' : 'enter');
  app.querySelector('.screen')?.remove();
  if (r.name !== 'ask') app.querySelectorAll(':scope > .composer').forEach(n => n.remove());
  app.prepend(el);
  screen = el;
  if (scrollMem[r.h] && (r.name === 'explore' || r.name === 'journal')) el.scrollTop = scrollMem[r.h];
  tabbar(tab);
}

function tabbar(active) {
  let tb = $('.tabbar', app);
  if (!tb) {
    tb = document.createElement('nav');
    tb.className = 'tabbar';
    app.appendChild(tb);
    tb.onclick = e => {
      const b = e.target.closest('[data-go]');
      if (!b) return;
      if (b.dataset.go === '#/record') return go(`#/record?drink=${S.drink}`);
      go(b.dataset.go);
    };
  }
  const T = [['explore', '#/explore'], ['journal', '#/journal'], ['add', '#/record'], ['ask', '#/ask'], ['me', '#/me']];
  tb.innerHTML = T.map(([k, href]) => k === 'add'
    ? `<button class="tab add" data-go="${href}" aria-label="${esc(ui('tab_add'))}"><span class="plus">${ICON.plus}</span>${esc(ui('tab_add'))}</button>`
    : `<button class="tab" data-go="${href}" ${active === k ? 'aria-current="page"' : ''}>${ICON[k]}${esc(ui('tab_' + k))}</button>`).join('');
}

// ---------------- 分段控制 ----------------
export function seg(items, value, cls = '') {
  return `<div class="seg ${cls}" role="tablist"><span class="knob"></span>${items.map(([v, l]) => `<button data-v="${v}" aria-pressed="${v === value}">${esc(l)}</button>`).join('')}</div>`;
}
export function bindSeg(root, onChange) {
  $$('.seg', root).forEach(sg => {
    const place = () => { const b = $('[aria-pressed="true"]', sg); const k = $('.knob', sg); if (!k) return; k.style.left = (b ? b.offsetLeft : 0) + 'px'; k.style.width = (b ? b.offsetWidth : 0) + 'px'; };
    requestAnimationFrame(place);
    sg.addEventListener('click', e => {
      const b = e.target.closest('button[data-v]');
      if (!b) return;
      $$('button', sg).forEach(x => x.setAttribute('aria-pressed', x === b));
      place();
      onChange?.(b.dataset.v, sg);
    });
  });
}

// ---------------- 圖鑑 ----------------
function cardFor(id, size) {
  const e = S.content.entries[id], tx = entry(id);
  const cls = size === 'wide' ? 'tile wide' : size === 'basic' ? 'tile basic' : 'tile';
  return `<button class="card ${cls}" data-e="${id}">${pic(id, { drink: e.drink, label: tx.sub || tx.name })}
    <div class="meta"><div class="nm">${esc(tx.name)}</div>${size === 'basic' ? `<div class="tg">${esc(tx.tagline)}</div>` : `<div class="sb">${esc(tx.sub || '')}</div>`}</div></button>`;
}

function viewExplore(el) {
  const d = S.drink, secs = S.content.sections[d];
  const sizeOf = id => ({ basics: 'basic', w_basics: 'basic', regions: 'wide', scotch_regions: 'wide', casks: 'wide' }[id] || 'tile');
  el.innerHTML = `
    <div class="large-title"><div><span class="en">Dram &amp; Vine</span><h1>${esc(ui('tab_explore'))}</h1></div>
      ${seg([['wine', ui('wine')], ['white', ui('white')], ['whisky', ui('whisky')]], d, 'small three')}</div>
    <div class="hero">${`<img src="img/hero-${d}.webp" alt="" onerror="this.remove()">`}<div class="txt"><h2>${esc(ui(`hero_${d}_title`))}</h2><p>${esc(ui(`hero_${d}_sub`))}</p></div></div>
    <label class="search">${ICON.search}<input type="search" placeholder="${esc(ui('search'))}" value="${esc(S.q)}"></label>
    <div class="results"></div>
    <div class="secs">${secs.map((s, i) => `
      <section class="section"><div class="section-h"><h3>${esc(ui('sec_' + s.id))}</h3><span class="count">${s.items.length}</span></div>
      <div class="rail">${s.items.map(id => cardFor(id, sizeOf(s.id))).join('')}</div></section>
      ${i === 1 ? `<div class="adcard"><span class="tag">${esc(ui('ad_label'))}</span><div><b>${esc(ui('me_pro'))}</b><br>${esc(ui('ad_house'))}</div></div>` : ''}`).join('')}</div>
    <div class="warnline">${esc(ui('warn'))}</div>`;
  bindSeg(el, v => { S.drink = v; LS.set('drink', v); document.documentElement.dataset.drink = v; S.q = ''; renderMain('#/explore'); });
  const inp = $('.search input', el);
  const doSearch = () => {
    S.q = inp.value.trim();
    const box = $('.results', el), secsEl = $('.secs', el);
    if (!S.q) { box.innerHTML = ''; secsEl.classList.remove('hidden'); return; }
    const q = S.q.toLowerCase();
    const hits = Object.keys(S.content.entries).filter(id => {
      const tx = entry(id), e = S.content.entries[id];
      return [tx.name, tx.sub, tx.tagline, tx.intro, id, ...(e.aromas || []).map(aroma)].join(' ').toLowerCase().includes(q);
    });
    secsEl.classList.add('hidden');
    box.innerHTML = `<div class="list">${hits.map(id => { const tx = entry(id), e = S.content.entries[id]; return `<button class="card row" data-e="${id}">${pic(id, { drink: e.drink, label: tx.sub || tx.name })}<div><div class="nm">${esc(tx.name)}</div><div class="sb">${esc(ui(e.drink))} · ${esc(ui('kind_' + e.kind))} · ${esc(tx.sub || '')}</div></div></button>`; }).join('') || `<p class="muted pad">—</p>`}</div>`;
  };
  inp.addEventListener('input', doSearch);
  if (S.q) doSearch();
  el.addEventListener('click', e => { const c = e.target.closest('[data-e]'); if (c) go('#/e/' + c.dataset.e); });
}

function bars(profile, drink) {
  const keys = S.content.structure[drink].filter(k => profile[k] != null);
  return `<div class="bars">${keys.map(k => {
    const v = profile[k], lv = ui(levelKey(k, drink));
    return `<div class="bar"><span class="lbl">${esc(ui('s_' + k))}</span><span class="pips">${[1, 2, 3, 4, 5].map(i => `<i class="${i <= v ? 'on' : ''}"></i>`).join('')}</span><span class="val">${esc(Array.isArray(lv) ? lv[v - 1] : '')}</span></div>`;
  }).join('')}</div>`;
}
export const levelKey = (k, drink) => k === 'sweetness' ? `lv_sweetness_${drink === 'whisky' ? 'whisky' : 'wine'}` : `lv_${k}`;
export function aromaColor(id, drink) {
  for (const d of [drink, 'wine', 'white', 'whisky']) for (const g of S.content.aromaGroups[d] || []) if (g.items.includes(id)) return g.color;
  return 'var(--gold)';
}

// ---- 等級與參考價（資料存美元，依語言換成當地幣別的大約數字） ----
export function money(usd) {
  const f = S.content.fx[getLang()] || S.content.fx.en, v = usd * f.rate;
  const step = v < 100 ? 1 : 10 ** (Math.floor(Math.log10(v)) - 1);   // 取兩位有效數字
  return f.sym + (Math.round(v / step) * step).toLocaleString('en-US');
}
export const priceRange = (a, b) => b ? ui('price_about', { a: money(a), b: money(b) }) : ui('price_up', { a: money(a) });
export const tierBadge = t => `<span class="tier t-${t}">${esc(ui('tier_' + t))}</span>`;

function gradeBlock(e) {
  if (!e.tiers) return '';
  return `<div class="card block"><h4>${esc(ui('grade_title'))}</h4>
    <div class="tiers">${e.tiers.map(t => `<div class="tier-row">${tierBadge(t.id)}<div><b>${esc(priceRange(t.low, t.high))}</b><span>${esc(t.ex.join(' · '))}</span></div></div>`).join('')}</div>
    <p class="fine">${esc(ui('price_note'))}</p></div>
    ${e.ladders ? `<div class="card block"><h4>${esc(ui('ladder_title'))}</h4>${e.ladders.map(l => `<div class="ladder"><b>${esc(l.name)}</b><small>${esc(ui('ladder_hint'))}</small><ol>${l.steps.map((s, i) => `<li style="--k:${(i + 1) / l.steps.length}">${esc(s)}</li>`).join('')}</ol></div>`).join('')}</div>` : ''}
    ${e.awards ? `<div class="card block"><h4>${esc(ui('award_title'))}</h4>${e.awards.map(a => `<div class="award"><em>${a.year}</em><div><b>${esc(a.name)}</b><span>${esc(a.org)}</span></div></div>`).join('')}</div>` : ''}`;
}

function viewEntry(el, r) {
  const id = r.id, e = S.content.entries[id];
  if (!e) { el.innerHTML = '<p class="pad">Not found</p>'; return; }
  const tx = entry(id), d = e.drink;
  document.documentElement.dataset.drink = d;
  const facts = [], IC = S.content.icons;
  if (e.origin) facts.push([ui('origin'), country(e.origin), IC.origin]);
  if (e.temp) facts.push([ui('serve_temp'), e.temp, IC.temp]);
  el.innerHTML = `
    <div class="detail-hero">${pic(id, { drink: d, label: tx.sub || tx.name })}</div>
    <button class="navbtn l" data-back aria-label="${esc(ui('back'))}">${ICON.back}</button>
    <div class="detail-head">
      <span class="chip-kind">${esc(ui(d))} · ${esc(ui('kind_' + e.kind))}</span>
      <h1>${esc(tx.name)}</h1>${tx.sub ? `<div class="sub">${esc(tx.sub)}</div>` : ''}
      <p class="tagline">${esc(tx.tagline || '')}</p>
    </div>
    ${facts.length ? `<div class="facts">${facts.map(([k, v, ic]) => `<div class="card fact with-ico">${ico(ic)}<div><div class="k">${esc(k)}</div><div class="v">${esc(v)}</div></div></div>`).join('')}</div>` : ''}
    <div class="prose"><p>${esc(tx.intro || '')}</p></div>
    ${e.profile ? `<div class="card block"><h4 class="h-ico">${ico(IC.profile)}${esc(ui('profile'))}</h4>${bars(e.profile, d)}</div>` : ''}
    ${e.aromas ? `<div class="card block"><h4 class="h-ico">${ico(IC.aromas)}${esc(ui('typical_aromas'))}</h4><div class="chips">${e.aromas.map(a => `<span class="chip" style="--c:${aromaColor(a, d)}"><i class="dot"></i>${esc(aroma(a))}</span>`).join('')}</div></div>` : ''}
    ${(tx.notes || []).map((n, i) => `<h3 class="note-h ${e.noteIcons?.[i] ? 'has-ico' : ''}">${ico(e.noteIcons?.[i])}${esc(n.h)}</h3><p class="note-t">${esc(n.t)}</p>`).join('')}
    ${gradeBlock(e)}
    ${tx.steps ? `<ol class="steps ${e.stepIcons ? 'with-ico' : ''}">${tx.steps.map((s, i) => `<li>${ico(e.stepIcons?.[i], 'step-ico')}<b>${esc(s.h)}</b><span>${esc(s.t)}</span></li>`).join('')}</ol>` : ''}
    ${tx.pairing ? `<div class="card block"><h4>${esc(ui('pairing'))}</h4><div style="display:flex;gap:12px;align-items:center">${ico(IC.pairing)}<span>${esc(tx.pairing)}</span></div></div>` : ''}
    ${tx.tip ? `<div class="tip with-ico">${ico(IC.tip)}<span>${esc(tx.tip)}</span></div>` : ''}
    ${e.related?.length ? `<section class="section"><div class="section-h"><h3>${esc(ui('related'))}</h3></div><div class="rail">${e.related.filter(x => S.content.entries[x]).map(x => cardFor(x, S.content.entries[x].kind === 'region' || S.content.entries[x].kind === 'cask' ? 'wide' : S.content.entries[x].kind === 'basic' ? 'basic' : 'tile')).join('')}</div></section>` : ''}
    <div class="btns">
      ${e.kind !== 'basic' ? `<button class="btn primary" data-rec>${ICON.plus}${esc(ui('record_this'))}</button>` : ''}
      <button class="btn ghost" data-ask>${ICON.ask}${esc(ui('ask_about'))}</button>
    </div>`;
  el.addEventListener('click', ev => {
    if (ev.target.closest('[data-back]')) return history.length > 1 ? history.back() : go('#/explore');
    const c = ev.target.closest('[data-e]'); if (c) return go('#/e/' + c.dataset.e);
    if (ev.target.closest('[data-rec]')) return go(`#/record?from=${id}&drink=${d}`);
    if (ev.target.closest('[data-ask]')) return go(`#/ask?ctx=e:${id}`);
  });
}

// ---------------- 手帳 ----------------
const thumbURLs = new Map();
export function noteThumb(n) {
  if (!n.thumb) return null;
  if (!thumbURLs.has(n.id + n.updatedAt)) thumbURLs.set(n.id + n.updatedAt, URL.createObjectURL(n.thumb));
  return thumbURLs.get(n.id + n.updatedAt);
}

async function viewJournal(el) {
  const notes = await allNotes();
  const d0 = S.jFilter;
  let list = notes.filter(n => d0 === 'all' || n.drink === d0);
  if (S.jQuery) { const q = S.jQuery.toLowerCase(); list = list.filter(n => [n.name, n.producer, n.region, n.grape, n.style, n.notes, ...(n.aromas || []).map(aroma)].join(' ').toLowerCase().includes(q)); }
  list.sort(S.jSort === 'rating' ? (a, b) => (b.rating || 0) - (a.rating || 0) : (a, b) => (b.date || '').localeCompare(a.date || '') || b.createdAt - a.createdAt);
  const rated = notes.filter(n => n.rating > 0);
  const avg = rated.length ? (rated.reduce((s, n) => s + n.rating, 0) / rated.length).toFixed(1) : '–';
  const freq = {};
  notes.forEach(n => (n.aromas || []).forEach(a => freq[a] = (freq[a] || 0) + 1));
  const top = Object.entries(freq).sort((a, b) => b[1] - a[1])[0];
  el.innerHTML = `
    <div class="large-title"><div><span class="en">Tasting Journal</span><h1>${esc(ui('journal_title'))}</h1></div></div>
    ${notes.length ? `
    <div class="card stats">
      <div class="stat"><div class="v">${notes.length}<small>${esc(ui('cups'))}</small></div><div class="k">${esc(ui('stat_count'))}</div></div>
      <div class="stat"><div class="v">${avg}</div><div class="k">${esc(ui('stat_avg'))}</div></div>
      <div class="stat"><div class="v" style="font:700 16px/1.6 var(--serif-zh)">${top ? esc(aroma(top[0])) : '–'}</div><div class="k">${esc(ui('stat_top'))}</div></div>
    </div>
    <label class="search">${ICON.search}<input type="search" placeholder="${esc(ui('search').replace(/…$/, ''))}…" value="${esc(S.jQuery)}"></label>
    <div class="toolbar">${seg([['all', ui('filter_all')], ['wine', ui('wine')], ['white', ui('white')], ['whisky', ui('whisky')]], d0, 'small f')}${seg([['recent', ui('sort_recent')], ['rating', ui('sort_rating')]], S.jSort, 'small s')}</div>
    <div class="grid2">${list.map(n => {
      const th = noteThumb(n);
      return `<button class="card ncard" data-n="${n.id}"><div style="position:relative">${pic(n.id, { drink: n.drink, label: n.name, src: th || null })}<span class="badge">${esc(ui(n.drink))}</span>${n.rating ? `<span class="rt">★ ${n.rating.toFixed(1)}</span>` : ''}</div>
        <div class="meta"><div class="nm">${esc(n.name || ui('unknown'))}</div><div class="dt"><span>${esc(fmtDate(n.date, getLang()))}</span><span>${esc(n.vintage || (n.age ? n.age + 'Y' : ''))}</span></div></div></button>`;
    }).join('')}</div>` : `
    <div class="empty"><img src="img/empty.webp" alt="" onerror="this.remove()"><h3>${esc(ui('journal_empty_title'))}</h3><p>${esc(ui('journal_empty_sub'))}</p>
      <button class="btn primary" data-new>${ICON.camera}${esc(ui('journal_empty_cta'))}</button></div>`}
    <div class="warnline">${esc(ui('warn'))}</div>`;
  bindSeg(el, (v, sg) => { if (sg.classList.contains('f')) S.jFilter = v; else S.jSort = v; renderMain('#/journal'); });
  const inp = $('.search input', el);
  inp?.addEventListener('change', () => { S.jQuery = inp.value.trim(); renderMain('#/journal'); });
  inp?.addEventListener('search', () => { S.jQuery = inp.value.trim(); renderMain('#/journal'); });
  el.addEventListener('click', e => {
    const c = e.target.closest('[data-n]'); if (c) return go('#/n/' + c.dataset.n);
    if (e.target.closest('[data-new]')) go(`#/record?drink=${S.drink}`);
  });
}

async function viewNote(el, r) {
  const n = await getNote(r.id);
  if (!n) { el.innerHTML = `<p class="pad">—</p>`; return; }
  const d = n.drink;
  document.documentElement.dataset.drink = d;
  const photo = n.photo ? URL.createObjectURL(n.photo) : null;
  const keys = S.content.structure[d];
  const st = n.structure || {};
  const color = S.content.colors[d].find(c => c.id === n.color);
  const meta = [
    [ui('f_producer'), n.producer], [d !== 'whisky' ? ui('f_vintage') : ui('f_age'), d !== 'whisky' ? n.vintage : n.age],
    [ui('f_region'), [n.region, n.country].filter(Boolean).join(', ')], [d !== 'whisky' ? ui('f_grape') : ui('f_style'), d !== 'whisky' ? n.grape : n.style],
    [ui('f_cask'), d === 'whisky' ? n.cask : ''], [ui('f_abv'), n.abv ? n.abv + '%' : ''], [ui('f_price'), n.price],
    [ui('f_tier'), n.tier ? ui('tier_' + n.tier) : ''], [ui('f_official'), n.official], [ui('f_ref'), n.refLow ? priceRange(n.refLow, n.refHigh) : ''],
    [ui('f_serve'), d === 'whisky' && n.serve ? ui('serve_' + n.serve) : ''],
  ].filter(([, v]) => v);
  const ctx = [[ICON.pin, n.place], [ICON.me, n.with], [ICON.food, n.food]].filter(([, v]) => v);
  el.innerHTML = `
    <div class="detail-hero">${pic(n.id, { drink: d, label: n.name, src: photo || null })}</div>
    <button class="navbtn l" data-back>${ICON.back}</button>
    <button class="navbtn r" data-edit aria-label="${esc(ui('edit'))}">${ICON.edit}</button>
    <div class="detail-head">
      <span class="chip-kind">${esc(ui(d))} · ${esc(fmtDate(n.date, getLang()))}</span>
      <h1>${esc(n.name || ui('unknown'))}</h1>
      <div style="display:flex;align-items:center;gap:10px;margin-top:8px">${stars(n.rating || 0)}<b style="font:700 18px var(--serif)">${n.rating ? n.rating.toFixed(1) : esc(ui('rating_none'))}</b>${n.again ? `<span class="chip" style="padding:3px 9px;font-size:12px">${esc(ui('f_again'))} ${esc(ui('again_' + n.again))}</span>` : ''}</div>
    </div>
    ${meta.length ? `<div class="facts">${meta.map(([k, v]) => `<div class="card fact"><div class="k">${esc(k)}</div><div class="v">${esc(v)}</div></div>`).join('')}</div>` : ''}
    ${n.refLow ? `<p class="fine pad">${esc(ui('ref_note'))}</p>` : ''}
    ${keys.some(k => st[k]) ? `<div class="card block"><h4>${esc(ui('step_structure'))}</h4>${radar(keys.map(k => ui('s_' + k)), keys.map(k => st[k] || 0))}
      <div class="bars" style="margin-top:6px">${keys.filter(k => st[k]).map(k => `<div class="bar"><span class="lbl">${esc(ui('s_' + k))}</span><span class="pips">${[1, 2, 3, 4, 5].map(i => `<i class="${i <= st[k] ? 'on' : ''}"></i>`).join('')}</span><span class="val">${esc(ui(levelKey(k, d))[st[k] - 1] || '')}</span></div>`).join('')}</div></div>` : ''}
    ${color || n.aromas?.length ? `<div class="card block"><h4>${esc(ui('step_look'))} · ${esc(ui('step_aroma'))}</h4>
      ${color ? `<div style="display:flex;align-items:center;gap:10px;margin-bottom:12px"><span class="swatch" style="flex:none"><i style="--sw:${color.hex};width:30px;height:30px"></i></span><b>${esc(ui('c_' + color.id))}</b></div>` : ''}
      <div class="chips">${(n.aromas || []).map(a => `<span class="chip" style="--c:${aromaColor(a, d)}"><i class="dot"></i>${esc(aroma(a))}</span>`).join('')}</div></div>` : ''}
    ${n.notes ? `<div class="card block"><h4>${esc(ui('step_notes'))}</h4><div style="white-space:pre-wrap;line-height:1.85">${esc(n.notes)}</div></div>` : ''}
    ${ctx.length ? `<div class="card block"><h4>${esc(ui('step_context'))}</h4>${ctx.map(([ic, v]) => `<div style="display:flex;gap:10px;align-items:center;padding:4px 0">${ic}<span>${esc(v)}</span></div>`).join('')}</div>` : ''}
    <div class="btns">
      <button class="btn ghost" data-ask>${ICON.ask}${esc(ui('ask_about'))}</button>
      <button class="btn ghost" data-del style="color:#b0413e">${ICON.trash}${esc(ui('delete'))}</button>
    </div>`;
  el.addEventListener('click', async ev => {
    if (ev.target.closest('[data-back]')) return history.length > 1 ? history.back() : go('#/journal');
    if (ev.target.closest('[data-edit]')) return go('#/record/' + n.id);
    if (ev.target.closest('[data-ask]')) return go(`#/ask?ctx=n:${n.id}`);
    if (ev.target.closest('[data-del]')) {
      if (!confirm(ui('delete_confirm'))) return;
      await delNote(n.id); toast(ui('delete')); location.replace('#/journal');
    }
  });
}

// ---------------- 我的 ----------------
async function viewMe(el) {
  const pref = LS.get('lang', 'auto');
  el.innerHTML = `
    <div class="large-title"><div><span class="en">Settings</span><h1>${esc(ui('me_title'))}</h1></div></div>
    <div class="pro"><h3>${esc(ui('me_pro'))}</h3><p>${esc(ui('me_pro_desc'))}</p><span class="soon">${esc(ui('me_pro_soon'))}</span></div>
    <div class="card menu">
      <label class="mi"><span>${esc(ui('me_lang'))}</span><span class="r"><select data-lang>
        <option value="auto" ${pref === 'auto' ? 'selected' : ''}>${esc(ui('me_lang_auto'))}</option>
        ${LANGS.map(l => `<option value="${l.id}" ${pref === l.id ? 'selected' : ''}>${l.label}</option>`).join('')}</select></span></label>
      <div class="mi"><span>${esc(ui('me_ai_left'))}</span><span class="r" data-quota>…</span></div>
    </div>
    <div class="card menu">
      <button class="mi" data-export><span>${esc(ui('me_export'))}</span><span class="r">${ICON.chev}</span></button>
      <label class="mi"><span>${esc(ui('me_import'))}</span><span class="r">${ICON.chev}</span><input type="file" accept="application/json,.json" data-import></label>
    </div>
    <p class="small-print"><b>${esc(ui('me_about'))}</b><br>${esc(ui('me_about_text'))}<br><br>${esc(ui('me_privacy'))}<br><br>${esc(ui('privacy_journal'))}</p>
    <div class="warnline">${esc(ui('warn'))}<br><br>Dram &amp; Vine · v0.1 · Empty Office</div>`;
  $('[data-lang]', el).onchange = async e => { LS.set('lang', e.target.value); await setLang(e.target.value); document.title = `${ui('appName')} · ${ui('tagline')}`; renderMain('#/me'); };
  quotaLeft().then(q => { const s = $('[data-quota]', el); if (!s) return; s.textContent = q.ok && q.ai ? `📷 ${q.left.scan} · 💬 ${q.left.ask}` : ui('ai_demo'); });
  $('[data-export]', el).onclick = async () => {
    const data = await exportAll();
    const a = document.createElement('a');
    a.href = URL.createObjectURL(new Blob([JSON.stringify(data)], { type: 'application/json' }));
    a.download = `dramvine-${new Date().toISOString().slice(0, 10)}.json`;
    a.click();
  };
  $('[data-import]', el).onchange = async e => {
    const f = e.target.files[0]; if (!f) return;
    try { const n = await importAll(JSON.parse(await f.text())); toast(ui('me_imported', { n })); } catch { toast(ui('ai_error')); }
  };
}

boot();
