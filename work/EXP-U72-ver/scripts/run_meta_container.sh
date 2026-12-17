#!/bin/bash
set -euo pipefail
mkdir -p /w/dump
cat > /etc/yum.repos.d/u72ver-extra.repo <<'REPO'
[updates-archive]
name=Fedora 41 updates archive
baseurl=https://fedoraproject-updates-archive.fedoraproject.org/fedora/41/x86_64/
enabled=1
gpgcheck=0

[q43-current]
name=q43-current
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41/
enabled=1
gpgcheck=0

[q43-current-testing]
name=q43-current-testing
baseurl=https://yum.qubes-os.org/r4.3/current-testing/host/fc41/
enabled=1
gpgcheck=0

[q43-security-testing]
name=q43-security-testing
baseurl=https://yum.qubes-os.org/r4.3/security-testing/host/fc41/
enabled=1
gpgcheck=0

[q43-unstable]
name=q43-unstable
baseurl=https://yum.qubes-os.org/r4.3/unstable/host/fc41/
enabled=1
gpgcheck=0

[tpl-itl]
name=tpl-itl
baseurl=https://yum.qubes-os.org/r4.3/templates-itl/
enabled=1
gpgcheck=0

[tpl-itl-testing]
name=tpl-itl-testing
baseurl=https://yum.qubes-os.org/r4.3/templates-itl-testing/
enabled=1
gpgcheck=0

[tpl-community]
name=tpl-community
baseurl=https://yum.qubes-os.org/r4.3/templates-community/
enabled=1
gpgcheck=0

[tpl-community-testing]
name=tpl-community-testing
baseurl=https://yum.qubes-os.org/r4.3/templates-community-testing/
enabled=1
gpgcheck=0
REPO

for f in fedora-updates-testing.repo; do
    [ -f /etc/yum.repos.d/$f ] && sed -i '0,/^enabled=0/s//enabled=1/' /etc/yum.repos.d/$f
done

dnf5 -y -q install python3-rpm python3-libdnf5 >/dev/null 2>&1
dnf5 -q makecache --releasever=41 >/dev/null 2>&1 || true

for repo in fedora updates updates-testing updates-archive q43-current q43-current-testing q43-security-testing q43-unstable tpl-itl tpl-itl-testing tpl-community tpl-community-testing; do
    echo "Querying $repo ..."
    dnf5 -q repoquery --releasever=41 --repo="$repo" --qf '@@%{full_nevra}|%{vendor}\n%{obsoletes}\n' '*' > /w/dump/$repo.obs 2>/w/dump/$repo.err || echo "warn obs $repo rc=$?"
    dnf5 -q repoquery --releasever=41 --repo="$repo" --qf '@@%{full_nevra}|%{vendor}\n%{supplements}\n' '*' > /w/dump/$repo.supp 2>>/w/dump/$repo.err || echo "warn supp $repo rc=$?"
done

python3 /w/scripts/meta_verify.py | tee /w/logs/meta_verify.txt

echo "=== CHECK libdnf5 Transaction.check_gpg_signatures() ==="
python3 - <<'PY'
import libdnf5
tx = libdnf5.base.Transaction
print("check_gpg_signatures doc:", getattr(tx, "check_gpg_signatures").__doc__)
for name in dir(tx):
    if "gpg" in name.lower() or "sig" in name.lower() or "result" in name.lower():
        print("  attr:", name, getattr(tx, name))
PY
