#!/bin/bash
# rpc-policy.rst shows its example as /etc/qubes-rpc/policy/qubes.FileCopy (qubes-doc main 43dfee9c); run on bare-metal Qubes OS 4.3.2.
# The host is shared: qubes carry a prefix, the tag is u28vwork instead of the page's "work", and the R4.1+ rules go into 29-e2e-u28v.policy.
set -u
D=/root/e2e/u28v; mkdir -p $D
W1=e2e-u28v-w1; W2=e2e-u28v-w2; OTHER=e2e-u28v-other; TAG=u28vwork
LEGACY=/etc/qubes-rpc/policy; NEW=/etc/qubes/policy.d/29-e2e-u28v.policy
hdr() { echo; echo "######## $*"; }
decide() { python3 $D/pol.py "$@" 2>&1 | grep -v "compat-4.0 directive" | sed -e 's/^/    /'; }
decide_all() {
  local svc=$1
  decide "$svc+ $W1 $W2" "$svc+ $W1 $OTHER" "$svc+ $OTHER $W1" "$svc+ $W1 @default"
}
policy_still_loads() { python3 $D/pol.py "qubes.GetDate+ $W1 dom0" > /dev/null 2>&1 && echo "    (policy still loads: an unrelated request evaluates normally)" || { echo "    POLICY LOAD FAILED: removing the test files"; rm -f $LEGACY/qubes.FileCopy $LEGACY/qubes.Filecopy $NEW; exit 5; }; }
copy() {
  local src=$1 dst=$2 name=f04-$RANDOM.txt
  echo "--- [user@$src]$ qvm-copy-to-vm $dst $name"
  timeout 60 qvm-run -p --no-gui $src "echo hello > /tmp/$name; qvm-copy-to-vm $dst /tmp/$name; echo \"[exit \$?]\"" </dev/null 2>&1 | tr -d '\r' | sed -e 's/^/    /'
  timeout 30 qvm-run -p --no-gui $dst "ls ~/QubesIncoming/$src/$name >/dev/null 2>&1 && echo 'file arrived' || echo 'file not there'" </dev/null 2>&1 | sed -e "s/^/    in $dst: /"
}
journal() { journalctl -b --since "$T0" --no-pager -o cat 2>/dev/null | grep -E "qubes.File[Cc]opy.*e2e-u28v" | sed -e 's/^/    dom0 journal: /' | tail -6; }
page_file() {
  printf '%s\n' "@tag:$TAG   @default    ask" "@tag:$TAG   @tag:$TAG   allow" "@tag:$TAG   @anyvm      deny" "@anyvm      @tag:$TAG   deny" "@anyvm      @anyvm      ask" > "$1"
  echo "--- $1:"; sed -e 's/^/    /' "$1"
}
echo "== bare-metal dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-qrexec-dom0; echo "KSM run flag: $(cat /sys/kernel/mm/ksm/run)"
[ -e $NEW ] && { echo "unexpected: $NEW exists"; exit 4; }
for q in $W1 $W2 $OTHER; do
  qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=800 --prop maxmem=0 $q
  qvm-start --skip-if-running $q; echo "start $q rc=$? $(date -u +%T)"
done
qvm-tags $W1 add $TAG; qvm-tags $W2 add $TAG
echo "qubes tagged $TAG: $W1, $W2; not tagged: $OTHER"

hdr "0. what Qubes OS 4.3.2 ships"
echo "--- default rule:"; grep -n "^qubes.Filecopy" /etc/qubes/policy.d/90-default.policy
echo "--- $LEGACY:"; ls -A $LEGACY
echo "--- service name the file-copy tools in a qube call, and the service file in the target:"
timeout 60 qvm-run -p --no-gui $W1 'grep -h -o -E "qubes\.File[A-Za-z]+" /usr/bin/qvm-copy /usr/bin/qvm-copy-to-vm /usr/bin/qvm-move /usr/lib/qubes/qvm-copy-to-vm.gnome 2>/dev/null | sort | uniq -c; ls /etc/qubes-rpc/ | grep -i filecopy' </dev/null 2>&1 | sed -e 's/^/    /'
echo "--- decisions with no user policy:"; decide_all qubes.Filecopy

hdr "ARM A: the page's file as written, $LEGACY/qubes.FileCopy"
page_file $LEGACY/qubes.FileCopy; sleep 2; policy_still_loads
echo "--- decisions for the service the tools call (qubes.Filecopy); the page says: allow, deny, deny, ask with only tagged qubes offered"
decide_all qubes.Filecopy
echo "--- the file is read, but only for a service with exactly that name (qubes.FileCopy):"
decide_all qubes.FileCopy

hdr "ARM B: the patched page's rules in $NEW (R4.1+ format, qubes.Filecopy)"
rm -f $LEGACY/qubes.FileCopy
printf '%s\n' "qubes.Filecopy  *  @tag:$TAG  @default   ask" "qubes.Filecopy  *  @tag:$TAG  @tag:$TAG  allow" "qubes.Filecopy  *  @tag:$TAG  @anyvm     deny" "qubes.Filecopy  *  @anyvm     @tag:$TAG  deny" > $NEW
echo "--- $NEW:"; sed -e 's/^/    /' $NEW
qubes-policy-lint $NEW; echo "[qubes-policy-lint exit $?]"
sleep 2; policy_still_loads
decide_all qubes.Filecopy
T0=$(date '+%Y-%m-%d %H:%M:%S')
copy $W1 $W2
copy $W1 $OTHER
copy $OTHER $W1
journal
echo "--- the page's remark: with the first row commented out, a copy without a target is refused"
sed -i -e '1s/^/#/' $NEW; sleep 2; decide "qubes.Filecopy+ $W1 @default"; sed -i -e '1s/^#//' $NEW

hdr "ARM C: patch reverted, the page's file again"
rm -f $NEW; page_file $LEGACY/qubes.FileCopy; sleep 2; policy_still_loads
decide_all qubes.Filecopy

hdr "ARM D: only the name corrected, same file format and place: $LEGACY/qubes.Filecopy"
rm -f $LEGACY/qubes.FileCopy; page_file $LEGACY/qubes.Filecopy; sleep 2; policy_still_loads
decide_all qubes.Filecopy
T0=$(date '+%Y-%m-%d %H:%M:%S')
copy $W1 $W2
copy $W1 $OTHER
journal

hdr "cleanup"
rm -f $LEGACY/qubes.FileCopy $LEGACY/qubes.Filecopy $NEW
for q in $W1 $W2 $OTHER; do qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q; echo "removed $q rc=$?"; done
echo "left: $(ls -A $LEGACY | grep -c -i filecopy) legacy file(s), $(ls /etc/qubes/policy.d/ | grep -c e2e-u28v) policy file(s), $(qvm-ls --raw-list | grep -c e2e-u28v) qube(s)"
policy_still_loads 2>/dev/null || true
echo "[[F04-END $(date -u +%FT%TZ)]]"
