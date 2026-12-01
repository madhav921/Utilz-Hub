#!/usr/bin/env bash
set +e
API=$1
APKNAME=$2
PKG=com.madhavp.utilzhub
APK=signed/$APKNAME.apk
mkdir -p result
R=result/RESULT_api$API.txt
adb install "$APK" > result/install_api$API.txt 2>&1
echo "install: $(tail -1 result/install_api$API.txt)" | tee -a $R
adb shell dumpsys package $PKG | grep -E "versionName|versionCode|minSdk|targetSdk" | head -5 | tee -a $R
adb logcat -c
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
sleep 12
PID=$(adb shell pidof $PKG)
[ -n "$PID" ] && echo "launch: OK pid $PID" | tee -a $R || echo "launch: FAILED" | tee -a $R
adb exec-out screencap -p > result/launch_api$API.png
adb shell monkey -p $PKG -s 7 --throttle 100 --pct-syskeys 0 --ignore-security-exceptions -v 2000 > result/monkey_api$API.txt 2>&1
grep -q "Monkey finished" result/monkey_api$API.txt && echo "monkey_2000: OK" | tee -a $R || echo "monkey_2000: CRASH/ANR" | tee -a $R
adb exec-out screencap -p > result/after_monkey_api$API.png
adb logcat -d > result/logcat_api$API.txt
C=$(grep -cE "FATAL EXCEPTION|ANR in $PKG|Fatal signal" result/logcat_api$API.txt)
echo "crashes_in_logcat: $C" | tee -a $R
grep -q "launch: OK" $R && grep -q "monkey_2000: OK" $R && [ "$C" = "0" ]
