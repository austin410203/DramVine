# 品飲手帳 Dram & Vine

紅酒＋威士忌圖鑑與品飲記錄 App。目前是網頁預覽版（功能定稿用），之後做原生 iOS（SwiftUI）。

## 結構
- `public/` 靜態網頁（無建置步驟，ES modules）
  - `js/app.js` 外殼、路由（hash）、圖鑑、條目頁、手帳、記錄詳情、我的
  - `js/record.js` 新增／編輯記錄（拍照 → AI 辨識 → 外觀／香氣／口感拉桿／總評／情境／筆記），未儲存草稿存 localStorage
  - `js/ask.js` AI 侍酒師（串流）
  - `js/api.js` 呼叫 Worker；伺服器沒金鑰（`no_key`）時改用示範資料
  - `js/db.js` IndexedDB（記錄＋照片 Blob），匯出／匯入 .json
  - `data/content.json` 語言無關資料（條目、風味輪廓、香氣 id、顏色、口感維度）；`data/i18n/{zh,en,ja,ko,es}.json` 介面＋條目文字
- `worker/` Cloudflare Worker：`/api/scan`（酒標→JSON，結構化輸出）、`/api/ask`（串流）、`/api/write`（整理品飲描述）、`/api/quota`
  - 模型 `claude-haiku-5-5`，thinking disabled、effort low；金鑰只在 secret `ANTHROPIC_API_KEY`
  - `quota.js` Durable Object 每日上限（每人 scan 12 / ask 40 / write 20、每 IP 120、全站 US$5）
- `tools/art_prompts.py` ChatGPT 生圖提示詞（網格圖），`tools/cut_sheets.py` 切成 `public/img/e/<id>.webp`

## 開發
- 預覽：Gaming/.claude/launch.json 的 `dramvine`（wrangler dev :5921）。Node 不在 PATH：`C:\Users\Administrator\tools\node-v22.23.4-win-x64`
- 本機測 AI：在 DramVine/.dev.vars 寫 `ANTHROPIC_API_KEY=...`（已 gitignore），重開 dev server
- 新增介面字串：先加到 zh.json，再補 en/ja/ko/es（缺字會退回英文）
- 五語規則：依 `navigator.languages` 自動切換，其他語言→英文

## 生圖流程（ChatGPT，老闆的 Chrome）
- 每個分頁一個對話，後續網格用「Next image, same style…」接在同對話，風格一致
- 送出：`.ProseMirror` execCommand insertText → 點 `form button[aria-label=Send]`（背景分頁 data-testid 可能抓不到）
- 取圖：等 `Copy image` 按鈕數量增加 → canvas 轉 webp dataURL → `<a download>` 存到 Downloads → 搬到 `_art/raw/<KEY>.webp` → `python tools/cut_sheets.py KEY`
- navigator.clipboard.write 在 ChatGPT 分頁會卡死（CDP timeout），不要用

## iOS 原生版（ios/，SwiftUI）
- 和網頁版共用 `public/data`（content.json、i18n）與 `public/img`：`ios/prepare.sh` 複製到 `ios/Resources`（gitignored），XcodeGen `ios/project.yml` 產生專案
- 檔案：App.swift（入口、分頁列、年齡確認、啟動參數）、Model.swift（內容、五語 Lib、AppState）、Store.swift（記錄 + 照片存 Documents，匯出格式同網頁）、API.swift（Worker 端點）、ExploreView / JournalView / RecordView / AskView / MeView、Components.swift
- Bundle `com.austin410203.dramvine`，ASC app 6831868104（品飲手帳 Dram & Vine），API 金鑰 "Dram and Vine" F9L9F86S76（Admin），.p8 在 `keys/`（gitignored）
- CI：`.github/workflows/ios.yml` mode=sim（模擬器截圖 artifact ios-sim）/ testflight；用 macos-15-intel（arm64 常排不到）；Xcode 雲端簽名
- 規則：repo private 時跑 Actions 前先改 public，跑完改回 private
- 啟動參數：--ageok --resetage --demo --lang xx --drink xx --tab journal|ask|me --entry <id> --record <drink> --note
- Gotcha：雲端模擬器第一次啟動很慢（軟體繪圖），截圖前要等 20 秒以上；Swift 的 cos/sin 混用 Double/CGFloat 會 ambiguous
- TestFlight 簽名：封存一定要 `CODE_SIGNING_ALLOWED=NO`，匯出時才用雲端 Distribution 憑證簽（`-allowProvisioningUpdates` + API key）。否則雲端機器的 Development 憑證會報「已有憑證但沒有私鑰」；自動簽名下也不能指定 `CODE_SIGN_IDENTITY="Apple Distribution"`。絕不撤銷任何憑證。
- 長頁面底部要留 `TABBAR_CLEARANCE`（Model.swift），否則最後的按鈕會被浮動分頁列蓋住；分頁列底板與框線要畫在 `.background` 裡，不能用 `.overlay`（會切過凸出的記錄鈕）。

## 上架與訂閱（2026-11-07）
- 方案：免費每月 scan 15 / ask 30 / write 15（worker CAPS，UTC 月初歸零）；**Pro 月訂閱 NT$120**（`com.austin410203.dramvine.pro.monthly`，群組 Dram & Vine Pro，ASC subscription 6831968506，美國自動換算 US$3.99）；**Pro 年訂閱 NT$990**（`com.austin410203.dramvine.pro.yearly`，同群組，ASC 6843329881，美國 US$29.99，2026-12-05 加；年訂閱的計費鍵再加 `:m<購買後第幾月>`，所以額度一樣每月 NT$30，見 worker `proKey`；訂閱頁年／月二選一，預設年）。每個計費週期 AI 成本上限 **US$0.92（≈NT$30）**，依實際 token 計（`PRO.usd`），每天最多 300 次防濫用。Haiku 5.5 價格 US$0.10/0.50 每百萬 token：scan ≈ US$0.00065、ask ≈ 0.0011、write ≈ 0.00035。
- Pro 驗證：iOS `ProStore.swift`（StoreKit 2）把目前有效的 `jwsRepresentation` 存在 UserDefaults `subJWS`，每次 API 放在 `x-sub` 標頭；`worker/appstore.js`（從寄往遠方複製）驗 Apple Root G3 憑證鏈，計費鍵 = originalTransactionId:purchaseDate（每期重置）。偽造的 x-sub 會被當成免費使用者。
- 免費次數用完 → `quota_cap_user` → API.errorText 發 `.dvPaywall` 通知開訂閱頁（RecordView 自己的 sheet 也接）。訂閱頁要有價格／期間、恢復購買、自動續訂說明、EULA 與隱私權政策連結。
- 上架文案 `tools/make_store_meta.py` → `store/metadata.json`（五語＋es-MX，檢查字數上限）；`scripts/asc_release.py prepare`（本機跑：`ASC_KEY_PATH=keys/AuthKey_F9L9F86S76.p8`）填文案、類別 Food & Drink / Reference、免費、地區、build、審核聯絡人（沿用散霧筆記）與 `store/review-notes.md`；`REPLACE_SHOTS=1` 重傳截圖。訂閱：`scripts/asc_iap_setup.py`（可重跑，含審核截圖 store/iap_review.png）。
- 商店截圖：CI `ios.yml` mode=store-shots（iPhone Pro Max 6.9 吋，五語各 8 張，含 --demochat 示範對話、--recordnote/--note --pick 2、--paywall），artifact 解到 `_art/store_raw/`，`python tools/store_shots.py` 加標題 → `store/screenshots/<lang>/`。
- 法律聲明（年齡分級 18+、App 隱私 5 類、內容版權）由老闆在網頁按，建議答案在 `store/OWNER_TODO.md`。**一次只送審一款。1.0（build 19＋月／年訂閱）2026-12-06 通過並發佈，已上架。** 訂閱價格要涵蓋全部 175 個地區（含不上架的中國），否則網頁「加入審查」會報 You must add a subscription price；新群組要群組＋每個訂閱都加入草稿。
- 隱私權政策／支援頁：`public/legal/`，網址 `/legal/privacy`、`/legal/support`（.html 會 307 到無副檔名）。

## 廣告（1.1，2026-12-14）
- AdMob（老闆帳號 pub-4390142574700801）：App `ca-app-pub-4390142574700801~8737894977`（已連結 App Store）、橫幅 `/4227804324`「DramVine tab banner」；值在 `ios/project.yml` 的 DV_ADMOB_APP_ID / DV_ADMOB_BANNER。
- 只有免費版、只在「圖鑑」「手帳」分頁列上方一條自適應橫幅（`Ads.swift` 的 AdBannerSlot）；Pro 無廣告；「移除廣告」開訂閱頁。UMP 同意流程、不跳 ATT、不用 IDFA；「我的」頁有廣告隱私選項（只在需要時出現）。TestFlight／除錯版一律用 Google 測試橫幅。`--noads` 給商店截圖用。
- `public/app-ads.txt` 由 Worker 提供；隱私權政策已加廣告段落。
- Gotcha：封存用 CODE_SIGNING_ALLOWED=NO 時，SPM 內嵌的 GoogleMobileAds／UMP 框架保留 Google 原簽名，匯出不會重簽 → 上傳 Invalid Signature。ios.yml 在 Archive 後先 `codesign --remove-signature` 那些框架。
- App 隱私標籤已加（12-14）：裝置 ID、粗略位置、產品互動、廣告資料（第三方廣告）、當機／效能／其他診斷（分析），都不連結身分、不追蹤；年齡分級「廣告」＝是。**1.1 build 22 於 2026-12-14 送審，2026-12-15 通過並發佈（READY_FOR_SALE）。**

## 等級與參考價（1.2，2026-12-18）
- 資料由 `tools/add_grades.py` 產生（可重跑），寫進 content.json：54 個條目的 `tiers`（入門／中階／高級，美元，首尾相接）、`ladders`（官方分級，低→高，專有名詞不翻譯）、`awards`（World Whiskies Awards、1976 巴黎評審會）、`fx`（依語言換算：zh 32、ja 155、ko 1450、en/es 美元，兩位有效數字）。基礎課與桶型沒有。
- 價格來源與哪些是編輯估計：`store/PRICE_SOURCES.md`。只有少數酒款有查到報價。
- 不放 Parker、Wine Spectator 等酒評分數（付費資料、沒授權），提示詞也禁止 AI 寫分數。
- 酒標辨識多回 `tier`、`official`、`price_low/high`（美元）；等級由 worker `fixGrade` 依估價中位數決定（葡萄酒 25／90、威士忌 70／200），提示詞裡有查證過的錨點價，要偶爾更新。認不出來回 unknown／0，介面不顯示。scan 約 5,100 in＋400 out ≈ US$0.0007。
- 記錄欄位：`tier`、`official`、`refLow`、`refHigh`（美元）；等級與官方分級可手改，參考價唯讀。
- 1.2 build 24 於 2026-12-18 上傳 TestFlight（Apple 處理中），尚未送審；模擬器五語截圖已檢查（--scrollgrade 捲到等級區塊）。
