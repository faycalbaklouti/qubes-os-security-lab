#!/bin/bash
# K1b2 e2e: unman/shaker qubes-doc & qubes-builder GitHub CLI signing key on bare-metal Qubes OS 4.3.2 (bare-metal host).
set -uo pipefail
D=/root/e2e/K1b2/gh
Q=e2e-k1b2-ghtpl
POL=/etc/qubes/policy.d/28-e2e-k1b2-gh.policy
RPC=/etc/qubes-rpc/k1b2.UpdatesProxy

run() {
  echo "+ [$Q] $1"
  qvm-run -q --pass-io --no-gui -u root "$Q" "$1" </dev/null
  echo "  (rc=$?)"
}

cleanup() {
  if [ -f "$D/proxy.pid" ]; then
    kill "$(cat "$D/proxy.pid")" 2>/dev/null || true
    rm -f "$D/proxy.pid"
  fi
  rm -f "$POL" "$RPC"
  rm -rf /srv/salt/qubes-doc /srv/salt/qubes-builder
  qvm-kill -q "$Q" 2>/dev/null || true
  qvm-remove -q -f "$Q" 2>/dev/null || true
}

reset_gh_in_qube() {
  run 'rm -f /etc/yum.repos.d/gh-cli.repo /etc/pki/rpm-gpg/gh.asc
       rpm -q gh >/dev/null 2>&1 && dnf -y -q remove gh || true
       for k in $(rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n" 2>/dev/null | grep -i "GitHub CLI" | awk "{print \$1}"); do
         rpm -e "$k" || true
       done
       dnf clean all >/dev/null 2>&1 || true'
}

case "${1:-all}" in
cleanup)
  cleanup
  ;;
all)
  trap cleanup EXIT
  test ! -e /srv/salt/qubes-doc || { echo "ERROR: /srv/salt/qubes-doc exists"; exit 1; }
  test ! -e /srv/salt/qubes-builder || { echo "ERROR: /srv/salt/qubes-builder exists"; exit 1; }
  ! qvm-check -q "$Q" 2>/dev/null || { echo "ERROR: qube $Q exists"; exit 1; }

  echo "# $(date -u)" > "$D/setup.log"
  {
    uname -r
    xl info | grep xen_version
    rpm -q qubes-core-dom0 qubes-mgmt-salt-dom0 salt
    python3 "$D/dom0-gh-proxy.py" "$D/proxy.log" >/dev/null 2>&1 &
    echo $! > "$D/proxy.pid"
    cat > "$RPC" <<'R'
#!/bin/sh
exec socat STDIO TCP:127.0.0.1:18089
R
    chmod 755 "$RPC"
    cat > "$POL" <<P
k1b2.UpdatesProxy * $Q dom0 allow
k1b2.UpdatesProxy * @anyvm @anyvm deny
P
    # Clone TemplateVM if fedora-44-xfce is halted; otherwise create an isolated AppVM with updates-proxy-setup
    TSTATE=$(qvm-ls --raw-data --fields STATE fedora-44-xfce)
    echo "fedora-44-xfce state: $TSTATE"
    if [ "$TSTATE" = "Halted" ]; then
      qvm-clone -q fedora-44-xfce "$Q"
    else
      qvm-create -q --class AppVM --template fedora-44-xfce --label gray "$Q"
    fi
    qvm-prefs -q "$Q" netvm ''
    qvm-prefs -q "$Q" memory 900
    qvm-prefs -q "$Q" maxmem 1600
    qvm-prefs -q "$Q" management_dispvm default-dvm
    qvm-service -q "$Q" updates-proxy-setup on
    qvm-start -q "$Q"
    run 'mkdir -p /etc/systemd/system/qubes-updates-proxy-forwarder@.service.d
         printf "[Service]\nExecStart=\nExecStart=/usr/bin/qrexec-client-vm --use-stdin-socket dom0 k1b2.UpdatesProxy\n" > /etc/systemd/system/qubes-updates-proxy-forwarder@.service.d/k1b2.conf
         systemctl daemon-reload
         systemctl restart qubes-updates-proxy-forwarder.socket
         cat /etc/fedora-release
         rpm -q dnf5 rpm
         grep "^proxy=" /etc/dnf/dnf.conf
         curl -sSI --proxy http://127.0.0.1:8082 https://cli.github.com/packages/githubcli-archive-keyring.asc | head -n 3'
  } >> "$D/setup.log" 2>&1

  # 1. Stock qubes-doc.install
  {
    echo "# Stock qubes-doc.install (main 963a992) — $(date -u)"
    reset_gh_in_qube
    cp -a "$D/stock/qubes-doc" /srv/salt/qubes-doc
    sha256sum /srv/salt/qubes-doc/gh.asc /srv/salt/qubes-doc/gh-cli.repo
    echo "+ qubesctl --skip-dom0 --show-output --targets=$Q state.apply qubes-doc.install"
    timeout 900 qubesctl --skip-dom0 --show-output --targets="$Q" state.apply qubes-doc.install 2>&1
    echo "qubesctl_rc=$?"
    rm -rf /srv/salt/qubes-doc
    run 'sha256sum /etc/pki/rpm-gpg/gh.asc; cat /etc/yum.repos.d/gh-cli.repo; rpm -q gh; rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n" | grep -i "GitHub CLI" || true'
  } > "$D/state-qubes-doc-stock.log" 2>&1

  # 2. Stock qubes-builder.install
  {
    echo "# Stock qubes-builder.install (main 963a992) — $(date -u)"
    reset_gh_in_qube
    cp -a "$D/stock/qubes-builder" /srv/salt/qubes-builder
    sha256sum /srv/salt/qubes-builder/gh.asc /srv/salt/qubes-builder/gh-cli.repo
    echo "+ qubesctl --skip-dom0 --show-output --targets=$Q state.apply qubes-builder.install"
    timeout 900 qubesctl --skip-dom0 --show-output --targets="$Q" state.apply qubes-builder.install 2>&1
    echo "qubesctl_rc=$?"
    rm -rf /srv/salt/qubes-builder
    run 'rpm -q gh; rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n" | grep -i "GitHub CLI" || true'
  } > "$D/state-qubes-builder-stock.log" 2>&1

  # 3. Patched qubes-doc.install
  {
    echo "# Patched qubes-doc.install — $(date -u)"
    reset_gh_in_qube
    cp -a "$D/patched/qubes-doc" /srv/salt/qubes-doc
    sha256sum /srv/salt/qubes-doc/gh.asc /srv/salt/qubes-doc/gh-cli.repo
    gpg --show-keys --with-colons /srv/salt/qubes-doc/gh.asc 2>/dev/null | awk -F: '/^pub/{p=$5" exp="$7} /^fpr/{print p" fpr="$10}'
    echo "+ qubesctl --skip-dom0 --show-output --targets=$Q state.apply qubes-doc.install"
    timeout 900 qubesctl --skip-dom0 --show-output --targets="$Q" state.apply qubes-doc.install 2>&1
    echo "qubesctl_rc=$?"
    rm -rf /srv/salt/qubes-doc
    run 'sha256sum /etc/pki/rpm-gpg/gh.asc; cat /etc/yum.repos.d/gh-cli.repo; gh --version; rpm -q gh podman ruby nodejs gnupg2 qubes-gpg-split; rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n" | grep -i "GitHub CLI"'
  } > "$D/state-qubes-doc-patched.log" 2>&1

  # 4. Patched qubes-builder.install
  {
    echo "# Patched qubes-builder.install — $(date -u)"
    reset_gh_in_qube
    cp -a "$D/patched/qubes-builder" /srv/salt/qubes-builder
    sha256sum /srv/salt/qubes-builder/gh.asc /srv/salt/qubes-builder/gh-cli.repo
    echo "+ qubesctl --skip-dom0 --show-output --targets=$Q state.apply qubes-builder.install"
    timeout 900 qubesctl --skip-dom0 --show-output --targets="$Q" state.apply qubes-builder.install 2>&1
    echo "qubesctl_rc=$?"
    rm -rf /srv/salt/qubes-builder
    run 'gh --version; rpm -q gh mock createrepo_c fedpkg reprepro podman rpm-sign; rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n" | grep -i "GitHub CLI"'
  } > "$D/state-qubes-builder-patched.log" 2>&1

  echo "GH_E2E_ALL_DONE"
  ;;
esac
