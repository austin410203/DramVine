# 生圖提示詞（ChatGPT）。每張是一個網格圖，之後用 cut_sheets.py 切成條目圖。
STYLE = ("Hand-painted watercolor and gouache illustration in the style of a vintage wine-atlas book plate: fine sepia ink linework, "
         "soft layered washes, warm cream paper tone, muted rich palette of burgundy, plum, ochre, olive green and antique gold, gentle light. "
         "Elegant, detailed, calm, premium. Absolutely no text, no letters, no numbers, no labels, no logos, no brand names, no watermark, no frame.")

def grid(cols, rows, items, wide=False):
    n = cols * rows
    shape = "landscape 3:2" if wide else "square"
    cells = "; ".join(f"cell {i+1} ({'row %d, column %d' % (i // cols + 1, i % cols + 1)}): {d}" for i, d in enumerate(items))
    return (f"Please draw ONE landscape image (3:2, 1536x1024) that is a precise {cols}x{rows} grid of {n} separate {shape} vignettes "
            f"of exactly equal size, tiled edge to edge with no gutters, no borders and no outer margin — each vignette fully fills its cell "
            f"with its own painted background, subject centered with breathing room. {STYLE} Contents, left to right, top to bottom: {cells}.")

SHEETS = {
  "G1": (3, 2, False, ["cabernet-sauvignon", "merlot", "pinot-noir", "syrah", "grenache", "tempranillo"], [
    "a botanical study of a Cabernet Sauvignon grape cluster: small, thick-skinned blue-black berries, deeply lobed leaf, a few blackcurrants and a cedar twig",
    "a Merlot grape cluster: loose, plump dark-blue berries, rounded leaf, with ripe plums beside it",
    "a delicate Pinot Noir cluster: small tight pine-cone shaped bunch of thin-skinned purple berries, with red cherries and a wild mushroom",
    "a Syrah cluster: elongated bunch of dark berries, with blackberries, a sprig of violets and black peppercorns",
    "a Grenache cluster: large sun-ripened red-purple berries, with strawberries and a sprig of wild thyme",
    "a Tempranillo cluster: compact thick-skinned berries, with a strip of aged leather and a dried fig",
  ]),
  "G2": (3, 2, False, ["sangiovese", "nebbiolo", "malbec", "zinfandel", "cabernet-franc", "gamay"], [
    "a Sangiovese cluster: purple-red berries, with sour cherries and dried herbs",
    "a Nebbiolo cluster: pale garnet-tinged berries with a dusty bloom, with a single rose and a black truffle",
    "a Malbec cluster: inky deep-purple berries, with violets and a piece of dark chocolate",
    "a Zinfandel cluster with unevenly ripened berries, some shrivelled like raisins, with a jar of blackberry jam",
    "a Cabernet Franc cluster: medium berries, with raspberries and a sprig of green pepper leaves",
    "a Gamay cluster: juicy violet berries, with raspberries and a small sprig of violets, light and cheerful",
  ]),
  "R1": (2, 2, True, ["bordeaux", "burgundy", "rhone", "rioja"], [
    "Bordeaux: an elegant stone château among rows of vines beside a wide river estuary",
    "Burgundy: gentle limestone slopes of small walled vineyards (clos) with a village church spire",
    "Rhône Valley: steep terraced vineyards above a winding river, sunlit stone walls",
    "Rioja: a hilltop Spanish village above vineyards with the Sierra de Cantabria mountains behind, oak barrels in front",
  ]),
  "R2": (2, 2, True, ["tuscany", "piedmont", "napa", "barossa"], [
    "Tuscany: rolling hills, cypress-lined road, a farmhouse and vineyards in golden light",
    "Piedmont: autumn vineyards on rounded hills wrapped in morning fog, snowy Alps far away",
    "Napa Valley: a wide sunny valley of neat vineyards with oak trees and low golden hills",
    "Barossa Valley: gnarled century-old bush vines in red soil under a big blue sky, eucalyptus trees",
  ]),
  "R3": (2, 2, True, ["mendoza", "chile", "hero-wine", "empty"], [
    "Mendoza: high-altitude vineyards with the snowy Andes mountains rising behind",
    "Chile Central Valley: vineyards between the Andes and coastal hills, a poplar-lined lane",
    "a still life on a wooden table: an elegant decanter of red wine, two glasses, grape clusters, a corkscrew and an open tasting notebook",
    "an open leather tasting notebook with a fountain pen, a glass of red wine and a dram of whisky beside it, a single grape leaf",
  ]),
  "T1": (2, 2, True, ["single-malt-scotch", "blended-scotch", "bourbon", "rye"], [
    "single malt: gleaming copper pot stills in a stone distillery, a sheaf of barley in front",
    "blended whisky: a master blender's bench with several small sample glasses of different amber shades and a measuring cylinder",
    "bourbon: a tall wooden Kentucky rickhouse warehouse full of barrels, ears of corn in the foreground",
    "rye whiskey: golden rye grain stalks and a tumbler of whiskey with an orange twist",
  ]),
  "T2": (2, 2, True, ["irish", "japanese", "taiwanese", "canadian"], [
    "Irish whiskey: green rolling Irish hills with stone walls and a small whitewashed distillery",
    "Japanese whisky: a highball glass and a tasting glass on a wooden counter, a snow-capped volcano silhouette and maple leaves through a window",
    "subtropical whisky: lush green misty mountains of an island, a glass of amber whisky beside ripe mango and pineapple",
    "Canadian whisky: snowy pine forest and a lake, red maple leaves and a glass of whisky on a log",
  ]),
  "W1": (2, 2, True, ["speyside", "highlands", "islay", "lowlands"], [
    "Speyside: a clear river winding through a wooded glen with a distillery's pagoda-roofed kiln",
    "Scottish Highlands: purple heather moorland and rugged mountains under dramatic sky",
    "Islay: a rugged rocky coastline with a whitewashed distillery by the sea, peat banks and seaweed",
    "Scottish Lowlands: soft green rolling farmland with barley fields and a gentle river",
  ]),
  "W2": (2, 2, True, ["campbeltown", "islands", "hero-whisky", "sommelier"], [
    "Campbeltown: a small Scottish harbour town with fishing boats and stone houses",
    "Scottish islands: dramatic sea cliffs of the Isle of Skye with mist and sheep",
    "a still life on a dark wooden table: a tulip-shaped whisky nosing glass of amber whisky, a crystal decanter, an oak barrel stave and barley",
    "an emblem-like still life: a corkscrew, a silver tastevin cup, a wine glass and a whisky glass crossed, on deep burgundy background",
  ]),
  "C1": (2, 2, True, ["ex-bourbon", "sherry-cask", "port-cask", "wine-cask"], [
    "a pale American white oak barrel with vanilla pods and honeycomb",
    "a large dark European oak sherry butt with raisins, figs and walnuts",
    "an oak cask stained ruby red, with plums and a small glass of port",
    "a red-wine barrel with wine-stained staves, blackberries and cherries",
  ]),
  "C2": (2, 2, True, ["mizunara", "new-charred-oak", "how-whisky-is-made", "peat"], [
    "a Japanese mizunara oak cask with oak leaves and a wisp of sandalwood incense",
    "the inside of a new oak barrel being charred with flames, cracked alligator-skin char",
    "whisky making sequence in one scene: barley, a mash tun, copper pot stills and oak casks",
    "bricks of peat drying in a Scottish bog and a peat fire with blue smoke",
  ]),
  "B1": (2, 2, True, ["how-to-taste", "read-label", "serving", "food-pairing"], [
    "a hand swirling red wine in a tulip glass held by the stem, wine legs visible",
    "a wine bottle with a completely blank decorative cream label (no writing) next to a magnifying glass",
    "a crystal decanter pouring red wine into a glass, a wine thermometer beside it",
    "a grilled steak with rosemary on a board next to a glass of red wine",
  ]),
  "B2": (2, 2, True, ["aging", "how-to-nose", "label-terms", "ways-to-drink"], [
    "a candle-lit stone wine cellar with bottles lying in racks",
    "a tulip whisky nosing glass with a small glass pipette adding a drop of water",
    "a whisky bottle with a blank cream label (no writing), a magnifying glass and a small sample vial",
    "four whisky glasses in a row: neat, with water, on a large ice ball, and a tall highball with bubbles",
  ]),
}

ICON = ("Please draw ONE square app icon (1024x1024) for a premium wine & whisky tasting journal app. "
        "Design: a single elegant wine glass whose bowl holds deep burgundy wine, and inside the glass the reflection of a tiny golden barley ear, "
        "centered on a rich deep-burgundy background with a subtle radial glow, thin antique-gold line accents. Flat but refined, minimal, iOS app icon style, "
        "full-bleed square (no rounded corners, no border, no shadow outside), no text, no letters.")

if __name__ == "__main__":
    import json, sys
    out = {k: grid(c, r, d, w) for k, (c, r, w, ids, d) in SHEETS.items()}
    out["ICON"] = ICON
    json.dump(out, open(sys.argv[1], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(len(out))

# ---- 說明用手繪小圖示（4x4 網格 × 3 張）----
ICON_SHEETS = {
  "I1": ["eye", "swirl", "nose", "sip", "hourglass", "wine_label", "magnifier", "calendar",
         "grapes", "hydrometer", "thermometer", "tulip_glass", "decanter", "cork_bottle", "steak", "fork_knife"],
  "I2": ["balance", "lemon", "chili", "cake", "map_pin", "cellar", "quill", "compass",
         "sun", "vine_leaf", "wine_barrel", "chateau", "clock", "laurel", "lightbulb", "camera"],
  "I3": ["barley", "mash_tun", "yeast", "pot_still", "oak_cask", "glencairn", "dropper", "ice_ball",
         "highball", "peat", "smoke", "lighthouse", "whisky_bottle", "single_cask", "filter", "map_scroll"],
}
ICON_DESC = {
  "eye": "an open eye looking at a glass of red wine held against light", "swirl": "a wine glass with red wine swirling inside, motion lines",
  "nose": "a nose sniffing above a wine glass rim, aroma wisps", "sip": "lips taking a small sip from a wine glass",
  "hourglass": "a small brass hourglass", "wine_label": "a wine bottle with a blank ornate label (no writing)",
  "magnifier": "a brass magnifying glass", "calendar": "a small paper desk calendar with a grape leaf, blank (no numbers)",
  "grapes": "a single dark grape cluster with a leaf", "hydrometer": "a glass alcohol hydrometer floating in a tall cylinder",
  "thermometer": "a vintage glass thermometer", "tulip_glass": "an empty elegant tulip-shaped wine glass",
  "decanter": "a crystal decanter half filled with red wine", "cork_bottle": "a wine bottle lying on its side with a cork",
  "steak": "a grilled steak with rosemary", "fork_knife": "a crossed silver fork and knife",
  "balance": "a small brass balance scale", "lemon": "a lemon with a slice", "chili": "two red chili peppers",
  "cake": "a slice of chocolate cake", "map_pin": "a map pin over a tiny vineyard hill", "cellar": "a wooden wine rack with bottles",
  "quill": "a fountain pen on an open notebook (blank pages)", "compass": "an antique brass compass", "sun": "a warm watercolor sun",
  "vine_leaf": "a single grape vine leaf", "wine_barrel": "a small oak wine barrel on its side", "chateau": "a small stone château",
  "clock": "a brass pocket watch", "laurel": "a golden laurel wreath", "lightbulb": "a glowing vintage light bulb",
  "camera": "a vintage camera", "barley": "a sheaf of golden barley", "mash_tun": "a wooden mash tun with steam",
  "yeast": "a wooden fermentation washback with bubbles", "pot_still": "a copper pot still", "oak_cask": "an upright oak whisky cask",
  "glencairn": "a tulip-shaped whisky nosing glass with amber whisky", "dropper": "a glass pipette dripping a drop of water",
  "ice_ball": "a clear ice ball in a tumbler of whisky", "highball": "a tall highball glass with bubbles and ice",
  "peat": "stacked bricks of peat", "smoke": "a curl of blue peat smoke", "lighthouse": "a white lighthouse on a rocky islet",
  "whisky_bottle": "a whisky bottle with a blank cream label (no writing)", "single_cask": "a single oak cask with one amber drop above it",
  "filter": "a copper funnel filter with droplets", "map_scroll": "a rolled antique map",
}

def icon_prompt(key):
    ids = ICON_SHEETS[key]
    cells = "; ".join(f"row {i // 4 + 1} col {i % 4 + 1}: {ICON_DESC[x]}" for i, x in enumerate(ids))
    return ("Please draw ONE square image (1024x1024) that is a precise 4x4 grid of 16 small icons of exactly equal size, "
            "tiled edge to edge with no gutters, borders or grid lines. Every cell has the SAME plain warm cream paper background "
            "(#f3ebdd) and one single object centered with generous empty margin around it, so it reads clearly at 48px. "
            "Hand-painted watercolor and gouache with fine sepia ink outline, like a vintage wine-atlas book plate: muted burgundy, "
            "ochre, olive, copper and antique gold. No text, no letters, no numbers, no labels, no logos. Cells, left to right, top to bottom: "
            + cells + ".")

# ---- 白酒（2026-11-07 新增）----
SHEETS.update({
  "G3": (3, 2, False, ["chardonnay", "sauvignon-blanc", "riesling", "pinot-grigio", "chenin-blanc", "gewurztraminer"], [
    "a Chardonnay cluster: golden-green round berries, with a lemon, a slice of yellow apple and a curl of butter",
    "a Sauvignon Blanc cluster: small pale green berries, with a lime, gooseberries and a sprig of fresh-cut grass",
    "a Riesling cluster: small greenish-gold berries with a slate stone, white peach and lime",
    "a Pinot Grigio cluster: pinkish-grey coppery berries, with a pear and a lemon wedge",
    "a Chenin Blanc cluster: golden berries, with a quince, a honeycomb piece and a green apple",
    "a Gewurztraminer cluster: pink-skinned berries, with lychees, a rose and a piece of ginger",
  ]),
  "G4": (2, 2, True, ["viognier", "semillon", "albarino", "gruner-veltliner"], [
    "a Viognier cluster: golden berries with apricots and white honeysuckle flowers",
    "a Semillon cluster: golden berries with a jar of honey and a lemon, a sweet-wine glass",
    "an Albariño cluster: green-gold berries with a lime, a scallop shell and sea spray",
    "a Grüner Veltliner cluster: green berries with white pepper corns, green beans and a lime",
  ]),
  "R4": (2, 2, True, ["chablis", "loire", "mosel", "alsace"], [
    "Chablis: gentle hills of vineyards on pale limestone soil with fossil oyster shells, a small village",
    "Loire Valley: a Renaissance château beside a wide calm river, vineyards on the bank",
    "Mosel: very steep slate-terraced vineyards above a winding river with a small village",
    "Alsace: a colourful half-timbered village among vineyards at the foot of the Vosges mountains",
  ]),
  "R5": (2, 2, True, ["marlborough", "rias-baixas", "wachau", "sauternes"], [
    "Marlborough, New Zealand: neat vineyards on a wide valley floor with dry golden hills",
    "Rías Baixas, Galicia: green pergola-trained vineyards near an Atlantic estuary with granite posts",
    "Wachau: terraced stone-walled vineyards above the Danube river with an abbey on the hill",
    "Sauternes: a château among vineyards in misty autumn morning, golden botrytised grapes",
  ]),
  "B3": (2, 2, True, ["white-serving", "white-styles", "sweet-wines", "hero-white"], [
    "a bottle of white wine in an ice bucket with a glass of pale golden wine and a thermometer",
    "three glasses of white wine from pale lemon-green to deep gold, next to a lemon and a small oak barrel",
    "a small glass of golden sweet wine beside a cluster of shrivelled noble-rot grapes and frozen grapes with frost",
    "a still life on a sunny garden table: a chilled bottle of white wine, two glasses of pale gold wine, green grapes, lemons and white flowers",
  ]),
})
