#!/bin/bash
# 자동 시험을 동시에 돌려요. 저장 파일은 임시 폴더를 써서 진짜 저장을 건드리지 않아요.
#   tests/run.sh                      전부
#   tests/run.sh vehicles:block ...   고른 것만 (파일:부분)
G="${GODOT:-$HOME/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
cd "$(dirname "$0")/.." || exit 1
ALL="builder:list builder:walls builder:house builder:climb builder:siege smith:tables smith:fit smith:spears smith:rounds smith:panel smith:weld smith:ram smith:tear amenity:plan0 amenity:plan1 amenity:differ amenity:inside0 amenity:inside1 amenity:inside2 amenity:inside3 amenity:inside4 amenity:inside5 amenity:pump amenity:scrap amenity:bank amenity:town amenity:works amenity:onair amenity:play amenity:shops amenity:icons commons:film commons:yard2 commons:swim commons:drugs genny:carry genny:reach genny:keep genny:fumes genny:found spawn:every0 spawn:every1 spawn:every2 spawn:every3 spawn:every4 spawn:every5 spawn:every6 spawn:every7 spawn:every8 spawn:every9 spawn:every10 spawn:every11 spawn:screen sewer:plan0 sewer:plan1 sewer:rooms0 sewer:rooms1 sewer:climb sewer:below highway:plan0 highway:plan1 highway:plan2 highway:plan3 highway:build0 highway:build1 highway:build2 highway:climb highway:drive highway:chase shells:plan0 shells:plan1 shells:inside campus:plan0 campus:plan1 campus:plan2 campus:walk0 campus:walk1 campus:walk2 campus:walk3 schools:plan0 schools:plan1 schools:plan2 schools:huts0 schools:huts1 schools:rooms0 schools:rooms1 schools:rooms2 malls:plan0 malls:plan1 malls:plan2 malls:walk0 malls:walk1 malls:walk2 malls:inside faith:plan0 faith:plan1 faith:plan2 faith:slope faith:climb faith:rooms0 faith:rooms1 faith:walk civic:plan0 civic:plan1 civic:hq0 civic:hq1 civic:hq2 civic:corner civic:jail civic:cells base:night base:sight base:body base:turning base:strafe base:round base:tumble base:maps base:bag base:goals base:camp base:factory base:pausemenu base:start base:bounty base:arms base:zip base:stairs base:stairchase base:lift base:brawl base:windows base:arsenal base:walkup base:bridge base:mood base:weather base:asleep places:plan places:build0 places:build1 places:build2 places:shops places:loot places:layouts places:themes0 places:themes1 places:streets0 places:streets1 places:park0 places:park1 places:park2 places:plants0 places:plants1 places:univ0 places:univ1 places:univ2 places:game grounds:plan0 grounds:plan1 grounds:arena grounds:venues grounds:bowls grounds:stands0 grounds:stands1 grounds:stands2 grounds:stands3 grounds:tracks0 grounds:tracks1 grounds:laps grounds:cover grounds:ports grounds:portland grounds:portfly grounds:bases0 grounds:bases1 grounds:baseland0 grounds:baseland1 grounds:harbors0 grounds:harbors1 grounds:harborland0 grounds:harborland1 grounds:harborland2 grounds:carrier grounds:villages grounds:hearts0 grounds:hearts1 grounds:hearts2 grounds:canals0 grounds:canals1 grounds:canals2 grounds:canals3 grounds:canalland0 grounds:canalland1 grounds:canalland2 grounds:boats grounds:spans grounds:docks grounds:crafts grounds:sleepers grounds:fairland grounds:fair grounds:midwayland grounds:midway grounds:zooland grounds:zoo grounds:hunted grounds:jail grounds:prison railway:plan0 railway:plan1 railway:land0 railway:land1 railway:land2 railway:hall0 railway:hall1 railway:hall2 railway:hall3 railway:halts railway:parade rig:plan rig:haul rig:home rig:water railway:drive base:stale base:resave base:away base:awayshop vehicles:repair vehicles:repaircap vehicles:trade vehicles:save vehicles:trunk vehicles:trunkgear vehicles:trunksave vehicles:block vehicles:siege vehicles:roof vehicles:fleet animals:birds animals:hunt animals:boar animals:pack animals:wild animals:roadkill animals:tame animals:barn animals:ride animals:dog animals:farpen survival:infection survival:surgery survival:germs moods:icons moods:flu survival:doors survival:cars survival:lures survival:water survival:food survival:storage survival:happen survival:radio survival:bodies survival:undead survival:infants survival:fire survival:music survival:company survival:journal survival:pack survival:bank survival:garage survival:cabin survival:eras survival:sound people:fortplan people:post people:basegate people:basegun people:basefever people:orphans people:turning people:siblings people:trust people:manners people:rise people:siege people:roam people:trapped people:lair people:signals people:airwaves people:eaves people:story choices:winter choices:bitten choices:thief choices:knock choices:deal choices:warn choices:surrender choices:dose choices:siren choices:seats choices:options bonds:ties bonds:quarrel bonds:love bonds:theft bonds:bite bonds:far storms:sky storms:flood storms:cars storms:typhoon storms:blizzard storms:drifts visits:door visits:trouble visits:guests traces:aftermath traces:plan traces:blocks traces:heap traces:village traces:villagers traces:sites traces:ashes subway:plan subway:dig subway:burrows subway:ways subway:walk subway:keep subway:train subway:folk subway:guests subway:rails subway:handcar admin:roam admin:floors admin:places admin:coords admin:items stream:zones stream:crowd stream:spread stream:rocks stream:rows"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
# 새로 생긴 class_name 파일이 있으면 먼저 등록해요.
for c in $(grep -ho "^class_name [A-Za-z]*" scripts/*.gd | cut -d" " -f2); do
  if ! grep -q "\"$c\"" .godot/global_script_class_cache.cfg 2>/dev/null; then
    APPDATA="$(cygpath -w "$TMP_DIR")" timeout 60 "$G" --headless --path . --import > /dev/null 2>&1; break
  fi
done
if ! ls .godot/imported/atlas.png-* > /dev/null 2>&1; then
  APPDATA="$(cygpath -w "$TMP_DIR")" timeout 60 "$G" --headless --path . --import > /dev/null 2>&1
fi
JOBS=${JOBS:-$(( $(nproc) * 3 / 4 ))}; [ "$JOBS" -lt 2 ] && JOBS=2   # 컴퓨터가 버벅이지 않게
for t in ${@:-$ALL}; do
  while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do wait -n; done
  d="$TMP_DIR/${t/:/_}"; mkdir -p "$d"
  ( t0=$(date +%s); APPDATA="$(cygpath -w "$d")" timeout 75 "$G" --headless --path . -s "res://tests/${t%%:*}.gd" -- "${t#*:}" > "$d/log" 2>&1; echo "exit $? ($(( $(date +%s) - t0 ))s)" >> "$d/log" ) &
done; wait
bad=0
for t in ${@:-$ALL}; do
  log="$TMP_DIR/${t/:/_}/log"
  echo "$t: $(grep -c ^PASS "$log") pass, $(grep ^exit "$log")"
  if ! grep -q "^exit 0" "$log" || grep -qE "SCRIPT ERROR|^FAIL" "$log"; then bad=1; grep -E -A4 "^FAIL|ERROR" "$log" | head -30; fi
  [ -n "$VERBOSE" ] && cat "$log"
done
exit $bad
