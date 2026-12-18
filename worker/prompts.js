// 提示詞與輸出結構。香氣 id、顏色 id 直接取自 App 的 content.json，App 收到後可以直接勾選。
import content from '../public/data/content.json' with { type: 'json' };
import en from '../public/data/i18n/en.json' with { type: 'json' };
import zh from '../public/data/i18n/zh.json' with { type: 'json' };
import ja from '../public/data/i18n/ja.json' with { type: 'json' };
import ko from '../public/data/i18n/ko.json' with { type: 'json' };
import es from '../public/data/i18n/es.json' with { type: 'json' };
const I18N = { zh, ja, ko, es };

// 詞彙表：讓 AI 用 App 圖鑑裡的同一套譯名（例如台灣用「卡本內蘇維濃」，不是「赤霞珠」）
const EXTRA = {
  zh: ['blend = 混釀（不要用「混調」）', 'first-fill = 首次填充', 'non chill-filtered = 非冷凝過濾', 'natural colour = 未添加焦糖色', 'refill = 再填充', 'ex-bourbon cask = 波本桶', 'cask strength = 原酒強度／桶強', 'Médoc = 梅多克', 'Loire = 羅亞爾河（不要用「盧瓦爾」）', 'Rhône = 隆河（不要用「羅訥」）', 'Burgundy = 勃根地（不要用「勃艮第」）', 'Pomerol = 玻美侯', 'Merlot = 梅洛（不要用「美樂」）', 'Saint-Julien = 聖朱利安', 'Pauillac = 波亞克', 'Margaux = 瑪歌', 'Saint-Émilion = 聖愛美濃', 'Pomerol = 玻美侯', 'Chianti = 奇揚地', 'Carménère = 卡門內爾', 'Mourvèdre = 慕維得爾', 'Chardonnay = 夏多內', 'Sauvignon Blanc = 白蘇維濃', 'Riesling = 麗絲玲', 'tannin = 單寧', 'body = 酒體', 'decant = 醒酒'],
};
const glossCache = {};
function glossary(lang) {
  if (lang === 'en' || !I18N[lang]) return '';
  if (glossCache[lang]) return glossCache[lang];
  const pairs = Object.entries(content.entries)
    .filter(([, e]) => e.kind !== 'basic')
    .map(([id]) => [en.entries[id]?.name, I18N[lang].entries[id]?.name])
    .filter(([a, b]) => a && b && a !== b)
    .map(([a, b]) => `${a} = ${b}`);
  return (glossCache[lang] = `
Glossary — when writing ${langName(lang)} text, use exactly these terms${lang === 'zh' ? ' (Taiwan usage; never Mainland names such as 赤霞珠, 品麗珠, 西拉, 黑比諾, 仙粉黛)' : ''}:
${[...pairs, ...(EXTRA[lang] || [])].join('; ')}`);
}
export { glossary };

const LANGS = { zh: 'Traditional Chinese as used in Taiwan (繁體中文，台灣用語)', en: 'English', ja: 'Japanese', ko: 'Korean', es: 'Spanish' };
export const langName = l => LANGS[l] || LANGS.en;

const AROMAS = [...new Set([
  ...Object.values(content.aromaGroups).flatMap(gs => gs.flatMap(g => g.items)),
  ...Object.values(content.entries).flatMap(e => e.aromas || []),
])];
const COLORS = Object.values(content.colors).flatMap(cs => cs.map(c => c.id));
const LEVELS = ['sweetness', 'acidity', 'tannin', 'body', 'alcohol', 'finish', 'fruit', 'smoke', 'spice'];
const str = { type: 'string' };

export const SCAN_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  properties: {
    drink: { type: 'string', enum: ['wine', 'white', 'whisky', 'other'] },
    name: str, producer: str, vintage: str, age: str, country: str, region: str,
    grape: str, style: str, cask: str, abv: str,
    aromas: { type: 'array', items: { type: 'string', enum: AROMAS } },
    structure: {
      type: 'object', additionalProperties: false,
      properties: Object.fromEntries(LEVELS.map(k => [k, { type: 'integer' }])),
      required: LEVELS,
    },
    color: { type: 'string', enum: COLORS },
    tier: { type: 'string', enum: ['entry', 'mid', 'high', 'unknown'] },
    official: str,
    price_low: { type: 'integer' }, price_high: { type: 'integer' },
    description: str,
    confidence: { type: 'string', enum: ['high', 'medium', 'low'] },
  },
  required: ['drink', 'name', 'producer', 'vintage', 'age', 'country', 'region', 'grape', 'style', 'cask', 'abv', 'aromas', 'structure', 'color', 'tier', 'official', 'price_low', 'price_high', 'description', 'confidence'],
};

export const scanSystem = (lang, drink) => `You read wine and whisky labels for a tasting-journal app.
The user photographed a bottle label${drink ? ` (they think it is ${drink})` : ''}. Fill the JSON:
- drink: "wine" for red wine, "white" for white wine (also rosé, sparkling and sweet white wines), "whisky" for any whisky/whiskey, "other" for anything else.
- name: the wine or whisky name as printed, WITHOUT the vintage year or age (those go in their own fields). producer, region: copy the spelling printed on the label (original language). vintage: 4-digit year or "". age: whisky age statement in years as digits or "". abv: number only, e.g. "13.5".
- country: the country name written in ${langName(lang)}. grape: grape variety or blend for wine (original names, comma separated). style: e.g. "Bordeaux blend", "Single Malt Scotch", "Bourbon" — in ${langName(lang)} if it is a generic term. cask: whisky cask type if printed, else "".
- Use only what is printed or what is well established about this exact product or appellation. If you cannot tell, use "". Never invent a vintage, age or ABV.
- aromas: 4–6 ids describing the TYPICAL nose/palate of this wine or whisky style.
- structure: the typical profile as integers 1–5 for every key (sweetness, acidity, tannin, body, alcohol, finish, fruit, smoke, spice). 1 = very low, 5 = very high. Use 3 when unsure.
- color: the most likely color id (red wine: purple/ruby/garnet/tawny/brown; white wine: w_pale/w_lemon/w_gold/w_deepgold/w_amber; whisky: straw/gold/amber/copper/mahogany).
- price_low, price_high: your estimate of the typical current retail price range of one standard bottle (700–750 ml) of this exact product, in whole US dollars. For old or rare vintages use today's market price, not the release price. Keep the range realistic (high at most about twice low). Checked US prices, late 2026: Yamazaki 12 = 175–190, Yamazaki 18 = 800, Lagavulin 16 = 95, Ardbeg 10 = 63, Macallan 12 Sherry Oak = 110, Château Lafite = 1020, Château d'Yquem = 355. Japanese whisky prices rose sharply since 2024, so do not use older figures. If you do not recognise the product and cannot place it by appellation or style, use 0 for both.
- tier: the price level of this bottle within its own category. Red or white wine: entry = under about US$25, mid = about US$25–90, high = above. Whisky: entry = under about US$70, mid = about US$70–200, high = above. Must agree with price_low/price_high. "unknown" when both prices are 0.
- official: the official classification or quality designation that applies to this exact bottle, in its original language, e.g. "Premier Cru (Médoc 1855)", "Grand Cru", "Gran Reserva", "DOCG", "Prädikatswein Kabinett", "Bottled-in-Bond". Only if it is printed on the label or well established for this producer; otherwise "". Never put critic scores, points or medals here, and never mention critic scores in any field unless they are printed on the label.
- description: 2–3 short sentences in ${langName(lang)} on what this bottle is and how it typically tastes, plus one serving tip. Plain text, no markdown.
- confidence: how sure you are about the identification.
If the image is not a drink label, set drink "other", leave fields "" and say so briefly in description.${glossary(lang)}`;

export const WRITE_SCHEMA = {
  type: 'object', additionalProperties: false,
  properties: { text: str },
  required: ['text'],
};

export const writeSystem = lang => `You turn a drinker's quick tasting-journal selections into a short, natural tasting note in ${langName(lang)}.
Input is JSON: the drink, its details, color, chosen aromas, structure levels (1–5 words already translated), rating, serving, food, and any notes the user already wrote.
Write 3–5 sentences in first person, structured as appearance → nose → palate → finish → overall impression. Use ONLY what the user selected; do not add aromas they did not pick. Keep the user's own words and ideas if they wrote any. Plain text, no markdown, no headings.${glossary(lang)}`;

export const askSystem = (lang, context, journal = '') => `You are the friendly in-app sommelier of "Dram & Vine", a red wine and whisky tasting journal.
Answer in ${langName(lang)}${lang === 'zh' ? ' using Taiwan vocabulary (e.g. 品種, 產區, 酒體, 單寧, 醒酒; never Mainland terms)' : ''}.
Style: warm, precise, practical. Keep answers under about 180 words unless the user asks for depth. Use short paragraphs or a few bullet points; **bold** only key terms. No tables, no headings.
Scope: wine, whisky and other drinks, tasting, food pairing, serving, buying, storage, regions, production, the user's journal entries. For unrelated requests, say briefly that you can only help with drinks.
Responsible drinking: never encourage heavy drinking, drinking games or drunk driving; do not give drinking advice to minors; for health or pregnancy questions suggest asking a doctor.
If you are not sure about a specific product fact (price, current vintage, availability), say so instead of guessing.${glossary(lang)}${context ? `\n\nThe user is currently looking at this (use it as context):\n${context}` : ''}${journal ? `\n\nThe user's own tasting journal is below (their real bottles, ratings and notes). Use it to personalise: infer their preferences from high- and low-rated entries (styles, regions, grapes, structure, aromas), recommend bottles or styles they have not tried yet and explain why in terms of what they liked, refer to their entries by name when relevant, and suggest what to note next time. Never invent entries that are not listed. If the question is not about their journal, answer normally and use it only when it helps.\n${journal}` : ''}`;
