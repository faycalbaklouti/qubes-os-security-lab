#!/bin/bash
# gui-fuzz triage (runs inside the fuzz container): replay every campaign and pilot artifact on
# the builds it applies to and record one line per replay.
#   /camp   = out/ of the campaign (read-only)     /pilot = out-pilot/crashes (read-only)
#   /out    = triage output (worker-common.sh writes its X server logs to /out/logs)
set -u
H=/work/harness; B=/work/build; T=/out
mkdir -p $T/replay $T/decoded /run/qubes
ID=tri
. $H/worker-common.sh
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ) image=$U22_IMAGE" > $T/host.txt
: > $T/triage.tsv

sig() {
  local s
  s=$(grep -a -m1 -E "U22-(ASSERT|ABORT|UNINIT-OUT|CLIPBOARD|XSERVER|ZOMBIE)|SUMMARY: (AddressSanitizer|UndefinedBehaviorSanitizer)|ERROR: libFuzzer: timeout|runtime error:" "$1" | sed -E 's/0x[0-9a-f]{6,}/0xN/g; s/\(BuildId[^)]*\)//g' | cut -c1-210)
  [ -n "$s" ] || s="clean"
  printf '%s' "$s"
}
ms() { grep -a -o -m1 -E "Executed .* in [0-9]+ ms" "$1" | grep -o -E "[0-9]+ ms" | head -1; }

# replay_guid <build-tag> <kind main|r43> <variant> <wm 0|1> <file> <label> [extra-verbose]
replay_guid() {
  local TAG=$1 KIND=$2 VAR=$3 WM=$4 F=$5 LBL=$6 XV=${7:-0}
  set_variant $VAR
  export U22_BUILD=$KIND
  if [ "$WM" = 1 ]; then export U22_WM=1; else unset U22_WM; fi
  if [ "$XV" = 1 ]; then
    local a="${U22_GUID_ARGS:--q}"
    export U22_GUID_ARGS="$(echo " $a " | sed 's/ -q / /; s/ -v / /g') -v -v"
  fi
  start_x
  local t0=$(date +%s%N)
  timeout 100 $B/$TAG/guid_fuzz -detect_leaks=0 -timeout=60 "$F" > $T/replay/$LBL.log 2>&1
  local rc=$?
  local t1=$(date +%s%N)
  stop_x
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(basename $F)" daemon "$TAG" "$VAR" "wm=$WM" "rc=$rc" "wall_ms=$(( (t1 - t0) / 1000000 ))" "unit=$(ms $T/replay/$LBL.log)" "$(sig $T/replay/$LBL.log)" >> $T/triage.tsv
}

# replay_agent <build-tag> <variant> <file> <label>
replay_agent() {
  local TAG=$1 VAR=$2 F=$3 LBL=$4
  unset U22_AGENT_ARGS U22_AGENT_UINPUT U22_AGENT_WIPE
  case "$VAR" in
    default) ;;
    verbose) export U22_AGENT_ARGS="-v -v" ;;
    uinput)  export U22_AGENT_UINPUT=1 ;;
    wipe)    export U22_AGENT_WIPE=1 ;;
    nomod)   export U22_AGENT_ARGS="-M -c" ;;
    big)     ;;
  esac
  rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
  Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp -noreset >> $T/logs/xvfb-agent.log 2>&1 &
  local XP=$!
  for i in $(seq 1 200); do [ -S /tmp/.X11-unix/X1 ] && break; sleep 0.05; done
  local t0=$(date +%s%N)
  timeout 100 $B/$TAG/agent_fuzz -detect_leaks=0 -timeout=60 "$F" > $T/replay/$LBL.log 2>&1
  local rc=$?
  local t1=$(date +%s%N)
  kill $XP 2>/dev/null; wait $XP 2>/dev/null
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(basename $F)" agent "$TAG" "$VAR" "-" "rc=$rc" "wall_ms=$(( (t1 - t0) / 1000000 ))" "unit=$(ms $T/replay/$LBL.log)" "$(sig $T/replay/$LBL.log)" >> $T/triage.tsv
}

echo "################ daemon: campaign artifacts"
for F in /camp/crashes/mainwm*-* /camp/crashes/r43wm*-*; do
  [ -f "$F" ] || continue
  n=$(basename $F); tag=${n%%-*}; rest=${n#*-}; var=${rest%%-*}
  python3 $H/u22_decode.py $F > $T/decoded/$n.txt 2>&1
  # the build it was found on, the other release, and both with the tracker h03 patch; window-manager model on
  replay_guid mainwm2     main $var 1 $F "$n.mainwm2"
  replay_guid r43wm2      r43  $var 1 $F "$n.r43wm2"
  replay_guid v2-main-h03 main $var 1 $F "$n.main-h03"
  replay_guid v2-r43-h03  r43  $var 1 $F "$n.r43-h03"
  # same input without the window-manager model
  replay_guid mainwm2     main $var 0 $F "$n.mainwm2.nowm"
done

echo "################ daemon: pilot artifacts (found by earlier harness versions)"
for F in /pilot/*; do
  [ -f "$F" ] || continue
  n=$(basename $F); tag=${n%%-*}; rest=${n#*-}; var=${rest%%-*}
  python3 $H/u22_decode.py $F > $T/decoded/pilot-$n.txt 2>&1
  replay_guid mainwm2 main $var 0 $F "pilot-$n.mainwm2.nowm"
  replay_guid r43wm2  r43  $var 0 $F "pilot-$n.r43wm2.nowm"
  replay_guid mainwm2 main $var 1 $F "pilot-$n.mainwm2.wm"
  replay_guid r43wm2  r43  $var 1 $F "pilot-$n.r43wm2.wm"
done

echo "################ agent: campaign artifacts"
export ASAN_OPTIONS=detect_leaks=0:allocator_may_return_null=1:max_malloc_fill_size=1048576:detect_stack_use_after_return=1:strict_string_checks=1:symbolize=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1
for F in /camp/crashes/amainfix-* /camp/crashes/ar43fix-*; do
  [ -f "$F" ] || continue
  n=$(basename $F); rest=${n#*-}; var=${rest%%-*}
  python3 $H/u22_decode.py --agent $F > $T/decoded/$n.txt 2>&1
  for TAG in amain amainfix ar43 ar43fix v-amain-f01 v-ar43-f01; do
    replay_agent $TAG $var $F "$n.$TAG"
  done
done

echo "################ leak sites (return addresses logged by the allocation tracker)"
{
  for p in "main 0x542818" "main 0x542888" "r43 0x52af06" "r43 0x52af16" "mainwm 0x546558" "mainwm2 0x5469a8" "r43wm 0x52ec46" "r43wm2 0x52f096"; do
    set -- $p
    a=$(printf '0x%x' $(( $2 - 1 )))
    echo "== $1 $2"
    llvm-symbolizer --obj=$B/$1/guid_fuzz --inlines $a 2>&1 | head -8
  done
} > $T/leak-sites.txt 2>&1

echo "################ shipped binaries"
{
  ls -la /opt/shipped /opt/shipped/usr/bin 2>&1 | head -40
  cat /opt/shipped/*version* 2>/dev/null | head
  for b in /opt/shipped/usr/bin/qubes-guid; do
    echo "== $b"; sha256sum $b
    echo "assert strings: $(strings -a $b | grep -c 'rejected earlier')"
    strings -a $b | grep -m3 'rejected earlier'
    echo "imports __assert_fail: $(objdump -T $b 2>/dev/null | grep -c __assert_fail)"
  done
  rpm -qa 2>/dev/null | grep -i -E "qubes|xfwm4|xorg-x11-server|libX11-1|clang|compiler-rt" | sort
} > $T/shipped.txt 2>&1

echo "end=$(date -u +%FT%TZ)" >> $T/host.txt
touch $T/DONE
