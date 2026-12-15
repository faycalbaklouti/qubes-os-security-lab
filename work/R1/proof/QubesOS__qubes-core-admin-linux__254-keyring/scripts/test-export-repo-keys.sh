#!/bin/bash
# Key selection of qubes-dom0-update's export_repo_keys() (revision bd41250), run in a Fedora 41 container
set -u
echo "container: $(. /etc/os-release; echo $PRETTY_NAME), $(rpm -q dnf5)"
sed -n '/^export_repo_keys() {$/,/^}$/p' /w/qubes-dom0-update > /tmp/fn.sh
. /tmp/fn.sh
rm -f /etc/yum.repos.d/*.repo
mkdir -p /etc/pki/rpm-gpg
for k in A B D1; do echo "KEY-$k" > /etc/pki/rpm-gpg/TEST-$k; done
cat > /etc/yum.repos.d/test.repo <<'EOF'
[a]
name=a
baseurl=file:///nonexistent/a
enabled=1
gpgkey=file:///etc/pki/rpm-gpg/TEST-A
[b]
name=b
baseurl=file:///nonexistent/b
enabled=0
gpgkey=file:///etc/pki/rpm-gpg/TEST-B
[c]
name=c
baseurl=file:///nonexistent/c
enabled=1
gpgkey=https://example.org/TEST-C.asc
[d]
name=d
baseurl=file:///nonexistent/d
enabled=1
gpgkey=file:///etc/pki/rpm-gpg/TEST-D1, file:///etc/pki/rpm-gpg/TEST-missing
EOF
UPDATES_KEYRING=/tmp/keyring.asc
t() {
    REPO_OPTS=( "$@" ); rm -f "$UPDATES_KEYRING"
    echo; echo "--- REPO_OPTS: ${REPO_OPTS[*]:-(none)}"
    export_repo_keys; echo "  rc=$?"
    if [ -e "$UPDATES_KEYRING" ]; then echo "  keyring: $(tr '\n' ' ' < "$UPDATES_KEYRING")"; else echo "  keyring: not written"; fi
}
t
t --enablerepo=b
t --disablerepo=a --disablerepo=d
t '--disablerepo=*'
