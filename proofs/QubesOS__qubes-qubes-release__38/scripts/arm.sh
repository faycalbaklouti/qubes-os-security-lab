#!/bin/bash
# usage: arm.sh <name> <package dir> <key sets, comma separated> <qubes-repo-devel: none|before|during>
# One arm in a fresh Fedora 41 container: import a key set, install a qubes-release build with rpm,
# install the real qubes-repo-devel before the update or after it (before the deferred removal runs),
# then run what the scriptlets handed to systemd-run, in the order the timers would fire.
set -u
name=$1 pkgdir=$2 keysets=$3 repodevel=$4
[ -e /usr/bin/systemd-run ] && { echo 'systemd-run exists in the image, stopping'; exit 1; }
install -m 755 /t/systemd-run-stand-in /usr/bin/systemd-run
keys() { rpm -qa gpg-pubkey --qf '  %{VERSION}-%{RELEASE}  %{SUMMARY}\n' | sort; }
echo "######## $name: $pkgdir, keys from ${keysets}, qubes-repo-devel: $repodevel"
rpm --version
for set in ${keysets//,/ }; do
    for f in /t/keys/"$set"/*; do rpm --import "$f"; done
done
echo "keys before:"; keys
if [ "$repodevel" = before ]; then
    rpm -ivh --nodeps /t/rpm/repo-devel/qubes-repo-devel-*.rpm 2>&1 | grep -v NOKEY
fi
rpm -Uvh --nodeps --replacefiles /t/rpm/"$pkgdir"/qubes-release-*.noarch.rpm 2>&1 | grep -v NOKEY
echo "rpm -U exit: ${PIPESTATUS[0]}"
if [ "$repodevel" = during ]; then
    rpm -ivh --nodeps /t/rpm/repo-devel/qubes-repo-devel-*.rpm 2>&1 | grep -v NOKEY
fi
for f in $(ls /run/deferred | sort -n); do
    echo "--- timer fires: $(tr -s ' ' < "/run/deferred/$f")"
    eval "$(cat "/run/deferred/$f")"
    echo "exit: $?"
done
echo "keys after:"; keys
rpm -q qubes-release qubes-repo-devel | sed 's/^/  installed: /'
echo
