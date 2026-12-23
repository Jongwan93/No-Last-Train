#!/bin/bash
# 자동 시험을 동시에 돌려요. 저장 파일은 임시 폴더를 써서 진짜 저장을 건드리지 않아요.
#   tests/run.sh                      전부
#   tests/run.sh vehicles:block ...   고른 것만 (파일:부분)
G="${GODOT:-$HOME/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
cd "$(dirname "$0")/.." || exit 1
ALL="base:stale base:resave base:away base:awayshop vehicles:repair vehicles:repaircap vehicles:trade vehicles:save vehicles:trunk vehicles:trunksave vehicles:block vehicles:siege vehicles:roof"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
for t in ${@:-$ALL}; do
  d="$TMP_DIR/${t/:/_}"; mkdir -p "$d"
  ( APPDATA="$(cygpath -w "$d")" timeout 50 "$G" --headless --path . -s "res://tests/${t%%:*}.gd" -- "${t#*:}" > "$d/log" 2>&1; echo "exit $?" >> "$d/log" ) &
done; wait
bad=0
for t in ${@:-$ALL}; do
  log="$TMP_DIR/${t/:/_}/log"
  echo "$t: $(grep -c ^PASS "$log") pass, $(grep ^exit "$log")"
  if ! grep -q "^exit 0" "$log" || grep -qE "SCRIPT ERROR|^FAIL" "$log"; then bad=1; grep -E -A4 "^FAIL|ERROR" "$log" | head -30; fi
  [ -n "$VERBOSE" ] && cat "$log"
done
exit $bad
