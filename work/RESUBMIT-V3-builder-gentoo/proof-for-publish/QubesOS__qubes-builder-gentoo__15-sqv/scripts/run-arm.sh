#!/bin/bash
# One arm, run as root inside the executor image. It runs builder-gentoo's
# 00_prepare.sh and 01_install_core.sh the way qubes-builderv2's prepare-image
# runs them (`env -i` with the template variables). With a web root as second
# argument, the container is started with
# `--add-host distfiles.gentoo.org:127.0.0.1` and the web server started here
# answers the build's plain-HTTP downloads; with "live" the build talks to the
# real network. /usr/sbin/chroot is a stub mounted by the caller, so each run
# stops at the first command inside the new chroot, after the stage3 and
# Portage checks and extractions.
# usage: run-arm.sh <builder-gentoo tree> <web root|live> <fresh|existing>
set -u
tree=$1
www=$2
gnupg_home=$3

echo "### tools in the image: $(rpm -q sequoia-sqv gnupg2 | tr '\n' ' ')"
echo "### sqv: $(sqv --version 2>&1 || true)"
if [ "$www" != live ]; then
    coproc SRV { exec python3 -u -m http.server 80 --bind 127.0.0.1 --directory "$www" 2>&1; }
    exec 3<&"${SRV[0]}"
    if ! read -t 10 -r first <&3; then
        echo "web server did not start"
        exit 2
    fi
    cat <&3 > /tmp/http.log &
    log_pid=$!
    echo "### files served as http://distfiles.gentoo.org (sha256 prefix, path)"
    (cd "$www" && find . -type f | sort | while read -r f; do printf '%s %s\n' "$(sha256sum "$f" | cut -c1-16)" "$f"; done)
fi

if [ "$gnupg_home" = existing ]; then
    env -i PATH=/usr/bin:/bin gpg --list-keys > /dev/null 2>&1
fi
echo "### root GnuPG home before the build: $gnupg_home ($(ls -d /root/.gnupg 2>/dev/null || echo none))"

echo "### build"
mkdir -p /tmp/run/cache /tmp/run/install
env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=POSIX INSTALL_DIR=/tmp/run/install \
    DIST=gentoo DISTRIBUTION=gentoo TEMPLATE_FLAVOR=minimal VERBOSE=0 DEBUG=0 \
    TEMPLATE_CONTENT_DIR="$tree/scripts" KEYS_DIR="$tree/keys" CACHE_DIR=/tmp/run/cache \
    ${GENTOO_DISTFILES:+GENTOO_DISTFILES=$GENTOO_DISTFILES} \
    bash -c '"$TEMPLATE_CONTENT_DIR/00_prepare.sh" && "$TEMPLATE_CONTENT_DIR/01_install_core.sh"' 2>&1 \
    | grep -v -E '^(/dev/|overlay |proc |sysfs |tmpfs |devpts |mqueue |shm |cgroup|none |securityfs |debugfs |tracefs |configfs |fusectl |pstore |bpf |hugetlbfs |binfmt_misc |nsfs |efivarfs |ramfs |rpc_pipefs |nfsd |autofs |sunrpc |fuse)'
echo "### exit code: ${PIPESTATUS[0]}"
for f in MODIFIED etc/gentoo-release etc/.extracted_stage3 usr/portage/Manifest etc/.extracted_portage; do
    if [ -e "/tmp/run/install/$f" ]; then
        echo "### install dir: $f present"
    else
        echo "### install dir: $f absent"
    fi
done
if [ "$www" != live ]; then
    kill "$SRV_PID"
    wait "$log_pid"
    echo "### requests the build sent to distfiles.gentoo.org"
    grep -o '"GET [^"]*" [0-9]*' /tmp/http.log
fi
