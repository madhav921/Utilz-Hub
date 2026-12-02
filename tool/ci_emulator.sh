#!/usr/bin/env bash
# Runs inside the Android emulator job in CI.
#  1. Installs the R8-minified *release* APK, launches it and checks it stays alive.
#  2. Runs a monkey (random input) stress test against the release build.
#  3. Runs the Flutter integration test suite (every tool + Play screenshots).
# Results go to emu/ (logs, screenshots, RESULT.txt).
set +e
PKG=com.madhavp.utilzhub
APK=build-out/app-release-testsigned.apk
mkdir -p emu/logs emu/screenshots
FAIL=0
log() { echo "$*" | tee -a emu/RESULT.txt; }

# Clean status bar for screenshots
adb shell settings put global sysui_demo_allowed 1
adb shell am broadcast -a com.android.systemui.demo -e command enter >/dev/null
adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 0930 >/dev/null
adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false >/dev/null
adb shell am broadcast -a com.android.systemui.demo -e command network -e wifi show -e level 4 >/dev/null
adb shell am broadcast -a com.android.systemui.demo -e command notifications -e visible false >/dev/null

# ── 1. Release APK smoke test ───────────────────────────────
if [ -f "$APK" ]; then
  adb logcat -c
  adb install -r "$APK" > emu/logs/install_release.txt 2>&1
  log "release_install: $(tail -1 emu/logs/install_release.txt)"
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 10
  PID=$(adb shell pidof $PKG)
  if [ -n "$PID" ]; then log "release_launch: OK (pid $PID)"; else log "release_launch: FAILED"; FAIL=1; fi
  adb exec-out screencap -p > emu/screenshots/release_launch.png

  # ── 2. Monkey stress test (release build) ─────────────────
  adb shell monkey -p $PKG -s 42 --throttle 120 --pct-syskeys 0 --pct-anyevent 0 \
      --ignore-security-exceptions -v 1500 > emu/logs/monkey.txt 2>&1
  if grep -q "Monkey finished" emu/logs/monkey.txt; then log "monkey_1500_events: OK"; else log "monkey_1500_events: CRASH/ANR"; FAIL=1; fi
  adb exec-out screencap -p > emu/screenshots/release_after_monkey.png
  adb logcat -d > emu/logs/logcat_release.txt
  CRASHES=$(grep -cE "FATAL EXCEPTION|ANR in $PKG|Fatal signal" emu/logs/logcat_release.txt)
  log "release_logcat_crashes: $CRASHES"
  [ "$CRASHES" != "0" ] && FAIL=1
  grep -E "flutter|E/flutter" emu/logs/logcat_release.txt | grep -iE "exception|error" | head -50 > emu/logs/flutter_errors_release.txt
  log "release_flutter_error_lines: $(wc -l < emu/logs/flutter_errors_release.txt)"
  adb uninstall $PKG >/dev/null 2>&1
else
  log "release_apk: MISSING (build failed?)"; FAIL=1
fi

# ── 3. Integration tests + screenshots ─────────────────────
adb logcat -c
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart -d emulator-5554 \
  > emu/logs/integration_test.txt 2>&1
RC=$?
adb logcat -d > emu/logs/logcat_integration.txt
if [ $RC -eq 0 ]; then log "integration_test: PASSED"; else log "integration_test: FAILED (rc=$RC)"; FAIL=1; fi
ls emu/screenshots >> emu/RESULT.txt

exit $FAIL
