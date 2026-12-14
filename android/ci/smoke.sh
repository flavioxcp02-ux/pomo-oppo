#!/usr/bin/env bash
# Installs the debug APK on a running emulator and drives the app's built-in test (android-smoke.js):
# takes the screenshots it asks for, sends it to the background, checks that Android rings the
# "Pomodoro done!" notification by itself, and brings it back. Usage: android/ci/smoke.sh <apk> <out-dir>
set -u
APK="$1"; OUT="$2"; PKG=app.pomooppo.PomoOppo.test
mkdir -p "$OUT"
adb wait-for-device
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put global animator_duration_scale 0
adb install -r -g "$APK"
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS 2>/dev/null || true
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard 2>/dev/null || true
adb logcat -c
adb shell am start -W -n $PKG/app.pomooppo.MainActivity --ez smoke true

seen=""
deadline=$((SECONDS + 300))
status=1
while [ $SECONDS -lt $deadline ]; do
  log=$(adb logcat -d -s PomoOppo:I 2>/dev/null | grep "SMOKE" || true)
  # Screenshots, once each.
  for name in $(echo "$log" | sed -n 's/.*SMOKE SHOT \([^ ]*\).*/\1/p'); do
    case " $seen " in *" $name "*) ;; *)
      adb exec-out screencap -p > "$OUT/$name.png"; seen="$seen $name"; echo "screenshot $name";;
    esac
  done
  if echo "$log" | grep -q "SMOKE BACKGROUND" && [ -z "${backgrounded:-}" ]; then
    backgrounded=1
    adb shell input keyevent KEYCODE_HOME
    echo "app sent to the background; waiting for Android's alarm"
    # The countdown notification: Oppo walking along the session's progress, then (a tick later) further on.
    sleep 4
    if adb shell dumpsys notification --noredact 2>/dev/null | grep -q " / 01:00"; then
      echo "SMOKE CHECK ok the notification shows the time done out of the session's length" | tee -a "$OUT/native-checks.txt"
    else echo "SMOKE CHECK FAIL the notification doesn't show time done / length" | tee -a "$OUT/native-checks.txt"; fi
    adb shell cmd statusbar expand-notifications; sleep 2
    adb exec-out screencap -p > "$OUT/07a-progress.png"
    adb shell cmd statusbar collapse
    sleep 16; adb shell cmd statusbar expand-notifications; sleep 2
    adb exec-out screencap -p > "$OUT/07b-progress-later.png"
    adb shell cmd statusbar collapse
    steps=$(adb logcat -d -s PomoOppo:I | grep -o "notification progress [0-9]*" | sort -u | wc -l)
    if [ "$steps" -ge 2 ]; then echo "SMOKE CHECK ok the notification's progress bar moves on ($steps steps)" | tee -a "$OUT/native-checks.txt"
    else echo "SMOKE CHECK FAIL the notification's progress bar didn't move ($steps steps)" | tee -a "$OUT/native-checks.txt"; fi
    rang=""
    for i in $(seq 1 60); do
      if adb shell dumpsys notification --noredact 2>/dev/null | grep -q "Pomodoro done!"; then rang=1; break; fi
      sleep 1
    done
    if [ -n "$rang" ]; then echo "SMOKE CHECK ok Android rang 'Pomodoro done!' with the app in the background" | tee -a "$OUT/native-checks.txt"
    else echo "SMOKE CHECK FAIL no 'Pomodoro done!' notification" | tee -a "$OUT/native-checks.txt"; fi
    adb shell cmd statusbar expand-notifications; sleep 2
    adb exec-out screencap -p > "$OUT/07-notification.png"
    adb shell cmd statusbar collapse; sleep 1
    adb shell am start -n $PKG/app.pomooppo.MainActivity   # tap back in
  fi
  if echo "$log" | grep -q "SMOKE DONE"; then
    echo "$log" | sed 's/.*SMOKE /SMOKE /' > "$OUT/report.txt"
    if echo "$log" | grep -q "SMOKE DONE PASSED" && ! grep -q FAIL "$OUT/native-checks.txt" 2>/dev/null; then status=0; fi
    break
  fi
  sleep 0.5
done
for f in 12-widget-running 13-widget-idle; do adb exec-out run-as $PKG cat "files/$f.png" > "$OUT/$f.png" 2>/dev/null || true; done
adb logcat -d > "$OUT/logcat.txt" 2>/dev/null || true
cat "$OUT/report.txt" 2>/dev/null; cat "$OUT/native-checks.txt" 2>/dev/null
[ $status -eq 0 ] && echo "ANDROID SMOKE TEST PASSED" || echo "ANDROID SMOKE TEST FAILED"
exit $status
