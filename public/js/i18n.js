// 五語：繁中／英／日／韓／西。依瀏覽器（手機）語言自動切換，其他語言一律英文；「我的」頁可手動覆寫。
export const LANGS = [
  { id: 'zh', label: '繁體中文', html: 'zh-Hant' },
  { id: 'en', label: 'English', html: 'en' },
  { id: 'ja', label: '日本語', html: 'ja' },
  { id: 'ko', label: '한국어', html: 'ko' },
  { id: 'es', label: 'Español', html: 'es' },
];

export function detectLang() {
  for (const l of navigator.languages || [navigator.language || 'en']) {
    const p = l.toLowerCase();
    if (p.startsWith('zh')) return 'zh';
    if (p.startsWith('ja')) return 'ja';
    if (p.startsWith('ko')) return 'ko';
    if (p.startsWith('es')) return 'es';
    if (p.startsWith('en')) return 'en';
  }
  return 'en';
}

let cur = null, fb = null, lang = 'en';
const cache = {};
async function load(id) {
  if (!cache[id]) cache[id] = fetch(`data/i18n/${id}.json`).then(r => r.json());
  return cache[id];
}

export async function setLang(pref) {
  lang = pref && pref !== 'auto' ? pref : detectLang();
  [cur, fb] = await Promise.all([load(lang), load('en')]);
  document.documentElement.lang = LANGS.find(l => l.id === lang)?.html || 'en';
  return lang;
}
export const getLang = () => lang;

const dig = (o, path) => path.split('.').reduce((a, k) => (a == null ? a : a[k]), o);
// t('ui.key', {n: 3}) — 缺字時退回英文，再退回 key
export function t(key, vars) {
  let s = dig(cur, key) ?? dig(fb, key) ?? key;
  if (vars && typeof s === 'string') s = s.replace(/\{(\w+)\}/g, (_, k) => vars[k] ?? '');
  return s;
}
export const ui = (k, v) => t('ui.' + k, v);
export const aroma = id => t('aromas.' + id);
export const country = c => t('countries.' + c);
export const entry = id => dig(cur, 'entries.' + id) || dig(fb, 'entries.' + id) || { name: id };
