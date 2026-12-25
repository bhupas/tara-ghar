#!/bin/bash
# Makes the finished game:  bash tools/export.sh windows   -> build/TaraGhar/TaraGhar.exe        bash tools/export.sh android   -> build/TaraGhar.apk
# Android needs Android Studio (its SDK and its Java) and Godot's Android template. The paths go into settings of our own under build/, not into your editor's.
# ponytail: signed with a test key made here, good for putting it on your own phone. A shop like Google Play wants a key you keep yourself.
GODOT="/c/Users/bhupa/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe"
set -e; mkdir -p build; touch build/.gdignore
"$GODOT" --headless --path . --script res://tools/unused.gd          # what the game never loads stays out
if [ "$1" = windows ]; then mkdir -p build/TaraGhar; "$GODOT" --headless --path . --export-release Windows build/TaraGhar/TaraGhar.exe; exit; fi
java="C:/Program Files/Android/Android Studio/jbr"; from="$LOCALAPPDATA/Android/Sdk"; own=$(cygpath -m "$PWD/build/export"); sdk=$own/sdk; key=$own/test.keystore
# Godot also looks for cmdline-tools and a platform, which only a Gradle build uses: empty folders will do. So it gets a copy of the two tools it needs, and your SDK stays as it is.
if [ ! -d "$sdk/build-tools" ]; then mkdir -p "$sdk/cmdline-tools/latest" "$sdk/platforms/android-36" "$sdk/build-tools"; cp -r "$from/platform-tools" "$sdk/"; cp -r "$from/build-tools/36.1.0" "$sdk/build-tools/"; fi
mkdir -p "$own/Godot/export_templates/4.8.stable"
cp -n "$APPDATA/Godot/export_templates/4.8.stable/"{android_release.apk,version.txt} "$own/Godot/export_templates/4.8.stable/"
[ -f "$key" ] || "$java/bin/keytool.exe" -genkeypair -keystore "$key" -alias androiddebugkey -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Tara Ghar test"
cat > "$own/Godot/editor_settings-4.8.tres" <<S
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$java"
export/android/android_sdk_path = "$sdk"
export/android/debug_keystore = "$key"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
S
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$key GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
APPDATA=$(cygpath -w "$own") "$GODOT" --headless --path . --export-release Android build/TaraGhar.apk
