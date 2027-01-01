#!/bin/bash
# Publishes an update:  bash tools/release.sh 1.1 "The bicycle is calmer. You can click on the map."
# It tests, builds Windows and Android with this number, and puts both on the release page. The links stay the same for ever:
#   https://github.com/bhupas/tara-ghar/releases/latest/download/TaraGhar.apk  and  .../TaraGhar-Windows.zip
# Whoever plays installs the new one over the old one, without uninstalling. The saved game stays.
set -e; cd "$(dirname "$0")/.."; page=bhupas/tara-ghar
[[ $1 =~ ^[0-9]+\.[0-9]+$ && -n $2 ]] || { echo 'Like this:  bash tools/release.sh 1.1 "What is new"'; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "Commit your changes first."; exit 1; }
git fetch -q origin main; git merge-base --is-ancestor FETCH_HEAD HEAD || { echo "Merge main first: git merge FETCH_HEAD (the last version is not in this branch)."; exit 1; }
! gh release view "v$1" --repo $page > /dev/null 2>&1 || { echo "There is a version $1 already."; exit 1; }
LIMIT=300 bash tools/test.sh          # on battery everything takes twice as long
code=$(($(sed -n 's/^version.code=//p' export_presets.cfg) + 1))          # a phone refuses a lower number than it has
sed -i "s/^version\/code=.*/version\/code=$code/" export_presets.cfg; sed -i "s/^config\/version=.*/config\/version=\"$1\"/" project.godot
bash tools/export.sh windows; bash tools/export.sh android
unzip -l build/TaraGhar.apk | grep "lib/arm64-v8a/libgodot_android.so" > /dev/null || { echo "This is not for phones (0.26 and 0.27 were built for the emulator: \"App not installed\"). Set architectures/arm64-v8a=true in export_presets.cfg."; exit 1; }
git commit -qam "chore: version $1"          # after the export: that also writes down which files stay out
rm -f build/TaraGhar-Windows.zip; (cd build && /c/Windows/System32/tar.exe -a -cf TaraGhar-Windows.zip TaraGhar)
git push origin HEAD:main
gh release create "v$1" build/TaraGhar.apk build/TaraGhar-Windows.zip --repo $page --target main --title "Tara Ghar $1" --notes "$2"
