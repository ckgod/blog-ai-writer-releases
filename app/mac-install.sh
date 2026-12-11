#!/bin/bash
# 창작블 맥 설치·업데이트. 터미널에 붙여 넣어 실행:  curl -fsSL https://raw.githubusercontent.com/ckgod/blog-ai-writer-releases/main/app/mac-install.sh | bash
# curl 로 받으면 격리 표시(quarantine)가 붙지 않아, 서명·공증이 없는 앱도 '확인되지 않은 개발자' 창 없이 열린다.
# 관리자 암호(sudo) 없이: /Applications 에 쓸 수 있으면 거기, 아니면 ~/Applications. 이미 있으면 새 버전으로 바꾼다(사용자 자료는 그대로)
#   시험용: CJB_FEED(피드 주소, 끝 /), INSTALL_DIR(설치 폴더), NO_OPEN=1(설치 뒤 켜지 않음)
set -euo pipefail
FEED=${CJB_FEED:-https://raw.githubusercontent.com/ckgod/blog-ai-writer-releases/main/app/}
APP=Changjakblog.app
say() { printf '%s\n' "$*"; }

MAJOR=$(sw_vers -productVersion | cut -d. -f1)
if [ "$MAJOR" -lt 12 ]; then say "창작블은 macOS 12 이상에서 돌아요. 지금 맥은 $(sw_vers -productVersion) 이에요."; exit 1; fi
# 애플 칩 맥은 터미널이 Rosetta 로 떠 있어도 arm64 를 받는다
ARCH=x64
if [ "$(uname -m)" = arm64 ] || [ "$(sysctl -in hw.optional.arm64 2>/dev/null)" = 1 ]; then ARCH=arm64; fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
curl -fsSL --retry 3 "${FEED}latest-mac.json" -o "$TMP/feed.json" || { say "설치 정보를 받지 못했어요. 인터넷 연결을 확인하고 다시 실행해 주세요."; exit 1; }
get() { plutil -extract "$1" raw -o - "$TMP/feed.json"; }
VERSION=$(get version)
URL=$(get "files.$ARCH.url")
SHA=$(get "files.$ARCH.sha512")
say "창작블 $VERSION 을 받는 중… ($ARCH)"
curl -fL --retry 3 --progress-bar "$URL" -o "$TMP/app.zip" || { say "설치 파일을 받지 못했어요. 다시 실행해 주세요."; exit 1; }
GOT=$(shasum -a 512 -b "$TMP/app.zip" | cut -d' ' -f1 | xxd -r -p | base64)
[ "$GOT" = "$SHA" ] || { say "받은 파일이 깨졌어요. 다시 실행해 주세요."; exit 1; }
ditto -x -k "$TMP/app.zip" "$TMP/new"
[ -d "$TMP/new/$APP" ] || { say "설치 파일 안에 앱이 없어요."; exit 1; }

if [ -n "${INSTALL_DIR:-}" ]; then DEST=$INSTALL_DIR
elif [ -w /Applications ]; then DEST=/Applications
else DEST="$HOME/Applications"; fi
mkdir -p "$DEST"
if pgrep -f "$DEST/$APP/Contents/MacOS/" >/dev/null; then say "창작블이 켜져 있어요. 창작블을 닫고(⌘Q) 이 명령을 다시 실행해 주세요."; exit 1; fi
[ -d "$DEST/$APP" ] && mv "$DEST/$APP" "$TMP/old.app"
mv "$TMP/new/$APP" "$DEST/$APP"
xattr -dr com.apple.quarantine "$DEST/$APP" 2>/dev/null || true
say "창작블 $VERSION 을 $DEST 에 설치했어요."
[ "${NO_OPEN:-}" = 1 ] || open "$DEST/$APP"
