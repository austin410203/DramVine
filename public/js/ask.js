// AI 侍酒師：串流問答，可帶入圖鑑條目或手帳記錄當作上下文
import { S } from './app.js';
import { ui, entry, aroma } from './i18n.js';
import { getNote, allNotes } from './db.js';
import { esc, $, ICON, miniMd } from './ui.js';
import { askStream, aiErrorText, report } from './api.js';

const chat = { msgs: [], ctxKey: null, ctxText: '', ctxName: '' };
const useJournal = () => { try { return localStorage.getItem('dv.useJournal') !== '0'; } catch { return true; } };

// 手帳摘要：給侍酒師做個人化推薦（只有文字，不含照片）。iOS 版 AskView.swift 用同樣的格式。
export function journalSummary(notes) {
  if (!notes.length) return '';
  const list = [...notes].sort((a, b) => (b.date || '').localeCompare(a.date || '')).slice(0, 40);
  const lines = list.map((n, i) => {
    const what = [n.drink === 'whisky' ? 'whisky' : n.drink === 'white' ? 'white wine' : 'red wine', n.name, n.vintage || (n.age ? n.age + 'y' : '')].filter(Boolean).join(' ');
    const where = [n.producer, n.region, n.country].filter(Boolean).join(', ');
    const kind = [n.grape, n.style, n.cask].filter(Boolean).join(', ');
    const st = Object.entries(n.structure || {}).map(([k, v]) => `${k} ${v}`).join(' ');
    const bits = [what, where && `from ${where}`, kind, n.abv && n.abv + '%', n.rating ? `rated ${n.rating}/5` : 'not rated',
      n.again && `buy again: ${n.again}`, n.aromas?.length && `aromas: ${n.aromas.map(aroma).join(', ')}`, st && `structure (1-5): ${st}`,
      n.food && `with food: ${n.food}`, n.price && `price: ${n.price}`, n.date && `on ${n.date}`, n.notes && `notes: ${n.notes.replace(/\s+/g, ' ').slice(0, 160)}`];
    return `${i + 1}. ${bits.filter(Boolean).join('; ')}`;
  });
  const rated = notes.filter(n => n.rating > 0);
  const avg = rated.length ? (rated.reduce((s, n) => s + n.rating, 0) / rated.length).toFixed(1) : '-';
  return `Tasting journal: ${notes.length} entries (showing ${list.length}, newest first), average rating ${avg}/5.\n${lines.join('\n')}`;
}

async function loadCtx(key) {
  if (!key) return { text: '', name: '' };
  const [type, id] = key.split(':');
  if (type === 'e' && S.content.entries[id]) {
    const tx = entry(id), e = S.content.entries[id];
    return { name: tx.name, text: `Encyclopedia entry (${e.drink}, ${e.kind}): ${tx.name} — ${tx.sub || ''}. ${tx.tagline || ''} ${tx.intro || ''}` };
  }
  if (type === 'n') {
    const n = await getNote(id);
    if (!n) return { text: '', name: '' };
    const st = Object.entries(n.structure || {}).map(([k, v]) => `${k} ${v}/5`).join(', ');
    return { name: n.name, text: `The user's own tasting note: ${n.drink} "${n.name}" ${n.producer || ''} ${n.vintage || ''}${n.age ? ' ' + n.age + 'y' : ''}, region ${n.region || '?'}, ${n.grape || n.style || ''} ${n.cask || ''}. Aromas: ${(n.aromas || []).map(aroma).join(', ')}. Structure: ${st}. Rating ${n.rating || '-'}/5. Notes: ${(n.notes || '').slice(0, 600)}` };
  }
  return { text: '', name: '' };
}

export async function renderAsk(el, r) {
  const notes = await allNotes();
  const nNotes = notes.length;
  const key = r.q.get('ctx');
  if (key && key !== chat.ctxKey) {
    const c = await loadCtx(key);
    Object.assign(chat, { msgs: [], ctxKey: key, ctxText: c.text, ctxName: c.name });
  }
  el.innerHTML = `
    <div class="large-title"><div><span class="en">Sommelier</span><h1>${esc(ui('ask_title'))}</h1></div>
      ${chat.msgs.length ? `<button class="btn ghost small" data-clear>${esc(ui('ask_clear'))}</button>` : ''}</div>
    <div class="card sommelier"><img src="img/sommelier.webp" alt="" onerror="this.replaceWith(Object.assign(document.createElement('div'),{className:'av'}))"><div><b>${esc(ui('ask_title'))}</b><p>${esc(ui('ask_sub'))}</p></div></div>
    ${chat.ctxName ? `<div class="ctx"><span>${esc(ui('ask_context', { name: chat.ctxName }))}</span><button data-noctx aria-label="×">✕</button></div>` : ''}
    <div class="chat"></div>
    <label class="jtoggle"><input type="checkbox" data-journal ${useJournal() ? 'checked' : ''}><span class="sw"></span><span><b>${esc(ui('ask_use_journal'))}</b><small>${esc(nNotes ? ui('ask_journal_on', { n: nNotes }) : ui('ask_journal_empty'))}</small></span></label>
    <div class="suggest ${chat.msgs.length ? 'hidden' : ''}">${[...(useJournal() && nNotes ? ui('ask_suggest_journal') : []), ...ui('ask_suggest')].map(q => `<button data-q="${esc(q)}">${esc(q)}</button>`).join('')}</div>
    <div class="disclaimer">${esc(ui('ask_disclaimer'))}</div>
    <div style="height:70px"></div>`;
  const comp = document.createElement('div');
  comp.className = 'composer';
  comp.innerHTML = `<textarea rows="1" placeholder="${esc(ui('ask_ph'))}"></textarea><button aria-label="${esc(ui('ask_send'))}" disabled>${ICON.send}</button>`;
  // 輸入框固定在畫面底部（掛在 #app，不跟著對話捲動）；離開這頁時由 app.js 移除
  document.querySelectorAll('#app > .composer').forEach(n => n.remove());
  document.getElementById('app').appendChild(comp);
  const box = $('.chat', el), ta = $('textarea', comp), send = $('button', comp);
  let busy = false;

  const draw = () => {
    box.innerHTML = chat.msgs.map(m => m.role === 'user' ? `<div class="bub me">${esc(m.content)}</div>` : `<div class="bub ai">${m.content ? miniMd(m.content) : '<span class="typing"><i></i><i></i><i></i></span>'}</div>`).join('');
  };
  draw();
  requestAnimationFrame(() => { if (chat.msgs.length) el.scrollTop = el.scrollHeight; });

  ta.addEventListener('input', () => { send.disabled = !ta.value.trim() || busy; ta.style.height = 'auto'; ta.style.height = Math.min(120, ta.scrollHeight) + 'px'; });
  ta.addEventListener('keydown', e => { if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) { e.preventDefault(); submit(ta.value); } });
  send.onclick = () => submit(ta.value);
  el.querySelector('[data-journal]')?.addEventListener('change', e => {
    try { localStorage.setItem('dv.useJournal', e.target.checked ? '1' : '0'); } catch {}
    const sg = el.querySelector('.suggest');   // 只更新建議問題，不重畫整頁（避免重複綁定事件）
    if (sg) sg.innerHTML = [...(e.target.checked && nNotes ? ui('ask_suggest_journal') : []), ...ui('ask_suggest')].map(q => `<button data-q="${esc(q)}">${esc(q)}</button>`).join('');
  });
  el.addEventListener('click', e => {
    const q = e.target.closest('[data-q]'); if (q) return submit(q.dataset.q);
    if (e.target.closest('[data-clear]')) { chat.msgs = []; location.replace('#/ask' + (chat.ctxKey ? `?ctx=${chat.ctxKey}` : '')); }
    if (e.target.closest('[data-noctx]')) { Object.assign(chat, { ctxKey: null, ctxText: '', ctxName: '' }); location.replace('#/ask'); }
  });

  async function submit(text) {
    text = text.trim();
    if (!text || busy) return;
    busy = true; send.disabled = true; ta.value = ''; ta.style.height = 'auto';
    $('.suggest', el)?.classList.add('hidden');
    chat.msgs.push({ role: 'user', content: text });
    const ans = { role: 'assistant', content: '' };
    chat.msgs.push(ans);
    draw(); el.scrollTop = el.scrollHeight;
    const hist = chat.msgs.slice(0, -1).filter(m => m.content && !m.err);
    try {
      const journal = useJournal() ? journalSummary(await allNotes()) : '';
      await askStream(hist, chat.ctxText, s => {
        ans.content = s;
        const last = box.lastElementChild;
        if (last) last.innerHTML = miniMd(s);
        el.scrollTop = el.scrollHeight;
      }, journal);
      if (!ans.content) throw new Error('empty');
    } catch (err) {
      report('ask', err); ans.content = aiErrorText(err); ans.err = true;
      draw();
    }
    busy = false; send.disabled = !ta.value.trim();
  }
}
