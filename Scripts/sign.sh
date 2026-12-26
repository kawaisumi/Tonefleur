#!/bin/bash
# 替 build/Tonefleur.app 簽章。bundle.sh 會自動呼叫；自動發佈時則單獨執行，
# 這樣建置的過程碰不到簽章用的密鑰。
#
# 簽章：鑰匙圈裡若有名為「SoundDeck Dev」的程式碼簽章憑證就用它，否則用 ad-hoc。
# （憑證名稱沿用改名前的 SoundDeck：換憑證會讓已安裝的版本拒絕自動更新，也要重新允許錄音權限。）
# ad-hoc 簽章每次重新建置後，系統可能會要求重新授權「系統音訊錄製」。
# 也可以用環境變數 TONEFLEUR_SIGN_IDENTITY 指定憑證。
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Tonefleur.app"

IDENTITY="${TONEFLEUR_SIGN_IDENTITY:-}"
if [ -z "$IDENTITY" ]; then
    if security find-identity -v -p codesigning 2>/dev/null | grep -q '"SoundDeck Dev"'; then
        IDENTITY="SoundDeck Dev"
    else
        IDENTITY="-"
    fi
fi
# 由內而外簽章：Sparkle 內部的元件 → Sparkle.framework → App 本身。
SPARKLE="$APP/Contents/Frameworks/Sparkle.framework/Versions/B"
for ITEM in "$SPARKLE/XPCServices/Installer.xpc" "$SPARKLE/XPCServices/Downloader.xpc" \
            "$SPARKLE/Autoupdate" "$SPARKLE/Updater.app"; do
    if [ -e "$ITEM" ]; then
        codesign --force --sign "$IDENTITY" --preserve-metadata=entitlements "$ITEM"
    fi
done
codesign --force --sign "$IDENTITY" "$APP/Contents/Frameworks/Sparkle.framework"
codesign --force --sign "$IDENTITY" "$APP"

echo "已簽章 ${APP}（憑證：${IDENTITY}）"
