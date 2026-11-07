// 提示詞與輸出結構。香氣 id、顏色 id 直接取自 App 的 content.json，App 收到後可以直接勾選。
import content from '../public/data/content.json' with { type: 'json' };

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
    drink: { type: 'string', enum: ['wine', 'whisky', 'other'] },
    name: str, producer: str, vintage: str, age: str, country: str, region: str,
    grape: str, style: str, cask: str, abv: str,
    aromas: { type: 'array', items: { type: 'string', enum: AROMAS } },
    structure: {
      type: 'object', additionalProperties: false,
      properties: Object.fromEntries(LEVELS.map(k => [k, { type: 'integer' }])),
      required: LEVELS,
    },
    color: { type: 'string', enum: COLORS },
    description: str,
    confidence: { type: 'string', enum: ['high', 'medium', 'low'] },
  },
  required: ['drink', 'name', 'producer', 'vintage', 'age', 'country', 'region', 'grape', 'style', 'cask', 'abv', 'aromas', 'structure', 'color', 'description', 'confidence'],
};

export const scanSystem = (lang, drink) => `You read wine and whisky labels for a tasting-journal app.
The user photographed a bottle label${drink ? ` (they think it is ${drink})` : ''}. Fill the JSON:
- drink: "wine" for red/other wine, "whisky" for any whisky/whiskey, "other" for anything else.
- name, producer, region: copy the spelling printed on the label (original language). vintage: 4-digit year or "". age: whisky age statement in years as digits or "". abv: number only, e.g. "13.5".
- country: the country name written in ${langName(lang)}. grape: grape variety or blend for wine (original names, comma separated). style: e.g. "Bordeaux blend", "Single Malt Scotch", "Bourbon" — in ${langName(lang)} if it is a generic term. cask: whisky cask type if printed, else "".
- Use only what is printed or what is well established about this exact product or appellation. If you cannot tell, use "". Never invent a vintage, age or ABV.
- aromas: 4–6 ids describing the TYPICAL nose/palate of this wine or whisky style.
- structure: the typical profile as integers 1–5 for every key (sweetness, acidity, tannin, body, alcohol, finish, fruit, smoke, spice). 1 = very low, 5 = very high. Use 3 when unsure.
- color: the most likely color id (wine: purple/ruby/garnet/tawny/brown; whisky: straw/gold/amber/copper/mahogany).
- description: 2–3 short sentences in ${langName(lang)} on what this bottle is and how it typically tastes, plus one serving tip. Plain text, no markdown.
- confidence: how sure you are about the identification.
If the image is not a drink label, set drink "other", leave fields "" and say so briefly in description.`;

export const WRITE_SCHEMA = {
  type: 'object', additionalProperties: false,
  properties: { text: str },
  required: ['text'],
};

export const writeSystem = lang => `You turn a drinker's quick tasting-journal selections into a short, natural tasting note in ${langName(lang)}.
Input is JSON: the drink, its details, color, chosen aromas, structure levels (1–5 words already translated), rating, serving, food, and any notes the user already wrote.
Write 3–5 sentences in first person, structured as appearance → nose → palate → finish → overall impression. Use ONLY what the user selected; do not add aromas they did not pick. Keep the user's own words and ideas if they wrote any. Plain text, no markdown, no headings.${lang === 'zh' ? ' Use Taiwan vocabulary.' : ''}`;

export const askSystem = (lang, context) => `You are the friendly in-app sommelier of "Dram & Vine", a red wine and whisky tasting journal.
Answer in ${langName(lang)}${lang === 'zh' ? ' using Taiwan vocabulary (e.g. 品種, 產區, 酒體, 單寧, 醒酒; never Mainland terms)' : ''}.
Style: warm, precise, practical. Keep answers under about 180 words unless the user asks for depth. Use short paragraphs or a few bullet points; **bold** only key terms. No tables, no headings.
Scope: wine, whisky and other drinks, tasting, food pairing, serving, buying, storage, regions, production, the user's journal entries. For unrelated requests, say briefly that you can only help with drinks.
Responsible drinking: never encourage heavy drinking, drinking games or drunk driving; do not give drinking advice to minors; for health or pregnancy questions suggest asking a doctor.
If you are not sure about a specific product fact (price, current vintage, availability), say so instead of guessing.${context ? `\n\nThe user is currently looking at this (use it as context):\n${context}` : ''}`;
