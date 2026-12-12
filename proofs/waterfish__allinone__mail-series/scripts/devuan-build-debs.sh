#!/bin/bash
# Runs inside docker.io/devuan/devuan:excalibur. Builds Qubes agent .debs from the
# R4.3-0.0.7 source tarballs with the devuan-qports debian/ dirs.
#   $1 = variant name (patched|stock), $2 = devuan-qports tree, $3 = output dir
#   $4.. = optional list of qports dirs to build (default: all 7 touched by patch 2/2)
set -euo pipefail
variant=$1; qports=$2; out=$3; shift 3
UP=/lane/work/devuan/allinone/upstream/deb-srctar
export DEBIAN_FRONTEND=noninteractive
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; chmod 755 /usr/sbin/policy-rc.d
apt-get update -qq
apt-get install -y -qq --no-install-recommends build-essential devscripts debhelper dpkg-dev \
    equivs fakeroot git ca-certificates quilt >/dev/null
mkdir -p "$out" /build
cd /build

build_one() {   # $1 tarball path, $2 debian dir (or "" to use the tarball's own)
    local tb=$1 deb=$2 top
    top=$(tar tzf "$tb" | sed -n 1p | cut -d/ -f1)
    rm -rf "/build/$top"; tar xzf "$tb" -C /build
    # overlay as in upstream/deb-srctar/builddeb.md: cp -r <qports>/<pkg>/debian <src>/
    if [ -n "$deb" ]; then cp -a "$deb/." "/build/$top/debian/"; fi
    cd "/build/$top"
    mk-build-deps -i -r -t 'apt-get -y -qq --no-install-recommends' debian/control >/dev/null
    echo "== building $top ($variant)"
    dpkg-buildpackage -b -uc -us -j8 > "$out/$top.log" 2>&1 || { tail -40 "$out/$top.log"; exit 1; }
    cd /build
    # install what was built so later packages find their -dev deps
    apt-get install -y -qq --no-install-recommends $(ls /build/*.deb | grep -v -e dbgsym -e '\-tests_') >/dev/null || true
    mv /build/*.deb "$out/" 2>/dev/null || true
    rm -f /build/*.buildinfo /build/*.changes
}

pkgs=("$@")
[ ${#pkgs[@]} -gt 0 ] || pkgs=(deps qubes-vm-utils qubes-db-vm qubes-vm-qrexec qubes-vm-core qubes-vm-gui qubes-input-proxy qubes-gpg-split)
for p in "${pkgs[@]}"; do
    case $p in
        deps)
            build_one $UP/dontneedchange/qubes-core-vchan-xen-4.2.8.tar.gz ""
            build_one $UP/dontneedchange/qubes-gui-common-4.3.1.tar.gz "" ;;
        qubes-vm-utils)    build_one $UP/needdevuan-qports/qubes-linux-utils-4.3.17.tar.gz "$qports/$p/debian" ;;
        qubes-db-vm)       build_one $UP/needdevuan-qports/qubes-core-qubesdb-4.3.3.tar.gz "$qports/$p/debian" ;;
        qubes-vm-qrexec)   build_one $UP/needdevuan-qports/qubes-core-qrexec-4.3.12.tar.gz "$qports/$p/debian" ;;
        qubes-vm-core)     build_one $UP/needdevuan-qports/qubes-core-agent-linux-4.3.46.tar.gz "$qports/$p/debian" ;;
        qubes-vm-gui)      build_one $UP/needdevuan-qports/qubes-gui-agent-linux-4.3.18.tar.gz "$qports/$p/debian" ;;
        qubes-input-proxy) build_one $UP/needdevuan-qports/qubes-app-linux-input-proxy-1.0.46.tar.gz "$qports/$p/debian" ;;
        qubes-gpg-split)   build_one $UP/needdevuan-qports/qubes-app-linux-split-gpg-2.0.84.tar.gz "$qports/$p/debian" ;;
        *) echo "unknown $p"; exit 2 ;;
    esac
done
cd "$out"; sha256sum *.deb > SHA256SUMS
echo "BUILD_DONE $variant $(ls *.deb | wc -l) debs"
