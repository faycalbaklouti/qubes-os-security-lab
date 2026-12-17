#!/bin/bash
set -e
dnf5 -y -q install python3-rpm >/dev/null 2>&1
cat > /etc/yum.repos.d/updates-archive.repo <<'EOF'
[updates-archive]
name=Fedora 41 updates archive
baseurl=https://fedoraproject-updates-archive.fedoraproject.org/fedora/41/x86_64/
enabled=1
gpgcheck=0
EOF
dnf5 -q makecache --releasever=41 --repo=updates-archive >/dev/null 2>&1 || echo "archive makecache failed"
out=/w/obs/dump
dnf5 -q repoquery --releasever=41 --repo=updates-archive --qf '@@%{full_nevra}|%{vendor}\n%{obsoletes}\n' '*' > $out/updates-archive.obs 2>$out/updates-archive.err || echo "archive repoquery rc=$?"
dnf5 -q repoquery --releasever=41 --repo=updates-archive --qf '%{name}|%{epoch}|%{version}|%{release}|%{arch}\n' '*' > $out/updates-archive.pkgs 2>>$out/updates-archive.err || true
echo "updates-archive: $(grep -c '^@@' $out/updates-archive.obs) packages, $(grep -v '^@@' $out/updates-archive.obs | grep -c .) obsoletes lines"
python3 /w/obs/match.py | head -40
cp /w/obs/work-dom0-rpmqa-perf2bm.txt /tmp/installed.real
{
  cat /tmp/installed.real
  echo 'apostrophe|1|2.6.3|1.fc41|noarch|Fedora Project|RSA/SHA256, Key ID d0622462e99d6ad1'
  echo 'R-rgdal|0|1.6.7|3.fc41|x86_64|Fedora Project|RSA/SHA256, Key ID d0622462e99d6ad1'
  echo 'qubes-gui-dom0|0|1.0.0|1.fc41|x86_64|Invisible Things Lab|RSA/SHA256, Key ID 1c3d9b627f3fada4'
} > /tmp/installed.control
sed -e 's|/w/obs/work-dom0-rpmqa-perf2bm.txt|/tmp/installed.control|' -e 's|/w/obs/report.json|/w/obs/report-control.json|' /w/obs/match.py > /tmp/match-control.py
echo "### positive control (synthetic installed entries)"
python3 /tmp/match-control.py | grep -E 'CAND|candidates|SAME' | head -20
