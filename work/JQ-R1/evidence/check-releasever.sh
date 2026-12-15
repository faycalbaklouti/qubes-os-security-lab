#!/bin/bash
# JQ-R1 judge check (14 Dec 2026): does export_repo_keys() in revision bd41250 follow --releasever?
# Runs the revision's own option-parsing loop and export_repo_keys() from /w/qubes-dom0-update.
set -u
echo "container: $(. /etc/os-release; echo $PRETTY_NAME), $(rpm -q dnf5)"
sed -n '/^PKGS=()$/,/^done$/p' /w/qubes-dom0-update > /tmp/args.sh
sed -n '/^export_repo_keys() {$/,/^}$/p' /w/qubes-dom0-update > /tmp/fn.sh
. /tmp/fn.sh
rm -f /etc/yum.repos.d/*.repo
mkdir -p /etc/pki/rpm-gpg /etc/dnf/vars
# dom0 of release 4.3: qubes-release provides system-release(releasever) = 4.3; stand in with a dnf var
echo 4.3 > /etc/dnf/vars/releasever
for r in 4.3 4.4; do echo "KEY-qubes-$r-primary" > /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$r-primary; done
# same shape as qubes-release's qubes-dom0.repo.in
cat > /etc/yum.repos.d/qubes-dom0.repo <<'EOF'
[qubes-dom0-current]
name=Qubes Dom0 Repository (updates)
baseurl=file:///nonexistent/r$releasever/current/host
enabled=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
EOF
echo
echo "dom0 dnf, no options:           $(dnf -q --setopt=reposdir=/etc/yum.repos.d --dump-repo-config=qubes-dom0-current | grep '^gpgkey')"
echo "UpdateVM dnf, --releasever=4.4: $(dnf -q --setopt=reposdir=/etc/yum.repos.d --releasever=4.4 --dump-repo-config=qubes-dom0-current | grep '^gpgkey')"
UPDATES_KEYRING=/tmp/keyring.asc
run() {
    rm -f "$UPDATES_KEYRING"
    echo; echo "--- qubes-dom0-update $*"
    . /tmp/args.sh
    echo "  REPO_OPTS (key export):  ${REPO_OPTS[*]:-(none)}"
    echo "  UPDATEVM_OPTS (download): ${UPDATEVM_OPTS[*]}"
    export_repo_keys; echo "  export_repo_keys rc=$?"
    if [ -e "$UPDATES_KEYRING" ]; then echo "  keyring.asc: $(tr '\n' ' ' < "$UPDATES_KEYRING")"; else echo "  keyring.asc: not written"; fi
}
# qubes-dist-upgrade-r4.3.sh STAGE 2 makes this call (with 4.3 on a 4.2 dom0); here one release later
run --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
# control: the same export with --releasever passed to it
rm -f "$UPDATES_KEYRING"; REPO_OPTS=( --releasever=4.4 )
echo; echo "--- control: export_repo_keys with REPO_OPTS=( --releasever=4.4 )"
export_repo_keys; echo "  export_repo_keys rc=$?"; echo "  keyring.asc: $(tr '\n' ' ' < "$UPDATES_KEYRING")"
