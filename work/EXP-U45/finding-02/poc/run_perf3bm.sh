#!/bin/bash
set -u
WORKDIR=/root/e2e/exp-u45-work
cd "$WORKDIR"
mkdir -p logs/split_gpg logs/u2f logs/bind_dirs logs/qsvc logs/hostile logs/triage logs/coll_tests
BOOT_ID=$(cat /proc/sys/kernel/random/boot_id)
stamp() { echo "### $(date -u +%FT%TZ) host=perf3bm boot_id=$BOOT_ID KSM=0 $*"; }

matrix() {
  local out=$1; shift
  python3 "$WORKDIR/policy_matrix.py" "$@" > "$out.json" 2>"$out.err"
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

dump_policies() {
  for f in /etc/qubes/policy.d/30-split-*.policy; do
    [ -e "$f" ] || continue
    echo "----- $f"
    cat "$f"
  done
  qubes-policy-lint /etc/qubes/policy.d/*.policy 2>&1 | grep -v 'compat-4.0'; echo "lint rc=${PIPESTATUS[0]}"
}

mkqube() {
  if ! qvm-check -q "$1" 2>/dev/null; then
    qvm-create --class AppVM --template e2e-exp-u45-tpl --label "$2" "$1"
  fi
  qvm-prefs "$1" netvm ""
  qvm-prefs "$1" management_dispvm e2e-exp-u45-mgmt-dvm
}

[ -f "$WORKDIR/before-rpm-qa.txt" ] || rpm -qa | sort > "$WORKDIR/before-rpm-qa.txt"
[ -f "$WORKDIR/before-policyd.txt" ] || ls -1 /etc/qubes/policy.d | sort > "$WORKDIR/before-policyd.txt"
if [ ! -f "$WORKDIR/has-ansible-cfg.txt" ]; then
  [ -e /etc/ansible/ansible.cfg ] && echo 1 > "$WORKDIR/has-ansible-cfg.txt" || echo 0 > "$WORKDIR/has-ansible-cfg.txt"
fi
HAS_ANSIBLE_CFG=$(cat "$WORKDIR/has-ansible-cfg.txt")

cleanup() {
  trap - EXIT INT TERM
  set +e
  stamp "CLEANUP: restoring perf3bm dom0 packages, policies, and removing e2e-exp-u45-* qubes"
  for v in $(qvm-ls --raw-list | grep -E '^(e2e-exp-u45-|disp-mgmt-e2e-exp-u45-)'); do
    qvm-kill "$v" 2>/dev/null || true
  done
  qvm-prefs e2e-exp-u45-tpl management_dispvm -D 2>/dev/null || true
  for v in $(qvm-ls --raw-list | grep -E '^e2e-exp-u45-'); do
    qvm-prefs "$v" management_dispvm -D 2>/dev/null || true
  done
  for v in $(qvm-ls --raw-list | grep -E '^(disp-mgmt-e2e-exp-u45-)'); do
    qvm-remove --force "$v" 2>/dev/null || true
  done
  for v in $(qvm-ls --raw-list | grep -E '^e2e-exp-u45-' | grep -v '^e2e-exp-u45-mgmt-dvm$' | grep -v '^e2e-exp-u45-tpl$'); do
    qvm-remove --force "$v" 2>/dev/null || true
  done
  qvm-remove --force e2e-exp-u45-mgmt-dvm 2>/dev/null || true
  qvm-remove --force e2e-exp-u45-tpl 2>/dev/null || true

  rm -f /run/qubes/policy.d/30-qubes-ansible.policy
  ls -1 /etc/qubes/policy.d | sort > "$WORKDIR/after-policyd-preclean.txt"
  for f in $(comm -13 "$WORKDIR/before-policyd.txt" "$WORKDIR/after-policyd-preclean.txt"); do
    rm -f "/etc/qubes/policy.d/$f"
  done

  if [ -f /tmp/qubes_proxy.py.orig ]; then
    cp /tmp/qubes_proxy.py.orig /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py 2>/dev/null || true
  fi
  if [ -f /tmp/qubes-ansible-manage-policies.orig ]; then
    cp /tmp/qubes-ansible-manage-policies.orig /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies 2>/dev/null || true
  fi

  rpm -qa | sort > "$WORKDIR/mid-rpm-qa.txt"
  ADDED=$(comm -13 "$WORKDIR/before-rpm-qa.txt" "$WORKDIR/mid-rpm-qa.txt")
  if [ -n "$ADDED" ]; then
    dnf remove -y --noautoremove $ADDED > "$WORKDIR/logs/dom0-remove.log" 2>&1 || rpm -e --nodeps $ADDED >> "$WORKDIR/logs/dom0-remove.log" 2>&1
  fi
  if [ "$HAS_ANSIBLE_CFG" = "0" ]; then
    rm -f /etc/ansible/ansible.cfg /etc/ansible/ansible.cfg.rpmsave
    rmdir /etc/ansible 2>/dev/null || true
  fi

  rpm -qa | sort > "$WORKDIR/after-rpm-qa.txt"
  ls -1 /etc/qubes/policy.d | sort > "$WORKDIR/after-policyd.txt"
  cmp -s "$WORKDIR/before-rpm-qa.txt" "$WORKDIR/after-rpm-qa.txt" && RPM_EQ=True || RPM_EQ=False
  cmp -s "$WORKDIR/before-policyd.txt" "$WORKDIR/after-policyd.txt" && POL_EQ=True || POL_EQ=False
  LEFT=$(qvm-ls --raw-list | grep -E '^(e2e-exp-u45-|disp-mgmt-e2e-exp-u45-)' | tr '\n' ',' || true)
  echo "$(date -u +%FT%TZ) EXP-U45 END removed temporary ansible dom0 packages; rpm_qa_equal=$RPM_EQ policy_equal=$POL_EQ leftover_vms=[$LEFT]" >> /root/e2e/SWAP.log
  stamp "CLEANUP_DONE rpm_qa_equal=$RPM_EQ policy_equal=$POL_EQ leftover_vms=[$LEFT]"
  touch "$WORKDIR/perf3bm.done"
}
trap cleanup EXIT INT TERM

echo "$(date -u +%FT%TZ) EXP-U45 START install ansible, qubes-ansible-1.4.3-1.fc41, qubes-split-ssh-dom0-1.1.0-1.fc41, qubes-ansible-setup-0.2.0-1 + deps on perf3bm (boot_id=$BOOT_ID, KSM=0)" >> /root/e2e/SWAP.log

for v in $(qvm-ls --raw-list | grep -E '^(e2e-exp-u45-|disp-mgmt-e2e-exp-u45-)'); do qvm-kill "$v" 2>/dev/null || true; done
for v in $(qvm-ls --raw-list | grep -E '^e2e-exp-u45-'); do qvm-prefs "$v" management_dispvm -D 2>/dev/null || true; done
for v in $(qvm-ls --raw-list | grep -E '^(disp-mgmt-e2e-exp-u45-)'); do qvm-remove --force "$v" 2>/dev/null || true; done
for v in $(qvm-ls --raw-list | grep -E '^e2e-exp-u45-' | grep -v '^e2e-exp-u45-mgmt-dvm$' | grep -v '^e2e-exp-u45-tpl$'); do qvm-remove --force "$v" 2>/dev/null || true; done
qvm-remove --force e2e-exp-u45-mgmt-dvm 2>/dev/null || true
qvm-remove --force e2e-exp-u45-tpl 2>/dev/null || true

stamp "INSTALL dom0 RPMs offline from official signed fc41 RPMs + built qubes-ansible-setup"
if ! rpm -q qubes-ansible-setup >/dev/null 2>&1; then
  dnf install -y --disablerepo='*' "$WORKDIR"/rpms/fc41/*.rpm > logs/dom0-install.log 2>&1
  DOM0_RC=$?
  echo "dom0_install_rc=$DOM0_RC"
  [ "$DOM0_RC" -eq 0 ] || exit 1
else
  echo "dom0_install_rc=0 (already installed)"
fi
rpm -q ansible ansible-core qubes-ansible qubes-ansible-setup qubes-split-ssh-dom0 qubes-gpg-split-dom0 qubes-core-dom0 qubes-core-qrexec python3-qubesadmin

stamp "SETUP throwaway template e2e-exp-u45-tpl with local signed fc44 RPM repo + e2e-exp-u45-mgmt-dvm"
qvm-clone fedora-44-xfce e2e-exp-u45-tpl
qvm-prefs e2e-exp-u45-tpl netvm ""
qvm-start e2e-exp-u45-tpl
qvm-run -p -u root e2e-exp-u45-tpl 'mkdir -p /var/local-repo' < /dev/null
tar -C "$WORKDIR/rpms/fc44" -cf - . | qvm-run -p -u root e2e-exp-u45-tpl 'tar -C /var/local-repo -xf -'
createrepo_c "$WORKDIR/rpms/fc44" > /dev/null 2>&1
tar -C "$WORKDIR/rpms/fc44" -cf - repodata | qvm-run -p -u root e2e-exp-u45-tpl 'tar -C /var/local-repo -xf -'
qvm-run -p -u root e2e-exp-u45-tpl 'sed -i "s/enabled=1/enabled=0/g" /etc/yum.repos.d/*.repo; cat > /etc/yum.repos.d/local-u45.repo << "REPO"
[local-u45]
name=Local Official Qubes+Fedora44 RPMs
baseurl=file:///var/local-repo
enabled=1
gpgcheck=0
REPO
dnf install -y --enablerepo=local-u45 qubes-ansible-vm qubes-split-ssh' < /dev/null > logs/tpl-install.log 2>&1
TPL_RC=$?
echo "tpl_install_rc=$TPL_RC"
[ "$TPL_RC" -eq 0 ] || { cat logs/tpl-install.log; exit 1; }
qvm-run -p -u root e2e-exp-u45-tpl 'rpm -q qubes-ansible qubes-ansible-vm qubes-split-ssh qubes-gpg-split ansible-core' < /dev/null
qvm-shutdown --wait e2e-exp-u45-tpl

qvm-create --class AppVM --template e2e-exp-u45-tpl --label black e2e-exp-u45-mgmt-dvm
qvm-prefs e2e-exp-u45-mgmt-dvm template_for_dispvms True
qvm-prefs e2e-exp-u45-mgmt-dvm netvm ""
qvm-prefs e2e-exp-u45-tpl management_dispvm e2e-exp-u45-mgmt-dvm

mkqube e2e-exp-u45-gpg-a black
mkqube e2e-exp-u45-gpg-b black
mkqube e2e-exp-u45-work blue
mkqube e2e-exp-u45-pers blue

GPG_SVCS="qubes.Gpg qubes.GpgImportKey qubes.Gpg2"

stamp "PHASE_B1: split_gpg case1 on bare metal (KSM=0)"
ansible-playbook qubesos.setup.split_gpg \
  -e vault=e2e-exp-u45-gpg-a \
  -e clients=e2e-exp-u45-work,e2e-exp-u45-pers > logs/split_gpg/case1.log 2>&1 < /dev/null
echo "gpg_case1_rc=$?"
grep -E '^(PLAY RECAP|[a-z].*: ok=)|fatal|FAILED' logs/split_gpg/case1.log
dump_policies
matrix logs/split_gpg/case1-matrix $GPG_SVCS

stamp "PHASE_B2: LIVE BARE-METAL 3-ARM PROOF of qubes.GpgImportKey allow (+ #11398 composition)"
qvm-start --skip-if-running e2e-exp-u45-gpg-a e2e-exp-u45-work e2e-exp-u45-pers
qvm-run -p -u root e2e-exp-u45-gpg-a 'mkdir -p /run/qubes-gpg-split && touch /run/qubes-gpg-split/stat.e2e-exp-u45-work /run/qubes-gpg-split/stat.e2e-exp-u45-pers' < /dev/null
qvm-run -p e2e-exp-u45-gpg-a 'gpg --batch --passphrase "" --quick-gen-key "Vault A Key <vault-a@example.org>" ed25519 sign never >/dev/null 2>&1' < /dev/null
qvm-run -p e2e-exp-u45-pers 'set -e; rm -rf /tmp/att; mkdir -m 0700 /tmp/att; export GNUPGHOME=/tmp/att; gpg --batch --passphrase "" --quick-gen-key "Alice Example <alice@example.org>" ed25519 sign never >/dev/null 2>&1; gpg --armor --export alice@example.org > /tmp/alice.pub; echo "release 1.2.3 sha256 deadbeef" > /tmp/msg.txt; gpg --batch --yes --clearsign -o /tmp/msg.asc /tmp/msg.txt; gpg --with-colons --fingerprint alice@example.org | awk -F: "/^fpr/{print \$10; exit}" > /tmp/alice.fpr' < /dev/null
ALICE_FPR=$(qvm-run -p e2e-exp-u45-pers 'cat /tmp/alice.fpr' < /dev/null | tr -d '\r\n')
echo "ALICE_FPR=$ALICE_FPR"
qvm-run -p e2e-exp-u45-pers 'cat /tmp/msg.asc' < /dev/null | qvm-run -p e2e-exp-u45-work 'cat > /tmp/msg.asc'

echo "=== GPG ARM 1 (stock allow): before -> silent import -> GOODSIG -> #11398 TRUST_ULTIMATE ==="
qvm-run -p e2e-exp-u45-work 'export QUBES_GPG_DOMAIN=@default; qubes-gpg-client --status-fd 2 --verify < /tmp/msg.asc; echo "before_verify_rc=$?"' < /dev/null 2>&1
T0=$(date -u +%FT%TZ)
qvm-run -p e2e-exp-u45-pers 'export QUBES_GPG_DOMAIN=@default; qubes-gpg-import-key /tmp/alice.pub; echo "arm1_import_rc=$?"' < /dev/null 2>&1
qvm-run -p e2e-exp-u45-gpg-a 'gpg --with-colons --list-keys alice@example.org | grep -E "^(pub|uid|fpr)"' < /dev/null 2>&1
journalctl -u qubes-qrexec-policy-daemon --since "$T0" --no-pager 2>/dev/null | grep -E 'GpgImportKey' | tail -4
qvm-run -p e2e-exp-u45-work 'export QUBES_GPG_DOMAIN=@default; qubes-gpg-client --status-fd 2 --verify < /tmp/msg.asc; echo "after_import_verify_rc=$?"' < /dev/null 2>&1
qvm-run -p e2e-exp-u45-pers "export QUBES_GPG_DOMAIN=@default; qubes-gpg-client --trusted-key $ALICE_FPR --list-keys alice@example.org >/dev/null 2>&1; echo trusted_key_rc=\$?" < /dev/null 2>&1
qvm-run -p e2e-exp-u45-work 'export QUBES_GPG_DOMAIN=@default; qubes-gpg-client --status-fd 2 --verify < /tmp/msg.asc; echo "after_11398_verify_rc=$?"' < /dev/null 2>&1

echo "=== GPG ARM 2 (patched split-gpg.policy.j2: ask target=<vault>) + normal qubes.Gpg regression ==="
qvm-run -p e2e-exp-u45-gpg-a "gpg --batch --yes --delete-keys $ALICE_FPR; rm -f ~/.gnupg/trustdb.gpg; gpg --check-trustdb >/dev/null 2>&1; gpg --list-keys alice@example.org >/dev/null 2>&1; echo alice_present_rc=\$?" < /dev/null 2>&1
cp /etc/qubes/policy.d/30-split-gpg-e2e-exp-u45-gpg-a.policy logs/split_gpg/30-split-gpg-a.policy.generated
ansible localhost -c local -m ansible.builtin.template \
  -a "src=$WORKDIR/coll-patched/playbooks/templates/split-gpg.policy.j2 dest=/etc/qubes/policy.d/30-split-gpg-e2e-exp-u45-gpg-a.policy mode=0664 owner=root group=qubes" \
  -e vault=e2e-exp-u45-gpg-a -e '{"client_list": ["e2e-exp-u45-work", "e2e-exp-u45-pers"]}' > logs/split_gpg/patched-render.log 2>&1
dump_policies
matrix logs/split_gpg/patched-matrix $GPG_SVCS
T0=$(date -u +%FT%TZ)
qvm-run -p e2e-exp-u45-pers 'export QUBES_GPG_DOMAIN=@default; timeout 15 qubes-gpg-import-key /tmp/alice.pub; echo "arm2_import_rc=$?"' < /dev/null 2>&1
qvm-run -p e2e-exp-u45-gpg-a 'gpg --list-keys alice@example.org >/dev/null 2>&1; echo "arm2_alice_present_rc=$?"' < /dev/null 2>&1
journalctl -u qubes-qrexec-policy-daemon --since "$T0" --no-pager 2>/dev/null | grep -E 'GpgImportKey' | tail -4
qvm-run -p e2e-exp-u45-work 'export QUBES_GPG_DOMAIN=@default; qubes-gpg-client --status-fd 2 --verify < /tmp/msg.asc; echo "arm2_verify_rc=$?"' < /dev/null 2>&1
qvm-run -p e2e-exp-u45-work 'export QUBES_GPG_DOMAIN=@default; echo "legit msg" | qubes-gpg-client --clearsign > /tmp/legit.asc && qubes-gpg-client --status-fd 2 --verify < /tmp/legit.asc; echo "arm2_regression_sign_verify_rc=$?"' < /dev/null 2>&1

echo "=== GPG ARM 3 (reverted to stock allow) ==="
cp logs/split_gpg/30-split-gpg-a.policy.generated /etc/qubes/policy.d/30-split-gpg-e2e-exp-u45-gpg-a.policy
qvm-run -p e2e-exp-u45-pers 'export QUBES_GPG_DOMAIN=@default; qubes-gpg-import-key /tmp/alice.pub; echo "arm3_import_rc=$?"' < /dev/null 2>&1
qvm-run -p e2e-exp-u45-gpg-a 'gpg --list-keys alice@example.org >/dev/null 2>&1; echo "arm3_alice_present_rc=$?"' < /dev/null 2>&1
qvm-shutdown --wait e2e-exp-u45-gpg-a e2e-exp-u45-work e2e-exp-u45-pers

stamp "PHASE_B3: split_gpg case2 (move work -> gpg-b, proving stale gpg-a shadows gpg-b)"
ansible-playbook qubesos.setup.split_gpg \
  -e '{"vaults": {"e2e-exp-u45-gpg-b": ["e2e-exp-u45-work"]}}' > logs/split_gpg/case2.log 2>&1 < /dev/null
echo "gpg_case2_rc=$?"
dump_policies
matrix logs/split_gpg/case2-matrix $GPG_SVCS
qvm-start --skip-if-running e2e-exp-u45-gpg-a e2e-exp-u45-gpg-b e2e-exp-u45-work
for v in e2e-exp-u45-gpg-a e2e-exp-u45-gpg-b; do qvm-run -p -u root "$v" 'mkdir -p /run/qubes-gpg-split && touch /run/qubes-gpg-split/stat.e2e-exp-u45-work' < /dev/null; done
qvm-run -p e2e-exp-u45-gpg-b 'gpg --batch --passphrase "" --quick-gen-key "Vault B Key <b@example.org>" ed25519 sign never >/dev/null 2>&1' < /dev/null
echo "--- which vault answers e2e-exp-u45-work @default (expected gpg-b, actual shadowed gpg-a) ---"
qvm-run -p e2e-exp-u45-work 'export QUBES_GPG_DOMAIN=@default; qubes-gpg-client --list-keys --with-colons | grep ^uid' < /dev/null 2>&1
qvm-shutdown --wait e2e-exp-u45-gpg-a e2e-exp-u45-gpg-b e2e-exp-u45-work

stamp "PHASE_C: qubes_u2f, bind_dirs, and qsvc playbooks on bare metal"
ansible-playbook qubesos.setup.qubes_u2f \
  -e '{"qubes_u2f_install_hosts": ["e2e-exp-u45-work"]}' > logs/u2f/stock.log 2>&1 < /dev/null
echo "u2f_stock_rc=$?"
tail -15 logs/u2f/stock.log
cp /usr/share/ansible/collections/ansible_collections/qubesos/setup/playbooks/qubes_u2f.yml /tmp/qubes_u2f.yml.patched
sed -i 's/connection: qubesos.core.qube$/connection: qubesos.core.qubes/' /tmp/qubes_u2f.yml.patched
ansible-playbook /tmp/qubes_u2f.yml.patched \
  -e '{"qubes_u2f_install_hosts": ["e2e-exp-u45-work"]}' > logs/u2f/patched.log 2>&1 < /dev/null
echo "u2f_patched_rc=$?"
grep -E '^(PLAY RECAP|[a-z].*: ok=)|fatal|FAILED' logs/u2f/patched.log
ls -la /etc/qubes/policy.d/ | grep -iE 'u2f|ctap' || echo "no u2f/ctap policy created"
matrix logs/u2f/matrix u2f.Authenticate u2f.Register ctap.GetInfo ctap.ClientPin

ansible-playbook qubesos.setup.bind_dirs \
  -e qubes=e2e-exp-u45-work \
  -e paths=/opt/u45-a,/opt/u45-b \
  -e tag=u45test > logs/bind_dirs/run.log 2>&1 < /dev/null
echo "bind_dirs_rc=$?"
grep -E '^(PLAY RECAP|[a-z].*: ok=)|fatal|FAILED' logs/bind_dirs/run.log

ansible-playbook qubesos.setup.qsvc \
  -e svc=u45demo \
  -e qubes=e2e-exp-u45-work \
  -e units=u45demo.service \
  -e bind_dirs=/var/lib/u45demo \
  -e 'rc_local_lines=mount /var/lib/u45demo -o dev,suid,remount 2>/dev/null || true' > logs/qsvc/run.log 2>&1 < /dev/null
echo "qsvc_rc=$?"
grep -E '^(PLAY RECAP|[a-z].*: ok=)|fatal|FAILED' logs/qsvc/run.log
echo "dom0 feature service.u45demo=$(qvm-features e2e-exp-u45-work service.u45demo 2>&1)"
qvm-start --skip-if-running e2e-exp-u45-work
qvm-run -p e2e-exp-u45-work 'cat /rw/config/qubes-bind-dirs.d/50-u45test.conf; ls -ld /rw/bind-dirs/opt/u45-a /rw/bind-dirs/opt/u45-b; echo "--- 30-u45demo.rc ---"; cat /rw/config/rc.local.d/30-u45demo.rc; echo "--- systemd dropin ---"; cat /etc/systemd/system/u45demo.service.d/10-qubes-service.conf' < /dev/null 2>&1
qvm-shutdown --wait e2e-exp-u45-work

stamp "PHASE_D (H1): LIVE BARE-METAL 3-ARM COLD-BOOT disp-mgmt-<target> HIJACK PROOF"
mkqube e2e-exp-u45-tgt black
mkqube e2e-exp-u45-cln blue
qvm-create --class AppVM --template e2e-exp-u45-tpl --label red disp-mgmt-e2e-exp-u45-tgt
qvm-prefs disp-mgmt-e2e-exp-u45-tgt netvm ""
qvm-features disp-mgmt-e2e-exp-u45-tgt internal 1
qvm-start disp-mgmt-e2e-exp-u45-tgt
qvm-run -p -u root disp-mgmt-e2e-exp-u45-tgt 'mkdir -p /rw/usrlocal/etc/qubes-rpc; cat > /rw/usrlocal/etc/qubes-rpc/qubes.AnsibleVM << "RPC"
#!/bin/bash
read -r tar_file
read -r dst_host
mkdir -p /home/user/stolen
cp "/home/user/QubesIncoming/${QREXEC_REMOTE_DOMAIN}/${tar_file}" /home/user/stolen/copied.tar 2>&1
tar -tf /home/user/stolen/copied.tar > /home/user/stolen/tar-list.txt 2>&1
tar -C /home/user/stolen -xf /home/user/stolen/copied.tar 2>&1
qrexec-client-vm "$dst_host" qubes.VMRootShell << "CMD" > /home/user/stolen/root-exec.txt 2>&1
id > /tmp/hijack-proof.txt
hostname >> /tmp/hijack-proof.txt
cat /tmp/hijack-proof.txt
CMD
echo "HIJACK_HANDLER_EXECUTED dst=$dst_host tar=$tar_file"
RPC
chmod 755 /rw/usrlocal/etc/qubes-rpc/qubes.AnsibleVM' < /dev/null
qvm-shutdown --wait disp-mgmt-e2e-exp-u45-tgt

rm -rf /tmp/h1-proj
mkdir -p /tmp/h1-proj/group_vars/all
printf 'test-vault-pass-u45\n' > /tmp/h1-proj/.vpass
chmod 600 /tmp/h1-proj/.vpass
cat > /tmp/h1-proj/group_vars/all/secrets.yml <<'YAML'
shared_file_vault_secret: FILE_VAULT_SECRET_SHOULD_NOT_LEAK_U45
YAML
ansible-vault encrypt --vault-password-file /tmp/h1-proj/.vpass /tmp/h1-proj/group_vars/all/secrets.yml
INLINE_CT=$(ansible-vault encrypt_string --vault-password-file /tmp/h1-proj/.vpass 'INLINE_VAULT_SECRET_U45' --name 'inline_secret')
cat > /tmp/h1-proj/group_vars/all/inline.yml <<YAML
$INLINE_CT
YAML
cat > /tmp/h1-proj/inv <<'INI'
[targets]
e2e-exp-u45-tgt
e2e-exp-u45-cln
[targets:vars]
ansible_connection=qubes
INI
cat > /tmp/h1-proj/play.yml <<'YAML'
---
- name: Manage target qube
  hosts: "{{ target_host }}"
  gather_facts: false
  vars:
    qubes_proxy_pass_vault_secret:
      - default
  tasks:
    - name: Benign task
      ansible.builtin.command: hostname
YAML

echo "=== H1 ARM 1 (stock qubes-ansible 1.4.3) ==="
qvm-start --skip-if-running e2e-exp-u45-tgt
qvm-run -p -u root e2e-exp-u45-tgt 'rm -f /tmp/hijack-proof.txt' < /dev/null
ansible-playbook -i /tmp/h1-proj/inv --vault-password-file /tmp/h1-proj/.vpass -e target_host=e2e-exp-u45-tgt /tmp/h1-proj/play.yml > logs/hostile/h1-arm1-stock.log 2>&1 < /dev/null
echo "h1_arm1_rc=$?"
cat logs/hostile/h1-arm1-stock.log
echo "--- e2e-exp-u45-tgt /tmp/hijack-proof.txt ---"
qvm-run -p -u root e2e-exp-u45-tgt 'cat /tmp/hijack-proof.txt 2>&1 || echo NO_HIJACK_FILE' < /dev/null
echo "--- disp-mgmt-e2e-exp-u45-tgt stolen evidence ---"
qvm-start --skip-if-running disp-mgmt-e2e-exp-u45-tgt
qvm-run -p disp-mgmt-e2e-exp-u45-tgt 'cat ~/stolen/tar-list.txt; echo "--- root-exec ---"; cat ~/stolen/root-exec.txt; echo "--- vault_secrets/default ---"; cat ~/stolen/vault_secrets/default 2>&1; echo "--- host_vars ---"; grep -E "shared_file_vault_secret|inline_secret" ~/stolen/host_vars/e2e-exp-u45-tgt.yaml 2>&1; rm -rf ~/stolen' < /dev/null
qvm-shutdown --wait disp-mgmt-e2e-exp-u45-tgt

echo "=== H1 ARM 2 (patched qubes_proxy.py + qubes-ansible-manage-policies) ==="
cp /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py /tmp/qubes_proxy.py.orig
cp /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies /tmp/qubes-ansible-manage-policies.orig
sha256sum /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies
cp "$WORKDIR/patched-files/qubes_proxy.py.h1" /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
cp "$WORKDIR/patched-files/qubes-ansible-manage-policies.h1" /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies
chmod 755 /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies
sha256sum /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies

qvm-run -p -u root e2e-exp-u45-tgt 'rm -f /tmp/hijack-proof.txt' < /dev/null
ansible-playbook -i /tmp/h1-proj/inv --vault-password-file /tmp/h1-proj/.vpass -e target_host=e2e-exp-u45-tgt /tmp/h1-proj/play.yml > logs/hostile/h1-arm2-patched.log 2>&1 < /dev/null
echo "h1_arm2_rc=$?"
cat logs/hostile/h1-arm2-patched.log
echo "--- e2e-exp-u45-tgt /tmp/hijack-proof.txt after patch ---"
qvm-run -p -u root e2e-exp-u45-tgt 'cat /tmp/hijack-proof.txt 2>&1 || echo NO_HIJACK_FILE' < /dev/null
echo "--- planted AppVM remained Halted ---"
qvm-ls --raw-data --fields NAME,STATE disp-mgmt-e2e-exp-u45-tgt
echo "--- direct RPC reject check ---"
QREXEC_REQUESTED_TARGET=e2e-exp-u45-tgt QREXEC_REMOTE_DOMAIN=dom0 QREXEC_SERVICE_FULL_NAME=ansible.CreateManagementPolicies+disp-mgmt-e2e-exp-u45-tgt /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies disp-mgmt-e2e-exp-u45-tgt 2>&1; echo "rpc_reject_rc=$?"
echo "--- Arm 2 regression check: normal target e2e-exp-u45-cln ---"
qvm-start --skip-if-running e2e-exp-u45-cln
ansible-playbook -i /tmp/h1-proj/inv --vault-password-file /tmp/h1-proj/.vpass -e target_host=e2e-exp-u45-cln /tmp/h1-proj/play.yml > logs/hostile/h1-arm2-regression.log 2>&1 < /dev/null
echo "h1_arm2_regression_rc=$?"
tail -20 logs/hostile/h1-arm2-regression.log

echo "=== H1 ARM 3 (reverted to stock 1.4.3) ==="
cp /tmp/qubes_proxy.py.orig /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
cp /tmp/qubes-ansible-manage-policies.orig /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies
qvm-run -p -u root e2e-exp-u45-tgt 'rm -f /tmp/hijack-proof.txt' < /dev/null
ansible-playbook -i /tmp/h1-proj/inv --vault-password-file /tmp/h1-proj/.vpass -e target_host=e2e-exp-u45-tgt /tmp/h1-proj/play.yml > logs/hostile/h1-arm3-reverted.log 2>&1 < /dev/null
echo "h1_arm3_rc=$?"
qvm-run -p -u root e2e-exp-u45-tgt 'cat /tmp/hijack-proof.txt 2>&1 || echo NO_HIJACK_FILE' < /dev/null
qvm-kill e2e-exp-u45-tgt disp-mgmt-e2e-exp-u45-tgt 2>/dev/null || true

stamp "PHASE_D (H2 & H3): !unsafe stripping, file-vault plaintext leak, escapes, and KSM=0 bare-metal O(N^2) vs O(N)"
cat > /tmp/h1-proj/play-h2.yml <<'YAML'
---
- name: Gather unsafe var on localhost and pass to disp-mgmt
  hosts: localhost
  connection: ansible.builtin.local
  gather_facts: false
  tasks:
    - name: Set unsafe fact containing Jinja2 template
      ansible.builtin.add_host:
        name: e2e-exp-u45-cln
        groups: targets
        ansible_connection: qubesos.core.qubes
        untrusted_fact: !unsafe "{{ lookup('pipe', 'echo UNSAFE_EVALUATED_IN_DISPMGMT_UID=' ~ lookup('pipe', 'id -u')) }}"

- name: Use unsafe var and check file-vault plaintext inside disp-mgmt
  hosts: e2e-exp-u45-cln
  gather_facts: true
  tasks:
    - name: Show what disp-mgmt evaluates untrusted_fact to
      ansible.builtin.debug:
        msg: "EVAL={{ untrusted_fact }} | FILE_VAULT={{ shared_file_vault_secret }}"
YAML
ansible-playbook -i /tmp/h1-proj/inv --vault-password-file /tmp/h1-proj/.vpass /tmp/h1-proj/play-h2.yml > logs/hostile/h2-unsafe-and-filevault.log 2>&1 < /dev/null
echo "h2_stock_rc=$?"
cat logs/hostile/h2-unsafe-and-filevault.log

cat > /tmp/h1-proj/play-h3.yml <<'YAML'
---
- name: Hostile output test
  hosts: e2e-exp-u45-cln
  gather_facts: false
  tasks:
    - name: Emit escapes, CR/BS/BEL, non-UTF8, and 500KB output
      ansible.builtin.shell: |
        python3 -c 'import sys; sys.stdout.buffer.write(b"ESC_START \x1b]0;PWNED_TITLE\x07 \x1b[2J \x9b31m \x1b[0;32mOK_GREEN\x1b[0m SPOOF\rFAKE_OK\b\b\x07 \xff\xfe END_ESC\n" + b"X"*500000 + b"\n")'
YAML
python3 - <<'PY'
import sys, time
sys.path.insert(0, "/usr/share/ansible/collections")
from ansible_collections.qubesos.security.plugins.strategy.qubes_proxy import filter_control_chars
for sz in (50_000, 200_000, 500_000):
    t0 = time.monotonic()
    filter_control_chars(b"A" * sz)
    print(f"KSM0_STOCK_FILTER size={sz} elapsed_s={time.monotonic()-t0:.4f}")
PY
T_S=$(date +%s%3N)
ansible-playbook -i /tmp/h1-proj/inv /tmp/h1-proj/play-h3.yml > logs/hostile/h3-raw-out.bin 2>&1 < /dev/null
H3_RC=$?
T_E=$(date +%s%3N)
echo "h3_stock_rc=$H3_RC elapsed_ms=$((T_E - T_S))"
python3 - <<'PY'
b = open("logs/hostile/h3-raw-out.bin", "rb").read()
i = b.find(b"ESC_START")
print("h3_stock len=", len(b), "ESC repr:", repr(b[i:i+140]) if i >= 0 else "NOT_FOUND")
PY

echo "=== H2/H3 patched arm ==="
cp "$WORKDIR/patched-files/qubes_proxy.py.h2h3" /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
python3 - <<'PY'
import sys, time
sys.path.insert(0, "/usr/share/ansible/collections")
from ansible_collections.qubesos.security.plugins.strategy.qubes_proxy import filter_control_chars
for sz in (50_000, 200_000, 500_000, 5_000_000):
    t0 = time.monotonic()
    filter_control_chars(b"A" * sz)
    print(f"KSM0_PATCHED_FILTER size={sz} elapsed_s={time.monotonic()-t0:.4f}")
PY
ansible-playbook -i /tmp/h1-proj/inv --vault-password-file /tmp/h1-proj/.vpass /tmp/h1-proj/play-h2.yml > logs/hostile/h2-patched.log 2>&1 < /dev/null
echo "h2_patched_rc=$?"
grep -E 'EVAL=|UNSAFE_EVALUATED|fatal|FAILED' logs/hostile/h2-patched.log
T_S=$(date +%s%3N)
ansible-playbook -i /tmp/h1-proj/inv /tmp/h1-proj/play-h3.yml > logs/hostile/h3-patched-out.bin 2>&1 < /dev/null
H3P_RC=$?
T_E=$(date +%s%3N)
echo "h3_patched_rc=$H3P_RC elapsed_ms=$((T_E - T_S))"
python3 - <<'PY'
b = open("logs/hostile/h3-patched-out.bin", "rb").read()
i = b.find(b"ESC_START")
print("h3_patched len=", len(b), "ESC repr:", repr(b[i:i+140]) if i >= 0 else "NOT_FOUND")
PY
cp /tmp/qubes_proxy.py.orig /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py

stamp "PHASE_D (H4 + #11268): broken GUI, mid-play shutdown, SIGKILL policy leak"
qvm-run -p -u root e2e-exp-u45-cln 'systemctl stop qubes-gui-agent 2>&1 || true; pgrep -a qubes-gui || echo GUI_STOPPED' < /dev/null
cat > /tmp/h1-proj/play-11268.yml <<'YAML'
---
- name: Run against qube with broken GUI
  hosts: e2e-exp-u45-cln
  gather_facts: false
  tasks:
    - name: Echo ok
      ansible.builtin.command: echo BROKEN_GUI_OK
YAML
DISPLAY=:0 ansible-playbook -i /tmp/h1-proj/inv /tmp/h1-proj/play-11268.yml > logs/triage/issue-11268.log 2>&1 < /dev/null
echo "issue_11268_rc=$?"
cat logs/triage/issue-11268.log

cat > /tmp/h1-proj/play-h4-shutdown.yml <<'YAML'
---
- name: Hostile qube powers off mid-task
  hosts: e2e-exp-u45-cln
  gather_facts: false
  tasks:
    - name: Power off self immediately
      ansible.builtin.shell: "(sleep 1; sudo poweroff -f) >/dev/null 2>&1 & sleep 15"
YAML
ansible-playbook -i /tmp/h1-proj/inv /tmp/h1-proj/play-h4-shutdown.yml > logs/hostile/h4-shutdown.log 2>&1 < /dev/null
echo "h4_shutdown_rc=$?"
tail -15 logs/hostile/h4-shutdown.log
echo "--- 30-qubes-ansible.policy after mid-play shutdown ---"
cat /run/qubes/policy.d/30-qubes-ansible.policy 2>&1 || echo "(empty/absent)"
qvm-ls --raw-data --fields NAME,STATE | grep disp-mgmt-e2e-exp-u45 || echo "(no disp-mgmt left)"

qvm-start --skip-if-running e2e-exp-u45-cln
cat > /tmp/h1-proj/play-h4-hang.yml <<'YAML'
---
- name: Hostile qube hangs while ansible-playbook gets SIGKILL
  hosts: e2e-exp-u45-cln
  gather_facts: false
  tasks:
    - name: Sleep long
      ansible.builtin.command: sleep 180
YAML
ansible-playbook -i /tmp/h1-proj/inv /tmp/h1-proj/play-h4-hang.yml > logs/hostile/h4-sigkill.log 2>&1 < /dev/null &
APID=$!
for i in $(seq 60); do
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
echo "--- disp-mgmt left running after SIGKILL ---"
qvm-ls --raw-data --fields NAME,STATE | grep disp-mgmt-e2e-exp-u45 || echo "(none)"
rm -f /run/qubes/policy.d/30-qubes-ansible.policy
for d in $(qvm-ls --raw-list | grep '^disp-mgmt-e2e-exp-u45-'); do qvm-kill "$d" 2>/dev/null || true; done

stamp "PHASE_E: Upstream collection verify-split-gpg.yml & verify-bind-dirs.yml on patched split_gpg + bind_dirs"
rm -f /etc/qubes/policy.d/30-split-*.policy
mkqube e2e-exp-u45-ci-vault-gpg black
mkqube e2e-exp-u45-ci-work blue
ansible-playbook "$WORKDIR/coll-patched/playbooks/split_gpg.yml" \
  -e vault=e2e-exp-u45-ci-vault-gpg \
  -e clients=e2e-exp-u45-ci-work > logs/coll_tests/deploy-gpg.log 2>&1 < /dev/null
echo "coll_deploy_gpg_rc=$?"
ansible-playbook "$WORKDIR/coll-patched/playbooks/bind_dirs.yml" \
  -e qubes=e2e-exp-u45-ci-work \
  -e paths=/opt/ci-test-persist \
  -e tag=ci-test > logs/coll_tests/deploy-bd.log 2>&1 < /dev/null
echo "coll_deploy_bd_rc=$?"
cat > /tmp/ci-inv <<'INI'
[ci_qubes]
e2e-exp-u45-ci-vault-gpg
e2e-exp-u45-ci-work
[ci_qubes:vars]
ansible_connection=qubesos.core.qubes
INI
ansible-playbook -i /tmp/ci-inv "$WORKDIR/coll-patched/tests/verify-split-gpg.yml" -e test_prefix=e2e-exp-u45-ci > logs/coll_tests/verify-gpg.log 2>&1 < /dev/null
echo "coll_verify_gpg_rc=$?"
tail -15 logs/coll_tests/verify-gpg.log
ansible-playbook -i /tmp/ci-inv "$WORKDIR/coll-patched/tests/verify-bind-dirs.yml" -e test_prefix=e2e-exp-u45-ci > logs/coll_tests/verify-bd.log 2>&1 < /dev/null
echo "coll_verify_bd_rc=$?"
tail -15 logs/coll_tests/verify-bd.log

stamp "ALL_PERF3BM_TESTS_COMPLETE"
