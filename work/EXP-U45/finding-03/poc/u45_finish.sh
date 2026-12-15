#!/bin/bash
set -u
cd /root/completion-20261212/EXP-U45
mkdir -p logs/split_ssh logs/split_gpg logs/qsvc logs/hostile logs/triage
BOOT_ID=$(cat /proc/sys/kernel/random/boot_id)
stamp() { echo "### $(date -u +%FT%TZ) host=u45 boot_id=$BOOT_ID $*" ; }
matrix() {
  local out=$1; shift
  python3 policy_matrix.py "$@" > "$out.json" 2>"$out.err"
  python3 - "$out.json" "$@" > "$out.txt" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for s in sys.argv[2:]:
    nd = d["non_deny"].get(s, {})
    if not nd:
        print(f"{s}: all denied")
    for k, pairs in sorted(nd.items()):
        print(f"{s}: {k}: " + ", ".join(f"{a}->{b}" for a, b in pairs))
PY
  cat "$out.txt"
}
trap 'touch u45_finish.done; echo "### U45_FINISH_DONE"' EXIT

stamp "1. Policy matrix verification for split_gpg stock allow, patched ask target=, and cross-vault shadowing"
rm -f /etc/qubes/policy.d/30-split-gpg-*.policy
cat > /etc/qubes/policy.d/30-split-gpg-vault-gpg-a.policy <<'POL'
qubes.Gpg * ssh-work @default allow target=vault-gpg-a
qubes.GpgImportKey * ssh-work @default allow target=vault-gpg-a
qubes.Gpg * ssh-personal @default allow target=vault-gpg-a
qubes.GpgImportKey * ssh-personal @default allow target=vault-gpg-a
POL
echo "--- split_gpg stock allow matrix ---"
matrix logs/split_gpg/u45-stock-matrix qubes.Gpg qubes.GpgImportKey qubes.Gpg2

cat > /etc/qubes/policy.d/30-split-gpg-vault-gpg-a.policy <<'POL'
qubes.Gpg * ssh-work @default allow target=vault-gpg-a
qubes.GpgImportKey * ssh-work @default ask target=vault-gpg-a
qubes.Gpg * ssh-personal @default allow target=vault-gpg-a
qubes.GpgImportKey * ssh-personal @default ask target=vault-gpg-a
POL
echo "--- split_gpg patched ask target= matrix ---"
qubes-policy-lint /etc/qubes/policy.d/*.policy 2>&1 | grep -v 'compat-4.0'; echo "patched_lint_rc=${PIPESTATUS[0]}"
matrix logs/split_gpg/u45-patched-matrix qubes.Gpg qubes.GpgImportKey qubes.Gpg2

cat > /etc/qubes/policy.d/30-split-gpg-vault-gpg-b.policy <<'POL'
qubes.Gpg * ssh-work @default allow target=vault-gpg-b
qubes.GpgImportKey * ssh-work @default allow target=vault-gpg-b
POL
echo "--- split_gpg cross-vault move shadowing matrix (vault-gpg-a + vault-gpg-b) ---"
matrix logs/split_gpg/u45-shadow-matrix qubes.Gpg qubes.GpgImportKey qubes.Gpg2
rm -f /etc/qubes/policy.d/30-split-gpg-*.policy

stamp "2. LIVE 3-ARM PROOF of uppercase vault name (Vault-GPG) breaking ALL host qrexec policies"
echo "--- Baseline: qubes.GetDate from ssh-work (or sys-net) ---"
qvm-run -p sys-net 'qrexec-client-vm dom0 qubes.GetDate; echo "baseline_getdate_rc=$?"' < /dev/null 2>&1

echo "--- Arm 1 (stock split_gpg.yml template task writes 30-split-gpg-Vault-GPG.policy) ---"
ansible localhost -c local -m ansible.builtin.template \
  -a "src=/usr/share/ansible/collections/ansible_collections/qubesos/setup/playbooks/templates/split-gpg.policy.j2 dest=/etc/qubes/policy.d/30-split-gpg-Vault-GPG.policy mode=0664 owner=root group=qubes" \
  -e vault=Vault-GPG -e '{"client_list": ["ssh-personal"]}' > logs/split_gpg/uc-arm1-render.log 2>&1
ls -la /etc/qubes/policy.d/30-split-gpg-*
qubes-policy-lint /etc/qubes/policy.d/*.policy 2>&1 | tail -5; echo "uc_arm1_lint_rc=${PIPESTATUS[0]}"
T0=$(date -u +%FT%TZ)
qvm-run -p sys-net 'qrexec-client-vm dom0 qubes.GetDate; echo "arm1_getdate_rc=$?"' < /dev/null 2>&1
journalctl -u qubes-qrexec-policy-daemon --since "$T0" --no-pager 2>/dev/null | grep -iE 'invalid filename|denied' | tail -4

echo "--- Arm 2 (patched split_gpg.yml destination expression writes lowercase+sha256 filename) ---"
rm -f /etc/qubes/policy.d/30-split-gpg-Vault-GPG.policy
cat > /tmp/uc-arm2.yml <<'YAML'
---
- name: Render Vault-GPG policy with patched lowercase+sha256 destination
  hosts: localhost
  connection: ansible.builtin.local
  gather_facts: false
  vars:
    item_key: Vault-GPG
    vault: Vault-GPG
    client_list:
      - ssh-personal
  tasks:
    - name: Write policy using patched dest expression
      ansible.builtin.template:
        src: /root/completion-20261212/EXP-U45/coll-patched/playbooks/templates/split-gpg.policy.j2
        dest: >-
          /etc/qubes/policy.d/30-split-gpg-{{- item_key
          if item_key == (item_key | lower)
          else (item_key | lower) ~ '-' ~ (item_key | hash('sha256') | truncate(8, True, '')) -}}.policy
        mode: "0664"
        owner: root
        group: qubes
YAML
ansible-playbook /tmp/uc-arm2.yml > logs/split_gpg/uc-arm2-render.log 2>&1
ls -la /etc/qubes/policy.d/30-split-gpg-*
cat /etc/qubes/policy.d/30-split-gpg-vault-gpg-*.policy
qubes-policy-lint /etc/qubes/policy.d/*.policy 2>&1 | grep -v 'compat-4.0'; echo "uc_arm2_lint_rc=${PIPESTATUS[0]}"
qvm-run -p sys-net 'qrexec-client-vm dom0 qubes.GetDate; echo "arm2_getdate_rc=$?"' < /dev/null 2>&1
matrix logs/split_gpg/uc-arm2-matrix qubes.Gpg qubes.GpgImportKey

echo "--- Arm 3 (reverted uppercase filename) ---"
cp /etc/qubes/policy.d/30-split-gpg-vault-gpg-*.policy /etc/qubes/policy.d/30-split-gpg-Vault-GPG.policy
qvm-run -p sys-net 'qrexec-client-vm dom0 qubes.GetDate; echo "arm3_getdate_rc=$?"' < /dev/null 2>&1
rm -f /etc/qubes/policy.d/30-split-gpg-Vault-GPG.policy /etc/qubes/policy.d/30-split-gpg-vault-gpg-*.policy
qvm-run -p sys-net 'qrexec-client-vm dom0 qubes.GetDate; echo "restored_getdate_rc=$?"' < /dev/null 2>&1

stamp "3. StandaloneVM klass: TemplateVM shutdown bug (exact Play 8 task from split_ssh/split_gpg/qsvc)"
qvm-create --class StandaloneVM --label blue st-check 2>/dev/null || true
cat > /tmp/st-check.yml <<'YAML'
---
- name: Play 8 Shut down templates with klass TemplateVM on a StandaloneVM
  hosts: localhost
  connection: ansible.builtin.local
  gather_facts: false
  tasks:
    - name: Shut down templates
      qubesos.core.qube:
        name: st-check
        state: halted
        klass: TemplateVM
YAML
ansible-playbook /tmp/st-check.yml > logs/split_ssh/case4-standalone-check.log 2>&1
echo "standalone_check_rc=$?"
cat logs/split_ssh/case4-standalone-check.log
qvm-remove --force st-check 2>/dev/null || true

stamp "4. qsvc.yml with README rc_local_lines (comma-split bug) using already-warm ssh-work + disp-mgmt-ssh-work"
timeout 1200 ansible-playbook -f 1 qubesos.setup.qsvc \
  -e svc=u45demo \
  -e qubes=ssh-work \
  -e bind_dirs=/var/lib/u45demo \
  -e 'rc_local_lines=mount /var/lib/u45demo -o dev,suid,remount 2>/dev/null || true' > logs/qsvc/run-clean.log 2>&1 < /dev/null
echo "qsvc_clean_rc=$?"
grep -E '^(PLAY RECAP|[a-z].*: ok=)|fatal|FAILED' logs/qsvc/run-clean.log
echo "dom0 feature service.u45demo=$(qvm-features ssh-work service.u45demo 2>&1)"
timeout 600 qvm-start --skip-if-running ssh-work
qvm-run -p ssh-work 'cat /rw/config/rc.local.d/30-u45demo.rc; echo "---"; cat /rw/config/qubes-bind-dirs.d/50-service-u45demo.conf' < /dev/null 2>&1

stamp "5. H2 patched (str.__str__ libyaml fix), H3 live escapes + 350KB output, #11268 broken GUI, and H4 shutdown + SIGKILL"
rm -rf /tmp/h-clean
mkdir -p /tmp/h-clean
cat > /tmp/h-clean/inv <<'INI'
[targets]
ssh-work
[targets:vars]
ansible_connection=qubes
INI

cat > /tmp/h-clean/play-h2.yml <<'YAML'
---
- name: Set unsafe fact on localhost
  hosts: localhost
  connection: ansible.builtin.local
  gather_facts: false
  tasks:
    - name: Add unsafe fact
      ansible.builtin.add_host:
        name: ssh-work
        groups: targets
        ansible_connection: qubesos.core.qubes
        untrusted_fact: !unsafe "{{ lookup('pipe', 'echo UNSAFE_EVALUATED') }}"

- name: Use unsafe var in disp-mgmt
  hosts: ssh-work
  gather_facts: false
  tasks:
    - name: Print untrusted_fact
      ansible.builtin.debug:
        msg: "EVAL={{ untrusted_fact }}"
YAML

cp /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py /tmp/qubes_proxy.py.orig
cp /root/completion-20261212/EXP-U45/patched-files/qubes_proxy.py.h2h3 /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
ansible-playbook -f 1 -i /tmp/h-clean/inv /tmp/h-clean/play-h2.yml > logs/hostile/h2-patched-live.log 2>&1 < /dev/null
echo "h2_patched_live_rc=$?"
cat logs/hostile/h2-patched-live.log

cat > /tmp/h-clean/play-h3.yml <<'YAML'
---
- name: Hostile output test
  hosts: ssh-work
  gather_facts: false
  tasks:
    - name: Emit escapes, CR/BS/BEL, non-UTF8, and 350KB output
      ansible.builtin.shell: |
        python3 -c 'import sys; sys.stdout.buffer.write(b"ESC_START \x1b]0;PWNED_TITLE\x07 \x1b[2J \x9b31m \x1b[0;32mOK_GREEN\x1b[0m SPOOF\rFAKE_OK\b\b\x07 \xff\xfe END_ESC\n" + b"X"*350000 + b"\n")'
YAML
ansible-playbook -f 1 -i /tmp/h-clean/inv /tmp/h-clean/play-h3.yml > logs/hostile/h3-patched-out.bin 2>&1 < /dev/null
echo "h3_patched_live_rc=$?"
python3 - <<'PY'
b = open("logs/hostile/h3-patched-out.bin", "rb").read()
i = b.find(b"ESC_START")
print("h3_patched len=", len(b), "ESC repr:", repr(b[i:i+140]) if i >= 0 else "NOT_FOUND")
PY

cp /tmp/qubes_proxy.py.orig /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
ansible-playbook -f 1 -i /tmp/h-clean/inv /tmp/h-clean/play-h3.yml > logs/hostile/h3-stock-out.bin 2>&1 < /dev/null
echo "h3_stock_live_rc=$?"
python3 - <<'PY'
b = open("logs/hostile/h3-stock-out.bin", "rb").read()
i = b.find(b"ESC_START")
print("h3_stock len=", len(b), "ESC repr:", repr(b[i:i+140]) if i >= 0 else "NOT_FOUND")
PY

echo "--- Triage #11268: qube with broken GUI ---"
qvm-run -p -u root ssh-work 'systemctl stop qubes-gui-agent 2>&1 || true; pgrep -a qubes-gui || echo GUI_STOPPED' < /dev/null
cat > /tmp/h-clean/play-11268.yml <<'YAML'
---
- name: Run against qube with broken GUI
  hosts: ssh-work
  gather_facts: false
  tasks:
    - name: Echo ok
      ansible.builtin.command: echo BROKEN_GUI_OK
YAML
DISPLAY=:0 ansible-playbook -f 1 -i /tmp/h-clean/inv /tmp/h-clean/play-11268.yml > logs/triage/issue-11268.log 2>&1 < /dev/null
echo "issue_11268_rc=$?"
cat logs/triage/issue-11268.log

echo "--- H4: mid-play poweroff -f (with cold-kill disp-mgmt-ssh-work check) ---"
cat > /tmp/h-clean/play-h4-shutdown.yml <<'YAML'
---
- name: Hostile qube powers off mid-task
  hosts: ssh-work
  gather_facts: false
  tasks:
    - name: Power off self immediately
      ansible.builtin.shell: "(sleep 1; sudo poweroff -f) >/dev/null 2>&1 & sleep 15"
YAML
ansible-playbook -f 1 -i /tmp/h-clean/inv /tmp/h-clean/play-h4-shutdown.yml > logs/hostile/h4-shutdown.log 2>&1 < /dev/null
echo "h4_shutdown_rc=$?"
tail -15 logs/hostile/h4-shutdown.log
echo "--- 30-qubes-ansible.policy after mid-play shutdown ---"
cat /run/qubes/policy.d/30-qubes-ansible.policy 2>&1 || echo "(empty/absent)"

echo "--- H4b: SIGKILL mid-play leaves 30-qubes-ansible.policy active ---"
timeout 600 qvm-start --skip-if-running ssh-work
cat > /tmp/h-clean/play-h4-hang.yml <<'YAML'
---
- name: Hostile qube hangs while ansible-playbook gets SIGKILL
  hosts: ssh-work
  gather_facts: false
  tasks:
    - name: Sleep long
      ansible.builtin.command: sleep 180
YAML
ansible-playbook -f 1 -i /tmp/h-clean/inv /tmp/h-clean/play-h4-hang.yml > logs/hostile/h4-sigkill.log 2>&1 < /dev/null &
APID=$!
for i in $(seq 120); do
  [ -s /run/qubes/policy.d/30-qubes-ansible.policy ] && break
  sleep 1
done
echo "--- policy active before SIGKILL ---"
cat /run/qubes/policy.d/30-qubes-ansible.policy 2>&1 || true
kill -9 "$APID" 2>/dev/null || true
wait "$APID" 2>/dev/null || true
sleep 2
echo "--- policy leaked after SIGKILL ---"
cat /run/qubes/policy.d/30-qubes-ansible.policy 2>&1 || echo "(empty/absent)"
rm -f /run/qubes/policy.d/30-qubes-ansible.policy
