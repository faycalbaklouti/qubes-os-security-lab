#!/bin/bash
# Runs builder-gentoo's 00_prepare.sh and 01_install_core.sh the way
# qubes-builderv2's prepare-image runs them (root, `env -i` with the template
# Makefile's variables). The container is started with
# `--add-host distfiles.gentoo.org:127.0.0.1`, so the build's plain-HTTP
# downloads reach the web server started here instead of Gentoo: that server
# plays the attacker on the network path.
#
# With "existing" as the third argument, root's GnuPG home is created by one
# gpg call before the build, as on a host where root has used gpg before;
# with "fresh" it doesn't exist yet, as in a new executor container.
#
# usage: attack-run.sh <builder-gentoo tree> <web root> <fresh|existing>
set -u
tree=$1
www=$2
gnupg_home=$3

coproc SRV { exec python3 -u -m http.server 80 --bind 127.0.0.1 --directory "$www" 2>&1; }
exec 3<&"${SRV[0]}"
if ! read -t 10 -r first <&3; then
    echo "web server did not start"
    exit 2
fi
cat <&3 > /tmp/http.log &
log_pid=$!

if [ "$gnupg_home" = existing ]; then
    env -i PATH=/usr/bin:/bin gpg --list-keys > /dev/null 2>&1
fi
echo "### root GnuPG home before the build: $gnupg_home ($(ls -d /root/.gnupg 2>/dev/null || echo none))"

echo "### files served as http://distfiles.gentoo.org"
(cd "$www" && find . -type f | sort)
echo "### build"
mkdir -p /tmp/run/cache /tmp/run/install
env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=POSIX INSTALL_DIR=/tmp/run/install \
    DIST=gentoo DISTRIBUTION=gentoo TEMPLATE_FLAVOR=minimal VERBOSE=0 DEBUG=0 \
    TEMPLATE_CONTENT_DIR="$tree/scripts" KEYS_DIR="$tree/keys" CACHE_DIR=/tmp/run/cache \
    ${GENTOO_DISTFILES:+GENTOO_DISTFILES=$GENTOO_DISTFILES} \
    bash -c '"$TEMPLATE_CONTENT_DIR/00_prepare.sh" && "$TEMPLATE_CONTENT_DIR/01_install_core.sh"'
echo "### exit code: $?"
for f in MODIFIED etc/.extracted_stage3 etc/gentoo-release; do
    if [ -e "/tmp/run/install/$f" ]; then
        echo "### install dir: $f present"
    else
        echo "### install dir: $f absent"
    fi
done
kill "$SRV_PID"
wait "$log_pid"
echo "### requests the build sent to distfiles.gentoo.org"
grep -o '"GET [^"]*" [0-9]*' /tmp/http.log
