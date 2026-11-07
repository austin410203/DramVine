#!/bin/bash
# 把網頁版的內容資料與插圖複製進 iOS App（兩邊共用同一份 content.json / i18n / 圖片）
set -e
cd "$(dirname "$0")"
rm -rf Resources/data Resources/img && mkdir -p Resources/data/i18n Resources/img
cp ../public/data/content.json Resources/data/
cp ../public/data/i18n/*.json Resources/data/i18n/
cp -r ../public/img/e ../public/img/i Resources/img/
cp ../public/img/hero-*.webp ../public/img/empty.webp ../public/img/sommelier.webp Resources/img/
du -sh Resources
