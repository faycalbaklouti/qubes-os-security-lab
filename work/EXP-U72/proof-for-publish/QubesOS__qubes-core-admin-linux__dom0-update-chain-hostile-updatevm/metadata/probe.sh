set -e
cp /w/obs/qubes-r43.repo /etc/yum.repos.d/
sed -i 's/^enabled=0/enabled=1/' /etc/yum.repos.d/fedora-updates-testing.repo
dnf5 -q makecache --releasever=41 >/dev/null 2>&1 || dnf5 makecache --releasever=41 2>&1 | tail -3
dnf5 -q repolist --releasever=41
dnf5 -q repoquery --releasever=41 --repo=updates --qf '@@%{full_nevra}\n%{obsoletes}\n' fedora-obsolete-packages 2>&1 | head -20
