#!/bin/bash
# JQ-R1 judge check (14 Dec 2026): other dnf repo-selection options vs export_repo_keys() in revision bd41250
set -u
echo "container: $(. /etc/os-release; echo $PRETTY_NAME), $(rpm -q dnf5)"
sed -n '/^PKGS=()$/,/^done$/p' /w/qubes-dom0-update > /tmp/args.sh
sed -n '/^export_repo_keys() {$/,/^}$/p' /w/qubes-dom0-update > /tmp/fn.sh
. /tmp/fn.sh
rm -f /etc/yum.repos.d/*.repo
mkdir -p /etc/pki/rpm-gpg /etc/dnf/vars
echo 4.3 > /etc/dnf/vars/releasever
for k in primary unstable; do echo "KEY-qubes-4.3-$k" > /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-$k; done
cat > /etc/yum.repos.d/qubes-dom0.repo <<'EOF'
[qubes-dom0-current]
name=current
baseurl=file:///nonexistent/current
enabled=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
[qubes-dom0-unstable]
name=unstable
baseurl=file:///nonexistent/unstable
enabled=0
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-unstable
EOF
UPDATES_KEYRING=/tmp/keyring.asc
enabled() { dnf -q --setopt=reposdir=/etc/yum.repos.d "$@" --dump-repo-config='*' | awk '/^======== /{id=$2} $1=="enabled"&&$3=="1"{printf "%s ", id}'; }
run() {
    rm -f "$UPDATES_KEYRING"
    echo; echo "--- qubes-dom0-update $*"
    . /tmp/args.sh
    opts=(); for o in "${UPDATEVM_OPTS[@]}"; do [[ $o == -* ]] && opts+=( "$o" ); done
    echo "  repos the UpdateVM's dnf enables with ${opts[*]}: $(enabled "${opts[@]}" 2>&1)"
    echo "  REPO_OPTS (key export): ${REPO_OPTS[*]:-(none)}"
    export_repo_keys; echo "  export_repo_keys rc=$?"
    if [ -e "$UPDATES_KEYRING" ]; then echo "  keyring.asc: $(tr '\n' ' ' < "$UPDATES_KEYRING")"; else echo "  keyring.asc: not written"; fi
}
run --enablerepo=qubes-dom0-unstable upgrade-placeholder
run --repo=qubes-dom0-unstable upgrade-placeholder
run --setopt=qubes-dom0-unstable.enabled=1 upgrade-placeholder
