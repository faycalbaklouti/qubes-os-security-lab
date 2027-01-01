#!/bin/bash
# Runs the part of the stubdomain init script that waits for PulseAudio, in
# a shell of the given kind, with a pactl stand-in that never answers or
# answers after a few tries.
#
# usage: init_pa_wait.sh INIT_SCRIPT {dead|slow}_pulseaudio_{dash|bash|busybox}
#
# The stubdomain runs BusyBox sh; the host busybox stands in for it. sleep is
# a no-op function so that the loop runs fast. A wait that never ends is cut
# off by timeout, which is the only use of time in this check.
set -u
init="$1"
scenario="$2"
kind="${scenario%%_pulseaudio_*}"
shell="${scenario##*_}"

case "$shell" in
    dash) sh_cmd=(dash) ;;
    bash) sh_cmd=(bash) ;;
    busybox) sh_cmd=(busybox sh) ;;
    *) echo "unknown shell '$shell'" >&2; exit 2 ;;
esac

run_dir="$(mktemp -d /tmp/init-pa-wait.XXXXXX)"
trap 'rm -rf "$run_dir"' EXIT

sed -n '/^# wait for pulseaudio startup just before starting qemu$/,/^fi$/p' "$init" >"$run_dir/wait.inc"
if ! grep -q 'pactl info' "$run_dir/wait.inc"; then
    echo "PulseAudio wait not found in $init" >&2
    exit 2
fi

{
    echo 'set -e'
    echo 'audio_model=hda-duplex'
    echo 'sleep() { :; }'
    case "$kind" in
        dead) echo 'pactl() { return 1; }' ;;
        slow)
            echo "pactl() { n=\$(cat '$run_dir/tries' 2>/dev/null || echo 0); echo \$((n + 1)) >'$run_dir/tries'; [ \"\$n\" -ge 5 ]; }"
            ;;
    esac
    cat "$run_dir/wait.inc"
    echo 'echo REACHED_QEMU'
} >"$run_dir/script.sh"

out="$(timeout 10 "${sh_cmd[@]}" "$run_dir/script.sh" 2>&1)"
rc=$?

case "$kind" in
    dead)
        if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ] && [[ "$out" != *REACHED_QEMU* ]]; then
            echo "PASS $scenario (init ended with status $rc)"
            exit 0
        fi
        echo "FAIL $scenario (status $rc, 124 means the wait never ended)"
        exit 1
        ;;
    slow)
        if [ "$rc" -eq 0 ] && [[ "$out" == *REACHED_QEMU* ]]; then
            echo "PASS $scenario"
            exit 0
        fi
        echo "FAIL $scenario (status $rc)"
        exit 1
        ;;
esac
