#!/usr/bin/env bash
# 윈도우용 게임 묶기: build/NoLastTrain/ 폴더를 만들어요. 편집기 없이 NoLastTrain.exe로 켜요.
# 쓰는 법: GODOT=/path/to/godot bash tools/export.sh
#   Godot과 판이 같은 내보내기 템플릿이 깔려 있어야 하고, assets/ 폴더가 있어야 해요.
set -eu
cd "$(dirname "$0")/.."
: "${GODOT:?GODOT에 Godot 실행 파일을 적어 주세요}"
out=build/NoLastTrain
[ -f assets/art/atlas.json ] || { echo "assets/ 가 없어요"; exit 1; }
mkdir -p "$out"
touch build/.gdignore
log=build/export.log
"$GODOT" --headless --path . --export-release Windows "$out/NoLastTrain.exe" > "$log" 2>&1 || { tail -20 "$log"; exit 1; }
if grep -E 'ERROR' "$log"; then exit 1; fi
"$GODOT" --headless --path . -s tools/licenses.gd -- "$out/THIRD-PARTY-LICENSES.txt" > /dev/null
cp LICENSE "$out/LICENSE.txt"
cp docs/PLAY.txt "$out/읽어보기.txt"
ls -l "$out"
