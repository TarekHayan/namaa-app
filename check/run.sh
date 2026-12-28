#!/usr/bin/env bash
# Starts the app again and again on one device, each time for one run:
#   bash check/run.sh mac "play ar light" "after ar light" …
# `hand.mjs` has to run already.
set -uo pipefail
D=$1; shift
R=reports; ID=com.namaa.app
last=""; bad=0
# A simulator that has just started needs minutes for its first app.
case $D in iphone|ipad) PATIENCE=420 ;; *) PATIENCE=75 ;; esac

mac_theme() { osascript -e "tell application \"System Events\" to tell appearance preferences to set dark mode to $([ "$1" = dark ] && echo true || echo false)" || true; }

start() { # language theme
  case $D in
    iphone|ipad)
      xcrun simctl ui "$PHONE" appearance "$2"
      # The first picture of a simulator takes long.
      xcrun simctl io "$PHONE" screenshot "$R/$D-before.png" > /dev/null 2>&1
      xcrun simctl launch --stdout="$PWD/$R/$D-log.txt" --stderr="$PWD/$R/$D-log.txt" "$PHONE" $ID -AppleLanguages "($1)" -AppleLocale "$([ "$1" = ar ] && echo ar_EG || echo en_US)" > /dev/null ;;
    android)
      adb shell cmd uimode night "$([ "$2" = dark ] && echo yes || echo no)" > /dev/null
      adb shell cmd locale set-app-locales $ID --user 0 --locales "$([ "$1" = ar ] && echo ar-EG || echo en-US)"
      adb shell am start -n $ID/.MainActivity > /dev/null ;;
    mac)
      mac_theme "$2"
      open -n build/macos/Build/Products/Release/namaa.app --stdout "$PWD/$R/mac-log.txt" --stderr "$PWD/$R/mac-log.txt" --args -AppleLanguages "($1)" ;;
    linux)
      LANG=$([ "$1" = ar ] && echo ar_EG.UTF-8 || echo en_US.UTF-8) LANGUAGE=$1 \
        build/linux/x64/release/bundle/namaa >> "$R/linux-log.txt" 2>&1 & echo $! > "$R/pid" ;;
    windows)
      build/windows/x64/runner/Release/namaa.exe >> "$R/windows-log.txt" 2>&1 &
      sleep 3; python check/hand.py front ;;
  esac
}

stop() {
  case $D in
    iphone|ipad) xcrun simctl terminate "$PHONE" $ID ;;
    android) adb shell am force-stop $ID ;;
    mac) pkill -9 -x namaa ;;
    linux) kill -9 "$(cat "$R/pid")" ;;
    windows) taskkill //F //IM namaa.exe ;;
  esac > /dev/null 2>&1
  sleep 1
}

# The Mac may ask once whether the app may reach this computer.
allow_mac() {
  for i in $(seq 1 15); do
    grep -q . "$R/mac.txt" 2>/dev/null && return
    osascript -e 'tell application "System Events" to click button "Allow" of window 1 of process "UserNotificationCenter"' > /dev/null 2>&1 && echo "allowed"
    sleep 2
  done
}

# Back has to leave the app from where it stands now.
back_leaves() {
  adb shell input keyevent 4; sleep 3
  local top; top=$(adb shell dumpsys activity activities | grep -m1 -E 'topResumedActivity|ResumedActivity')
  if echo "$top" | grep -q $ID; then echo "== back does not leave the app: $top"; return 1; fi
  echo "android | ok back leaves the app from $1"
}

for run in "$@"; do
  read -r what language theme <<< "$run"
  echo "== $D: $run"
  : > "$R/$D.txt"
  echo "$run" > "$R/$D.run"
  [ "$D $what" = "android still" ] && for s in window_animation_scale transition_animation_scale animator_duration_scale; do adb shell settings put global $s 0; done
  start "$language" "$theme"
  [ "$D" = mac ] && allow_mac
  for i in $(seq 1 $((PATIENCE + 180))); do
    grep -q -E "^CHECK (END|FAILED)" "$R/$D.txt" && break
    # It did not even open.
    [ "$i" = "$PATIENCE" ] && [ ! -s "$R/$D.txt" ] && break
    sleep 1
  done
  if ! grep -q "^CHECK END" "$R/$D.txt"; then
    bad=1; echo "== $D FAILED in $run"; tail -30 "$R/$D-log.txt" 2>/dev/null | cut -c1-300
    [ "$D" = android ] && adb logcat -d -s flutter AndroidRuntime | tail -30 | cut -c1-300
    case $D in iphone|ipad)
      xcrun simctl io "$PHONE" screenshot "$R/$D-stopped-$what.png" > /dev/null 2>&1
      xcrun simctl spawn "$PHONE" launchctl list | grep $ID
      for f in $(ls -t ~/Library/Logs/DiagnosticReports/Runner* 2>/dev/null | head -1); do head -c 6000 "$f"; done ;;
    esac
    [ "$D" = mac ] && screencapture -x "$R/mac-stopped-$what.png"
    [ "$D" = linux ] && import -window root "$R/linux-stopped-$what.png"
  elif [ "$D" = android ] && [ "$what" = play ]; then back_leaves "the page after Start" || bad=1
  elif [ "$D" = android ] && [ "$what" = first ]; then back_leaves "the first scene" || bad=1
  fi
  case $D in iphone|ipad)
    # What the graphics of the system say.
    xcrun simctl spawn "$PHONE" log show --last 6m --style compact --predicate 'process == "Runner"' 2>/dev/null > "$R/$D-$what-$language-$theme-system.txt"
    echo "== of the system, $run:"; grep -iE "impeller|metal|gpu|command ?buffer|flutter" "$R/$D-$what-$language-$theme-system.txt" | cut -c1-260 | sort -k5 -u | head -25 ;;
  esac
  stop
done
exit $bad
