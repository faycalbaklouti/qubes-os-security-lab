#!/bin/bash
# End-to-end arms for arkenoi/qubes-dispvm-fetch#2 in dom0 (run as root; the tool itself runs as the dom0 user).
# Inputs in /root/proof: qdf-stock (main 1cb87db), qdf-final (branch head), qdf-reverted (branch head with the fix reverted).
set -u
R=/root/proof
W=/home/user/proof
IP=$(qvm-prefs server ip)
FILE_URL=http://$IP:8000/artifact.txt
GIT_URL=http://$IP:8000/cgi-bin/git/sample.git
AUTO_URL=http://$IP:8000/cgi-bin/git/sample
echo "=== arkenoi/qubes-dispvm-fetch#2 end-to-end run ==="
echo "date (UTC): $(date -u +%FT%TZ)"
echo "host: bare-metal Qubes OS $(cat /etc/qubes-release 2>/dev/null) dom0, boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(xen_version|release) '
rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-qrexec-dom0
qvm-run -p server 'rpm -q git-core curl python3' 2>&1
rm -rf $W; mkdir -p $W; for s in stock final reverted; do cp $R/qdf-$s $W/; done; chown -R user:user $W; chmod 755 $W/qdf-*
(cd $W && sha256sum qdf-stock qdf-final qdf-reverted)
qvm-run -p server 'cd ~/srv/git && ln -sfn sample.git sample && sha256sum ~/srv/artifact.txt && git ls-remote http://127.0.0.1:8000/cgi-bin/git/sample'
EXPECTED=$(qvm-run -p server 'sha256sum ~/srv/artifact.txt' | cut -c1-64)
echo "file URL: $FILE_URL (expected sha256 $EXPECTED)"
echo "git URL:  $GIT_URL"
echo "auto URL: $AUTO_URL"
run() {  # label script dispvm-template args...
    local label=$1 script=$2 dvm=$3; shift 3
    local out=$W/out-$label
    mkdir -p "$out"; chown user:user "$out"
    echo
    echo "--- $label: $script, disposable from $dvm ---"
    echo "\$ qubes-dispvm-fetch --dispvm $dvm --dest $out $*"
    (cd $W && runuser -u user -- ./$script --dispvm "$dvm" --dest "$out" "$@" 2>&1); echo "exit code: $?"
    echo "files in dom0 under $out:"
    find "$out" -mindepth 1 -printf '%M %u %6s %P\n' | sort -k4
}
run before qdf-stock dvm-compromised --allow-http --sha256 "$EXPECTED" "$FILE_URL"
run after qdf-final dvm-compromised --allow-http --sha256 "$EXPECTED" "$FILE_URL"
run reverted qdf-reverted dvm-compromised --allow-http --sha256 "$EXPECTED" "$FILE_URL"
run normal-sha256 qdf-final dvm-clean --allow-http --sha256 "$EXPECTED" "$FILE_URL"
run normal-git qdf-final dvm-clean --allow-http "$GIT_URL"
run normal-auto qdf-final dvm-clean --allow-http "$AUTO_URL"
echo
echo "sha256 of the fetched files in dom0:"
find $W/out-normal-sha256 -type f -exec sha256sum {} +
echo
echo "disposables left from these runs (expect none):"
qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep -E "^disp[0-9]+\|DispVM\|dvm-(clean|compromised)$" || echo none
echo "=== done $(date -u +%FT%TZ) ==="
