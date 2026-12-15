set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
XEN_REPO=/srv/qubes-lab/runs/completion-20261212/H-xen-grub-winpv-rfc/xen

cd "$LANE/wt-xen"
echo "=== get_maintainer for xk/vcpu-time ==="
git show xk/vcpu-time | ./scripts/get_maintainer.pl --no-rolestats > "$LANE/logs/maintainers-vcpu-time.txt"
cat "$LANE/logs/maintainers-vcpu-time.txt"

echo "=== Building XTF ==="
make -C "$LANE/xtf" -j6 > "$LANE/logs/build-xtf.log" 2>&1
echo "XTF built OK"

if [ ! -d "$LANE/wt-xen-dbg" ]; then
  git -C "$XEN_REPO" worktree add --detach "$LANE/wt-xen-dbg" fd1959f8f6f5
fi

build_variant() {
  local wt="$1"
  local dbg="$2"
  local branch="$3"
  local tag="$4"
  local outdir="$LANE/builds/${tag}-debug${dbg}"
  mkdir -p "$outdir"
  git -C "$wt" checkout --detach -f "$branch" >/dev/null 2>&1
  if [ ! -f "$wt/xen/.config" ]; then
    make -C "$wt/xen" defconfig >/dev/null 2>&1
    if [ "$dbg" = "y" ]; then
      sed -i 's/^# CONFIG_DEBUG is not set/CONFIG_DEBUG=y/' "$wt/xen/.config"
    else
      sed -i 's/^CONFIG_DEBUG=y/# CONFIG_DEBUG is not set/' "$wt/xen/.config"
    fi
    make -C "$wt/xen" olddefconfig >/dev/null 2>&1
  fi
  make -C "$wt/xen" -j6 > "$outdir/build.log" 2>&1
  cp "$wt/xen/xen.gz" "$outdir/xen.gz"
  cp "$wt/xen/xen" "$outdir/xen"
  cp "$wt/xen/xen-syms" "$outdir/xen-syms"
  echo "Built ${tag}-debug${dbg} ($(git -C "$wt" rev-parse --short HEAD))"
}

for pair in \
  "fd1959f8f6f5:stock" \
  "xk/mtrr:mtrr" \
  "xk/vtd1:vtd1" \
  "xk/vtd2:vtd2" \
  "xk/vtd:vtd" \
  "xk/hypfs:hypfs" \
  "xk/vpic:vpic" \
  "xk/vcpu-time:vcpu-time" \
  "xk/gnttab:gnttab" \
  "xk/msix:msix"
do
  br="${pair%%:*}"
  tg="${pair##*:}"
  build_variant "$LANE/wt-xen" "n" "$br" "$tg"
  build_variant "$LANE/wt-xen-dbg" "y" "$br" "$tg"
done
echo "ALL 20 X86_64 XEN HYPERVISOR BUILDS SUCCEEDED"
