#!/bin/bash
# Runs inside the calling test qube as root.
# usage: [TARGET=qube] load.sh MODE SECONDS WORKERS
#   kill: start a call whose service runs until the caller goes away, wait
#         until the service has answered (so TARGET has the vchan pages
#         mapped), then SIGKILL the caller; its exit unmaps the gntalloc
#         pages while the peer still maps them, so they go through
#         gnttab_add_deferred().
#   call: plain short calls that end normally, like sdwdate-gui's
#         ConnectCheck call in Whonix.
MODE=$1 DUR=$2 PAR=$3
TARGET=${TARGET:-peer}
end=$((SECONDS + DUR))
worker() {
    local i=$1 n=0 ok=0 f=/run/gnt-test.$1 line p
    rm -f "$f" "$f.in"
    mkfifo "$f" "$f.in"
    exec 4<>"$f.in"
    while [ "$SECONDS" -lt "$end" ]; do
        if [ "$MODE" = kill ]; then
            qrexec-client-vm "$TARGET" test.GnttabSleep <&4 >"$f" 2>>/run/gnt-test.err &
            p=$!
            if read -r -t 10 line <"$f" && [ "$line" = ready ]; then
                ok=$((ok + 1))
            fi
            kill -9 "$p" 2>/dev/null
            wait "$p" 2>/dev/null
        else
            if [ "$(echo x | qrexec-client-vm "$TARGET" test.GnttabEcho 2>>/run/gnt-test.err)" = ok ]; then
                ok=$((ok + 1))
            fi
        fi
        n=$((n + 1))
    done
    echo "worker $i iterations $n ok $ok"
}
for i in $(seq 1 "$PAR"); do
    worker "$i" &
done
wait
