#!/bin/bash
# Stub run of both scripts with fake dom0 tools on PATH: for each failure, does the
# script exit non-zero, notify, and skip qvm-move-to-vm and the qvm-run clipboard step?
# usage: stubtest.sh <checkout> <ref>...
R=$1; shift; T=$(mktemp -d); trap 'rm -rf $T' EXIT
mk() { printf '#!/bin/sh\n%s\n' "$2" > $T/bin/$1; chmod +x $T/bin/$1; }
setup() {
  rm -rf $T/bin; mkdir -p $T/bin; for c in perl sh cat head; do ln -s "$(command -v $c)" $T/bin/$c; done
  mk xprop 'case "$*" in *-root*) echo "_NET_ACTIVE_WINDOW: window id # 0x1, 0x0";; *) echo "_QUBES_VMNAME = \"work\"";; esac'
  mk xwininfo 'printf "  Relative upper-left X:  4\n  Relative upper-left Y:  24\n  Width: 379\n  Height: 160\n"'
  mk mogrify "echo \"mogrify \$*\" >> $T/log"
  mk notify-send "echo \"notify: \$2\" | head -1 >> $T/log"
  mk qvm-move-to-vm "echo \"qvm-move-to-vm \$1\" >> $T/log"
  mk qvm-run "echo qvm-run >> $T/log"
  mk qvm-ls 'echo "work Running"'; mk zenity 'echo work'; mk grep 'cat'; mk cut 'cat'; mk sort 'cat'
}
for ref in "$@"; do
  git -C $R show $ref:send-screenshot-to-active-vm > $T/active; git -C $R show $ref:send-screenshot-to-chosen-vm > $T/chosen
  for st in all-installed no-xwininfo no-mogrify crop-fails strip-fails; do
    for s in active chosen; do
      setup
      case $st in
        no-xwininfo) rm $T/bin/xwininfo;;
        no-mogrify) rm $T/bin/mogrify;;
        crop-fails) mk mogrify "echo \"mogrify \$*\" >> $T/log; case \"\$*\" in *-crop*) exit 1;; esac";;
        strip-fails) mk mogrify "echo \"mogrify \$*\" >> $T/log; case \"\$*\" in *-strip*) exit 1;; esac";;
      esac
      : > $T/log; PATH=$T/bin perl $T/$s /tmp/shot.png 2>/dev/null; rc=$?
      echo "$ref $st $s: exit=$rc | $(cut -c1-60 $T/log | tr '\n' '|')"
    done
  done
done
