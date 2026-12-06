#!/bin/bash
# 텔레그램(에르메스봇)으로 바로 재생되는 영상 보내기 — reply 도구는 문서로만 보내서 Bot API sendVideo 를 쓴다
# 사용: tg_video.sh <영상.mp4> "<설명>" [chat_id]  (chat_id 없으면 TG_CHAT_ID 환경변수. 토큰: ~/.claude/channels/telegram/.env 의 TELEGRAM_BOT_TOKEN, 출력 금지)
set -euo pipefail
F="${1:?영상}"; CAP="${2:-}"; CHAT="${3:-${TG_CHAT_ID:?chat_id 인자나 TG_CHAT_ID 필요}}"
set -a; . "$HOME/.claude/channels/telegram/.env"; set +a
TH=$(mktemp -t thumb).jpg
ffmpeg -y -v error -ss 1 -i "$F" -frames:v 1 -vf scale=320:-1 "$TH"
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$F" | cut -d. -f1)
WH=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$F")
curl -s -F chat_id="$CHAT" -F supports_streaming=true -F duration="$DUR" -F width="${WH%,*}" -F height="${WH#*,}" \
  -F "caption=$CAP" -F "video=@$F" -F "thumbnail=@$TH" \
  "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendVideo" \
  | python3 -c "import sys,json;d=json.load(sys.stdin);print('OK message_id',d['result']['message_id']) if d.get('ok') else print('ERR',d.get('description'))"
rm -f "$TH"
