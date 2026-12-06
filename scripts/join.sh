#!/bin/bash
# 클립·그림을 부드럽게(교차 전환) 이어 붙여 한 편으로 만들기
# 사용: join.sh <출력.mp4> <입력1> <입력2> ...   (입력: .mp4 클립 또는 .png/.jpg 그림)
#   그림은 STILL초(기본 3초) 동안 천천히 확대(켄 번스)되는 클립으로 바꾼다. 소리가 없는 입력에는 무음을 넣는다.
#   환경변수: XF=전환 길이(초, 기본 0.6), STILL=그림 길이(초, 기본 3), W/H=해상도(기본 1920x1080)
# 결과: H.264 High yuv420p / AAC 48k, faststart — 휴대폰·카톡·텔레그램에서 재생됨
set -euo pipefail
OUT="${1:?출력 경로}"; shift
[ $# -ge 2 ] || { echo "ERR 입력이 2개 이상 필요" >&2; exit 2; }
XF="${XF:-0.6}"; STILL="${STILL:-3}"; W="${W:-1920}"; H="${H:-1080}"; FPS=30
TMP=$(mktemp -d); i=0; parts=()
for f in "$@"; do
  [ -f "$f" ] || { echo "ERR 없음: $f" >&2; exit 2; }
  p="$TMP/p$(printf %02d $i).mp4"
  lc=$(printf "%s" "$f" | tr "[:upper:]" "[:lower:]")
  case "$lc" in
    *.png|*.jpg|*.jpeg|*.webp)
      fr=$(python3 -c "print(int($STILL*$FPS))")
      ffmpeg -y -v error -i "$f" -f lavfi -t "$STILL" -i anullsrc=r=48000:cl=stereo \
        -filter_complex "[0:v]scale=$((W*2)):$((H*2)):force_original_aspect_ratio=increase,crop=$((W*2)):$((H*2)),zoompan=z='min(zoom+0.0008,1.12)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=$fr:s=${W}x${H}:fps=$FPS,trim=duration=$STILL,format=yuv420p[v]" \
        -map "[v]" -map 1:a -c:v libx264 -crf 20 -preset medium -c:a aac -ar 48000 -shortest "$p" ;;
    *)
      if ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$f" | grep -q .; then
        ffmpeg -y -v error -i "$f" -vf "scale=$W:$H:force_original_aspect_ratio=decrease,pad=$W:$H:(ow-iw)/2:(oh-ih)/2,fps=$FPS,format=yuv420p" \
          -c:v libx264 -crf 20 -preset medium -c:a aac -ar 48000 -ac 2 "$p"
      else
        ffmpeg -y -v error -i "$f" -f lavfi -i anullsrc=r=48000:cl=stereo -vf "scale=$W:$H:force_original_aspect_ratio=decrease,pad=$W:$H:(ow-iw)/2:(oh-ih)/2,fps=$FPS,format=yuv420p" \
          -map 0:v -map 1:a -c:v libx264 -crf 20 -preset medium -c:a aac -ar 48000 -shortest "$p"
      fi ;;
  esac
  parts+=("$p"); i=$((i+1))
done
# xfade / acrossfade 사슬 만들기
inputs=(); for p in "${parts[@]}"; do inputs+=(-i "$p"); done
fc=""; off=0; prev_v="0:v"; prev_a="0:a"
dur0=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "${parts[0]}")
acc=$dur0
for ((k=1; k<${#parts[@]}; k++)); do
  off=$(python3 -c "print(round($acc-$XF*$k,3))")
  fc+="[$prev_v][$k:v]xfade=transition=fade:duration=$XF:offset=$off[v$k];"
  fc+="[$prev_a][$k:a]acrossfade=d=$XF[a$k];"
  prev_v="v$k"; prev_a="a$k"
  d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "${parts[$k]}")
  acc=$(python3 -c "print($acc+$d)")
done
ffmpeg -y -v error "${inputs[@]}" -filter_complex "${fc%;}" -map "[$prev_v]" -map "[$prev_a]" \
  -c:v libx264 -profile:v high -pix_fmt yuv420p -crf 20 -preset medium -c:a aac -b:a 160k -movflags +faststart "$OUT"
rm -rf "$TMP"
ffmpeg -v error -i "$OUT" -f null - && echo "OK $OUT $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT")s"
