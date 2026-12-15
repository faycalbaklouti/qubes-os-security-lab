set -u
L=/srv/qubes-lab/runs/completion-20261212/H2-public-fixes
cd $L/xen
mkdir -p $L/logs
# usage: build.sh <label> <ref> <debug y|n>
label=$1; ref=$2; dbg=$3
git checkout -q --detach "$ref" || exit 1
git clean -qfdx xen >/dev/null 2>&1
make -C xen XEN_TARGET_ARCH=x86_64 defconfig >/dev/null 2>&1
if [ "$dbg" = n ]; then
  sed -i 's/^CONFIG_DEBUG=y/# CONFIG_DEBUG is not set/' xen/.config
else
  sed -i 's/^# CONFIG_DEBUG is not set/CONFIG_DEBUG=y/' xen/.config
fi
make -C xen XEN_TARGET_ARCH=x86_64 olddefconfig >/dev/null 2>&1
log=$L/logs/build-$label-x86_64-debug$dbg.log
{
  echo "== $label ref=$(git rev-parse --short=12 HEAD) requested-debug=$dbg $(date -u)"
  grep -E '^(# )?CONFIG_(DEBUG|HYPFS|INTEL_IOMMU|AMD_IOMMU|HVM)[= ]' xen/.config
  gcc --version | head -1
  nice make -C xen XEN_TARGET_ARCH=x86_64 -j12 > $L/logs/.make-$label-$dbg.out 2>&1
  echo "rc=$?"
  grep -E ' warning: | error: ' $L/logs/.make-$label-$dbg.out | head
  ls -la xen/xen.gz 2>&1
  sha256sum xen/xen.gz 2>&1
} > $log 2>&1
tail -3 $log
