#!/bin/bash
# One picture of the game in build/shots/. Example:
#   bash tools/shot.sh scene=res://scenes/house.tscn cam=300,+6,125 look=330,84,110 hour=17.5 weather=rain out=house.png
# Options: scene cam look fov hour weather wet flags=a,b lamps=1,2 wait=frames out; gpu=amd uses the integrated chip; fps=1 prints frame times; size=1280x720.
# Waits for one of two slots, so helpers working side by side never open more than two windows.
GODOT="/c/Users/bhupa/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe"
gpu=(); size=1280x720; args=()
for a in "$@"; do case $a in gpu=amd) gpu=(--gpu-index "${AMD_INDEX:-1}");; size=*) size=${a#size=};; *) args+=("$a");; esac; done
mkdir -p build/shots; touch build/.gdignore; slot=
for try in $(seq 1 300); do
  for n in 1 2; do
    lock=/tmp/tara-ghar-window-$n
    [ -d $lock ] && [ -n "$(find $lock -maxdepth 0 -mmin +3)" ] && rmdir $lock 2>/dev/null
    mkdir $lock 2>/dev/null && slot=$lock && break 2
  done; sleep .5
done
[ -z "$slot" ] && { echo "no free window slot"; exit 1; }
trap 'rmdir $slot 2>/dev/null' EXIT
timeout 90 "$GODOT" --path . "${gpu[@]}" --windowed --disable-vsync --audio-driver Dummy --resolution $size --position 6000,6000 res://tools/shot.tscn -- "${args[@]}" 2>&1 | grep -vE "^Godot Engine|^$|OpenGL API|^Vulkan|Unreferenced static|string_name.cpp|leaked at exit|PagedAllocator|paged_allocator|Thread object|wait_to_finish|thread.cpp"
