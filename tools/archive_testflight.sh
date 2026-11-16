#!/bin/bash
# Creates a signed Release archive locally. Does not upload or invite testers.
set -euo pipefail

if [[ $# -gt 1 || ${1:-} == --help ]]; then
    echo "Usage: bash tools/archive_testflight.sh [archive-path]"
    exit 0
fi

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
ARCHIVE_PATH="${1:-$PROJECT_ROOT/build/JotAndShop-$(date +%Y%m%d-%H%M%S).xcarchive}"

if [[ -e "$ARCHIVE_PATH" ]]; then
    echo "Archive already exists: $ARCHIVE_PATH. Choose a new path." >&2
    exit 1
fi

xcodebuild \
    -project "$PROJECT_ROOT/ShopList.xcodeproj" \
    -scheme ShopList \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -derivedDataPath "$PROJECT_ROOT/build/ArchiveDerivedData" \
    -archivePath "$ARCHIVE_PATH" \
    archive

echo "Archive created: $ARCHIVE_PATH"
echo "Open it in Xcode, then choose Distribute App > App Store Connect."
