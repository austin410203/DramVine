// 新增／編輯品飲記錄：拍照 → AI 辨識酒標 → 外觀、香氣、口感拉桿、總評、情境、筆記
import { S, LS, seg, bindSeg, levelKey, aromaColor, priceRange } from './app.js';
import { ui, aroma, entry, country } from './i18n.js';
import { getNote, putNote, newId, loadImage, resize, blobToBase64 } from './db.js';
import { esc, $, $$, ICON, stars, toast, todayISO, ico } from './ui.js';
import { scanLabel, writeNote, aiErrorText, report } from './api.js';

const TEXT_FIELDS = {
  wine: [['name', 'f_name', 'full'], ['producer', 'f_producer', 'full'], ['vintage', 'f_vintage', '', 'numeric'], ['abv', 'f_abv', '', 'decimal'], ['country', 'f_country'], ['region', 'f_region'], ['grape', 'f_grape', 'full'], ['official', 'f_official', 'full'], ['price', 'f_price', 'full']],
  whisky: [['name', 'f_name', 'full'], ['producer', 'f_producer', 'full'], ['age', 'f_age', '', 'numeric'], ['abv', 'f_abv', '', 'decimal'], ['country', 'f_country'], ['region', 'f_region'], ['style', 'f_style'], ['cask', 'f_cask'], ['official', 'f_official', 'full'], ['price', 'f_price', 'full']],
};

TEXT_FIELDS.white = TEXT_FIELDS.wine;

export async function openRecord({ id, from, drink, onClose }) {
  const app = document.getElementById('app');
  app.querySelectorAll('.sheet').forEach(s => s.remove());
  const editing = !!id;
  let N = editing ? await getNote(id) : null;
  if (editing && !N) return onClose();
  if (!N) {
    N = { id: newId(), drink: ['whisky', 'white'].includes(drink) ? drink : 'wine', date: todayISO(), aromas: [], structure: {}, ai: {}, createdAt: Date.now() };
    if (from && S.content.entries[from]) prefillFrom(N, from);
    else restoreDraft(N);
  }
  N.ai ||= {}; N.aromas ||= []; N.structure ||= {};
  const media = { photo: N.photo || null, thumb: N.thumb || null, b64: null };
  let photoURL = N.photo ? URL.createObjectURL(N.photo) : null;
  let busy = false;

  const sheet = document.createElement('div');
  sheet.className = 'sheet';
  sheet.innerHTML = `
    <div class="sheet-bar"><button data-cancel>${esc(ui('cancel'))}</button><h2>${esc(ui(editing ? 'edit_record' : 'new_record'))}</h2><button class="save" data-save>${esc(ui('save'))}</button></div>
    <div class="sheet-body"></div>
    <div class="sheet-foot"><button class="btn primary" data-save>${esc(ui('save'))}</button></div>`;
  app.appendChild(sheet);
  const body = $('.sheet-body', sheet);
  document.documentElement.dataset.drink = N.drink;

  function render() {
    const d = N.drink;
    body.innerHTML = `
      <div class="pad" style="display:flex;justify-content:center;margin-bottom:12px">${seg([['wine', ui('wine')], ['white', ui('white')], ['whisky', ui('whisky')]], d, 'three')}</div>
      ${photoBlock()}
      <div class="ai-slot"></div>
      ${card(1, 'step_basic', '', `<div class="fgrid">${TEXT_FIELDS[d].map(([k, l, cls, im]) => field(k, l, cls, im)).join('')}</div>${gradeFields()}`)}
      ${card(2, 'step_look', `help_look_${d}`, `<div class="swatches">${S.content.colors[d].map(c => `<button class="swatch" data-color="${c.id}" aria-pressed="${N.color === c.id}"><i style="--sw:${c.hex}"></i>${esc(ui('c_' + c.id))}</button>`).join('')}</div>`)}
      ${card(3, 'step_aroma', `help_aroma_${d}`, S.content.aromaGroups[d].map(g => `<div class="agroup"><div class="gh"><i style="--c:${g.color}"></i>${esc(ui('g_' + g.id))}</div><div class="chips">${g.items.map(a => chip(a, g.color)).join('')}</div></div>`).join('') + extraAromas(d), `<span class="asel"></span>`)}
      ${card(4, 'step_structure', `help_structure_${d}`, S.content.structure[d].map(k => slider(k, d)).join(''))}
      ${card(5, 'step_verdict', 'help_verdict', `
        <div class="rating-big"><span class="num">${N.rating ? N.rating.toFixed(1) : '–'}</span><span data-stars>${stars(N.rating || 0)}</span></div>
        <input type="range" min="0" max="5" step="0.5" value="${N.rating || 0}" data-rating style="margin-top:6px">
        <div style="margin-top:16px;font-size:13px;color:var(--ink-2);margin-bottom:6px">${esc(ui('f_again'))}</div>
        ${seg([['yes', ui('again_yes')], ['maybe', ui('again_maybe')], ['no', ui('again_no')]], N.again || '', 'small again')}
        ${d === 'whisky' ? `<div style="margin-top:16px;font-size:13px;color:var(--ink-2);margin-bottom:6px">${esc(ui('f_serve'))}</div>${seg([['neat', ui('serve_neat')], ['water', ui('serve_water')], ['rocks', ui('serve_rocks')], ['highball', ui('serve_highball')]], N.serve || '', 'small serve')}` : ''}`)}
      ${card(6, 'step_context', '', `<div class="fgrid">
        <label class="field"><span>${esc(ui('f_date'))}</span><input type="date" data-f="date" value="${esc(N.date || '')}"></label>
        ${field('place', 'f_place')}${field('with', 'f_with', 'full')}${field('food', 'f_food', 'full')}</div>`)}
      ${card(7, 'step_notes', '', `<label class="field"><textarea data-f="notes" placeholder="${esc(ui('f_notes_ph'))}">${esc(N.notes || '')}</textarea></label>
        <button class="btn ghost small" data-write style="margin-top:10px">${ICON.spark}${esc(ui('ai_write'))}</button>`)}
      <p class="small-print" style="text-align:center">${esc(ui('photo_tip'))}</p>`;
    bindSeg(body, (v, sg) => {
      if (sg.classList.contains('again')) N.again = v;
      else if (sg.classList.contains('serve')) N.serve = v;
      else if (sg.classList.contains('tierseg')) { N.tier = v; delete N.ai.tier; }
      else if (v !== N.drink) { N.drink = v; N.color = S.content.colors[v].some(c => c.id === N.color) ? N.color : undefined; document.documentElement.dataset.drink = v; render(); }
      saveDraft();
    });
    updateSel();
    $$('input[type=range][data-s]', body).forEach(paintRange);
    paintRange($('[data-rating]', body));
  }

  const card = (n, title, help, inner, extra = '') => `<div class="card fcard"><div class="fcard-h"><span class="n-ico">${ico(S.content.icons[({ whisky: 'w_', white: 'wh_' }[N.drink] || '') + title] || S.content.icons[title])}<span class="n">${n}</span></span><h3>${esc(ui(title))}</h3>${extra}${help ? `<button class="help" data-help="${help}">${ICON.help}${esc(ui('help'))}</button>` : ''}</div><div class="helpbox hidden" data-helpbox="${help}">${help ? esc(ui(help)) : ''}</div>${inner}</div>`;
  const field = (k, l, cls = '', im = '') => `<label class="field ${cls} ${N.ai[k] ? 'ai' : ''}"><span>${esc(ui(l))}${N.ai[k] ? `<em>${esc(ui('ai_filled'))}</em>` : ''}</span><input data-f="${k}" value="${esc(N[k] || '')}" ${im ? `inputmode="${im}"` : ''} autocomplete="off"></label>`;
  const gradeFields = () => `<div class="grade-f"><span>${esc(ui('f_tier'))}${N.ai.tier ? `<em>${esc(ui('ai_filled'))}</em>` : ''}</span>
    ${seg(['entry', 'mid', 'high'].map(t => [t, ui('tier_' + t)]), N.tier || '', 'small tierseg')}
    ${N.refLow ? `<div class="refp"><span>${esc(ui('f_ref'))}</span><b>${esc(priceRange(N.refLow, N.refHigh))}</b><small>${esc(ui('ref_note'))}</small></div>` : ''}</div>`;
  const chip = (a, c) => `<button class="chip ${N.ai.aromas?.includes(a) ? 'ai' : ''}" style="--c:${c}" data-aroma="${a}" aria-pressed="${N.aromas.includes(a)}"><i class="dot"></i>${esc(aroma(a))}</button>`;
  // AI 選到但不在本類清單內的香氣，也要能顯示與取消
  const extraAromas = d => {
    const inList = new Set(S.content.aromaGroups[d].flatMap(g => g.items));
    const extra = N.aromas.filter(a => !inList.has(a));
    return extra.length ? `<div class="agroup"><div class="gh"><i style="--c:var(--gold)"></i>+</div><div class="chips">${extra.map(a => chip(a, aromaColor(a, d))).join('')}</div></div>` : '';
  };
  function slider(k, d) {
    const v = N.structure[k], lv = ui(levelKey(k, d));
    return `<div class="sld"><div class="top"><b>${esc(ui('s_' + k))}${N.ai.structure && v === N.ai.structure[k] ? ` <em style="font-style:normal;font-size:11px;color:var(--gold)">${esc(ui('ai_filled'))}</em>` : ''}</b><output class="${v ? '' : 'unset'}">${v ? esc(lv[v - 1]) : '—'}</output></div>
      <input type="range" min="1" max="5" step="1" value="${v || 3}" data-s="${k}" class="${v ? '' : 'unset'}">
      <div class="ticks">${[1, 2, 3, 4, 5].map(() => '<i></i>').join('')}</div></div>`;
  }
  function photoBlock() {
    if (!photoURL) return `<label class="photo-drop"><input type="file" accept="image/*" data-photo><div class="in"><div class="cam">${ico(S.content.icons.photo, 'big')}</div><b>${esc(ui('photo_add'))}</b><div class="hint">${esc(ui('ai_scan_hint'))}</div></div></label>`;
    return `<div class="photo-prev ${busy ? 'scanning' : ''}"><img src="${photoURL}" alt=""><label class="change btn small ghost">${esc(ui('photo_change'))}<input type="file" accept="image/*" data-photo></label></div>
      <div class="scan-bar"><button class="btn gold" data-scan ${busy ? 'disabled' : ''}>${busy ? `<span class="spin"></span>${esc(ui('ai_scanning'))}` : `${ICON.spark}${esc(ui('ai_scan'))}`}</button></div>`;
  }
  function paintRange(r) {
    if (!r) return;
    const min = +r.min, max = +r.max;
    r.style.setProperty('--p', ((r.value - min) / (max - min)) * 100 + '%');
  }
  function updateSel() {
    const s = $('.asel', body);
    if (s) s.textContent = N.aromas.length ? ui('aroma_selected', { n: N.aromas.length }) : '';
  }
  function refreshPhoto() {
    const old = $('.photo-drop, .photo-prev', body);
    const bar = $('.scan-bar', body);
    const tmp = document.createElement('div');
    tmp.innerHTML = photoBlock();
    bar?.remove();
    old.replaceWith(...tmp.childNodes);
  }

  // ---- 事件 ----
  body.addEventListener('input', e => {
    const t = e.target;
    if (t.dataset.f) { N[t.dataset.f] = t.value; if (N.ai[t.dataset.f]) { delete N.ai[t.dataset.f]; t.closest('.field')?.classList.remove('ai'); const em = t.closest('.field')?.querySelector('em'); em?.remove(); } }
    if (t.dataset.s) {
      const k = t.dataset.s, v = +t.value;
      N.structure[k] = v;
      if (N.ai.structure) delete N.ai.structure[k];
      t.closest('.sld').querySelector('.top em')?.remove();
      t.classList.remove('unset');
      const out = t.closest('.sld').querySelector('output');
      out.textContent = ui(levelKey(k, N.drink))[v - 1]; out.classList.remove('unset');
      paintRange(t);
    }
    if (t.dataset.rating !== undefined) {
      N.rating = +t.value;
      $('.rating-big .num', body).textContent = N.rating ? N.rating.toFixed(1) : '–';
      $('[data-stars]', body).innerHTML = stars(N.rating);
      paintRange(t);
    }
    saveDraft();
  });
  body.addEventListener('change', async e => {
    if (e.target.dataset.photo === undefined) return;
    const f = e.target.files?.[0];
    if (!f) return;
    try {
      const img = await loadImage(f);
      [media.photo, media.thumb] = await Promise.all([resize(img, 1600), resize(img, 480, 'image/jpeg', 0.8)]);
      media.b64 = await blobToBase64(await resize(img, 1024, 'image/jpeg', 0.8));
      if (photoURL) URL.revokeObjectURL(photoURL);
      photoURL = URL.createObjectURL(media.photo);
      refreshPhoto();
      if (!N.name) doScan();
    } catch (err) { report('photo', err); toast(`${ui('ai_error')}（photo: ${err?.message || '?'}）`); }
  });
  body.addEventListener('click', e => {
    const h = e.target.closest('[data-help]');
    if (h) { $(`[data-helpbox="${h.dataset.help}"]`, body)?.classList.toggle('hidden'); return; }
    const c = e.target.closest('[data-color]');
    if (c) { N.color = N.color === c.dataset.color ? undefined : c.dataset.color; $$('[data-color]', body).forEach(x => x.setAttribute('aria-pressed', x.dataset.color === N.color)); saveDraft(); return; }
    const a = e.target.closest('[data-aroma]');
    if (a) {
      const id = a.dataset.aroma, on = N.aromas.includes(id);
      N.aromas = on ? N.aromas.filter(x => x !== id) : [...N.aromas, id];
      a.setAttribute('aria-pressed', !on);
      updateSel(); saveDraft(); return;
    }
    if (e.target.closest('[data-scan]')) return doScan();
    if (e.target.closest('[data-write]')) return doWrite(e.target.closest('[data-write]'));
  });
  sheet.addEventListener('click', e => {
    if (e.target.closest('[data-cancel]')) return close();
    if (e.target.closest('[data-save]')) return save();
  });

  async function doScan() {
    if (busy) return;
    if (!media.b64) {
      if (!media.photo) return;
      media.b64 = await blobToBase64(await resize(await loadImage(media.photo), 1024, 'image/jpeg', 0.8));
    }
    busy = true; refreshPhoto();
    try {
      const { data, demo } = await scanLabel(media.b64, N.drink);
      applyScan(data, demo);
    } catch (err) { report('scan', err); toast(aiErrorText(err)); }
    busy = false; refreshPhoto();
  }

  function applyScan(r, demo) {
    if (['wine', 'white', 'whisky'].includes(r.drink)) { N.drink = r.drink; document.documentElement.dataset.drink = r.drink; }
    const map = { name: r.name, producer: r.producer, vintage: r.vintage, age: r.age, country: r.country, region: r.region, grape: r.grape, style: r.style, cask: r.cask, abv: r.abv, official: r.official };
    for (const [k, v] of Object.entries(map)) {
      if (!v) continue;
      if (!N[k] || N.ai[k]) { N[k] = v; N.ai[k] = true; }
    }
    const lo = Math.round(+r.price_low || 0), hi = Math.round(+r.price_high || 0);
    if (lo > 0 && hi >= lo) { N.refLow = lo; N.refHigh = hi; } else { delete N.refLow; delete N.refHigh; }
    if (['entry', 'mid', 'high'].includes(r.tier) && (!N.tier || N.ai.tier)) { N.tier = r.tier; N.ai.tier = true; }
    const allowed = new Set(Object.values(S.content.aromaGroups).flatMap(gs => gs.flatMap(g => g.items)));
    const ai = (r.aromas || []).filter(a => allowed.has(a)).slice(0, 8);
    N.ai.aromas = ai;
    N.aromas = [...new Set([...N.aromas, ...ai])];
    N.ai.structure = {};
    for (const k of S.content.structure[N.drink]) {
      const v = Math.max(1, Math.min(5, Math.round(+r.structure?.[k] || 0)));
      if (r.structure?.[k] && !N.structure[k]) { N.structure[k] = v; N.ai.structure[k] = v; }
    }
    if (r.color && !N.color && S.content.colors[N.drink].some(c => c.id === r.color)) N.color = r.color;
    if (r.description && !N.notes) N.notes = r.description;
    render();
    const msg = r.drink === 'other' ? ui('scan_kind_other') : ui('ai_scan_done');
    $('.ai-slot', body).innerHTML = `<div class="ai-msg">${demo ? `<b>${esc(ui('ai_demo'))}</b> · ${esc(ui('ai_nokey'))}<br>` : ''}<b>✦ ${esc(msg)}</b>${r.description ? `<br>${esc(r.description)}` : ''}</div>`;
    toast(demo ? ui('ai_demo') : ui('ai_scan_done'));
    saveDraft();
  }

  async function doWrite(btn) {
    btn.disabled = true;
    const old = btn.innerHTML;
    btn.innerHTML = `<span class="spin"></span>${esc(ui('ai_writing'))}`;
    const d = N.drink;
    const payload = {
      drink: ui(d), name: N.name, producer: N.producer, vintage: N.vintage, age: N.age, region: N.region, grape: N.grape, style: N.style, cask: N.cask,
      color: N.color ? ui('c_' + N.color) : '', aromas: N.aromas.map(aroma),
      structure: Object.fromEntries(S.content.structure[d].filter(k => N.structure[k]).map(k => [ui('s_' + k), ui(levelKey(k, d))[N.structure[k] - 1]])),
      rating: N.rating || null, serve: N.serve ? ui('serve_' + N.serve) : '', food: N.food, userNotes: N.notes || '',
    };
    try {
      const { text, demo } = await writeNote(payload);
      const out = text || localWrite(payload);
      N.notes = out;
      $('[data-f="notes"]', body).value = out;
      if (demo) toast(ui('ai_demo'));
      saveDraft();
    } catch (err) { report('write', err); toast(aiErrorText(err)); }
    btn.disabled = false; btn.innerHTML = old;
  }

  async function save() {
    if (!N.name?.trim()) { toast(ui('required_name')); $('[data-f="name"]', body)?.focus(); return; }
    const rec = { ...N, name: N.name.trim(), photo: media.photo, thumb: media.thumb, updatedAt: Date.now() };
    // 只留本類別有意義的口感欄位
    rec.structure = Object.fromEntries(S.content.structure[N.drink].filter(k => N.structure[k]).map(k => [k, N.structure[k]]));
    await putNote(rec);
    if (!editing) clearDraft();
    toast(ui('saved'));
    close(`#/n/${rec.id}`);
  }

  function close(target) {
    sheet.classList.add('closing');
    document.documentElement.dataset.drink = S.drink;
    setTimeout(() => { sheet.remove(); if (photoURL) URL.revokeObjectURL(photoURL); onClose(target); }, 260);
  }

  function saveDraft() {
    if (editing) return;
    try { const { photo, thumb, ...rest } = N; LS.set('draft', JSON.stringify({ t: Date.now(), n: rest })); } catch {}
  }

  render();
}

function prefillFrom(N, id) {
  const e = S.content.entries[id], tx = entry(id);
  N.drink = e.drink;
  const nm = tx.sub && /^[\x00-\x7FÀ-ɏ ,'()/&.-]+$/.test(tx.sub) && e.kind !== 'region' ? tx.sub : tx.name;
  if (e.kind === 'grape') N.grape = nm;
  if (e.kind === 'region') { N.region = tx.name; if (e.origin) N.country = country(e.origin); }
  if (e.kind === 'type') N.style = tx.name;
  if (e.kind === 'cask') N.cask = tx.name;
}

function restoreDraft(N) {
  try {
    const d = JSON.parse(LS.get('draft', 'null'));
    if (d && Date.now() - d.t < 864e5 && (d.n.name || d.n.aromas?.length || d.n.notes)) { Object.assign(N, d.n); setTimeout(() => toast(ui('draft_restored')), 400); }
  } catch {}
}
const clearDraft = () => { try { localStorage.removeItem('dv.draft'); } catch {} };

// 沒有 AI 時的本機整理（示範用）
function localWrite(p) {
  const cjk = /^(zh|ja)/.test(document.documentElement.lang), C = cjk ? '：' : ': ', J = cjk ? '、' : ', ';
  const parts = [];
  if (p.color) parts.push(`${ui('step_look')}${C}${p.color}`);
  if (p.aromas.length) parts.push(`${ui('step_aroma')}${C}${p.aromas.join(J)}`);
  const st = Object.entries(p.structure).map(([k, v]) => `${k} ${v}`);
  if (st.length) parts.push(`${ui('step_structure')}${C}${st.join(J)}`);
  if (p.rating) parts.push(`${ui('f_rating')}${C}${p.rating}/5`);
  return [p.userNotes, parts.join('\n')].filter(Boolean).join('\n\n');
}
