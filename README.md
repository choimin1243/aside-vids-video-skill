# aside-vids-video (Claude Code 스킬)

구글 Vids의 **무료** AI 영상 생성(모델 Omni, 8초·1920×1080·소리)을 [Aside](https://aside.so) 브라우저 에이전트 CLI로 돌려 클립을 만들고, 그림·클립을 교차 전환으로 이어 붙여 **휴대폰·카카오톡·텔레그램에서 재생되는 mp4**로 완성하는 Claude Code 스킬입니다.

## 들어 있는 것
| 파일 | 하는 일 |
|---|---|
| `SKILL.md` | 스킬 설명(목적·트리거·절차·검증·예외·금지사항) |
| `scripts/vids_clip.sh` | Aside로 Vids 8초 클립 생성 → 다운로드 → H.264 yuv420p/AAC 재인코딩 |
| `scripts/join.sh` | 그림(켄 번스 확대)과 클립을 0.6초 교차 전환으로 이어 붙이기 |
| `scripts/tg_video.sh` | 텔레그램 Bot API `sendVideo`로 바로 재생되는 영상 보내기 |

## 설치
```bash
git clone https://github.com/choimin1243/aside-vids-video-skill ~/.claude/skills/aside-vids-video
chmod +x ~/.claude/skills/aside-vids-video/scripts/*.sh
```
필요: macOS/Linux, `ffmpeg`·`ffprobe`, Aside CLI(`~/.local/bin/aside`, 구글 계정 로그인), 텔레그램 보내기를 쓰면 봇 토큰.

## 사용 예
```bash
S=~/.claude/skills/aside-vids-video/scripts
$S/vids_clip.sh "anime style basketball player grabs a rebound, dynamic low angle" out/clip1.mp4 scene5.png
XF=0.6 STILL=3 $S/join.sh out/final.mp4 scene1.png scene2.png out/clip1.mp4 scene9.png
TG_CHAT_ID=<내 chat_id> $S/tg_video.sh out/final.mp4 "하이라이트 30초"
```
- `tg_video.sh`는 `~/.claude/channels/telegram/.env`의 `TELEGRAM_BOT_TOKEN`을 읽습니다(경로는 스크립트에서 바꿀 수 있음).

## 알아 둘 점
- Vids 무료 생성은 하루 약 7개(8초)까지. 이미지→영상은 시작 그림 1장만 넣을 수 있습니다.
- 꼭 **yuv420p**로 내보내세요. yuv444p(H.264 High 4:4:4)는 맥에서는 열려도 휴대폰·카톡에서는 소리만 나고 화면이 안 나옵니다. 스크립트는 자동으로 yuv420p로 바꿉니다.
- 원작 캐릭터·실존 인물을 그대로 그리지 마세요. 비슷한 분위기의 새 인물로 만드세요.
- 유료 생성(Veo API 등)은 쓰지 않습니다.

## 라이선스
MIT
