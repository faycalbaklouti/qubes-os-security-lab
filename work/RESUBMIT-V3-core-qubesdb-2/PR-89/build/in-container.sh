#!/bin/bash
# Runs in the Fedora build container. /src = checkout (ro), /out = output,
# /qb = qubes-builderv2 generate-spec. usage: in-container.sh <dist> <spec>...
set -euo pipefail
dist=$1; shift
rm -rf /b; mkdir -p /b; cp -a /src /b/src; sd=/b/src
git config --global --add safe.directory "*"
export BACKEND_VMM=xen
mkdir -p /root/rpmbuild/SOURCES /out/rpms
for spec in "$@"; do
  /qb/generate-spec "$sd" "$sd/$spec.in" "$sd/$spec"
  src0=$(basename "$(rpmspec -P "$sd/$spec" | awk '/^Source0?:/ && !n {print $2; n=1}')")
  git -C "$sd" archive --format=tar.gz --prefix="${src0%.tar.gz}/" -o /root/rpmbuild/SOURCES/$src0 HEAD
  dnf -y -q builddep "$sd/$spec" > /out/builddep-$(basename $spec).log 2>&1
  rpmbuild -ba --define "dist $dist" "$sd/$spec" > /out/rpmbuild-$(basename $spec).log 2>&1
  echo "rpmbuild $(basename $spec): ok"
  find /root/rpmbuild/RPMS -name "*-devel-*.rpm" -exec dnf -y -q install {} + > /dev/null 2>&1 || true
done
find /root/rpmbuild/RPMS -name "*.rpm" ! -name "*debug*" -exec cp {} /out/rpms/ \;
(cd /out/rpms && sha256sum *.rpm > /out/rpms.sha256)

cp -a /src /b/plain
make -C /b/plain all > /out/make-all.log 2>&1
echo "make all: ok"
dnf -y -q install clang compiler-rt zip > /out/clang-install.log 2>&1
cp -a /src /b/fuzz
CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer \
  make -C /b/fuzz/fuzz db-daemon_fuzzer > /out/fuzz-build.log 2>&1
echo "fuzz target: ok ($(clang --version | head -1))"
/b/fuzz/fuzz/db-daemon_fuzzer -runs=0 /b/fuzz/fuzz/seed-corpus > /out/fuzz-seed-run.log 2>&1
echo "fuzz seed corpus run: ok ($(grep -c . /out/fuzz-seed-run.log) log lines)"
git -C "$sd" log -1 --format="source HEAD %H %s" > /out/source-head.txt
