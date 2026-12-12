#!/bin/bash
# End-to-end check of QubesOS/qubes-core-admin#1016 on a bare-metal Qubes OS 4.3 dom0.
# Variants (files under $P/<variant>/): main = installed package files (== upstream main),
# oldhead = PR head 09163b4f, new = PR head d70e16bf.
# Usage: run.sh setup|a|b|c|d|restore
set -u
P=/root/e2e/P
TPL=fedora-44-xfce
CLOCK=e2e-p-clock
CLIENTS="e2e-p-c1 e2e-p-c2 e2e-p-c3 e2e-p-c4 e2e-p-c5 e2e-p-c6"
DATE_RE='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2},[0-9]{9}\+00:00$'

say() { printf '\n### %s  [%s]\n' "$*" "$(date -u +%H:%M:%S)"; }

install_variant() {
    install -m 0755 "$P/$1/qubes.GetDate" /etc/qubes-rpc/qubes.GetDate
    install -m 0755 "$P/$1/qvm-sync-clock" /usr/bin/qvm-sync-clock
    echo "installed $1: $(sha256sum /etc/qubes-rpc/qubes.GetDate /usr/bin/qvm-sync-clock | awk '{print substr($1,1,12)}' | tr '\n' ' ')"
}

clock_mode() { # normal | slow | hang
    local i m
    for i in 1 2 3 4 5; do
        m=$(qvm-run -u root --pass-io "$CLOCK" "echo $1 > /run/e2e-mode; cat /run/e2e-mode" 2>/dev/null)
        [ "$m" = "$1" ] && break
        sleep 3
    done
    echo "clock qube mode: $m (wanted $1)"
    [ "$m" = "$1" ] || exit 1
}

stalled() { pgrep -fc "qrexec-client .*-d $CLOCK .*qubes.GetDate" || true; }

kill_stalled() {
    pkill -f "qrexec-client .*-d $CLOCK .*qubes.GetDate" 2>/dev/null
    qvm-run -q -u root "$CLOCK" 'pkill -f "sleep 100000"' 2>/dev/null
    sleep 1
}

# K concurrent real qrexec calls from each client qube, all qubes at once.
# Prints how many callers got a valid date.
callers() { # K timeout
    local k=$1 t=$2 q
    rm -f "$P"/res-*
    for q in $CLIENTS; do
        qvm-run -u root --pass-io "$q" "rm -f /tmp/o* /tmp/r*; for i in \$(seq $k); do ( timeout $t qrexec-client-vm @default qubes.GetDate+nanoseconds > /tmp/o\$i 2>/dev/null; echo \$? > /tmp/r\$i ) & done; wait; echo ok=\$(grep -lE '$DATE_RE' /tmp/o* | wc -l) rc=\$(cat /tmp/r* | sort | uniq -c | tr -s ' \n' ' ')" > "$P/res-$q" 2>&1 &
    done
    wait
}

summary() {
    local n=0 ok=0 q
    for q in $CLIENTS; do
        o=$(sed -n 's/^ok=\([0-9]*\).*/\1/p' "$P/res-$q"); ok=$((ok + ${o:-0}))
        echo "  $q: $(cat "$P/res-$q")"
    done
    echo "  TOTAL got a valid date: $ok"
}

case "$1" in
setup)
    say "versions"
    rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client qubes-core-qrexec-dom0 xen
    uname -r; cat /etc/qubes-release
    echo "gntalloc limit: $(cat /sys/module/xen_gntalloc/parameters/limit)"
    echo "clockvm before: '$(qubes-prefs clockvm)' ($(qubes-prefs | awk '$1=="clockvm"{print $2}'))"
    mkdir -p "$P/orig"
    cp -a /etc/qubes-rpc/qubes.GetDate /usr/bin/qvm-sync-clock "$P/orig/"
    sha256sum "$P"/orig/* "$P"/main/* "$P"/oldhead/* "$P"/new/*
    ls -la /run/qubes/ | grep -i -e getdate -e sync-clock || echo "no lock files in /run/qubes yet"
    say "create throwaway qubes"
    for q in $CLOCK $CLIENTS; do
        qvm-create -q --class AppVM --template $TPL --label red --prop netvm= "$q" && echo "created $q"
    done
    for q in $CLOCK $CLIENTS; do qvm-prefs "$q" memory 400; qvm-prefs "$q" maxmem 800; done
    for q in $CLOCK $CLIENTS; do qvm-start "$q" & done; wait
    qvm-ls --running --raw-list | grep e2e-p
    say "clock qube: qubes.GetDate wrapper with a mode switch (normal answers like stock)"
    qvm-run -u root --pass-io "$CLOCK" 'ls -l /etc/qubes-rpc/qubes.GetDate; cat /etc/qubes-rpc/qubes.GetDate'
    qvm-run -u root --pass-io "$CLOCK" 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/qubes.GetDate && chmod 755 /usr/local/etc/qubes-rpc/qubes.GetDate' <<'EOF'
#!/bin/sh
# e2e test wrapper: normal = stock service, slow = 0.6 s delay, hang = never answer
case "$(cat /run/e2e-mode 2>/dev/null)" in
    hang) exec sleep 100000 ;;
    slow) sleep 0.6 ;;
esac
exec /etc/qubes-rpc/qubes.GetDate "$@"
EOF
    clock_mode normal
    qubes-prefs clockvm $CLOCK; echo "clockvm now: $(qubes-prefs clockvm)"
    ;;
a)
    say "(a) healthy clock qube, 6 qubes x 10 calls at once (60 callers)"
    for mode in normal slow; do
        clock_mode $mode
        for v in main oldhead new; do
            install_variant $v
            s=$(date +%s%N)
            callers 10 150
            echo "variant=$v clock=$mode wall=$(( ($(date +%s%N) - s) / 1000000 )) ms"
            summary
        done
    done
    clock_mode normal
    ;;
b)
    say "(b) stalled clock qube (service never answers), 6 qubes x 5 calls at once (30 callers)"
    clock_mode hang
    for v in main oldhead new; do
        install_variant $v
        kill_stalled
        callers 5 70 &
        cpid=$!
        max=0; samples=""
        for t in $(seq 1 75); do
            sleep 1; n=$(stalled); [ "$n" -gt "$max" ] && max=$n
            case $t in 5|15|30|45|60|75) samples="$samples t=${t}s:$n";; esac
        done
        wait $cpid
        echo "variant=$v stalled dom0 qrexec-client for qubes.GetDate:$samples max=$max"
        echo "  dom0 qubes.GetDate processes still alive: $(pgrep -fc 'qubes-rpc/qubes.GetDate' || true)"
        summary
        kill_stalled
        echo "  after cleanup: $(stalled) stalled"
    done
    clock_mode normal
    ;;
c)
    say "(c) clockvm = dom0 (temporarily)"
    qubes-prefs clockvm dom0; echo "clockvm now: $(qubes-prefs clockvm)"
    for v in main oldhead new; do
        install_variant $v
        echo "-- qube calls qubes.GetDate (stderr of the dom0 service is in the journal)"
        since=$(date '+%Y-%m-%d %H:%M:%S')
        qvm-run -u root --pass-io e2e-p-c1 'out=$(qrexec-client-vm @default qubes.GetDate+nanoseconds); echo "rc=$? out=$out"'
        sleep 1
        journalctl --since "$since" --no-pager -q | grep -E "AssertionError|Traceback|qubes.GetDate" | tail -3
        echo "-- dom0 qvm-sync-clock (as cron runs it)"
        /usr/bin/qvm-sync-clock; echo "qvm-sync-clock rc=$?"
    done
    qubes-prefs clockvm $CLOCK; echo "clockvm back to: $(qubes-prefs clockvm)"
    ;;
d)
    say "(d) normal qvm-sync-clock with the healthy clock qube"
    clock_mode normal
    for v in main oldhead new; do
        install_variant $v
        s=$(date +%s%N); /usr/bin/qvm-sync-clock; rc=$?
        echo "variant=$v qvm-sync-clock rc=$rc took=$(( ($(date +%s%N) - s) / 1000000 )) ms"
    done
    echo "-- stalled clock qube: qvm-sync-clock"
    clock_mode hang
    for v in main new; do
        install_variant $v; kill_stalled
        s=$(date +%s%N); timeout 40 /usr/bin/qvm-sync-clock; rc=$?
        echo "variant=$v qvm-sync-clock rc=$rc (124 = still waiting after 40 s) took=$(( ($(date +%s%N) - s) / 1000000 )) ms stalled-left=$(stalled)"
        kill_stalled
    done
    clock_mode normal
    echo "-- single call from a qube with the new version (normal use)"
    install_variant new
    qvm-run -u root --pass-io e2e-p-c1 'qrexec-client-vm @default qubes.GetDate; qrexec-client-vm @default qubes.GetDate+nanoseconds'
    ls -l /run/qubes/qubes.GetDate.lock
    ;;
restore)
    say "restore"
    kill_stalled
    install -m 0755 "$P/orig/qubes.GetDate" /etc/qubes-rpc/qubes.GetDate
    install -m 0755 "$P/orig/qvm-sync-clock" /usr/bin/qvm-sync-clock
    sha256sum /etc/qubes-rpc/qubes.GetDate /usr/bin/qvm-sync-clock
    rpm -V qubes-core-dom0 | grep -e GetDate -e sync-clock || echo "rpm -V: GetDate and qvm-sync-clock match the package"
    qubes-prefs -D clockvm; echo "clockvm: '$(qubes-prefs clockvm)' ($(qubes-prefs | awk '$1=="clockvm"{print $2}'))"
    for q in $CLOCK $CLIENTS; do qvm-kill "$q" 2>/dev/null; done; sleep 3
    for q in $CLOCK $CLIENTS; do qvm-remove -f "$q" && echo "removed $q"; done
    rm -f /run/qubes/qubes.GetDate.lock /run/qubes/qvm-sync-clock.lock
    qvm-ls --raw-list; xl list
    ;;
esac
