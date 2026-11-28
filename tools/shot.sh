#!/bin/bash
# One picture of the game in build/shots/. Example:
#   bash tools/shot.sh scene=res://scenes/house.tscn cam=300,+6,125 look=330,84,110 hour=17.5 weather=rain out=house.png
# Options: scene cam look fov hour season weather wet flags=a,b lamps=1,2 wait=frames out; gpu=amd uses the integrated chip; d3d=1 draws with Direct3D 12, as on computers with a bad Vulkan driver; fps=1 prints frame times; size=1280x720.
# run=res://tests/speed.tscn starts that scene instead, alone: it takes both slots, so nothing else is drawing while it measures.
# Waits for one of two slots, so helpers working side by side never open more than two windows.
GODOT="/c/Users/bhupa/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe"
gpu=(); size=1280x720; run=res://tools/shot.tscn; args=()
for a in "$@"; do case $a in gpu=amd) gpu=(--gpu-index "${AMD_INDEX:-1}");; d3d=1) gpu=(--rendering-driver d3d12);; size=*) size=${a#size=};; run=*) run=${a#run=};; *) args+=("$a");; esac; done
mkdir -p build/shots; touch build/.gdignore; held=(); trap 'rmdir "${held[@]}" 2>/dev/null' EXIT
# take <minutes before a lock counts as forgotten> <names>: waits for the first free one of these
take() {
  local old=$1 try n; shift
  for try in $(seq 1 600); do
    for n in "$@"; do
      n=/tmp/tara-ghar-$n
      [ -d $n ] && [ -n "$(find $n -maxdepth 0 -mmin +$old)" ] && rmdir $n 2>/dev/null
      mkdir $n 2>/dev/null && held+=($n) && return
    done; touch -c "${held[@]}" 2>/dev/null; sleep .5          # what we already hold is not forgotten; -c never makes a file
  done; echo "no free window slot"; exit 1
}
if [[ $run == *speed* ]]; then take 10 speed; take 3 window-1; take 3 window-2; touch -c "${held[@]}"; else take 3 window-1 window-2; fi  # one speed test at a time, or two would wait for each other for ever
log=$(mktemp); timeout 90 "$GODOT" --path . "${gpu[@]}" --windowed --disable-vsync --audio-driver Dummy --resolution $size --position 6000,6000 $run -- "${args[@]}" > $log 2>&1 & job=$!
while kill -0 $job 2>/dev/null; do grep -q "SCRIPT ERROR" $log && { sleep .5; kill $job; break; }; sleep .3; done          # a script with a mistake would keep its window open until the time is up
grep -vE "^Godot Engine|^$|OpenGL API|^Vulkan|Unreferenced static|string_name.cpp|leaked at exit|PagedAllocator|paged_allocator|Thread object|wait_to_finish|thread.cpp" $log; rm -f $log
