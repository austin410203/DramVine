// AI 侍酒師：串流問答，可帶入圖鑑條目或手帳記錄當作上下文
import { S } from './app.js';
import { ui, entry, aroma } from './i18n.js';
import { getNote } from './db.js';
import { esc, $, ICON, miniMd } from './ui.js';
import { askStream, aiErrorText, report } from './api.js';

const chat = { msgs: [], ctxKey: null, ctxText: '', ctxName: '' };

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
    <div class="suggest ${chat.msgs.length ? 'hidden' : ''}">${ui('ask_suggest').map(q => `<button data-q="${esc(q)}">${esc(q)}</button>`).join('')}</div>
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
      await askStream(hist, chat.ctxText, s => {
        ans.content = s;
        const last = box.lastElementChild;
        if (last) last.innerHTML = miniMd(s);
        el.scrollTop = el.scrollHeight;
      });
      if (!ans.content) throw new Error('empty');
    } catch (err) {
      report('ask', err); ans.content = aiErrorText(err); ans.err = true;
      draw();
    }
    busy = false; send.disabled = !ta.value.trim();
  }
}
