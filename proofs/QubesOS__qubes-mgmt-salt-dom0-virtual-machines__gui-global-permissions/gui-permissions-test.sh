#!/bin/bash
# Changes a system: run only as root in dom0 of a scratch Qubes OS installation.
# It creates and removes the qube sys-gui, edits /etc/qubes/policy.d/include and
# /srv/pillar/base/qvm/sys-gui.sls, and points the qube "work" at sys-gui for a while.
# Usage: gui-permissions-test.sh [core|all]   (core: steps 1 and 2 only)
set -u
MODE="${1:-all}"
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${WORK:-/root/gui-permissions-test}"
ORIG="$WORK/orig"
PILLAR=/srv/pillar/base/qvm/sys-gui.sls
INC=/etc/qubes/policy.d/include
SALT="qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false"
RESULTS=()

say() { printf '\n== %s ==\n' "$*"; }
note() { printf '# %s\n' "$*"; }
run() { printf '$ %s\n' "$*"; eval "$*"; }

highstate() {
  run "$SALT state.highstate 2>&1 | tee $WORK/$1; echo \"exit code: \${PIPESTATUS[0]}\""
}

apply() {
  run "qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null"
  highstate "$1"
  run "qubesctl top.disable qvm.sys-gui > /dev/null"
}

entries() {
  run "grep -n '^sys-gui ' $INC/admin-global-rwx $INC/admin-global-ro"
  RWX=$(grep -c '^sys-gui ' $INC/admin-global-rwx)
  RO=$(grep -c '^sys-gui ' $INC/admin-global-ro)
  LOCAL=$(grep -c '^sys-gui ' $INC/admin-local-rwx)
  echo "entries for sys-gui: admin-global-rwx $RWX, admin-global-ro $RO, admin-local-rwx $LOCAL"
}

start_gui() {
  note "this test system is itself a virtual machine: sys-gui gets qrexec_timeout 300, memory 600, maxmem 0"
  qvm-prefs sys-gui qrexec_timeout 300; qvm-prefs sys-gui memory 600; qvm-prefs sys-gui maxmem 0
  run "qvm-start sys-gui"
}

gui_call() {
  local svc="$1" payload="${2-}" cmd
  cmd="printf '%s' '$payload' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 $svc' 2>&1 | tr '\\0' ' ' | sed -n 1p"
  printf '$ %s\n' "$cmd"
  eval "$cmd; CALL_RC=\${PIPESTATUS[1]}"
  echo "exit code of the call: $CALL_RC"
}

write_calls() {
  gui_call admin.vm.Create.AppVM+fedora-44-xfce 'name=created-from-gui label=red'; CREATE_RC=$CALL_RC
  if qvm-check -q created-from-gui 2> /dev/null; then
    CREATED=yes; echo "dom0: qube created-from-gui exists"; qvm-remove -f created-from-gui > /dev/null
  else
    CREATED=no; echo "dom0: no qube created-from-gui"
  fi
  gui_call admin.property.Set+stats_interval 6; SET_RC=$CALL_RC
  STATS=$(qubes-prefs stats_interval); echo "dom0: stats_interval is $STATS (was $STATS0)"
  [ "$STATS" = "$STATS0" ] || qubes-prefs stats_interval "$STATS0"
}

read_calls() {
  gui_call admin.vm.List; LIST_RC=$CALL_RC
  gui_call admin.property.Get+default_kernel; GET_RC=$CALL_RC
}

decisions() {
  run "python3 $HERE/policy-decisions.py sys-gui dom0 sys-gui work vault > $WORK/decisions-$1.txt; grep -c ' allow\$' $WORK/decisions-$1.txt"
}

decisions_lost() {
  run "diff $WORK/decisions-rwx.txt $WORK/decisions-$1.txt | awk '/^</{print \$3}' | sort | uniq -c"
  LOST=$(diff "$WORK/decisions-rwx.txt" "$WORK/decisions-$1.txt" | awk '/^</{print $3}' | sort | uniq -c | tr -s ' \n' ' ')
  GAINED=$(diff "$WORK/decisions-rwx.txt" "$WORK/decisions-$1.txt" | grep -c '^> .* allow$')
}

result() {
  local name="$1" got="$2" want="$3" verdict=FAIL
  [ "$got" = "$want" ] && verdict=pass
  RESULTS+=("$verdict | $name | got: $got | expected: $want")
}

mkdir -p "$ORIG"
if [ ! -e "$ORIG/admin-global-rwx" ]; then
  cp -a "$PILLAR" $INC/admin-global-rwx $INC/admin-global-ro $INC/admin-local-rwx "$ORIG/"
fi

say "Package under test"
run "date -u +%FT%TZ; cat /etc/qubes-release; uname -r; xl info xen_version"
run "rpm -q qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client salt"
note "enabled dom0 package repositories"
run "awk '/^\\[/{s=\$0} /^enabled *= *1/{print s}' /etc/yum.repos.d/qubes-dom0.repo"
run "sha256sum /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja"

say "Reset: no interface qube, policy and pillar as shipped"
qvm-check -q sys-gui 2> /dev/null && { qvm-prefs --default work guivm; qvm-prefs --default work audiovm; qvm-kill sys-gui 2> /dev/null; qvm-remove -f sys-gui; }
qvm-check -q created-from-gui 2> /dev/null && qvm-remove -f created-from-gui
rm -f /etc/qubes/policy.d/50-gui-sys-gui.policy
cp -a "$ORIG/admin-global-rwx" "$ORIG/admin-global-ro" "$ORIG/admin-local-rwx" $INC/
cp -a "$ORIG/sys-gui.sls" "$PILLAR"
qubesctl top.disable qvm.sys-gui > /dev/null 2>&1
STATS0=$(qubes-prefs stats_interval)
run "grep -c sys-gui $INC/admin-global-rwx $INC/admin-global-ro $INC/admin-local-rwx; ls /etc/qubes/policy.d/ | grep -c gui-sys-gui"
run "stat -c '%U:%G %a %n' $INC/admin-global-rwx $INC/admin-global-ro"

say "1. Set up sys-gui with the shipped pillar (rwx)"
run "cat $PILLAR; echo"
apply 1-setup-rwx.log
entries
note "added by hand, to see that later runs leave them alone: entries of a second interface qube, a rule of the user, a commented-out line"
cat >> $INC/admin-global-rwx <<'EOF'
sys-gui-gpu @adminvm allow target=dom0
sys-gui-gpu @tag:guivm-sys-gui-gpu allow target=dom0
sys-gui-gpu sys-gui-gpu allow target=dom0
# my own rule
mgmt @adminvm allow target=dom0
#sys-gui @adminvm allow target=dom0
EOF
cp -a $INC/admin-global-rwx "$WORK/admin-global-rwx.with-other-entries"
run "tail -n 6 $INC/admin-global-rwx"
note "the qube work uses sys-gui for display and audio from here on"
run "qvm-prefs work guivm sys-gui; qvm-prefs work audiovm sys-gui; qvm-tags work | grep sys-gui"
start_gui
write_calls
decisions rwx
result "1 rwx setup: sys-gui may create a qube and set a global property" "rwx=$RWX ro=$RO local=$LOCAL create=$CREATE_RC created=$CREATED set=$SET_RC" "rwx=3 ro=0 local=2 create=0 created=yes set=0"

say "2. Change the pillar from rwx to ro and apply again"
run "sed -i \"s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/\" $PILLAR; cat $PILLAR; echo"
note "dry run first"
run "$SALT state.sls qvm.sys-gui test=True 2>&1 | tee $WORK/2-dry-run.log; echo \"exit code: \${PIPESTATUS[0]}\""
entries
result "2 dry run (test=True): nothing is written" "rwx=$RWX ro=$RO local=$LOCAL" "rwx=3 ro=0 local=2"
apply 2-rwx-to-ro.log
entries
read_calls
write_calls
decisions ro
decisions_lost ro
result "2 rwx to ro: read calls work, write calls are refused" "rwx=$RWX ro=$RO local=$LOCAL list=$LIST_RC get=$GET_RC create=$CREATE_RC created=$CREATED set=$SET_RC stats=$STATS" "rwx=0 ro=3 local=2 list=0 get=0 create=126 created=no set=126 stats=$STATS0"
result "2 rwx to ro: sys-gui loses the 22 global write services for dom0, itself and its client qube, and nothing else" "lost=$LOST gained=$GAINED" "lost= 66 admin-global-rwx  gained=0"

if [ "$MODE" = all ]; then
  say "3. Apply once more with the pillar unchanged"
  apply 3-unchanged.log
  entries
  CHANGED=$(grep -c 'ID: sys-gui-admin-global' "$WORK/3-unchanged.log")
  result "3 unchanged pillar: the global permission states change nothing" "rwx=$RWX ro=$RO changed=$CHANGED" "rwx=0 ro=3 changed=0"

  say "4. Remove admin-global-permissions from the pillar and apply"
  run "sed -i '/admin-global-permissions/d' $PILLAR; cat $PILLAR; echo"
  apply 4-ro-to-unset.log
  entries
  read_calls
  write_calls
  decisions unset
  decisions_lost unset
  result "4 key removed: only the calls every interface qube needs still work" "rwx=$RWX ro=$RO local=$LOCAL list=$LIST_RC get=$GET_RC create=$CREATE_RC created=$CREATED set=$SET_RC" "rwx=0 ro=0 local=2 list=0 get=126 create=126 created=no set=126"
  result "4 key removed: sys-gui keeps what 50-gui-sys-gui.policy and admin-local-rwx grant, and loses the global services" "lost=$LOST gained=$GAINED" "lost= 48 admin-global-ro 66 admin-global-rwx  gained=0"

  say "5. Other entries and the files themselves"
  run "diff $ORIG/admin-global-rwx $INC/admin-global-rwx"
  run "diff $ORIG/admin-global-ro $INC/admin-global-ro && echo 'admin-global-ro: identical to the shipped file'"
  run "stat -c '%U:%G %a %n' $INC/admin-global-rwx $INC/admin-global-ro; ls -A $INC"
  run "qubes-policy-lint --include-service $INC/admin-global-rwx $INC/admin-global-ro; echo \"exit code: \$?\""
  qubes-policy-lint --include-service $INC/admin-global-rwx $INC/admin-global-ro > /dev/null 2>&1; LINT=$?
  OTHER=$(grep -c -x -F -f <(tail -n 6 "$WORK/admin-global-rwx.with-other-entries") $INC/admin-global-rwx)
  ATTRS=$(stat -c '%U:%G %a' $INC/admin-global-rwx $INC/admin-global-ro | sort -u | tr '\n' ' ')
  FILES=$(ls -A $INC | tr '\n' ' ')
  result "5 other entries, owner, mode and directory content are kept, the files pass the policy linter" "other=$OTHER attrs=$ATTRS files=$FILES lint=$LINT" "other=6 attrs=root:qubes 664  files=admin-global-ro admin-global-rwx admin-local-ro admin-local-rwx admin-policy-ro admin-policy-rwx  lint=0"

  say "6. Set admin-global-permissions to rwx again and apply"
  run "sed -i \"/^    sys-gui:/a\\        admin-global-permissions: 'rwx'\" $PILLAR; cat $PILLAR; echo"
  apply 6-back-to-rwx.log
  entries
  write_calls
  result "6 no key to rwx: sys-gui may create a qube and set a global property again" "rwx=$RWX ro=$RO local=$LOCAL create=$CREATE_RC created=$CREATED set=$SET_RC" "rwx=3 ro=0 local=2 create=0 created=yes set=0"

  say "7. A value that is neither ro nor rwx"
  run "sed -i \"s/admin-global-permissions: 'rwx'/admin-global-permissions: 'rw'/\" $PILLAR; cat $PILLAR; echo"
  apply 7-other-value.log
  entries
  result "7 another value grants nothing" "rwx=$RWX ro=$RO local=$LOCAL" "rwx=0 ro=0 local=2"

  say "8. The pillar says rwx, but its top is disabled"
  run "cp -a $ORIG/sys-gui.sls $PILLAR; cat $PILLAR; echo"
  apply 8a-rwx-again.log
  entries
  run "qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.disable qvm.sys-gui pillar=True > /dev/null"
  highstate 8b-pillar-top-disabled.log
  run "qubesctl top.disable qvm.sys-gui > /dev/null"
  entries
  result "8 disabled pillar top grants nothing" "rwx=$RWX ro=$RO local=$LOCAL" "rwx=0 ro=0 local=2"

  say "9. Revert as documented (qvm-remove), then set up again with ro"
  apply 9a-rwx-again.log
  entries
  run "qubes-prefs default_guivm dom0; qvm-prefs work guivm dom0; qvm-prefs --default work audiovm"
  run "qvm-shutdown --wait sys-gui; qvm-remove -f sys-gui"
  entries
  run "sed -i \"s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/\" $PILLAR; cat $PILLAR; echo"
  apply 9b-revert-then-ro.log
  entries
  start_gui
  read_calls
  write_calls
  result "9 revert, then a new setup with ro: write calls are refused" "rwx=$RWX ro=$RO local=$LOCAL list=$LIST_RC get=$GET_RC create=$CREATE_RC created=$CREATED set=$SET_RC" "rwx=0 ro=3 local=2 list=0 get=0 create=126 created=no set=126"

  say "10. Change the pillar from ro to rwx and apply"
  run "sed -i \"s/admin-global-permissions: 'ro'/admin-global-permissions: 'rwx'/\" $PILLAR; cat $PILLAR; echo"
  apply 10-ro-to-rwx.log
  entries
  write_calls
  result "10 ro to rwx: the ro entries go, write calls work" "rwx=$RWX ro=$RO local=$LOCAL create=$CREATE_RC created=$CREATED set=$SET_RC" "rwx=3 ro=0 local=2 create=0 created=yes set=0"

  say "11. The three states that use the macro, rendered for each pillar value"
  RENDER=""; RENDERS=()
  for caller in sys-gui sys-gui-gpu sys-gui-vnc; do
    for value in rwx ro ''; do
      printf '$ %s\n' "$SALT state.show_sls qvm.$caller pillar='{\"qvm\": {\"$caller\": {\"admin-global-permissions\": \"$value\"}}}'"
      OUT=$($SALT state.show_sls "qvm.$caller" pillar="{\"qvm\": {\"$caller\": {\"admin-global-permissions\": \"$value\"}}}" 2>&1 \
        | awk '/admin-global-(ro|rwx):$/{id=$1} /^ +- (append|replace)$/{if (id) {printf "%s %s; ", id, $2; id=""}}')
      echo "${OUT:-(no state for admin-global-ro or admin-global-rwx)}"
      RENDER+="${value:-unset}: ${OUT//$caller/NAME}| "
    done
    RENDERS+=("$RENDER"); RENDER=""
  done
  note "the line above each result is the command; the result lists the state IDs for the two include files and the function each uses"
  SAME=no; [ "${RENDERS[0]}" = "${RENDERS[1]}" ] && [ "${RENDERS[0]}" = "${RENDERS[2]}" ] && SAME=yes
  result "11 sys-gui, sys-gui-gpu and sys-gui-vnc render the same states for rwx, ro and no key" "same=$SAME" "same=yes"

  say "12. A qube name with a dot, set through pillar: only its own entries are removed"
  note "three entries of sys-gui and three of a qube named sys.gui, written by hand into a copy of the shipped file"
  cp -a "$ORIG/admin-global-rwx" $INC/admin-global-rwx
  printf '%s @adminvm allow target=dom0\n%s @tag:guivm-%s allow target=dom0\n%s %s allow target=dom0\n' \
    sys-gui sys-gui sys-gui sys-gui sys-gui sys.gui sys.gui sys.gui sys.gui sys.gui >> $INC/admin-global-rwx
  run "grep -n 'gui' $INC/admin-global-rwx"
  run "$SALT state.sls_id sys.gui-admin-global-rwx qvm.sys-gui pillar='{\"qvm\": {\"sys-gui\": {\"name\": \"sys.gui\"}}}' 2>&1 | tee $WORK/12-name-with-dot.log; echo \"exit code: \${PIPESTATUS[0]}\""
  run "grep -n 'gui' $INC/admin-global-rwx"
  DASH=$(grep -c '^sys-gui ' $INC/admin-global-rwx); DOT=$(grep -c '^sys\.gui ' $INC/admin-global-rwx)
  result "12 name with a dot: the entries of sys.gui go, those of sys-gui stay" "sys.gui=$DOT sys-gui=$DASH" "sys.gui=0 sys-gui=3"
fi

say "Cleanup"
qvm-prefs --default work guivm; qvm-prefs --default work audiovm
qvm-kill sys-gui 2> /dev/null; qvm-remove -f sys-gui
rm -f /etc/qubes/policy.d/50-gui-sys-gui.policy /usr/share/xsessions/sys-gui.desktop
cp -a "$ORIG/admin-global-rwx" "$ORIG/admin-global-ro" "$ORIG/admin-local-rwx" $INC/
cp -a "$ORIG/sys-gui.sls" "$PILLAR"
qubesctl top.disable qvm.sys-gui > /dev/null 2>&1; qubesctl top.disable qvm.sys-gui pillar=True > /dev/null 2>&1
echo "sys-gui removed, policy and pillar restored"

say "Results for $(rpm -q qubes-mgmt-salt-dom0-virtual-machines)"
printf '%s\n' "${RESULTS[@]}"
FAILED=$(printf '%s\n' "${RESULTS[@]}" | grep -c '^FAIL')
echo "checks: ${#RESULTS[@]}, failed: $FAILED"
