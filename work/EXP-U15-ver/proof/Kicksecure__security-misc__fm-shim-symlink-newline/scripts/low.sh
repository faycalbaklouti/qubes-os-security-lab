#!/bin/bash
# EXP-U15-ver: live before/after runs for findings 02, 04 and 05 in u15-kick (StandaloneVM cloned from the updated
# whonix-gateway-18 template, no netvm). Run as root in dom0 of the private lab. usage: low.sh STEP...
cd /root/completion-20261212/EXP-U15-ver
mkdir -p low
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
vm() { local user=$1; shift; qvm-run --no-gui -p -u $user u15-kick "$*" 2>&1 < /dev/null; }
install() { # $1 deb file name
  echo "\$ dpkg -i $1    (in u15-kick, as root)"
  vm root "echo \"package file sha256: \$(sha256sum /root/u15/debs/$1 | cut -c1-64)\"; DEBIAN_FRONTEND=noninteractive dpkg -i /root/u15/debs/$1 > /root/u15/dpkg-$1.log 2>&1; echo \"dpkg -i exit \$?\"; grep -E '^dpkg: |error|Error' /root/u15/dpkg-$1.log | head -5; dpkg-query -W -f='installed: \${Package} \${Version} \${db:Status-Abbrev}\n' security-misc-shared"
}
header() {
  echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-dom0 | tr '\n' ' ') (nested Qubes OS lab under KVM, KSM on at L0)"
  qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM u15-kick
}
pushkit() { qvm-run --no-gui -p -u root u15-kick 'mkdir -p /run/u15/out && chmod 755 /run/u15 && chmod 1777 /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*; chmod 1777 /run/u15/out' < kit02.tar; }
for step in "$@"; do
case $step in
push)
  pushkit
  ;;
f02)
  { say "finding 02, before: security-misc-shared as updated from the stable repository"; header
    vm root 'bash /run/u15/t02.sh'
  } > low/02-before.log 2>&1
  { say "finding 02, after: the same package with the one-line fix"; header
    install security-misc-shared_54.2-1+expu15f02_all.deb
    vm root 'bash /run/u15/t02.sh'
  } > low/02-after.log 2>&1
  ;;
f04)
  { say "finding 04, before: stock fm_shim_frontend (the f04 package is not installed yet)"; header
    vm root 'dpkg-query -W -f="\${Package} \${Version}\n" security-misc-shared'
    vm user 'bash /run/u15/t04.sh'
  } > low/04-before.log 2>&1
  { say "finding 04, after: 54.2-1 with the fix"; header
    install security-misc-shared_54.2-1+expu15f04_all.deb
    vm user 'bash /run/u15/t04.sh'
  } > low/04-after.log 2>&1
  ;;
f02b)
  { say "finding 02, after, repeated with a 300 s limit per su call (the first after-run hit its 20 s limit on every call)"; header
    install security-misc-shared_54.2-1+expu15f02_all.deb
    echo "load after the install has settled: $(vm root 'for i in $(seq 1 72); do read l rest < /proc/loadavg; [ "${l%%.*}" = 0 ] && break; sleep 5; done; cat /proc/loadavg')"
    vm root 'T02_LIMIT=300 bash /run/u15/t02.sh'
  } > low/02-after-rerun.log 2>&1
  ;;
f03k)
  { say "finding 03 in u15-kick: uwt as updated from the stable repository"; header
    vm user 'bash /run/u15/t03.sh stock'
    say "variant: the credentials inside the proxy URL (two lines changed in the installed wrapper)"
    vm root 'bash /run/u15/t03-variant.sh install'
    vm user 'bash /run/u15/t03.sh variant'
    vm root 'bash /run/u15/t03-variant.sh restore'
  } > low/03-stable-uwt.log 2>&1
  ;;
f03g)
  gw() { local user=$1; shift; qvm-run --no-gui -p -u $user sys-whonix "$*" 2>&1 < /dev/null; }
  qvm-run --no-gui -p -u root sys-whonix 'mkdir -p /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*.sh /run/u15/*.py; chmod 1777 /run/u15/out' < kit01.tar
  qvm-run --no-gui -p -u root sys-whonix 'tar -x -C /run/u15 && chmod 755 /run/u15/*.sh /run/u15/*.py; chmod 1777 /run/u15/out' < kit02.tar
  { say "finding 03 in sys-whonix: uwt as updated from the stable repository, Tor connected"
    echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested Qubes OS lab under KVM, KSM on at L0)"
    qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM sys-whonix
    gw user 'bash /run/u15/t03.sh stock tor'
    echo "\$ qvm-run -p -u root sys-whonix 'python3 /run/u15/circ.py'"; gw root 'python3 /run/u15/circ.py'
    say "variant: the credentials inside the proxy URL (two lines changed in the installed wrapper)"
    gw root 'bash /run/u15/t03-variant.sh install'
    gw user 'bash /run/u15/t03.sh variant tor'
    echo "\$ qvm-run -p -u root sys-whonix 'python3 /run/u15/circ.py'"; gw root 'python3 /run/u15/circ.py'
    gw root 'bash /run/u15/t03-variant.sh restore'
  } > low/03-stable-uwt-gateway.log 2>&1
  ;;
f03w)
  ws() { local user=$1; shift; qvm-run --no-gui -p -u $user anon-whonix "$*" 2>&1 < /dev/null; }
  gw() { qvm-run --no-gui -p -u root sys-whonix "$*" 2>&1 < /dev/null; }
  qvm-check -q --running anon-whonix || qvm-start anon-whonix < /dev/null
  qvm-run --no-gui -p -u root anon-whonix 'mkdir -p /run/u15/out && chmod 755 /run/u15 && chmod 1777 /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*; chmod 1777 /run/u15/out' < kit02.tar
  qvm-run --no-gui -p -u root sys-whonix 'mkdir -p /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*.sh /run/u15/*.py; chmod 1777 /run/u15/out' < kit01.tar
  for i in $(seq 1 40); do [ "$(ws root 'systemctl is-active whonix-firewall')" = active ] && ws root 'test -e /run/sdwdate/first_success' && break; sleep 5; done
  { say "finding 03 in anon-whonix (Whonix-Workstation 18 as shipped in the Qubes OS 4.3.2 template), gateway connected to Tor"
    echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested Qubes OS lab under KVM, KSM on at L0)"
    qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM anon-whonix sys-whonix
    ws user 'bash /run/u15/t03.sh stock tor'
    echo "\$ qvm-run -p -u root sys-whonix 'python3 /run/u15/circ.py'"; gw 'python3 /run/u15/circ.py'
    say "variant: the credentials inside the proxy URL (two lines changed in the installed wrapper)"
    ws root 'bash /run/u15/t03-variant.sh install'
    ws user 'bash /run/u15/t03.sh variant tor'
    echo "\$ qvm-run -p -u root sys-whonix 'python3 /run/u15/circ.py'"; gw 'python3 /run/u15/circ.py'
    ws root 'bash /run/u15/t03-variant.sh restore'
  } > low/03-shipped-uwt-workstation.log 2>&1
  ;;
f05a)
  { say "finding 05, before: upstream master (54.3-1), no remountsecure= on the kernel command line"; header
    install security-misc-shared_54.3-1_all.deb
    vm root 'bash /run/u15/t05.sh'
  } > low/05-before-cmdline-args.log 2>&1
  KO=$(qvm-prefs u15-kick kernelopts)
  echo "$KO" > low/kernelopts.orig
  qvm-prefs u15-kick kernelopts "$KO remountsecure=2"
  qvm-shutdown --wait u15-kick < /dev/null; qvm-start u15-kick < /dev/null; pushkit
  { say "finding 05, before: upstream master (54.3-1), booted with remountsecure=2"; header
    echo "kernelopts: $(qvm-prefs u15-kick kernelopts)"
    vm root 'bash /run/u15/t05.sh'
  } > low/05-before-kernel-parameter.log 2>&1
  ;;
f05b)
  { say "finding 05, after: 54.3-1 with the fix, booted with remountsecure=2"; header
    install security-misc-shared_54.3-1+expu15f05_all.deb
    qvm-shutdown --wait u15-kick < /dev/null; qvm-start u15-kick < /dev/null; pushkit
    echo "kernelopts: $(qvm-prefs u15-kick kernelopts)"
    vm root 'bash /run/u15/t05.sh'
  } > low/05-after-kernel-parameter.log 2>&1
  qvm-prefs u15-kick kernelopts "$(cat low/kernelopts.orig)"
  qvm-shutdown --wait u15-kick < /dev/null; qvm-start u15-kick < /dev/null; pushkit
  { say "finding 05, after: 54.3-1 with the fix, no remountsecure= on the kernel command line"; header
    echo "kernelopts: $(qvm-prefs u15-kick kernelopts)"
    vm root 'bash /run/u15/t05.sh'
  } > low/05-after-cmdline-args.log 2>&1
  ;;
esac
echo "$(date -u +%FT%TZ) step $step done" >> low/steps.log
done
echo "$(date -u +%FT%TZ) LOW_DONE $*" >> low/steps.log
