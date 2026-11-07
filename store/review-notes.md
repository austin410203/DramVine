Dram & Vine is a tasting journal for red wine, white wine and whisky, with an AI sommelier. Users log a glass with a photo, colour, aroma chips and structure sliders based on the WSET tasting approach, read an illustrated guide (73 entries on grapes, regions, whisky styles and casks), and ask an AI sommelier questions. The sommelier can optionally read a text summary of the user's own journal to recommend the next bottle.

NO LOGIN NEEDED
There are no accounts. All AI features work right away for the reviewer.

AGE
The app is about alcoholic drinks. On first launch it asks the user to confirm they are of legal drinking age (18+); "Not yet" shows a "come back when you're older" screen and the app cannot be used. A "Drink responsibly · Never drink and drive" line appears in the app. The app does not sell or deliver alcohol and has no links to buy it.

HOW TO TEST QUICKLY
1. Launch → "Yes, I'm 18 or older".
2. Guide tab: pick Red / White / Whisky at the top, open any entry (e.g. Cabernet Sauvignon). The "Ask the sommelier about this" button opens a chat about that entry.
3. Record (centre button): tap "Scan label with AI" and take or choose a photo of any wine or whisky label (a photo of a bottle on a screen also works). Fields such as name, producer, vintage, region and grape fill in within a few seconds and can be edited. Adjust sliders and aroma chips, then "Have AI write my tasting note" turns the choices into a tasting note. Save.
4. Journal tab: the saved note with its flavour radar. "Ask the sommelier about this" opens a chat about it.
5. Sommelier tab: with "Use my journal" on, tap "Recommend my next bottle based on my journal".

AI DETAILS
The AI features use Anthropic's Claude model through our own server (a Cloudflare Worker); the API key is kept on the server, never in the app. Only the label photo (resized) or the typed question is sent, plus, if the user turns on "Use my journal", a text summary of their notes (no photos). Our server does not store photos, notes or conversations. To control cost there is a daily limit per person (12 label scans, 40 questions, 20 written notes), shown on the Me tab; it resets every day. The sommelier is instructed never to encourage heavy drinking or drunk driving, not to give drinking advice to minors, and to refer health or pregnancy questions to a doctor.

BUILT FOR THIS APP
Native SwiftUI app written for this product. The watercolour illustrations and icons were made for this app. There are no ads, no in-app purchases and no tracking in this version.

LANGUAGES
Traditional Chinese, English, Japanese, Korean and Spanish, chosen from the device language (others fall back to English).

Privacy policy: https://dramvine.austin410203.workers.dev/legal/privacy.html
Support: https://dramvine.austin410203.workers.dev/legal/support.html
Contact: hello@emptyoffice.app
