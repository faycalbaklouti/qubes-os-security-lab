set -e
cd /w && rm -rf b-$1 && mkdir b-$1 && git -C /w/src archive --prefix=pkg/ $2 | tar -C /w/b-$1 -xf -
cd /w/b-$1/pkg && mk-build-deps -i -r -t 'apt-get -y --no-install-recommends' debian/control > /w/deps-$1.log 2>&1 || true
dpkg-query -W libicu-dev
dpkg-buildpackage -b -uc -us -j4 > /w/build-$1.log 2>&1 && echo BUILD_OK_$1 || { echo BUILD_FAIL_$1; tail -30 /w/build-$1.log; exit 1; }
grep -n -E 'unicode-generator|unicode-allowlist-table' /w/build-$1.log | head -5 || true
mkdir -p /w/x-$1 && dpkg-deb -x /w/b-$1/libqubes-pure0_*.deb /w/x-$1 && ls /w/x-$1/usr/lib/
cd /w && LD_LIBRARY_PATH=/w/x-$1/usr/lib python3 /w/uni.py > /w/uni-$1.json && python3 -c "import json; d=json.load(open('/w/uni-$1.json')); print('$1', d['count'], d['set_sha256'][:16], d['lib'])"
