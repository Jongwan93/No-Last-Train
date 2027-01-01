#!/bin/bash
# 요령 창에 나오는 짧은 영상을 찍어요 (assets/film/*.ogv). 창이 떠야 해서 화면이 있는 컴퓨터에서 돌려요.
#   bash tools/art/film.sh              전부
#   bash tools/art/film.sh gun vault    고른 것만
#   SPEAK=en bash tools/art/film.sh     창이 나오는 것만 영어로 (이름_en.ogv)
G="${GODOT:-$HOME/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
cd "$(dirname "$0")/../.." || exit 1
ALL="walk vault stairs melee loose stomp yell window shove gun bow throw search door wound sleep craft wear wall house trap farm hunt pet drive fix mount mason upper draft mend yard gate lamp moat garage trim water cellar pier"
[ "$SPEAK" = en ] && { ALL="wound craft wear search"; TAIL=_en; }
OUT="${OUT:-assets/film}"; mkdir -p "$OUT"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
for t in ${@:-$ALL}; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-3}" ]; do wait -n; done
  ( mkdir -p "$T/$t/save" "$T/$t/pic"; W="$(cygpath -m "$T/$t")"
    APPDATA="$W/save" FILM="$W/pic" timeout 240 "$G" --path . --resolution 1280x720 --fixed-fps 24 --disable-vsync -s tools/art/film_home.gd -- "$t" > "$T/$t/log" 2>&1
    grep -E "SCRIPT ERROR|^JOBS|   at: .*(film|tests|scripts)" "$T/$t/log" | head -8
    # 묶는 일은 빈 프로젝트에서 해요 (화질을 여기서 정하고, 게임을 안 켜서 빨라요)
    cp tools/art/reel.gd "$T/$t/"; printf 'config_version=5\n[display]\nwindow/size/viewport_width=960\nwindow/size/viewport_height=540\n[editor]\nmovie_writer/video_quality=%s\nmovie_writer/ogv/encoding_speed=1\n' "${QUALITY:-0.5}" > "$T/$t/project.godot"; touch "$T/$t/pic/.gdignore"
    APPDATA="$W/save" timeout 120 "$G" --path "$W" --fixed-fps 24 --disable-vsync --write-movie "$W/out.ogv" -s reel.gd -- "$W/pic" > "$T/$t/log2" 2>&1
    if [ -s "$T/$t/out.ogv" ]; then mv "$T/$t/out.ogv" "$OUT/$t$TAIL.ogv"; else tail -5 "$T/$t/log2"; fi
    [ -n "$SHEET" ] && { rm -rf "$SHEET/$t"; cp -r "$T/$t/pic" "$SHEET/$t"; }
    echo "$t: $(ls "$T/$t/pic" | wc -l) pictures, $(stat -c %s "$OUT/$t$TAIL.ogv") bytes" ) &
done; wait
