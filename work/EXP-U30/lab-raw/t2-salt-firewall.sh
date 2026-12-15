#!/bin/bash
# EXP-U30 T2: guide 20126 (Qubes Salt Beginner's Guide) section 3.4 writes sys-backup's firewall.xml with file.managed.
# Faithful to the guide's states except: qube name e2e-u30-sb* instead of sys-backup (lab naming rule), template
# debian-13-xfce instead of debian-12, and the dom0 package / wyng install states are left out (not related to the firewall).
set -u
L=/root/completion-20261212/EXP-U30/t2; mkdir -p $L
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
rpm -q qubes-core-dom0 qubes-mgmt-salt-dom0-qvm qubes-mgmt-salt
qubesctl state.sls qubes.user-dirs >/dev/null 2>&1; echo "qubes.user-dirs exit $?"
mkdir -p /srv/user_salt/backup/files
cp $L/firewall.xml.tmpl /srv/user_salt/backup/files/firewall.xml
write_map() { cat > /srv/user_salt/backup/map.jinja <<EOF
{# This file holds the backup passphrase and general configuration #}
{# The passphrase must not contain any single quote character (') #}
{% set backup = {
    'passphrase': 'my-backup-passphrase',
    'qubes': ['vault'],
    'volumes': ['appvms/vault/private.img'],
    'source': '/var/lib/qubes',
    'directory': 'qubes.backup',
    'remote': ':webdav,url="https://cloud.example.com/remote.php/webdav",vendor=nextcloud,user=username,pass=x:',
    'domain': 'example.com',
    'timeout': 3600,
    'qube': '$1',
} %}
EOF
}
write_init_33() { cat > /srv/user_salt/backup/init.sls <<'EOF'
# section 3.3 init.sls (local backups): creates the service qube, no firewall
{% from 'backup/map.jinja' import backup %}
backup--create-service-qube:
  qvm.vm:
    - name: {{ backup.qube }}
    - present:
      - template: debian-13-xfce
      - label: yellow
    - prefs:
      - template: debian-13-xfce
      - label: yellow
      - provides-network: True  # "service qube" (see Qubes issue #7298)
    - features:
      - set:
        - menu-items: org.gnome.Terminal.desktop org.gnome.Nautilus.desktop
EOF
}
write_init_34() { cat > /srv/user_salt/backup/init.sls <<'EOF'
# section 3.4 init.sls (remote backups): same qube plus the firewall rules
{% from 'backup/map.jinja' import backup %}
{% if grains['id'] == 'dom0' %}
backup--create-service-qube:
  qvm.vm:
    - name: {{ backup.qube }}
    - present:
      - template: debian-13-xfce
      - label: yellow
    - prefs:
      - template: debian-13-xfce
      - label: yellow
      - provides-network: True  # "service qube" (see Qubes issue #7298)
    - features:
      - set:
        - menu-items: org.gnome.Terminal.desktop org.gnome.Nautilus.desktop

backup--set-firewall-rules:
  file.managed:
    - name: {{ backup.source }}/appvms/{{ backup.qube }}/firewall.xml
    - source: salt://backup/files/firewall.xml
    - template: jinja
    - context: {{ backup|yaml }}
    - require:
      - qvm: backup--create-service-qube
{% endif %}
EOF
}
salt_run() { qubesctl --show-output state.sls backup saltenv=user > $L/salt-$1.log 2>&1; echo "qubesctl state.sls backup ($1) exit $?: $(grep -E 'Succeeded|Failed' $L/salt-$1.log | tr -s ' ' | tr '\n' ' ')"; }
check() { vm=$1; tag=$2
  echo "---- [$tag]"
  echo "firewall.xml on disk: $(grep -o '<property name="[a-z]*">[^<]*' /var/lib/qubes/appvms/$vm/firewall.xml 2>/dev/null | sed 's/<property name="//; s/">/=/' | tr '\n' ' ')"
  echo "qubesd rules (qvm-firewall $vm list):"; qvm-firewall $vm list | sed 's/^/    /'
  if qvm-check --running $vm >/dev/null 2>&1; then
    ip=$(qvm-prefs $vm ip)
    echo "QubesDB in sys-firewall /qubes-firewall/$ip/:"; qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$ip/" | sed 's/^/    /'
    for u in https://example.com/ https://www.qubes-os.org/; do
      echo "    curl from $vm to $u -> $(qvm-run -p $vm "curl -sS -o /dev/null -w '%{http_code}' --max-time 20 $u 2>&1; echo ' exit='\$?" | tr '\n' ' ')"
    done
  else echo "($vm not running)"; fi
}
wait_qubesd() { for i in $(seq 1 60); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; return 1; }

echo; echo '########## Scenario A: reader follows only section 3.4 on a fresh qube'
write_map e2e-u30-sba; write_init_34; salt_run A
check e2e-u30-sba 'A: after salt, never started'
qvm-start e2e-u30-sba && check e2e-u30-sba 'A: running'
qvm-shutdown --wait e2e-u30-sba

echo; echo '########## Scenario B: reader follows section 3.3 first (qube created and used), then section 3.4'
write_map e2e-u30-sbb; write_init_33; salt_run B33
qvm-run e2e-u30-sbb 'test -d /home/user/qubes.backup'; echo "3.3 configure-style qvm-run exit $? (starts the qube)"
check e2e-u30-sbb 'B: after section 3.3'
write_init_34; salt_run B34
check e2e-u30-sbb 'B: after section 3.4 init.sls wrote firewall.xml'
qvm-firewall e2e-u30-sbb --reload; echo "qvm-firewall --reload exit $?"
check e2e-u30-sbb 'B: after qvm-firewall --reload'
qvm-shutdown --wait e2e-u30-sbb; qvm-start e2e-u30-sbb
check e2e-u30-sbb 'B: after restarting the qube'
systemctl restart qubesd; wait_qubesd; echo "qubesd restarted: $(systemctl is-active qubesd)"
check e2e-u30-sbb 'B: after qubesd restart (qube still running)'
qvm-shutdown --wait e2e-u30-sbb; qvm-start e2e-u30-sbb
check e2e-u30-sbb 'B: after qubesd restart and qube restart (what a reboot gives)'
qvm-shutdown --wait e2e-u30-sbb

echo; echo '########## Scenario C (safer way): same 3.3-then-3.4 flow, but rules set with the qvm.firewall state (goes through qubesd)'
write_map e2e-u30-sbc; write_init_33; salt_run C33
qvm-run e2e-u30-sbc 'true'; echo "qube started: exit $?"
cat > /srv/user_salt/backup/firewall-safe.sls <<'EOF'
e2e-u30-sbc:
  qvm.firewall:
    - set:
      - action=accept dsthost=example.com
      - action=accept specialtarget=dns
      - action=accept proto=icmp
      - action=drop
EOF
qubesctl --show-output state.sls backup.firewall-safe saltenv=user > $L/salt-C-safe.log 2>&1; echo "qubesctl backup.firewall-safe exit $?: $(grep -E 'Succeeded|Failed' $L/salt-C-safe.log | tr -s ' ' | tr '\n' ' ')"
check e2e-u30-sbc 'C: right after the qvm.firewall state'
qvm-shutdown --wait e2e-u30-sbc
echo '## done'
