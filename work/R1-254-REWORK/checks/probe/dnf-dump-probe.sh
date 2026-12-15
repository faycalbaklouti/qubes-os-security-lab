#!/bin/bash
# R1-254-REWORK: how does dnf5 handle --dump-repo-config together with a command,
# command options and positional arguments? Run in a container without network.
set -u
echo "container: $(. /etc/os-release; echo "$PRETTY_NAME"), $(rpm -q dnf5), uid $(id -u)"
R=/tmp/probe/repos; K=/tmp/probe/keys
mkdir -p "$R" "$K"
for k in 4.3-primary 4.4-primary 4.3-unstable; do echo "KEY-$k" > "$K/RPM-GPG-KEY-qubes-$k"; done
# same shape as qubes-release's qubes-dom0.repo.in (https metalinks, no network here)
cat > "$R/qubes-dom0.repo" <<EOF
[qubes-dom0-current]
name = current
metalink = https://yum.qubes-os.org/r\$releasever/current/host/fc41/repodata/repomd.xml.metalink
enabled = 1
gpgcheck = 1
gpgkey = file://$K/RPM-GPG-KEY-qubes-\$releasever-primary
[qubes-dom0-unstable]
name = unstable
metalink = https://yum.qubes-os.org/r\$releasever/unstable/host/fc41/repodata/repomd.xml.metalink
enabled = 0
gpgcheck = 1
gpgkey = file://$K/RPM-GPG-KEY-qubes-\$releasever-unstable
EOF
enabled_keys() {  # summarize a --dump-repo-config output: enabled repo -> gpgkey
    awk '/^======== /{id=$2} $1=="enabled"{en[id]=$3} $1=="gpgkey"{sub(/^[^=]*= */,""); k[id]=$0}
         END{for (i in en) if (en[i]=="1") printf "%s(%s) ", i, k[i]}'
}
t() {
    local out rc
    echo; echo "--- dnf $*"
    out=$(timeout 60 dnf -q --setopt=reposdir="$R" "$@" 2>/tmp/probe/err); rc=$?
    echo "  rc=$rc  enabled: $(printf '%s\n' "$out" | enabled_keys)"
    sed 's/^/  stderr: /' /tmp/probe/err | head -5
}
# releasever as dom0 R4.3 has it (qubes-release provides system-release(releasever) = 4.3)
mkdir -p /etc/dnf/vars 2>/dev/null && echo 4.3 > /etc/dnf/vars/releasever 2>/dev/null
echo "releasever for this probe: $(cat /etc/dnf/vars/releasever 2>/dev/null || echo 'not set (non-root)')"
t --dump-repo-config='*'
t --allowerasing --dump-repo-config='*'
t --best --dump-repo-config='*'
t update --exclude='qubes-template-*' --best --allowerasing -y --releasever=4.4 qubes-release --dump-repo-config='*'
t upgrade --exclude='qubes-template-*' -y --repo=qubes-dom0-unstable --dump-repo-config='*'
t upgrade --exclude='qubes-template-*' -y --repoid=qubes-dom0-unstable --dump-repo-config='*'
t upgrade --exclude='qubes-template-*' -y --setopt=qubes-dom0-unstable.enabled=1 --dump-repo-config='*'
t upgrade --exclude='qubes-template-*' -y --enablerepo=qubes-dom0-unstable --dump-repo-config='*'
t upgrade --exclude='qubes-template-*' -y --enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0 --dump-repo-config='*'
t upgrade --exclude='qubes-template-*' -y '--disablerepo=*' --dump-repo-config='*'
t install --exclude='qubes-template-*' --allowerasing pipewire pipewire-pulseaudio --dump-repo-config='*'
t swap --exclude='qubes-template-*' --allowerasing pipewire pulseaudio --dump-repo-config='*'
t swap --exclude='qubes-template-*' --allowerasing --dump-repo-config='*'
t install --exclude='qubes-template-*' --dump-repo-config='*'
t reinstall --exclude='qubes-template-*' -y qubes-rpm-oxide --dump-repo-config='*'
t downgrade --exclude='qubes-template-*' -y tzdata --dump-repo-config='*'
t distro-sync --exclude='qubes-template-*' --best --allowerasing -y --dump-repo-config='*'
t remove --exclude='qubes-template-*' -y foo --dump-repo-config='*'
t upgrade-to --exclude='qubes-template-*' foo --dump-repo-config='*'
t upgrade --exclude='qubes-template-*' --refresh --skip-broken -y --dump-repo-config='*'
t upgrade --exclude='qubes-template-*' --setvar=releasever=4.4 --dump-repo-config='*'
echo; echo "--- timing of one call"
time (dnf -q --setopt=reposdir="$R" update -y --releasever=4.4 qubes-release --dump-repo-config='*' >/dev/null 2>&1)
echo; echo "--- raw dump format (first 12 lines)"
dnf -q --setopt=reposdir="$R" upgrade -y --dump-repo-config='qubes-dom0-current' 2>&1 | head -12
