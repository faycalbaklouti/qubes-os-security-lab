#!/bin/bash
# Runs inside l3-f41/l3-f44. /src = git worktree (ro), /out = output (rw), /qb = builderv2 source_rpm scripts (ro)
# usage: in-container.sh <dist-suffix> <spec> [<spec>...]
set -euo pipefail
dist=$1; shift
rm -rf /b; mkdir -p /b; cp -a /src /b/src; sd=/b/src
git config --global --add safe.directory "*"
export BACKEND_VMM=xen
mkdir -p /root/rpmbuild/SOURCES /out/rpms /out/srpms
for spec in "$@"; do
  /qb/generate-spec "$sd" "$sd/$spec.in" "$sd/$spec" || true
  [ -f "$sd/$spec" ] || { echo "no spec $spec"; exit 1; }
  src0=$(rpmspec -P "$sd/$spec" 2>/dev/null | awk "/^Source0?:/ && !n {print \$2; n=1}")
  src0=$(basename "$src0")
  case "$src0" in *.tar.gz)
    pfx=${src0%.tar.gz}
    git -C "$sd" archive --format=tar.gz --prefix="$pfx/" -o /root/rpmbuild/SOURCES/$src0 HEAD;;
  esac
  for f in "$sd"/*; do [ -f "$f" ] && cp -n "$f" /root/rpmbuild/SOURCES/ 2>/dev/null || true; done
  dnf -y -q builddep "$sd/$spec" >/out/builddep-$(basename $spec).log 2>&1 || { tail -20 /out/builddep-$(basename $spec).log; exit 1; }
  rpmbuild -ba --define "dist $dist" --define "_smp_ncpus_max 6" "$sd/$spec" > /out/rpmbuild-$(basename $spec).log 2>&1 || { tail -40 /out/rpmbuild-$(basename $spec).log; exit 1; }
  # install fresh -devel packages so later specs in the same run can build against them
  find /root/rpmbuild/RPMS -name "*-devel-*.rpm" -newer /out/builddep-$(basename $spec).log -exec dnf -y -q install {} + >/dev/null 2>&1 || true
done
find /root/rpmbuild/RPMS -name "*.rpm" ! -name "*debug*" -exec cp {} /out/rpms/ \;
cp /root/rpmbuild/SRPMS/*.rpm /out/srpms/
git -C "$sd" log -1 --format="source HEAD %H %s" > /out/source-head.txt
cd /out/rpms && sha256sum *.rpm | tee /out/rpms.sha256
