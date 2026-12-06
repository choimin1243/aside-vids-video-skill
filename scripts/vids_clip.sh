#!/bin/bash
# 구글 Vids(무료, 모델 Omni)로 8초 클립 하나 만들기 — 어사이드 CLI 사용
# 사용: vids_clip.sh "<영어 프롬프트>" <출력.mp4> [시작그림.png]
# 결과: 출력.mp4 (H.264 yuv420p/AAC 로 다시 인코딩해 휴대폰·카톡에서도 재생됨)
set -euo pipefail
PROMPT="${1:?프롬프트 필요}"; OUT="${2:?출력 경로 필요}"; IMG="${3:-}"
ASIDE="$HOME/.local/bin/aside"
DL="$HOME/Downloads"
mark=$(mktemp); sleep 1
if [ -n "$IMG" ]; then
  [ -f "$IMG" ] || { echo "ERR 시작그림 없음: $IMG" >&2; exit 2; }
  cp "$IMG" "$DL/vids_start_$(date +%s).png"
  START="$(ls -t "$DL"/vids_start_*.png | head -1)"
  TASK="Open https://vids.google.com , create a new video, use the AI video generation (Omni) with image-to-video: upload the start image $START and use this prompt: '$PROMPT'. Wait until the 8-second clip is generated, then File > Download > MP4. Report the downloaded file name."
else
  TASK="Open https://vids.google.com , create a new video, use the AI video generation (Omni) with this prompt: '$PROMPT'. Wait until the 8-second clip is generated, then File > Download > MP4. Report the downloaded file name."
fi
"$ASIDE" --host local --timeout 15m --json "$TASK" > "${OUT%.mp4}.aside.json" 2>&1 || true
if grep -q "한도에 도달\|limit" "${OUT%.mp4}.aside.json"; then echo "ERR Vids 하루 무료 한도(약 7개) 도달" >&2; fi
NEW=$(find "$DL" -maxdepth 1 -name "*.mp4" -newer "$mark" -print 2>/dev/null | head -1)
rm -f "$mark"
[ -n "$NEW" ] || { echo "ERR 다운로드된 mp4 없음 (로그: ${OUT%.mp4}.aside.json)" >&2; exit 3; }
mkdir -p "$(dirname "$OUT")"
ffmpeg -y -v error -i "$NEW" -c:v libx264 -profile:v high -pix_fmt yuv420p -crf 20 -preset medium \
  -c:a aac -b:a 160k -ac 2 -ar 48000 -movflags +faststart "$OUT"
rm -f "$NEW"
ffmpeg -v error -i "$OUT" -f null - && echo "OK $OUT $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT")s"
