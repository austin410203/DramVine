// Verifies a StoreKit 2 signed transaction (JWS) without calling Apple: the x5c chain must end in Apple Root CA - G3
// (pinned by SHA-256), each certificate must be signed by the next, Apple's marker OIDs must be present, and the JWS
// must be signed by the leaf. Returns the decoded transaction payload, or { error }.
// Only WebCrypto + a tiny DER reader, so it runs in the Worker.
export const APPLE_ROOT_G3 = '63343abfb89a6a03ebb57e9b3f5fa7be7c4f5c756f3017b3a8c488c3653e9179';
const OID_LEAF = hexBytes('060a2a864886f76364060b01');  // 1.2.840.113635.100.6.11.1 (App Store receipt signing)
const OID_INTER = hexBytes('060a2a864886f76364060201'); // 1.2.840.113635.100.6.2.1 (WWDR intermediate)
const OID_ES256 = '2a8648ce3d040302', OID_ES384 = '2a8648ce3d040303';
const OID_P256 = '2a8648ce3d030107', OID_P384 = '2b81040022';

function hexBytes(h) { return Uint8Array.from(h.match(/../g), x => parseInt(x, 16)); }
const hex = b => [...b].map(x => x.toString(16).padStart(2, '0')).join('');
const b64 = s => Uint8Array.from(atob(s.replace(/-/g, '+').replace(/_/g, '/').padEnd(Math.ceil(s.length / 4) * 4, '=')), c => c.charCodeAt(0));
const has = (hay, needle) => { outer: for (let i = 0; i <= hay.length - needle.length; i++) { for (let j = 0; j < needle.length; j++) if (hay[i + j] !== needle[j]) continue outer; return true; } return false; };

// one DER element at offset i → { tag, start (of content), end, raw: [i, end) }
function der(b, i) {
  const tag = b[i];
  let len = b[i + 1], p = i + 2;
  if (len & 0x80) { const n = len & 0x7f; len = 0; for (let k = 0; k < n; k++) len = len * 256 + b[p++]; }
  return { tag, start: p, end: p + len, i };
}
function children(b, el) { const out = []; for (let p = el.start; p < el.end;) { const c = der(b, p); out.push(c); p = c.end; } return out; }

// Certificate ::= SEQUENCE { tbsCertificate, signatureAlgorithm, signatureValue BIT STRING }
function parseCert(b) {
  const [tbs, alg, sig] = children(b, der(b, 0));
  const algOid = hex(b.slice(children(b, alg)[0].start, children(b, alg)[0].end));
  // tbs: [0] version, serial, sigAlg, issuer, validity, subject, subjectPublicKeyInfo, ...
  const t = children(b, tbs);
  const spki = t[t[0].tag === 0xa0 ? 6 : 5];
  const curveOid = hex(b.slice(children(b, children(b, spki)[0])[1].start, children(b, children(b, spki)[0])[1].end));
  return { tbs: b.slice(tbs.i, tbs.end), algOid, sig: b.slice(sig.start + 1, sig.end), spki: b.slice(spki.i, spki.end), curveOid };
}

// DER ECDSA signature SEQUENCE { r INTEGER, s INTEGER } → raw r||s (what WebCrypto wants)
function rawSig(d, size) {
  const [r, s] = children(d, der(d, 0)).map(x => d.slice(x.start, x.end));
  const fix = v => { while (v.length > size && v[0] === 0) v = v.slice(1); const o = new Uint8Array(size); o.set(v, size - v.length); return o; };
  const out = new Uint8Array(size * 2); out.set(fix(r)); out.set(fix(s), size); return out;
}

async function keyOf(cert) {
  const curve = cert.curveOid === OID_P384 ? 'P-384' : cert.curveOid === OID_P256 ? 'P-256' : null;
  if (!curve) throw new Error('curve');
  return { key: await crypto.subtle.importKey('spki', cert.spki, { name: 'ECDSA', namedCurve: curve }, false, ['verify']), size: curve === 'P-384' ? 48 : 32 };
}
async function signedBy(child, parent) {
  const hash = child.algOid === OID_ES384 ? 'SHA-384' : child.algOid === OID_ES256 ? 'SHA-256' : null;
  if (!hash) return false;
  const { key, size } = await keyOf(parent);
  return crypto.subtle.verify({ name: 'ECDSA', hash }, key, rawSig(child.sig, size), child.tbs);
}

export async function verifyTransaction(jws, { roots = [APPLE_ROOT_G3], markers = true } = {}) {
  try {
    const [h, p, s] = String(jws).split('.');
    const header = JSON.parse(new TextDecoder().decode(b64(h)));
    if (header.alg !== 'ES256' || !Array.isArray(header.x5c) || header.x5c.length < 3) return { error: 'format' };
    const certs = header.x5c.slice(0, 3).map(c => b64(c));
    const fp = hex(new Uint8Array(await crypto.subtle.digest('SHA-256', certs[2])));
    if (!roots.includes(fp)) return { error: 'root' };
    const [leaf, inter, root] = certs.map(parseCert);
    if (markers && (!has(certs[0], OID_LEAF) || !has(certs[1], OID_INTER))) return { error: 'marker' };
    if (!(await signedBy(inter, root)) || !(await signedBy(leaf, inter))) return { error: 'chain' };
    const { key } = await keyOf(leaf);
    const ok = await crypto.subtle.verify({ name: 'ECDSA', hash: 'SHA-256' }, key, b64(s), new TextEncoder().encode(h + '.' + p));
    if (!ok) return { error: 'signature' };
    return { tx: JSON.parse(new TextDecoder().decode(b64(p))) };
  } catch (e) {
    return { error: 'parse', detail: String(e).slice(0, 120) };
  }
}

// the appAccountToken the app attaches to a purchase: a UUID derived from the player id, so a receipt only counts for
// the account that bought it (the iOS side computes the same value via /api/me → passToken)
export async function accountToken(pid) {
  const d = new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode('faraway-pass:' + pid))).slice(0, 16);
  d[6] = (d[6] & 0x0f) | 0x40; d[8] = (d[8] & 0x3f) | 0x80;
  const x = hex(d);
  return `${x.slice(0, 8)}-${x.slice(8, 12)}-${x.slice(12, 16)}-${x.slice(16, 20)}-${x.slice(20)}`;
}
