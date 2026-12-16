#!/bin/bash
# U7 finding-02: do waiting preloaded disposables notice a changed feature or default_dispvm
# on their disposable template? (dom0, <bare-metal-host>; only e2e-u7-* qubes are touched)
D=e2e-u7-dvm      # disposable template under test
D2=e2e-u7-dvm2    # second disposable template, used as "old" default_dispvm
say() { echo "== $(date -u +%T) $*"; }
say "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0
for q in $D $D2; do
  qvm-check -q $q </dev/null 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red \
    --property netvm="" --property memory=600 --property maxmem=0 --property template_for_dispvms=True $q </dev/null
done
qvm-prefs $D default_dispvm $D2 </dev/null
qvm-features --unset $D service.u7-new </dev/null 2>/dev/null
qvm-features $D service.u7-old 1 </dev/null
say "template $D: default_dispvm=$(qvm-prefs $D default_dispvm </dev/null) service.u7-old=$(qvm-features $D service.u7-old </dev/null) service.u7-new=$(qvm-features $D service.u7-new </dev/null 2>&1)"
qvm-features $D preload-dispvm-max 1 </dev/null
for i in $(seq 1 60); do
  P=$(qvm-features $D preload-dispvm </dev/null 2>/dev/null)
  if [ -n "$P" ] && [ "$(qvm-features "$P" preload-dispvm-completed </dev/null 2>/dev/null)" = "1" ]; then break; fi
  sleep 2
done
say "waiting preloaded disposable: '$P' state=$(qvm-ls --raw-data --fields STATE "$P" </dev/null) default_dispvm=$(qvm-prefs "$P" default_dispvm </dev/null)"
say "admin now changes the template: default_dispvm -> none, removes service.u7-old, adds service.u7-new"
qvm-prefs $D default_dispvm "" </dev/null
qvm-features --unset $D service.u7-old </dev/null
qvm-features $D service.u7-new 1 </dev/null
say "template $D: default_dispvm='$(qvm-prefs $D default_dispvm </dev/null)' service.u7-old='$(qvm-features $D service.u7-old </dev/null 2>/dev/null)' service.u7-new=$(qvm-features $D service.u7-new </dev/null)"
say "sleep 40 (qubesd refreshes outdated preloads 30 s after a template property change)"
sleep 40
say "preload list now: '$(qvm-features $D preload-dispvm </dev/null)'"
say "request a disposable of $D (as a user would: qvm-run --dispvm)"
qvm-run -p --no-gui --dispvm=$D 'echo "disposable hostname: $(hostname)"; echo "qubesdb /qubes-service/: $(qubesdb-list /qubes-service/ | grep u7 | tr "\n" " ")"; sleep 12' </dev/null &
RP=$!
sleep 6
for q in $(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,STATE </dev/null | awk -F'|' -v d=$D '$2=="DispVM" && $3==d && $4=="Running" {print $1}'); do
  say "running disposable $q: was_the_waiting_preload=$([ "$q" = "$P" ] && echo yes || echo no) default_dispvm=$(qvm-prefs $q default_dispvm </dev/null) features: $(qvm-features $q </dev/null | grep u7 | tr -s ' ' | tr '\n' ';')"
done
wait $RP
say "a disposable created after the change, for comparison (preloading off)"
qvm-features --unset $D preload-dispvm-max </dev/null
sleep 6
qvm-run -p --no-gui --dispvm=$D 'echo "disposable hostname: $(hostname)"; echo "qubesdb /qubes-service/: $(qubesdb-list /qubes-service/ | grep u7 | tr "\n" " ")"; sleep 8' </dev/null &
RP=$!
sleep 5
for q in $(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,STATE </dev/null | awk -F'|' -v d=$D '$2=="DispVM" && $3==d && $4=="Running" {print $1}'); do
  say "running disposable $q: default_dispvm=$(qvm-prefs $q default_dispvm </dev/null) features: $(qvm-features $q </dev/null | grep u7 | tr -s ' ' | tr '\n' ';')"
done
wait $RP
say "done"
