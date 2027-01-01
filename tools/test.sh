#!/bin/bash
# Runs test scenes side by side, without a window, and shows only what matters. Stops a test as soon as its script cannot be read.
#   bash tools/test.sh              logic, beds, people, sound and seasons
#   bash tools/test.sh play ride bridges    the slow ones: the whole story in six parts, the whole ring road, every bridge both ways; small_games flies the kite, swings and flies the wing from the hill, crafts makes a pot, a cloth and momo
GODOT="/c/Users/bhupa/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe"
mkdir -p build; [ $# = 0 ] && set -- tests bed_test people_test sound_test world_test touch_test phone_test things_test farm_test home_test photo_test feel find robot
set -- ${@/%ride/ride-1 ride-2}; set -- ${@/%play/play-1 play-2 play-3 play-4 play-5 play-6}; set -- ${@/%phone_test/phone_test-1 phone_test-2 phone_test-3}; set -- ${@/%people_test/people_test-1 people_test-2}; set -- ${@/%bridges/bridges-1 bridges-2 bridges-3}
one() {
  local log=build/test_$1.log fast=(); case $1 in play*|ride*|house_walk|bridges*|moments*|small_games|find|robot|touch_test|phone_test|crafts|field|farm_day|home_day|feel) fast=(--fixed-fps 60);; esac
  timeout ${LIMIT:-110} "$GODOT" --headless "${fast[@]}" --path . res://tests/${1%-*}.tscn -- ${1#*-} > $log 2>&1 & local job=$!
  while kill -0 $job 2>/dev/null; do grep -q "Parse Error" $log && { kill $job; break; }; sleep .5; done
  wait $job; local code=$?; grep -q "SCRIPT ERROR" $log && code=1          # a line that broke is no pass, even when the rest went well
  { echo "== $1: $([ $code = 0 ] && echo passed || echo "FAILED ($code)")"; grep -E "FAILED:|^WRONG|SCRIPT ERROR|at: .*\.gd|stopped at" $log | sort | uniq -c | head -12; grep -E "tests, |^PLAY|^RIDE|^BRIDGES|^MOMENTS|^GAMES|^CRAFTS|^FEEL|^FIND|^ROBOT|^FIELD|^FARM|^HOME|^TOUCH|^PHONE|^THINGS|^ring:|^arrival:|walked to" $log; } > $log.short
  return $code
}
jobs=(); for t in "$@"; do one $t & jobs+=($!); done
bad=0; for j in "${jobs[@]}"; do wait $j || bad=1; done
for t in "$@"; do cat build/test_$t.log.short; done; exit $bad
