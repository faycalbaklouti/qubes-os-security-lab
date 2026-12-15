#!/bin/bash
set -u
K=/root/completion-20261212/EXP-U37-ver
L=$K/logs
mkdir -p "$L"
stage=$1
arm=${2:-}
src=${3:-work}
exec >>"$L/$stage.log" 2>&1

hdr() { echo; echo "===== $stage arm=${arm:-none} src=$src $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"; }
pol() { sha256sum /etc/qubes/policy.d/3[126]-securedrop-*.policy; }
use_policy() { install -m 0664 -o root -g root "$@" /etc/qubes/policy.d/; sleep 3; }
policy_log() { journalctl --since "$1" --no-pager -o short-iso | grep -E ' -> ' | grep -E "$2" | tail -30; }
newqube() {
  qvm-create --class AppVM --template "$2" --label green "$1"
  qvm-prefs "$1" netvm ''
  qvm-prefs "$1" memory 400
  qvm-prefs "$1" maxmem 1000
  qvm-prefs "$1" qrexec_timeout 600
}

case "$stage" in
setup)
  hdr
  rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-mgmt-salt-dom0 qubes-mgmt-salt python3-qubesadmin xen-hypervisor kernel kernel-qubes-vm qubes-usb-proxy-dom0 | sort
  uname -r
  xl info | grep -E '^xen_(major|minor|extra)'
  echo "global default_dispvm before SecureDrop setup: $(qubes-prefs default_dispvm)"
  for q in sys-net sys-firewall sys-usb work untrusted personal vault; do echo "$q default_dispvm=$(qvm-prefs "$q" default_dispvm)"; done
  qvm-shutdown --wait --timeout 300 sys-whonix
  qvm-prefs sys-whonix autostart False
  echo "lab capacity: sys-whonix stopped and autostart off"
  use_policy "$K"/policy/stock/*.policy
  pol
  newqube sd-viewer debian-13-xfce
  qvm-prefs sd-viewer template_for_dispvms True
  qvm-prefs sd-viewer default_dispvm ''
  qvm-tags sd-viewer add sd-workstation sd-journalist sd-viewer-vm sd-trixie
  qvm-features sd-viewer vm-config.SD_MIME_HANDLING sd-viewer
  newqube sd-log debian-13-xfce
  qvm-prefs sd-log default_dispvm ''
  qvm-tags sd-log add sd-workstation sd-journalist
  newqube sd-gpg debian-13-xfce
  qvm-prefs sd-gpg default_dispvm ''
  qvm-tags sd-gpg add sd-workstation sd-journalist
  qvm-features sd-gpg service.securedrop-logging-disabled 1
  newqube sd-app debian-13-xfce
  qvm-prefs sd-app default_dispvm sd-viewer
  qvm-tags sd-app add sd-client sd-workstation sd-journalist
  qubes-prefs default_dispvm sd-viewer
  echo "global default_dispvm after 'qubes-prefs default_dispvm sd-viewer' (securedrop_salt/sd-viewer.sls): $(qubes-prefs default_dispvm)"
  qvm-prefs work qrexec_timeout 600
  qvm-prefs default-mgmt-dvm qrexec_timeout 600
  echo "lab capacity: qrexec_timeout 600 on work and default-mgmt-dvm"
  for q in sd-viewer sd-log sd-gpg sd-app work sys-net; do echo "$q tags=[$(qvm-tags "$q" list | tr '\n' ' ')] default_dispvm=$(qvm-prefs "$q" default_dispvm)"; done
  timeout 900 qvm-run -p -u root sd-log 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/securedrop.Log && chmod 755 /usr/local/etc/qubes-rpc/securedrop.Log && ls -l /usr/local/etc/qubes-rpc/' < "$K/securedrop.Log"
  echo "sd-log receiver install rc=$?"
  for q in work sys-net sd-gpg sd-app; do
    timeout 900 qvm-run -p "$q" 'mkdir -p /home/user/u37v && tar -xf - -C /home/user/u37v && ls /home/user/u37v' < <(tar -cf - -C "$K" pivot.sh logprobe.sh)
    echo "$q probes copied rc=$?"
  done
  ;;
f03)
  hdr
  case "$arm" in
    before|reverted) use_policy "$K"/policy/stock/*.policy ;;
    patched) use_policy "$K"/policy/stock/*.policy; use_policy "$K"/policy/f03-patched/31-securedrop-journalist.policy ;;
  esac
  pol
  since=$(date '+%F %T')
  for q in sd-gpg sd-app; do timeout 900 qvm-run -p "$q" "sh /home/user/u37v/logprobe.sh f03-$arm"; echo "$q qvm-run rc=$?"; done
  echo "(sd-log contents are checked once at the end, stage collect)"
  echo "--- qrexec policy decisions:"
  policy_log "$since" 'securedrop.Log'
  ;;
f01)
  hdr
  case "$arm" in
    before|reverted) use_policy "$K"/policy/stock/*.policy ;;
    patched) use_policy "$K"/policy/stock/*.policy; use_policy "$K"/policy/f01-patched/*.policy ;;
    alt-global-default-dvm) use_policy "$K"/policy/stock/*.policy; qubes-prefs default_dispvm default-dvm ;;
  esac
  pol
  echo "global default_dispvm=$(qubes-prefs default_dispvm); $src default_dispvm=$(qvm-prefs "$src" default_dispvm)"
  since=$(date '+%F %T')
  timeout 1500 qvm-run -p "$src" "sh /home/user/u37v/pivot.sh f01-$arm-$src"
  echo "$src qvm-run rc=$?"
  echo "(sd-log contents are checked once at the end, stage collect)"
  echo "--- qrexec policy decisions:"
  policy_log "$since" 'VMShell|securedrop.Log'
  if [ "$arm" = patched ]; then
    echo "--- must keep working: sd-app opens a file in an sd-viewer disposable"
    since=$(date '+%F %T')
    timeout 900 qvm-run -p sd-app 'echo u37v > /tmp/u37v.txt; timeout 240 qvm-open-in-vm @dispvm:sd-viewer /tmp/u37v.txt; echo open_rc=$?'
    policy_log "$since" 'OpenInVM'
    qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,STATE | grep -E '^disp' || true
  fi
  [ "$arm" = alt-global-default-dvm ] && qubes-prefs default_dispvm sd-viewer && echo "global default_dispvm restored to $(qubes-prefs default_dispvm)"
  ;;
f02)
  hdr
  install -d /srv/salt/securedrop_salt /srv/salt/u37vprobe
  install -m 0644 "$K/config.json" /srv/salt/securedrop_salt/config.json
  install -m 0644 "$K/u37vprobe.sls" /srv/salt/u37vprobe/init.sls
  echo "staged /srv/salt/securedrop_salt/config.json (the file securedrop_manage.main.copy_config() writes), throwaway values"
  python3 - <<'PY'
import json, os, shutil
import qubesadmin, qubessalt
app = qubesadmin.Qubes()
for name in ("sd-log", "work", "sys-usb"):
    m = qubessalt.ManageVM(app, app.domains[name])
    out = m.prepare_salt_config_for_vm()
    p = os.path.join(out, "salt", "securedrop_salt", "config.json")
    d = json.load(open(p)) if os.path.exists(p) else {}
    print(f"function level: target={name} copy_for_mgmt_dispvm_has_config={os.path.exists(p)} has_hidserv_key={bool(d.get('hidserv', {}).get('key'))} pillar={sorted(os.listdir(os.path.join(out, 'pillar')))}")
    shutil.rmtree(os.path.dirname(out))
PY
  for t in "${arm:-sd-log}"; do
    timeout 2400 qubesctl --skip-dom0 --show-output --targets="$t" state.sls u37vprobe
    echo "qubesctl target=$t rc=$?"
    timeout 600 qvm-run -p "$t" 'cat /home/user/u37v-probe.txt; echo; rm -f /home/user/u37v-probe.txt'
    tail -5 "/var/log/qubes/mgmt-$t.log"
  done
  if [ "$src" != main ]; then
    echo "--- control: same run without the staged config.json"
    mv /srv/salt/securedrop_salt/config.json /root/u37v-config.json.moved
    timeout 2400 qubesctl --skip-dom0 --show-output --targets="${arm:-sd-log}" state.sls u37vprobe
    echo "qubesctl control rc=$?"
    timeout 600 qvm-run -p "${arm:-sd-log}" 'cat /home/user/u37v-probe.txt 2>&1 || echo NO_PROBE_FILE'
  fi
  rm -f /root/u37v-config.json.moved /srv/salt/securedrop_salt/config.json
  rm -rf /srv/salt/u37vprobe; rmdir /srv/salt/securedrop_salt 2>/dev/null || true
  ;;
f01reg)
  hdr
  for p in stock patched; do
    use_policy "$K"/policy/stock/*.policy
    [ $p = patched ] && use_policy "$K"/policy/f01-patched/*.policy
    echo "--- policy $p"
    pol
    echo "global default_dispvm=$(qubes-prefs default_dispvm); work default_dispvm=$(qvm-prefs work default_dispvm)"
    since=$(date '+%F %T')
    timeout 400 qvm-run -p work "echo u37v > /tmp/u37v-open-$p.txt; timeout 90 qvm-open-in-dvm /tmp/u37v-open-$p.txt; echo work_qvm_open_in_dvm_rc=\$?"
    sleep 3
    policy_log "$since" 'OpenInVM'
  done
  use_policy "$K"/policy/stock/*.policy
  echo "--- stock policy restored"
  pol
  ;;
collect)
  hdr
  timeout 1200 qvm-run -p sd-log 'grep -rn "U37V-" /home/user/QubesIncomingLogs/ || echo NO_MARKER_FOUND; ls -la /home/user/QubesIncomingLogs/'
  echo "sd-log grep rc=$?"
  ;;
esac
echo "STAGE_DONE $stage $arm $src $(date -u +%FT%TZ)"
