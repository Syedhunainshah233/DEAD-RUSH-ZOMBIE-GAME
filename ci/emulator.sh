#!/bin/bash
# Starts an Android emulator on the build machine, plays a little and takes pictures.
# This build uses Google's own sample ad units ("emulator_test"), never the real ones.
set -x
PKG=com.syedtechdevelopers.deadrushzombiegame
SDK="$ANDROID_HOME"; IMG="system-images;android-34;google_apis;x86_64"
mkdir -p shots "$HOME/.android/avd"
export ANDROID_USER_HOME="$HOME/.android" ANDROID_AVD_HOME="$HOME/.android/avd"
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules
sudo udevadm control --reload-rules; sudo udevadm trigger --name-match=kvm
yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" "emulator" "$IMG" > /dev/null
echo no | "$SDK/cmdline-tools/latest/bin/avdmanager" create avd -f -n t -k "$IMG" -d pixel_6
ADBX="$SDK/platform-tools/adb"
ADB() { timeout 60 "$ADBX" "$@"; }
(cd android/build 2>/dev/null && ./gradlew --stop) || true      # free the memory used by the APK build
start_phone() {
  "$SDK/emulator/emulator" -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu ${GPU:-swiftshader_indirect} -memory 3072 -cores 3 >> emulator.log 2>&1 &
  EMU=$!
  timeout 300 "$ADBX" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done' || return 1
  sleep 10
  ADB shell settings put global window_animation_scale 0
  ADB shell settings put secure immersive_mode_confirmations confirmed
  ADB logcat -G 16M; ADB logcat -c
}
# keeps the log of the game; if the emulator itself died it says so and starts it again
note() {
  echo "== $1" >> emulator-game.log
  ADB logcat -d 2>/dev/null | grep -E "godot|Godot|FATAL|AndroidRuntime|poing|test device|DEBUG  |lowmemorykiller" | grep -v "GMA Debug" | tail -250 >> emulator-game.log
  if kill -0 $EMU 2>/dev/null && ADB shell true; then return 0; fi
  echo "EMULATOR ITSELF STOPPED after: $1" | tee -a emulator-game.log shots/alive.txt; free -m >> emulator-game.log
  kill -9 $EMU 2>/dev/null; sleep 5; start_phone
}
start_phone || exit 1
ADB install -r test/DeadRushTest.apk || exit 1
W=2400; H=1080      # the taps below are in thousandths of the screen
shot() { ADB exec-out screencap -p > "shots/$1.png"; [ -s "shots/$1.png" ] || rm -f "shots/$1.png"; }
tap() { ADB shell input tap $(( W * $1 / 1000 )) $(( H * $2 / 1000 )); }
run() { ADB shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; }
# "isn't responding" box: say why (reason, what the game was doing), then press Wait
hung() {
  ADB shell dumpsys window | grep -q "Not Responding" || return 1
  echo "NOT RESPONDING: $1" | tee -a shots/alive.txt; shot "$1_hung"
  { echo "== NOT RESPONDING $1"; ADB logcat -d | grep -E -A 40 "ActivityManager: ANR in" | tail -60
    ADB root > /dev/null; sleep 3; ADB shell 'cat $(ls -t /data/anr/* | head -1)' > anr.txt; grep -E -A 45 '^"main"' anr.txt | head -60; grep -E -A 30 '^"(GLThread|Chrome_InProcGpu|CrRendererMain)' anr.txt | head -120; } >> shots/anr.log 2>&1
  tap 325 620; sleep 3; return 0
}
alive() { hung "$1" && return; ADB shell dumpsys activity activities | grep -E "ResumedActivity" | grep -q $PKG && echo "GAME RUNNING: $1" | tee -a shots/alive.txt; }
hold() { ADB shell input swipe $(( W * $1 / 1000 )) $(( H * $2 / 1000 )) $(( W * $1 / 1000 + 2 )) $(( H * $2 / 1000 )) $3; }
save() { ADB shell am force-stop $PKG; echo "$1" > save.json; ADB push save.json /data/local/tmp/save.json; ADB shell "run-as $PKG sh -c 'cat /data/local/tmp/save.json > files/save_v2.json'"; rm save.json; }
mem() { ADB shell dumpsys meminfo $PKG | grep -E "TOTAL PSS|Graphics:|Native Heap:|GL mtrack" | head -4 | sed "s/^/$1 /" | tee -a shots/mem.txt; }
# an ad is a screen of its own, so the phone itself can tell when one is open
ad_on() { ADB shell dumpsys activity activities | grep -E "ResumedActivity" | grep -q AdActivity; }
ad_wait() { for _ in $(seq $(( $2 / 2 ))); do if ad_on; then sleep 4; shot "$1"; echo "AD SHOWN: $1" | tee -a shots/alive.txt; return 0; fi; sleep 2; done; shot "$1"; echo "NO AD: $1" | tee -a shots/alive.txt; return 1; }
ad_close() {
  for i in 1 2 3 4 5 6 7 8 9; do
    ad_on || { echo "AD CLOSED: $1" | tee -a shots/alive.txt; return; }
    hung "$1"
    case $(( i % 3 )) in 1) ADB shell input keyevent 4;; 2) tap 975 57;; 0) tap 25 57;; esac
    sleep 4
  done
  shot "$1_stuck"; echo "AD NOT CLOSED: $1" | tee -a shots/alive.txt
}
# START and DRIVE: the match at once, no ad
no_ad() { if ad_on; then echo "AD WHERE NONE BELONGS: $1" | tee -a shots/alive.txt; shot "$1_wrong"; ad_close "$1"; else echo "NO AD, AS IT SHOULD BE: $1" | tee -a shots/alive.txt; fi; }
play() { tap 164 649; sleep 6; no_ad "$1"; }
# 1. first launch: no ad on the way in, home page with the banner, START, a match, its result, GARAGE, an ad
run; sleep 14; shot a1_open; sleep 14; shot a2_home; alive "home page"; mem home
play a3_start; shot a3_match; hold 952 890 9000 & sleep 6; shot a4_driving; wait $!; sleep 1; hold 952 890 14000; sleep 110; shot a5_result; no_ad "first result page"; alive "first match"      # the emulator runs the game about five times slower
for _ in 1 2 3 4 5; do tap 407 866; sleep 2; if ad_wait a6_garage_ad 20; then ad_close a6_garage_ad; break; fi; done; sleep 4; shot a7_garage; alive "result, ad, garage"
note "first launch and match"
# 2. later launch on level 5: app open ad, home page, level cards, START, match, result, DRIVE AGAIN, ad, match
save '{"v":5,"money":900000,"runs":7,"stage":4,"open":5,"cars":5,"levels":[{},{},{},{},{"best":1300,"checkpoints":1,"start":0,"car":4}],"mute":false,"rich":true}'
for n in 1 2 3 4 5; do run; sleep 8; ad_wait b1_app_open$n 50 && ad_close b1_app_open$n; [ $n = 5 ] || ADB shell am force-stop $PKG; sleep 3; done; sleep 3; shot b2_home; alive "second launch"; mem home5
tap 140 776; sleep 3; shot b3_levels; ADB shell input keyevent 4; sleep 3
play b4_start; hold 952 890 45000; shot b4_level5; mem level5
sleep 75; shot b6_result; no_ad "level 5 result page"; alive "match, result"
for _ in 1 2; do tap 592 866; sleep 2; if ad_wait b7_again_ad 40; then ad_close b7_again_ad; break; fi; done; sleep 4; shot b8_again; alive "drive again, ad, match"
ADB shell input keyevent 4; sleep 2; shot b9_pause; tap 442 600; sleep 4
note "level 5, ads"
# 3. garage and its rewarded ad, then DRIVE
shot c1_garage; tap 547 231
if ad_wait c2_reward 20; then sleep 35; shot c3_reward; ad_close c2_reward; fi; sleep 4; shot c4_garage; alive "garage"
tap 810 911; sleep 6; no_ad "garage drive"; shot c6_drive; alive "drive from the garage"
note "garage"
# 4. no internet: the game must still open and play
ADB shell am force-stop $PKG; ADB shell svc wifi disable; ADB shell svc data disable; sleep 3
run; sleep 16; shot d1_offline; tap 164 649; sleep 9; shot d2_offline; alive "no internet"
ADB shell svc wifi enable; ADB shell svc data enable
# 5. every level opens
for l in 0 1 2 3; do
  save "{\"v\":5,\"money\":5000,\"runs\":1,\"stage\":$l,\"open\":5,\"cars\":5,\"levels\":[],\"mute\":false,\"rich\":true}"
  run; sleep 13; play e$((l + 1))_start; hold 952 890 6000; shot e$((l + 1))_level; mem level$((l + 1)); alive "level $((l + 1))"
done
note "levels"
ADB emu kill || true
cat shots/alive.txt; grep -q "GAME RUNNING: level 4" shots/alive.txt
