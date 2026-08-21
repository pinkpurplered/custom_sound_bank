#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEVICE="${REVIEW_VIDEO_DEVICE:-iPhone 17 Pro Max}"
ATTACHMENT_DIR="$ROOT/fastlane/review_attachment"
RAW_VIDEO="$ATTACHMENT_DIR/review-demo.mov"
FINAL_VIDEO="$ATTACHMENT_DIR/review-demo.mp4"

mkdir -p "$ATTACHMENT_DIR"
rm -f "$RAW_VIDEO" "$FINAL_VIDEO"

cd "$ROOT"
/opt/homebrew/bin/xcodegen generate >/dev/null

xcrun simctl boot "$DEVICE" 2>/dev/null || true
xcrun simctl bootstatus "$DEVICE" -b

echo "==> Recording review demo on $DEVICE"
xcrun simctl io "$DEVICE" recordVideo --codec=h264 "$RAW_VIDEO" &
REC_PID=$!
trap 'kill -INT "$REC_PID" 2>/dev/null || true; wait "$REC_PID" 2>/dev/null || true' EXIT

sleep 2

xcodebuild test \
  -project CustomSoundBank.xcodeproj \
  -scheme CustomSoundBank \
  -destination "platform=iOS Simulator,name=$DEVICE" \
  -only-testing:CustomSoundBankUITests/AppStoreReviewVideoTests/testAppReviewDemoFlow \
  -quiet

sleep 1
kill -INT "$REC_PID"
wait "$REC_PID" || true
trap - EXIT

if [[ ! -f "$RAW_VIDEO" ]]; then
  echo "Recording failed: $RAW_VIDEO not found" >&2
  exit 1
fi

if command -v ffmpeg >/dev/null 2>&1; then
  ffmpeg -y -i "$RAW_VIDEO" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$FINAL_VIDEO" -loglevel error
  rm -f "$RAW_VIDEO"
else
  mv "$RAW_VIDEO" "$FINAL_VIDEO"
fi

echo "==> Saved $FINAL_VIDEO ($(du -h "$FINAL_VIDEO" | cut -f1))"
