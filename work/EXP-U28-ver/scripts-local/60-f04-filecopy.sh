#!/bin/bash
# EXP-U28-ver finding 04: rpc-policy.rst shows its example as /etc/qubes-rpc/policy/qubes.FileCopy (qubes-doc main 43dfee9c).
# Three arms on Qubes OS 4.3.2: the page's file as written, the patched page's rules, the page's file again; plus the name-only fix.
set -u
. /root/u28v/lib.sh
W1=mytcp-service; W2=mytcp-service-bis; OTHER=untrusted
LEGACY=/etc/qubes-rpc/policy; NEW=/etc/qubes/policy.d/30-user.policy
decide() { python3 /root/u28v/pol.py "$@" 2>/dev/null | sed -e 's/^/    /'; }
decide_all() {
  local svc=$1
  decide "$svc+ $W1 $W2" "$svc+ $W1 $OTHER" "$svc+ $OTHER $W1" "$svc+ $W1 @default"
}
copy() {
  local src=$1 dst=$2 name=f04-$RANDOM.txt
  echo "--- [user@$src]$ qvm-copy-to-vm $dst $name"
  timeout 100 qvm-run -p --no-gui $src "echo hello > /tmp/$name; qvm-copy-to-vm $dst /tmp/$name; echo \"[exit \$?]\"" </dev/null 2>&1 | tr -d '\r' | sed -e 's/^/    /'
  timeout 60 qvm-run -p --no-gui $dst "ls ~/QubesIncoming/$src/$name 2>/dev/null && echo arrived || echo 'not there'" </dev/null 2>&1 | sed -e "s/^/    in $dst: /"
}
journal() { journalctl -b --since "$T0" --no-pager -o cat 2>/dev/null | grep -E "qubes.File[Cc]opy" | sed -e 's/^/    dom0 journal: /' | tail -6; }
page_file() {
  printf '%s\n' '@tag:work   @default    ask' '@tag:work   @tag:work   allow' '@tag:work   @anyvm      deny' '@anyvm      @tag:work   deny' '@anyvm      @anyvm      ask' > "$1"
  echo "--- $1:"; sed -e 's/^/    /' "$1"
}
echo "== F04 dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-qrexec-dom0
for q in $W1 $W2 $OTHER; do ready $q || { echo "ABORT: $q not ready"; exit 3; }; done
qvm-tags $W1 add work; qvm-tags $W2 add work
echo "qubes tagged work: $W1, $W2; not tagged: $OTHER"

hdr "0. what Qubes OS 4.3.2 ships"
echo "--- default rule:"; grep -n "^qubes.Filecopy" /etc/qubes/policy.d/90-default.policy
echo "--- $LEGACY:"; ls -A $LEGACY
echo "--- service name the file-copy tools in a qube call, and the service file in the target:"
timeout 60 qvm-run -p --no-gui $W1 'grep -h -o -E "qubes\.File[A-Za-z]+" /usr/bin/qvm-copy /usr/bin/qvm-copy-to-vm /usr/bin/qvm-move /usr/lib/qubes/qvm-copy-to-vm.gnome 2>/dev/null | sort | uniq -c; ls /etc/qubes-rpc/ | grep -i filecopy' </dev/null 2>&1 | sed -e 's/^/    /'
echo "--- decisions with no user policy:"; decide_all qubes.Filecopy

hdr "ARM A: the page's file as written, $LEGACY/qubes.FileCopy"
page_file $LEGACY/qubes.FileCopy; sleep 3
echo "--- decisions for the service the tools call (qubes.Filecopy); the page says: allow, deny, deny, ask with only work qubes offered"
decide_all qubes.Filecopy
echo "--- the file is read, but only for a service with exactly that name (qubes.FileCopy):"
decide_all qubes.FileCopy
T0=$(date '+%Y-%m-%d %H:%M:%S')
copy $W1 $W2
copy $W1 $OTHER
journal

hdr "ARM B: the patched page's rules in $NEW (R4.1+ format, qubes.Filecopy)"
rm -f $LEGACY/qubes.FileCopy
printf '%s\n' 'qubes.Filecopy  *  @tag:work  @default   ask' 'qubes.Filecopy  *  @tag:work  @tag:work  allow' 'qubes.Filecopy  *  @tag:work  @anyvm     deny' 'qubes.Filecopy  *  @anyvm     @tag:work  deny' > $NEW
echo "--- $NEW:"; sed -e 's/^/    /' $NEW
qubes-policy-lint $NEW; echo "[qubes-policy-lint exit $?]"
sleep 3
decide_all qubes.Filecopy
T0=$(date '+%Y-%m-%d %H:%M:%S')
copy $W1 $W2
copy $W1 $OTHER
copy $OTHER $W1
journal
echo "--- the page's remark: with the first row commented out, qvm-copy without a target is refused"
sed -i -e '1s/^/#/' $NEW; sleep 3; decide "qubes.Filecopy+ $W1 @default"; sed -i -e '1s/^#//' $NEW

hdr "ARM C: patch reverted, the page's file again"
rm -f $NEW; page_file $LEGACY/qubes.FileCopy; sleep 3
decide_all qubes.Filecopy
T0=$(date '+%Y-%m-%d %H:%M:%S')
copy $W1 $OTHER
journal

hdr "ARM D: only the name corrected, same file format: $LEGACY/qubes.Filecopy"
rm -f $LEGACY/qubes.FileCopy; page_file $LEGACY/qubes.Filecopy; sleep 3
decide_all qubes.Filecopy
T0=$(date '+%Y-%m-%d %H:%M:%S')
copy $W1 $W2
copy $W1 $OTHER
journal

hdr "cleanup"
rm -f $LEGACY/qubes.FileCopy $LEGACY/qubes.Filecopy $NEW
qvm-tags $W1 del work; qvm-tags $W2 del work
ls -A $LEGACY; ls /etc/qubes/policy.d/ | grep -c 30-user.policy
echo "[[F04-END $(date -u +%FT%TZ)]]"
