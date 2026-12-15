set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
XEN_REPO=/srv/qubes-lab/runs/completion-20261212/H-xen-grub-winpv-rfc/xen

# Build a tiny cached container image with gcc-aarch64-linux-gnu based on registry.gitlab.com/xen-project/xen/debian:13-x86_64
if ! podman image exists localhost/xke2e-xen-arm64:latest; then
  podman build -t localhost/xke2e-xen-arm64:latest - << 'DOCKEREOF'
FROM registry.gitlab.com/xen-project/xen/debian:13-x86_64
USER root
RUN apt-get update && apt-get install -y --no-install-recommends gcc-aarch64-linux-gnu libc6-dev-arm64-cross && rm -rf /var/lib/apt/lists/*
DOCKEREOF
fi

if [ ! -d "$LANE/wt-xen-arm64" ]; then
  git -C "$XEN_REPO" worktree add --detach "$LANE/wt-xen-arm64" fd1959f8f6f5
fi

for br_tag in "xk/hypfs:hypfs" "xk/gnttab:gnttab"; do
  br="${br_tag%%:*}"
  tg="${br_tag##*:}"
  git -C "$LANE/wt-xen-arm64" checkout -f "$br"
  for dbg in n y; do
    log="$LANE/logs/build-${tg}-arm64-debug${dbg}.log"
    podman run --rm -v "$LANE/wt-xen-arm64:/src:Z" -w /src/xen localhost/xke2e-xen-arm64:latest \
      sh -c "make XEN_TARGET_ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- clean >/dev/null 2>&1 && \
             make XEN_TARGET_ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig && \
             if [ '$dbg' = 'y' ]; then sed -i 's/^# CONFIG_DEBUG is not set/CONFIG_DEBUG=y/' .config; else sed -i 's/^CONFIG_DEBUG=y/# CONFIG_DEBUG is not set/' .config; fi && \
             make XEN_TARGET_ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig && \
             make XEN_TARGET_ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j6" > "$log" 2>&1
    echo "ARM64 build ${tg} CONFIG_DEBUG=${dbg}: OK ($(aarch64_ver=$(podman run --rm localhost/xke2e-xen-arm64:latest aarch64-linux-gnu-gcc --version | head -1); echo "$aarch64_ver"))"
  done
done
