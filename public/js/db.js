// 品飲記錄存在裝置的 IndexedDB（照片也是）。原生版會換成 SwiftData，欄位相同。
const DB = 'dramvine', STORE = 'notes', VER = 1;
let dbp;
function open() {
  if (!dbp) dbp = new Promise((res, rej) => {
    const r = indexedDB.open(DB, VER);
    r.onupgradeneeded = () => {
      const s = r.result.createObjectStore(STORE, { keyPath: 'id' });
      s.createIndex('date', 'date');
    };
    r.onsuccess = () => res(r.result);
    r.onerror = () => rej(r.error);
  });
  return dbp;
}
async function tx(mode, fn) {
  const db = await open();
  return new Promise((res, rej) => {
    const t = db.transaction(STORE, mode);
    const out = fn(t.objectStore(STORE));
    t.oncomplete = () => res(out?.result ?? out);
    t.onerror = () => rej(t.error);
  });
}
export const allNotes = () => tx('readonly', s => s.getAll());
export const getNote = id => tx('readonly', s => s.get(id));
export const putNote = n => tx('readwrite', s => s.put(n));
export const delNote = id => tx('readwrite', s => s.delete(id));

export const newId = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 7);

// 照片壓縮：原圖最長邊 1600、縮圖 480、給 AI 的 1024（base64）
export async function loadImage(file) {
  const url = URL.createObjectURL(file);
  try {
    const img = new Image();
    img.src = url;
    await img.decode();
    return img;
  } finally { setTimeout(() => URL.revokeObjectURL(url), 1000); }
}
export function resize(img, max, type = 'image/jpeg', q = 0.86) {
  const k = Math.min(1, max / Math.max(img.naturalWidth || img.width, img.naturalHeight || img.height));
  const c = document.createElement('canvas');
  c.width = Math.round((img.naturalWidth || img.width) * k);
  c.height = Math.round((img.naturalHeight || img.height) * k);
  c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
  return new Promise(res => c.toBlob(b => res(b), type, q));
}
export async function blobToBase64(blob) {
  const buf = new Uint8Array(await blob.arrayBuffer());
  let s = '';
  for (let i = 0; i < buf.length; i += 0x8000) s += String.fromCharCode(...buf.subarray(i, i + 0x8000));
  return btoa(s);
}
export const base64ToBlob = (b64, type = 'image/jpeg') => new Blob([Uint8Array.from(atob(b64), c => c.charCodeAt(0))], { type });

// 匯出／匯入（照片以 base64 內嵌）
export async function exportAll() {
  const notes = await allNotes();
  const out = [];
  for (const n of notes) {
    const o = { ...n };
    if (n.photo instanceof Blob) o.photo = await blobToBase64(n.photo);
    if (n.thumb instanceof Blob) o.thumb = await blobToBase64(n.thumb);
    out.push(o);
  }
  return { app: 'dramvine', version: 1, exportedAt: new Date().toISOString(), notes: out };
}
export async function importAll(data) {
  if (!data || data.app !== 'dramvine' || !Array.isArray(data.notes)) throw new Error('bad_file');
  let n = 0;
  for (const o of data.notes) {
    if (!o.id) continue;
    if (typeof o.photo === 'string') o.photo = base64ToBlob(o.photo);
    if (typeof o.thumb === 'string') o.thumb = base64ToBlob(o.thumb);
    await putNote(o); n++;
  }
  return n;
}
