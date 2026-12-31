#!/bin/bash
# Runs qvc.WebcamDetach, receiver/destroy.py and receiver/qubes-video-companion
# of qubes-video-companion against stand-ins for QubesDB, the v4l2loopback
# control device, notify-send and qrexec-client-vm.
#
# webcam.py records in QubesDB which qube it streams to and clears the entry
# when it exits. dom0 reads the entry to tell where a webcam is attached.
# qvc.WebcamDetach has to clear the entry itself when the process is gone, and
# it has to wait for a running process to exit, because the process clears the
# entry then.
#
# destroy.py removes a v4l2loopback device and waits while a viewer keeps it
# open, telling the user with notify-send. Without notify-send it has to wait
# all the same.
#
# The fake webcam.py of the detach cases runs as "python3 .../webcam.py" like
# the real one, so that its command line has NUL bytes between the arguments.
# It tells the harness over a FIFO that it is running. When it gets SIGTERM it
# either takes 0.5 s to exit and leaves a marker file, as a process that needs
# time to clean up, or ignores the signal. The case "a process of another
# user" needs root and runuser, and is left out without them.
#
# The receiver script takes the qube and the qrexec argument from
# --instance-arg, the form <qube>[+<qrexec argument>] that systemd passes.
#
# usage: scripts.sh CHECKOUT [GROUP]
#   CHECKOUT is a checkout of qubes-video-companion. It is only read.
#   GROUP is one of
#     detach     qvc.WebcamDetach
#     destroy    receiver/destroy.py
#     receiver   --instance-arg of receiver/qubes-video-companion
#     all        every group (default)
#
# Exit status: 0 if every case passes, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT [GROUP]}"
group="${2:-all}"
checkout="$(cd "$checkout" && pwd)"
# files that the user nobody has to read get the usual modes
umask 022
tmp="$(cd "$(mktemp -d)" && pwd -P)" || exit 2
fake_pid=
cleanup() {
    [[ -n "$fake_pid" ]] && kill -KILL "$fake_pid" 2> /dev/null
    rm -rf "$tmp"
}
trap cleanup EXIT
# the case of a process of another user runs the script as that user
chmod 755 "$tmp"

failures=0
check() {
    local name="$1" want="$2" got="$3"
    if [[ "$got" == "$want" ]]; then
        echo "PASS $name"
    else
        echo "FAIL $name: got \"$got\", want \"$want\""
        failures=$((failures + 1))
    fi
}

python="$(command -v python3)"
mkdir -p "$tmp/bin" "$tmp/run/qubes" "$tmp/receiver" "$tmp/nobin"
cat > "$tmp/bin/qubesdb-write" <<'EOF'
#!/bin/sh
echo "$*" >> "$FAKE_QUBESDB_LOG"
EOF
cat > "$tmp/bin/notify-send" <<'EOF'
#!/bin/sh
echo "$*" >> "$FAKE_NOTIFY_LOG"
EOF
cat > "$tmp/bin/qrexec-client-vm" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$FAKE_QREXEC_LOG"
EOF
printf '#!/bin/sh\necho /dev/video7\n' > "$tmp/receiver/setup.py"
printf '#!/bin/sh\nexit 0\n' > "$tmp/receiver/destroy.py"
chmod +x "$tmp"/bin/* "$tmp"/receiver/*
sed -e "s#/run/qubes#$tmp/run/qubes#g" "$checkout/qubes-rpc/services/qvc.WebcamDetach" > "$tmp/qvc.WebcamDetach"
sed -e "s#/usr/share/qubes-video-companion/receiver#$tmp/receiver#g" "$checkout/receiver/qubes-video-companion" > "$tmp/qubes-video-companion"

# run_detach PORT: qvc.WebcamDetach with the port id PORT. The status is in
# $rc and what it wrote to QubesDB in $qubesdb.
run_detach() {
    : > "$tmp/qubesdb.log"
    FAKE_QUBESDB_LOG="$tmp/qubesdb.log" PATH="$tmp/bin:$PATH" sh "$tmp/qvc.WebcamDetach" "$1" > "$tmp/detach.out" 2>&1
    rc=$?
    qubesdb="$(cat "$tmp/qubesdb.log")"
}

# start_webcam MODE: starts the fake webcam.py in the background (pid in $pid)
# once it runs. MODE is plain (SIGTERM ends it), slow (it exits 0.5 s after
# SIGTERM and writes $tmp/exited) or ignore (SIGTERM does nothing).
start_webcam() {
    rm -f "$tmp/ready" "$tmp/exited"
    mkfifo "$tmp/ready"
    cat > "$tmp/webcam.py" <<'EOF'
import signal
import sys
import time

mode, ready, exited = sys.argv[1:4]


def terminate(*_):
    time.sleep(0.5)
    with open(exited, "w") as f:
        f.write("exited")
    sys.exit(0)


if mode == "slow":
    signal.signal(signal.SIGTERM, terminate)
elif mode == "ignore":
    signal.signal(signal.SIGTERM, signal.SIG_IGN)
with open(ready, "w") as f:
    f.write("x\n")
time.sleep(60)
EOF
    "$python" "$tmp/webcam.py" "$1" "$tmp/ready" "$tmp/exited" &
    pid=$!
    fake_pid=$pid
    # opening the FIFO for reading and writing does not wait for the fake
    exec 3<> "$tmp/ready"
    read -r -t 30 -u 3 _ || { echo "FAIL the fake webcam.py did not start"; failures=$((failures + 1)); }
    exec 3>&-
}

group_detach() {
    local pidfile="$tmp/run/qubes/qvc-webcam-dev-video0"

    start_webcam plain
    echo "$pid" > "$pidfile"
    run_detach dev-video0
    wait "$pid"
    check "a running process: it is terminated" "143" "$?"
    fake_pid=
    check "a running process: the detach succeeds" "0" "$rc"
    check "a running process: it clears QubesDB itself, so the script does not" "" "$qubesdb"

    start_webcam slow
    echo "$pid" > "$pidfile"
    run_detach dev-video0
    check "a process that needs time to exit: the detach succeeds" "0" "$rc"
    check "a process that needs time to exit: it has exited when the detach returns" "exited" \
        "$(cat "$tmp/exited" 2> /dev/null)"
    wait "$pid"
    fake_pid=

    if [[ "$(id -u)" -eq 0 ]] && command -v runuser > /dev/null && id nobody > /dev/null 2>&1; then
        start_webcam plain
        echo "$pid" > "$pidfile"
        # nobody has to see the command line of the process in /proc (not with hidepid)
        if runuser -u nobody -- grep -q webcam.py "/proc/$pid/cmdline" 2> /dev/null; then
            runuser -u nobody -- sh "$tmp/qvc.WebcamDetach" dev-video0 > "$tmp/detach.out" 2>&1
            rc=$?
            check "a process of another user: the detach fails at once, without waiting" "1 not-permitted no" \
                "$rc $(grep -q 'not permitted' "$tmp/detach.out" && echo not-permitted || echo other) $(grep -q 'Timeout waiting' "$tmp/detach.out" && echo yes || echo no)"
        fi
        kill -KILL "$pid"
        wait "$pid" 2> /dev/null
        fake_pid=
    fi

    start_webcam ignore
    echo "$pid" > "$pidfile"
    run_detach dev-video0
    check "a process that ignores SIGTERM: the detach fails" "1" "$rc"
    check "a process that ignores SIGTERM: the detach says why" "Timeout waiting for QVC process (PID $pid) to exit" \
        "$(cat "$tmp/detach.out")"
    kill -KILL "$pid"
    wait "$pid" 2> /dev/null
    fake_pid=

    true &
    pid=$!
    wait "$pid"
    echo "$pid" > "$pidfile"
    run_detach dev-video0
    check "a process that is gone: the detach fails" "1" "$rc"
    check "a process that is gone: the pid file is removed" "no" "$([[ -e "$pidfile" ]] && echo yes || echo no)"
    check "a process that is gone: the entry of the webcam is cleared" \
        "/webcam-devices/dev-video0/connected-to  /webcam-devices " "$qubesdb"

    rm -f "$pidfile"
    run_detach dev-video0
    check "no pid file: the detach succeeds" "0" "$rc"

    run_detach dev-video1
    check "an unsupported port: the status is 2" "2" "$rc"
}

# destroy_status BIN_DIR: runs destroy.py for /dev/video7 with a device that
# is busy once, with BIN_DIR as the whole PATH. It prints the status of
# destroy.py, the number of removal attempts and the number of sleeps.
destroy_status() {
    PATH="$1" FAKE_NOTIFY_LOG="$tmp/notify.log" "$python" - "$checkout" <<'EOF'
import errno
import importlib.util
import os
import sys

spec = importlib.util.spec_from_file_location(
    "destroy", sys.argv[1] + "/receiver/destroy.py"
)
destroy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(destroy)

calls = {"removals": 0, "sleeps": 0}
real_open = os.open


def fake_ioctl(fd, request, arg):
    calls["removals"] += 1
    if calls["removals"] == 1:
        raise OSError(errno.EBUSY, "Device or resource busy")


def fake_sleep(seconds):
    calls["sleeps"] += 1


destroy.os.open = lambda path, flags: real_open("/dev/null", os.O_RDONLY)
destroy.fcntl.ioctl = fake_ioctl
destroy.time.sleep = fake_sleep
status = 0
try:
    destroy.unregister_device(7)
except Exception:
    status = 1
print(status, calls["removals"], calls["sleeps"])
EOF
}

group_destroy() {
    : > "$tmp/notify.log"
    check "notify-send missing: the removal is retried and succeeds" "0 2 1" \
        "$(destroy_status "$tmp/nobin" 2> /dev/null)"

    : > "$tmp/notify.log"
    check "notify-send present: the removal is retried and succeeds" "0 2 1" \
        "$(destroy_status "$tmp/bin" 2> /dev/null)"
    check "notify-send present: it is called once" "1" "$(wc -l < "$tmp/notify.log" | tr -d ' ')"
}

# run_receiver ARGS...: runs receiver/qubes-video-companion with ARGS. The
# status is in $rc, the qrexec service and the qube it calls in $service and
# $qube.
run_receiver() {
    : > "$tmp/qrexec.log"
    FAKE_QREXEC_LOG="$tmp/qrexec.log" PATH="$tmp/bin:$PATH" bash "$tmp/qubes-video-companion" "$@" > /dev/null 2>&1
    rc=$?
    service="$(grep '^qvc\.' "$tmp/qrexec.log" | tr '\n' ' ')"
    qube="$(grep -A1 '^--$' "$tmp/qrexec.log" | tail -n 1)"
}

group_receiver() {
    run_receiver --instance-arg='work+1280+720+30' webcam
    check "instance argument with a resolution: the receiver succeeds" "0" "$rc"
    check "instance argument with a resolution: the qube" "work" "$qube"
    check "instance argument with a resolution: the qrexec argument" "qvc.Webcam+1280+720+30 " "$service"

    run_receiver --instance-arg='work+' webcam
    check "instance argument with an empty argument: the receiver succeeds" "0" "$rc"
    check "instance argument with an empty argument: the qrexec argument" "qvc.Webcam+ " "$service"

    run_receiver --instance-arg='work' webcam
    check "instance argument without a plus sign: the receiver succeeds" "0" "$rc"
    check "instance argument without a plus sign: the qube" "work" "$qube"
    check "instance argument without a plus sign: the qrexec argument is empty" "qvc.Webcam+ " "$service"

    run_receiver --resolution=1280x720x30 webcam work
    check "a resolution option: the receiver succeeds" "0" "$rc"
    check "a resolution option: the qrexec argument" "qvc.Webcam+1280+720+30 " "$service"
}

case "$group" in
    detach | destroy | receiver) "group_$group" ;;
    all) group_detach; group_destroy; group_receiver ;;
    *) echo "unknown group: $group"; exit 2 ;;
esac

[[ "$failures" -eq 0 ]]
