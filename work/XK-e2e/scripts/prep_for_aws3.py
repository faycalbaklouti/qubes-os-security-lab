import glob, os, subprocess, time

LANE = "/srv/qubes-lab/runs/completion-20261212/XK-e2e"
VM = f"{LANE}/vm"

# 1. Stop any running XK-e2e VMs on aws cleanly
for inst in ["w1rel", "w1dbg1", "w1dbg2", "smoke"]:
    subprocess.run([f"{LANE}/scripts/vm_ctl.sh", "stop", inst], capture_output=True)

# 2. Bake /usr/share/seabios into base-dom0.qcow2
sbdir = f"{VM}/sbdir"
os.makedirs(sbdir, exist_ok=True)
subprocess.run(["tar", "-C", "/", "-cf", f"{sbdir}/seabios.tar", "usr/share/seabios"], check=True)
sbimg = f"{VM}/sb.ext2"
if os.path.exists(sbimg):
    os.unlink(sbimg)
with open(sbimg, "wb") as f:
    f.truncate(4 * 1024 * 1024)
subprocess.run(["/sbin/mke2fs", "-q", "-t", "ext2", "-d", sbdir, sbimg], check=True)

cmds = (
    "\nmount -o remount,rw /\n"
    "mkdir -p /mnt/sb && mount -t ext2 /dev/vdb /mnt/sb && "
    "tar --keep-directory-symlink -C / -xf /mnt/sb/seabios.tar && umount /mnt/sb\n"
    "ls -la /usr/share/seabios/bios-256k.bin\n"
    "sync\n"
    "echo 1 > /proc/sys/kernel/sysrq\n"
    "echo o > /proc/sysrq-trigger\n"
)

proc = subprocess.Popen([
    "qemu-system-x86_64", "-name", "xke2e-bakesb",
    "-machine", "q35,accel=kvm", "-cpu", "host", "-smp", "2", "-m", "2048",
    "-kernel", "/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz",
    "-initrd", "/boot/initrd.img-7.0.0-1018-aws",
    "-append", "root=LABEL=cloudimg-rootfs rw console=ttyS0 init=/bin/bash",
    "-drive", f"file={VM}/base-dom0.qcow2,if=virtio,cache=unsafe",
    "-drive", f"file={sbimg},if=virtio,format=raw,readonly=on",
    "-display", "none", "-no-reboot", "-serial", "stdio"
], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)

time.sleep(14)
out, _ = proc.communicate(cmds, timeout=25)
assert "bios-256k.bin" in out, f"seabios bake failed:\n{out[-500:]}"
os.unlink(sbimg)
print("Baked /usr/share/seabios into base-dom0.qcow2 cleanly!")

# 3. Update XK-e2e/REMAINING.md with exact split & host assignments
rem = """# Lane XK-e2e: Remaining End-to-End Runs & Host Split

## Host Assignment
- **`XK-e2e` (this lane) is running on `aws3`** (`<private-ip>`, 32 vCPU / 123 GiB idle KVM host), leaving **`aws4`** completely free for any extra lanes the orchestrator spawns.
- All 20 `x86_64` (`CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`) `xen.gz` builds, all 4 `arm64` cross-builds (`hypfs` and `gnttab`), staging `tools`, XTF tests, and the golden Dom0 image `/srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/base-dom0.qcow2` (with `/usr/share/seabios`, `/local/pool/0/name = Pool-0`, static `10.0.2.15/24`, and `XENBOOT` label support baked in) are ready on `aws` and synced to `aws3`.

## Already 100% Completed (Stock Failure + Patched Fix + Regression in `proof/` on `aws`)
1. **`xen-vtd-fault-regs-rmrr-1`** (`VT-d: clear_fault_bits() should walk all fault recording registers`) — DONE (`proof/xen-vtd-fault-regs-rmrr-1/`).
2. **`xen-vtd-fault-regs-rmrr-2`** (`VT-d: check the index before reading the RMRR device scope array`) — DONE (`proof/xen-vtd-fault-regs-rmrr-2/`).
3. **`xen-libxl-qmp-early-reply-1`** (`libxl: reject QMP replies to commands not yet sent`) — DONE (`proof/xen-libxl-qmp-early-reply-1/`).

## Claimed & Running in Parallel on `aws3` by `XK-e2e` Right Now (DO NOT DUPLICATE)
4. **`xen-hvm-mtrr-save-1`** — Stock failure already captured (`proof/xen-hvm-mtrr-save-1/stock-e2e.log`); running patched `mtrr-debugn` + `mtrr-debugy` `xl save`/`xl restore` + guest `rdmsr` + `xen-hvmctx` + XTF selftest regression on `aws3` (port `22901`).
5. **`xen-hypfs-path-buffer-1`** — Stock failure already captured (`proof/xen-hypfs-path-buffer-1/stock-race.log`, 111,100 mismatches/errors); running patched `hypfs-debugn` 200,000-iteration SMP race (`TOTAL_ERRORS=0`) + `xenhypfs` regression on `aws3` (port `22902`).
6. **`xen-vchan-socket-proxy-eagain-1`** — Running stock vs patched `vchan-socket-proxy` over real `libxenvchan` (`/dev/xen/gntalloc` + `/dev/xen/gntdev` + `/dev/xen/evtchn` + `xenstored`) between Dom0 and PV Linux DomU triggering genuine kernel `EAGAIN` + 1 MiB SHA-256 bidirectional regression on `aws3` (port `22903`).
7. **`01-vpic-poll-lock-1`** — Running stock `stock-debugn` release-build `BUG_ON(irq < 0)` panic (`test-hvm32-xke2e-vpic-race`) + patched `vpic-debugn` 5,000,000-iteration survival + HVM guest & XTF selftest regression on `aws3` (ports `22904`/`22914`).
8. **`02-vcpu-time-remote-update-1`** — Running stock `stock-debugy` `#PF` panic + stock `stock-debugn` stale post-unmap write detection + patched `vcpu-time-debugy` & `vcpu-time-debugn` (`hvm64` native & `hvm32` compat, 250,000 map/unmap iterations each) + regression on `aws3` (ports `22905`/`22915`).
9. **`03-gnttab-eperm-1`** — Stock `stock-debugy` `Assertion 'unreachable' failed at common/grant_table.c:515` panic already captured (`proof/03-gnttab-eperm-1/stock-serial.log`); running patched `gnttab-debugy` `test-hvm64-xke2e-gnttab-eperm` (`GNTST_bad_page` + RAM-copy regression + XTF selftest) on `aws3` (port `22906`).

---

## Self-Contained Entry Available for `aws4` (or `XK-e2e` will run next on `aws3` if unclaimed)

### 10. `04-msix-desc-rcu-1` (`x86/msi: free MSI descriptors via RCU`)
- **Inputs to rsync from `aws` to `aws4:/srv/qubes-lab/runs/completion-20261212/XK-e2e/`:**
  - `vm/noble-base.img`, `vm/base-dom0.qcow2`, `vm/vmkey`, `vm/vmkey.pub`
  - `builds/stock-debugy/xen.gz`, `builds/msix-debugy/xen.gz`, `builds/msix-debugn/xen.gz`
  - `scripts/vm_ctl.sh`, `scripts/tests/msix_guest_race.c` (already inside `base-dom0.qcow2` at `/root/e2e/tests/msix_guest_race` and inside `/root/e2e/guest/guest-initrd.img`)
- **Exact VM configuration & launch command on `aws4`:**
  - Note: `base-dom0.qcow2` references backing file `/srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/noble-base.img`, so keep the same directory path `/srv/qubes-lab/runs/completion-20261212/XK-e2e/`.
  - Launch stock (`stock-debugy`) vs patched (`msix-debugy` / `msix-debugn`) with QEMU Q35 split irqchip + emulated `intel-iommu,intremap=on,caching-mode=on` + emulated `e1000e` at `00:05.0`:
    ```bash
    # Create XENBOOT disk with builds/<stock-debugy|msix-debugy>/xen.gz and xen_boot.cfg:
    #   set xen_cmdline="dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 iommu=force,verbose noreboot"
    #   set dom0_extra="xen-pciback.hide=(00:05.0)"
    qemu-system-x86_64 -name xke2e-msix \
      -machine q35,accel=kvm,kernel-irqchip=split \
      -device intel-iommu,intremap=on,caching-mode=on \
      -cpu host,+vmx -smp 4 -m 4096 \
      -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22910-:22 -device virtio-net-pci,netdev=n0,bus=pcie.0,addr=0x2 \
      -drive file=overlay.qcow2,if=virtio,cache=unsafe \
      -drive file=xenboot.img,if=virtio,format=raw,readonly=on \
      -netdev user,id=n1 -device e1000e,netdev=n1,bus=pcie.0,addr=0x5 \
      -display none -no-reboot -serial file:serial.log
    ```
- **Exact trigger commands inside Dom0:**
  1. Ensure `0000:00:05.0` is assignable via `xen-pciback` (`xl pci-assignable-list` or `xl pci-assignable-add 00:05.0`).
  2. Boot a 2-vCPU HVM Linux guest (`type = "hvm"`, `vcpus = 2`, `memory = 512`, `vga = "none"`, `nographic = 1`, `pci = [ "00:05.0" ]`) running `/boot/vmlinuz-6.8.0-147-generic` + `/root/e2e/guest/guest-initrd.img` (`iomem=relaxed`).
  3. Inside the 2-vCPU HVM guest: `modprobe e1000e && ip link set eth0 up` (allocating >= 3 MSI-X vectors so `msixtbl_entry->refcnt >= 3`), verify MSI-X IRQs in `/proc/interrupts`, and execute `/root/e2e/tests/msix_guest_race 0000:00:<guest_slot>.0 3000` (vCPU 0 toggles `PCI_MSIX_FLAGS_ENABLE` in PCI config space while vCPU 1 loops 32-bit MMIO reads and mask-bit writes on the MSI-X table vector-control dwords).
- **Expected observables:**
  - **Stock (`stock-debugy`):** Hypervisor crash / page fault in `msixtbl_addr_to_desc()` walking `entry->pdev->msi_list` (`0xc2c2c2c2` / `LIST_POISON1`) or `ASSERT(msi_desc == desc->msi_desc)` while `xen_pt_msix_disable()` unmaps PIRQs one vector at a time.
  - **Patched (`msix-debugy` & `msix-debugn`):** Survives 3,000+ MSI-X enable/disable toggles + concurrent MMIO table traffic with zero faults; normal `e1000e` interrupt delivery, `xl pci-detach`, `xl pci-attach`, and `xl destroy` succeed cleanly.
  - **Fallback:** If QEMU nested VT-d blocks HVM `xen_pt` MSI-X passthrough even after troubleshooting, record the exact error trace and mark `04-msix-desc-rcu` **HOLD**.
"""
open(f"{LANE}/REMAINING.md", "w").write(rem)
print("Updated XK-e2e/REMAINING.md!")
