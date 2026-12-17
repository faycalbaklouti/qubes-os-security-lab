#!/bin/bash
# Second evidence pass: securedrop-client and tfc files at the audited commits, rust-vmm-xen on other branches, privcmd checks, libusb releases
set -u
D=/srv/qubes-lab/runs/completion-20261212/LHF-SWEEP-SH-RUST-20261217-ver/raw
R=/srv/qubes-lab/repos
SD=72630be6f5c6b82df7a14c21273e08b33e7db009
TFC=ab76f2d8a829bdcfe3f3e98373093d60f7cd43e9
gh() { timeout 30 curl -fsSL "https://raw.githubusercontent.com/$1/$2/$3"; }
hdr() { echo "== host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"; }

{ hdr
echo "== securedrop-client @ $SD"
echo "== Cargo.lock url/h2/tokio"; gh freedomofpress/securedrop-client $SD Cargo.lock | grep -A1 -E '^name = "(url|h2|tokio|reqwest)"$'
echo "== proxy/src/main.rs"; gh freedomofpress/securedrop-client $SD proxy/src/main.rs | cat -n | sed -n '25,45p;235,330p'
echo "== proxy qrexec service file"; gh freedomofpress/securedrop-client $SD proxy/qubes/securedrop.Proxy 2>&1 | head -20
echo "== app/package.json zod/tar"; gh freedomofpress/securedrop-client $SD app/package.json | grep -n -E '"(zod|tar)"'
echo "== app/src/schemas.ts 60-95"; gh freedomofpress/securedrop-client $SD app/src/schemas.ts | cat -n | sed -n '60,95p'
} > "$D/lead2-6-securedrop-source.log" 2>&1

{ hdr
echo "== maqp/tfc @ $TFC"
for f in install/requirements.txt install/requirements-relay.txt; do echo "-- $f"; gh maqp/tfc $TFC $f | grep -n -i -E "cryptography|urllib3|certifi|idna"; done
echo "-- src/common/crypto/algorithms/x448.py"; gh maqp/tfc $TFC src/common/crypto/algorithms/x448.py | cat -n | sed -n '1,80p'
} > "$D/lead9-tfc-source.log" 2>&1

{ hdr
X=xen-ioctls/src/xfm/xfm.rs
echo "== QubesOS/rust-vmm-xen origin/main retry_paged_pages"; git -C "$R/rust-vmm-xen" show origin/main:$X 2>&1 | grep -n -A20 "fn retry_paged_pages" | head -30
echo "== rust-vmm/xen main retry_paged_pages"; gh rust-vmm/xen main $X | grep -n -A20 "fn retry_paged_pages" | head -30
echo "== callers of xenforeignmemory_map in virtio-pvh branch"; grep -rn "xenforeignmemory_map\b\|xenforeignmemory_map(" "$R/rust-vmm-xen" --include=*.rs | grep -v "fn xenforeignmemory_map" | head
echo "== Linux privcmd_ioctl_mmap_batch order of checks (torvalds master)"; gh torvalds/linux master drivers/xen/privcmd.c | grep -n -A60 "static long privcmd_ioctl_mmap_batch" | grep -n -E "gather_array|find_vma|EINVAL|vm_ops|privcmd_vma_range_is_mapped|copy_to_user|mmap_return_errors|ENOENT" | head -30
echo "== qubes-builderv2 configs mentioning rust-vmm-xen or vhost"; grep -rn -E "rust-vmm-xen|vhost-frontend" "$R/qubes-builderv2/example-configs" 2>&1 | head
} > "$D/lead4-5-shipping-and-privcmd.log" 2>&1

{ hdr
echo "== libusb release tags (latest 6)"; timeout 30 git ls-remote --tags https://github.com/libusb/libusb 'refs/tags/v1.0.*' | grep -v '\^{}' | awk -F/ '{print $3}' | sort -V | tail -6
echo "== stubdom-linux open PRs touching libusb (GitHub search API, anonymous)"; timeout 30 curl -fsS "https://api.github.com/search/issues?q=repo:QubesOS/qubes-vmm-xen-stubdom-linux+libusb" | grep -E '"(title|html_url|state)"' | head -12
echo "== qubes-issues mentioning libusb stubdom"; timeout 30 curl -fsS "https://api.github.com/search/issues?q=repo:QubesOS/qubes-issues+libusb+stubdom" | grep -E '"(title|html_url|state)"' | head -12
echo "== stubdom rootfs/init 100-120"; sed -n '100,120p' "$R/qubes-vmm-xen-stubdom-linux/rootfs/init" | cat -n
echo "== qusb.sh"; cat -n "$R/qubes-vmm-xen-stubdom-linux/helpers/qusb.sh" | head -40
} > "$D/lead3-stubdom-extra.log" 2>&1

{ hdr
echo "== GitHub search for refresh_another / udev-block-add-change word splitting"
for q in "repo:QubesOS/qubes-issues+udev-block-add-change" "repo:QubesOS/qubes-linux-utils+refresh_another" "repo:QubesOS/qubes-linux-utils+udev-block-add-change+is:pr"; do
  echo "-- $q"; timeout 30 curl -fsS "https://api.github.com/search/issues?q=$q" | grep -E '"(total_count|title|html_url|state)"' | head -12; done
} > "$D/lead1-udev/02-dup-search.log" 2>&1
ls -la "$D" "$D/lead1-udev"
