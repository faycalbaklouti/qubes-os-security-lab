import glob, os, re, shutil, subprocess

LANE = "/srv/qubes-lab/runs/completion-20261212/XK-e2e"
WT = f"{LANE}/wt-xen"
H2 = "/srv/qubes-lab/runs/completion-20261212/H2-public-fixes/kits"
H3 = "/srv/qubes-lab/runs/completion-20261212/H3-xen-boundary/kits"

# 1. Fix the two bad Fixes hashes + reviewer required changes in H3 and H2 kit files AND copy all 9 kits into XK-e2e/kits/
for k in ["xen-hvm-mtrr-save", "xen-vtd-fault-regs-rmrr", "xen-hypfs-path-buffer", "xen-libxl-qmp-early-reply", "xen-vchan-socket-proxy-eagain"]:
    dst = f"{LANE}/kits/{k}"
    if os.path.exists(dst):
        shutil.rmtree(dst)
    shutil.copytree(f"{H2}/{k}", dst)

for k in ["01-vpic-poll-lock", "02-vcpu-time-remote-update", "03-gnttab-eperm", "04-msix-desc-rcu"]:
    dst = f"{LANE}/kits/{k}"
    if os.path.exists(dst):
        shutil.rmtree(dst)
    shutil.copytree(f"{H3}/{k}", dst)

# Fix H3 in-place bad hashes right away per orchestrator note:
for path in [
    f"{H3}/02-vcpu-time-remote-update/0001-x86-don-t-force-a-time-update-for-a-remote-vCPU-on-a.patch",
    f"{H3}/msg-time.txt",
]:
    if os.path.exists(path):
        t = open(path).read().replace("c2e285ea0e6c", "c2e285ea0e6d")
        open(path, "w").write(t)

for path in [
    f"{H3}/03-gnttab-eperm/0001-gnttab-cope-with-EPERM-from-check_get_page_from_gfn.patch",
    f"{H3}/msg-gnttab.txt",
]:
    if os.path.exists(path):
        t = open(path).read().replace("753cb68e653f", "753cb68e6530")
        open(path, "w").write(t)

# Export our clean git format-patch patches from wt-xen branches into XK-e2e/kits/
branch_to_kit = [
    ("xk/mtrr", f"{LANE}/kits/xen-hvm-mtrr-save", "[RFC PATCH]"),
    ("xk/hypfs", f"{LANE}/kits/xen-hypfs-path-buffer", "[RFC PATCH]"),
    ("xk/qmp", f"{LANE}/kits/xen-libxl-qmp-early-reply", "[RFC PATCH]"),
    ("xk/vchan", f"{LANE}/kits/xen-vchan-socket-proxy-eagain", "[RFC PATCH]"),
    ("xk/vpic", f"{LANE}/kits/01-vpic-poll-lock", "[RFC PATCH]"),
    ("xk/vcpu-time", f"{LANE}/kits/02-vcpu-time-remote-update", "[RFC PATCH]"),
    ("xk/gnttab", f"{LANE}/kits/03-gnttab-eperm", "[RFC PATCH]"),
    ("xk/msix", f"{LANE}/kits/04-msix-desc-rcu", "[RFC PATCH]"),
]

for br, kdir, prefix in branch_to_kit:
    for oldp in glob.glob(f"{kdir}/000*.patch"):
        os.unlink(oldp)
    subprocess.run(["git", "-C", WT, "format-patch", "--subject-prefix=RFC PATCH", "-1", br, "-o", kdir], check=True)

# Format 2-patch VT-d series with cover letter (From: faycalbaklouti <uugzozefng@proton.me>)
vtd_dir = f"{LANE}/kits/xen-vtd-fault-regs-rmrr"
for oldp in glob.glob(f"{vtd_dir}/000*.patch"):
    os.unlink(oldp)
subprocess.run([
    "git", "-C", WT, "format-patch", "--subject-prefix=RFC PATCH", "--cover-letter",
    "fd1959f8f6f5..xk/vtd", "-o", vtd_dir
], check=True)
cov = f"{vtd_dir}/0000-cover-letter.patch"
ct = open(cov).read()
ct = re.sub(r"^From: .*$", "From: faycalbaklouti <uugzozefng@proton.me>", ct, count=1, flags=re.M)
open(cov, "w").write(ct)

# Update recipients.txt for vchan (add Marek) and 02-vcpu-time (x86-only maintainers + security@)
vchan_rec = f"{LANE}/kits/xen-vchan-socket-proxy-eagain/recipients.txt"
vrt = open(vchan_rec).read()
if "marmarek@invisiblethingslab.com" not in vrt:
    vrt = vrt.rstrip() + "\nMarek Marczykowski-Górecki <marmarek@invisiblethingslab.com>\n"
    open(vchan_rec, "w").write(vrt)

time_rec = f"{LANE}/kits/02-vcpu-time-remote-update/recipients.txt"
open(time_rec, "w").write("""To: xen-devel@lists.xenproject.org
Cc: Jan Beulich <jbeulich@suse.com>
Cc: Andrew Cooper <andrew.cooper3@citrix.com>
Cc: "Roger Pau Monné" <roger.pau@amd.com>
Cc: Teddy Astie <teddy.astie@vates.tech>
Cc: security@xenproject.org
""")

# Verify EVERY Fixes: tag across all patches in XK-e2e/kits/ and H2/H3 kits!
print("=== Verifying all Fixes: hashes with git show -s ===")
for p in sorted(glob.glob(f"{LANE}/kits/*/*.patch") + glob.glob(f"{H3}/*/*.patch")):
    txt = open(p).read()
    for m in re.finditer(r"^Fixes:\s+([0-9a-f]+)\s+\(\"([^\"]+)\"\)", txt, flags=re.M):
        h, subj = m.group(1), m.group(2)
        res = subprocess.run(["git", "-C", WT, "show", "-s", "--format=%h %s", h], text=True, check=True, capture_output=True).stdout.strip()
        print(f"  OK {os.path.basename(os.path.dirname(p))}/{os.path.basename(p)}: Fixes {h} -> {res}")

# 2. Write XK-e2e/REMAINING.md
remaining_md = """# Lane XK-e2e: Remaining End-to-End Runs & Split Plan

All 20 `x86_64` (`CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`) `xen.gz` builds, all 4 `arm64` cross-builds (`hypfs` and `gnttab`), staging `tools` (`xl`, `libxenlight.so`, `vchan-socket-proxy`, `hvmloader`, `qemu-system-i386` with `xen_pt`), 4-FRCD `qemu-system-x86_64`, XTF test images, and the golden Dom0 disk `/srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/base-dom0.qcow2` are already built on `aws`.

> **Note on backing image safety:** Never write directly to `/srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/base-dom0.qcow2`; always boot a per-instance CoW overlay via `/srv/qubes-lab/runs/completion-20261212/XK-e2e/scripts/vm_ctl.sh start <unique_inst_name> <unique_ssh_port> <xen_build_tag>` (plus copying `/usr/share/seabios` over SSH if booting an HVM guest before `base-dom0.qcow2` is refreshed).

## Completed Already (100% done in `proof/`)
1. **`xen-vtd-fault-regs-rmrr` 1/2 (`clear_fault_bits`)** — DONE (`proof/xen-vtd-fault-regs-rmrr-1/`): booted stock `fd1959f8f6f5`, patched `1ece44a0bd`, and stacked `f8ea99a9b1` under custom 4-FRCD QEMU Q35 `intel-iommu` (`FRCD[0..2].F=1` -> stock leaves `[0,1,1,0]` `PPF=1`; patched clears `[0,0,0,0]` `PPF=0` and boots Dom0).
2. **`xen-vtd-fault-regs-rmrr` 2/2 (`for_each_rmrr_device`)** — DONE (`proof/xen-vtd-fault-regs-rmrr-2/`): MISRA 20.7 + CODING_STYLE macro fixed; userspace ASan pre (`heap-buffer-overflow` read size 2) vs post (0 errors) + booted QEMU Q35 `intel-iommu` with `rmrr=0xf0=00:02.0` registering `[f0000,f0fff]` RMRR and booting Dom0.
3. **`xen-libxl-qmp-early-reply` 1/1** — DONE (`proof/xen-libxl-qmp-early-reply-1/e2e-qmp.log`): booted Xen `fd1959f8f6f5` + real HVM guest (`qemu-system-i386`); stock `xl` aborts with `SIGABRT` (`Assertion '!ev->tx_buf' failed`, exit 134) on `early_caps` and accepts `"FORGED_STALE_ID_REPLY"` (exit 0) on `early_dup`; patched `libxenlight.so` logs `"Reply from QEMU to a command not yet sent"` (exit 1) on both and passes real QEMU `info status`, `info version`, `xl save`, `xl restore`, `xl destroy`.

## Actively Claimed & Running in `XK-e2e` Right Now (DO NOT DUPLICATE)
- **`01-vpic-poll-lock`** (stock release `BUG_ON` crash + patched `vpic-debugn` 5M-iteration survival + HVM/XTF regression)
- **`02-vcpu-time-remote-update`** (stock `CONFIG_DEBUG=n` stale write + stock `CONFIG_DEBUG=y` `#PF` crash + patched `vcpu-time-debugy`/`debugn` `hvm64` & `hvm32` 250k-iteration survival + regression)
- **`03-gnttab-eperm`** (stock `CONFIG_DEBUG=y` `ASSERT_UNREACHABLE` crash + patched `gnttab-debugy` `GNTST_bad_page` + RAM-copy regression)
- **`xen-hvm-mtrr-save`** (stock failure already captured in `proof/xen-hvm-mtrr-save-1/stock-e2e.log`; running patched `mtrr-debugn`/`mtrr-debugy` `xl save`/`xl restore` + guest `rdmsr` & `xen-hvmctx` proof)
- **`xen-hypfs-path-buffer`** (stock failure already captured in `proof/xen-hypfs-path-buffer-1/stock-race.log` with 111,100 mismatches/errors; running patched `hypfs-debugn` 200k-iteration 0-error proof + `xenhypfs` regression)
- **`xen-vchan-socket-proxy-eagain`** (running real `libxenvchan` grant/evtchn ring EAGAIN test + 1 MiB SHA-256 regression on `w1rel` / PV domU)

---

## Self-Contained Entries Available for Parallel Pickup (if spawned; otherwise `XK-e2e` runs #1 next)

### 1. `04-msix-desc-rcu` (`x86/msi: free MSI descriptors via RCU`)
- **Pre-built hypervisors:**
  - Stock debug: `/srv/qubes-lab/runs/completion-20261212/XK-e2e/builds/stock-debugy/xen.gz` (`fd1959f8f6f5`)
  - Patched debug: `/srv/qubes-lab/runs/completion-20261212/XK-e2e/builds/msix-debugy/xen.gz` (`5a09bf3b92`)
  - Patched release: `/srv/qubes-lab/runs/completion-20261212/XK-e2e/builds/msix-debugn/xen.gz` (`5a09bf3b92`)
- **VM image & QEMU config (use a dedicated SSH port e.g. `22889` and unique instance `msix1`):**
  - Backing disk: `/srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/base-dom0.qcow2` (create your own CoW overlay + `XENBOOT` disk, and copy `/usr/share/seabios` into `/usr/share/seabios` over SSH after boot).
  - Required QEMU machine flags for nested VT-d + emulated MSI-X `e1000e` at `00:05.0`:
    ```bash
    qemu-system-x86_64 -name xke2e-msix1 \
      -machine q35,accel=kvm,kernel-irqchip=split \
      -device intel-iommu,intremap=on,caching-mode=on \
      -cpu host,+vmx -smp 4 -m 4096 \
      -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22889-:22 -device virtio-net-pci,netdev=n0,bus=pcie.0,addr=0x2 \
      -drive file=<your_overlay.qcow2>,if=virtio,cache=unsafe \
      -drive file=<your_xenboot.img>,if=virtio,format=raw,readonly=on \
      -netdev user,id=n1 -device e1000e,netdev=n1,bus=pcie.0,addr=0x5 \
      -display none -no-reboot -serial file:<serial.log>
    ```
  - Xen command line in `xen_boot.cfg`:
    `set xen_cmdline="dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 iommu=force,verbose noreboot"`
    `set dom0_extra="xen-pciback.hide=(00:05.0)"`
- **Exact commands inside Dom0:**
  1. Verify `0000:00:05.0` is bound to `pciback` (or `echo 0000:00:05.0 > /sys/bus/pci/devices/0000:00:05.0/driver/unbind && xl pci-assignable-add 00:05.0`).
  2. Boot a 2-vCPU HVM Linux guest (`type = "hvm"`, `vcpus = 2`, `memory = 512`, `pci = [ "00:05.0" ]`, with `/root/e2e/tests/msix_guest_race` inside `/root/e2e/guest/guest-initrd.img`).
  3. Inside the HVM guest: `modprobe e1000e && ip link set eth0 up`, verify >= 3 MSI-X vectors in `/proc/interrupts`, and run `/root/e2e/tests/msix_guest_race 0000:00:<slot>.0 3000` (Thread 0 pinned to vCPU 0 toggles `PCI_MSIX_FLAGS_ENABLE` in PCI config space while Thread 1 pinned to vCPU 1 hammers 32-bit MMIO reads and mask-bit writes on the MSI-X table BAR).
- **Expected observables:**
  - **Stock (`stock-debugy`):** Hypervisor page fault / crash in `msixtbl_addr_to_desc()` walking `entry->pdev->msi_list` (`LIST_POISON1` / `0xc2c2c2c2` UAF poison) or `ASSERT(msi_desc == desc->msi_desc)` failure.
  - **Patched (`msix-debugy` & `msix-debugn`):** Survives 3,000+ MSI-X enable/disable toggles against concurrent MMIO table traffic with zero faults; normal `e1000e` traffic, `xl pci-detach`, `xl pci-attach`, and `xl destroy` succeed.
  - **Fallback rule:** If QEMU nested VT-d (`intel-iommu,intremap=on,caching-mode=on`) hits an architectural emulation blocker preventing nested HVM `xen_pt` MSI-X vector mapping/passthrough, mark `04-msix-desc-rcu` **HOLD** with the exact QEMU/Xen/libxl error logs in `proof/04-msix-desc-rcu-1/README.md`.
"""
open(f"{LANE}/REMAINING.md", "w").write(remaining_md)
print("Wrote XK-e2e/REMAINING.md")
