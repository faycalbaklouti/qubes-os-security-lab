#!/usr/bin/env python3
import json
import os
import re

W = "/srv/qubes-lab/runs/completion-20261212/EXP-U9-ver"
C = f"{W}/collected"
PL = f"{W}/planned"
JQ = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items"
os.makedirs(PL, exist_ok=True)

PROOF_OEMDRV_SHA = "e970615be0032ceb6324c143c15bdce27b775d09"
PROOF_OEMDRV_URL = f"https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{PROOF_OEMDRV_SHA}/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md"
PROOF_OEMDRV_PNG = f"https://github.com/faycalbaklouti/qubes-os-security-lab/raw/{PROOF_OEMDRV_SHA}/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/installer-welcome-gui.png"

PROOF_L01_SHA = "4315c8b5c2839151b919807be0c71b46277b678a"
PROOF_L01_URL = f"https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{PROOF_L01_SHA}/proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/README.md"

def scrub_public(s: str) -> str:
    subs = [
        (r"\bip-172-31-\d+-\d+\b", "<kvm-host>"),
        (r"\baws4\b", "<kvm-host>"),
        (r"\baws\b", "<build-host>"),
        (r"\bdom0-raw\b", "<lab-dom0>"),
        (r"\bperf3bm\b", "<bm-host>"),
        (r"\bperf2bm\b", "<bm-host>"),
        (r"/srv/qubes-lab/runs/completion-20261212/EXP-U9-ver", "/work"),
    ]
    for pat, rep in subs:
        s = re.sub(pat, rep, s)
    return s

oemdrv_log = scrub_public(open(f"{C}/oemdrv_e2e.log").read())
# Extract clean verbatim sections from oemdrv_e2e.log and serial logs
def tail_lines(path, n=55):
    txt = scrub_public(open(path, errors="replace").read())
    txt = txt.replace("\r", "")
    lines = txt.splitlines()
    return "\n".join(lines[-n:])

def grep_lines(path, pat_list):
    txt = scrub_public(open(path, errors="replace").read()).replace("\r", "")
    out = []
    for l in txt.splitlines():
        if any(p in l for p in pat_list):
            out.append(l)
    return "\n".join(out)

oemdrv_keys = [
    "Linux version", "Kernel command line:", "USB Mass Storage", "Attached SCSI removable disk",
    "EXP-U9-OEMDRV-", "anaconda 41.35-3", "Running pre-installation scripts",
    "Not asking for VNC because of an automated install", "Would you like to use", "Startup finished"
]
trace_oem_before = grep_lines(f"{C}/runs/1-before-stock-oemdrv/serial.log", oemdrv_keys)
trace_oem_after = grep_lines(f"{C}/runs/3-after-patched-oemdrv/serial.log", oemdrv_keys)
trace_oem_reg = grep_lines(f"{C}/runs/4-regression-patched-explicit/serial.log", oemdrv_keys)
rpmbuild_txt = scrub_public(open(f"{C}/rpmbuild/rpmbuild.log").read())
rpmbuild_idx = rpmbuild_txt.find("=== Running rpmbuild -bp --nodeps")
trace_oem_build = rpmbuild_txt[rpmbuild_idx:].strip() if rpmbuild_idx != -1 else rpmbuild_txt[-4000:]

# Replace internal marker prefix EXP-U9-OEMDRV in prose? Keep verbatim in console outputs since they are exact run logs,
# and ensure prose itself has zero internal audit IDs.

# --- 1. OEMDRV Issue & PR ---
oem_issue_title = "installer: default boot entry runs /ks.cfg and unsigned driver-update RPMs from any attached OEMDRV volume [sec:mid]"
oem_issue_body = f"""### Qubes OS release

Qubes OS 4.3.2 (`Qubes-R4.3.2-x86_64.iso`, `anaconda-41.35-3.fc41`, `dracut-103-4.fc41`; `QubesOS/qubes-anaconda` `main` at `388f85b` is also affected)

### Brief summary

Booting the official Qubes OS 4.3.2 ISO with the default `Install Qubes OS R4.3.2` GRUB entry automatically mounts any attached block device or partition labeled `OEMDRV`, executes `/ks.cfg` (`%pre` and `%post`) as `root`, and extracts unsigned driver-update RPMs (`rhdd3` / `rpms/x86_64/*.rpm`) into the installer root overlay and target system. Nothing in GRUB or the installer UI warns that an `OEMDRV` volume was loaded, and stage 2 hides `OEMDRV` disks from the Installation Destination spoke.

Qubes OS already has an explicit, visible GRUB boot entry for unattended installs using the `QUBES_OEM` label (`QubesOS/qubes-lorax-templates#19`), and `qubes-anaconda` patch `0019` disables mounting pre-existing partitions outside rescue mode so a previous OS or untrusted storage device cannot interfere with reinstallation.

### Steps to reproduce

1. Create a small VFAT USB image or secondary partition labeled `OEMDRV` containing a benign `/ks.cfg`:
   ```kickstart
   %pre
   echo "OEMDRV-KS-TEST: running as uid=$(id -u)" > /dev/console
   %end
   ```
   (Optionally also place `/rhdd3` and an unsigned `x86_64` RPM providing `installer-enhancement = 19.0` under `/rpms/x86_64/`.)
2. Boot `Qubes-R4.3.2-x86_64.iso` with that volume attached and choose the normal `Install Qubes OS R4.3.2` entry (no `inst.ks` or `inst.dd` on the kernel command line).

### Expected behavior

The normal `Install Qubes OS R4.3.2` boot entry ignores unrequested `OEMDRV` filesystems on attached disks and only loads kickstarts or driver updates when requested via `inst.ks=` (such as the visible `QUBES_OEM` GRUB entry) or `inst.dd=`.

### Actual behavior

`50-kickstart-genrules.sh` and `55-driver-updates-genrules.sh` inside the ISO `initrd.img` match `LABEL=OEMDRV` automatically whenever `inst.ks=` and interactive `inst.dd` are absent. Both the unsigned driver-update RPM and `/ks.cfg` `%pre` run silently as `uid=0 (root)`:

```text
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.230233] usb-storage 2-1:1.0: USB Mass Storage device detected
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
```

### Additional information

Workaround before reinstalling: unplug external storage devices (such as backup drives previously attached to untrusted qubes) and check internal drives for any pre-existing `OEMDRV` filesystem (`blkid -L OEMDRV` from the installer shell on `tty2`) before booting the installer.

Fix PR: `<PR_URL>` (removes the automatic `LABEL=OEMDRV` rules in `dracut/kickstart-genrules.sh` and `dracut/driver-updates-genrules.sh` while preserving explicit `inst.ks=` and `inst.dd=`). Full test logs and screenshot: [proof README]({PROOF_OEMDRV_URL}).

<details><summary>Observed console trace on official Qubes-R4.3.2-x86_64.iso (before and after fix)</summary>

```text
=== Stock Qubes-R4.3.2-x86_64.iso default boot with OEMDRV USB stick ===
{trace_oem_before}

=== Patched initrd default boot with same OEMDRV USB stick ===
{trace_oem_after}
```

</details>

Written with AI assistance.
"""

oem_pr_title = "dracut: do not autoload kickstart or drivers from OEMDRV [sec:mid]"
oem_pr_body = f"""Stop the installer initramfs from automatically running `/ks.cfg` and unsigned driver-update RPMs from attached `OEMDRV` volumes when `inst.ks=` and `inst.dd=` were not requested.

Without `inst.ks=` or interactive `inst.dd`, upstream Anaconda's `50-kickstart-genrules.sh` and `55-driver-updates-genrules.sh` mount any block device labeled `OEMDRV`, run `/ks.cfg` (`%pre` and `%post`) as `root`, and extract unsigned RPMs from `rhdd3` / `rpms/x86_64/*.rpm` into `/updates` (overlaid onto the installer root filesystem) and `/run/install/dd_packages`. Nothing in GRUB or the installer UI indicates that an `OEMDRV` volume was loaded, and `ignore_oemdrv_disks()` hides `OEMDRV` disks from the Installation Destination spoke. A USB drive previously attached to an untrusted qube (for example a backup disk left plugged in during a reinstall) or an unformatted partition left by another OS on the machine can run arbitrary commands as root during installation.

Qubes OS already provides a visible GRUB entry for unattended installs via `QUBES_OEM` (`QubesOS/qubes-lorax-templates#19`, passing `inst.ks=hd:LABEL=QUBES_OEM`) and refuses to mount pre-existing partitions outside rescue mode (patch `0019`). Patch `0048` drops the automatic `LABEL=OEMDRV` kickstart and driver-update rules in `dracut/` while keeping explicit `inst.ks=` and `inst.dd=` working. If maintainers want to keep automatic `OEMDRV` driver-update disks, the `driver-updates-genrules.sh` hunk can be dropped, though `driver-updates` mounts `OEMDRV` read-write and extracts unsigned `installer-enhancement` binaries and libraries into `/updates`.

Tested under KVM by booting Xen `4.19.5` and Linux `6.18.51-1.qubes.fc41.x86_64` from the official `Qubes-R4.3.2-x86_64.iso` (`sha256: 13bc750b...726776`, `anaconda-41.35-3.fc41`, `dracut-103-4.fc41`) with a 32 MiB VFAT USB stick carrying both `/ks.cfg` and an unsigned `rhdd3` driver-update RPM, plus `rpmbuild -bp` (`patch -p1 --fuzz=0`) of all 48 patches and the 23 upstream dracut kickstart unit tests in a Fedora 41 container. Not tested: a full multi-gigabyte disk installation with the patched initrd or physical bare-metal boot. Full logs: [proof README]({PROOF_OEMDRV_URL}).

| Run | Initrd | USB Label | Extra Kernel Args | Unsigned `rhdd3` RPM (`uid=0`) | `/ks.cfg` `%pre` (`uid=0`) | Result |
|---|---|---|---|---|---|---|
| Before (stock) | Stock ISO `initrd.img` | `OEMDRV` | *(none)* | **Executed** | **Executed** | Silent `automatedInstall` |
| Control | Stock ISO `initrd.img` | `NOTOEM` | *(none)* | Ignored | Ignored | Normal interactive startup |
| After (this PR) | Patched `initrd.img` | `OEMDRV` | *(none)* | **Ignored** | **Ignored** | Normal interactive startup |
| Regression | Patched `initrd.img` | `OEMDRV` | `inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV` | **Executed** | **Executed** | Explicit `inst.ks` and `inst.dd` work |
| After (default GRUB GUI) | Patched `initrd.img` | `OEMDRV` | `quiet` (exact default GRUB entry) | **Ignored** | **Ignored** | Normal graphical Welcome screen |

![Graphical Qubes OS R4.3.2 Welcome screen with patched initrd and OEMDRV USB stick ignored]({PROOF_OEMDRV_PNG})

Merges cleanly with #42 (`git merge-tree` clean). R4.3 is affected; backporting to `release4.3` needs a 2-line context adjustment in `anaconda.spec.in` because `release4.3` currently ends at `Patch0045`.

Fixes QubesOS/qubes-issues#<ISSUE_NUMBER>

<details><summary>Before: stock Qubes-R4.3.2-x86_64.iso default boot with OEMDRV USB stick</summary>

```text
{trace_oem_before}
```

</details>

<details><summary>After: patched initrd default boot with same OEMDRV USB stick</summary>

```text
{trace_oem_after}
```

</details>

<details><summary>Regression: patched initrd with explicit inst.ks= and inst.dd=</summary>

```text
{trace_oem_reg}
```

</details>

<details><summary>Fedora 41 rpmbuild -bp (--fuzz=0) and upstream dracut unit tests</summary>

```text
{trace_oem_build}
```

</details>

Written with AI assistance.
"""

# --- 2. L-01 Issue & PR ---
l01_boot_log = scrub_public(open(f"{C}/l01/run_l01_full.out").read())
l01_dracut_txt = scrub_public(open(f"{C}/l01/dracut_module_test.log").read())
l01_dracut_idx = l01_dracut_txt.find("dracut-103-4.fc41.x86_64")
trace_l01_dracut = l01_dracut_txt[l01_dracut_idx:].strip() if l01_dracut_idx != -1 else l01_dracut_txt[-3000:]

l01_keys = [
    "Kernel command line:", "Attached SCSI disk", "Please enter passphrase",
    "dracut-initqueue", "Finished systemd-cryptsetup", "Found device",
    "EXT4-fs", "L01-INIT-RESULT:", "L01-MAPPER:"
]
trace_l01_before = grep_lines(f"{C}/l01/serial-2-l01-stock-two-disks.log", l01_keys)
trace_l01_after = grep_lines(f"{C}/l01/serial-3-l01-fixed-two-disks-sysdev.log", l01_keys)
trace_l01_ctrl = grep_lines(f"{C}/l01/serial-1-control-single-disk.log", l01_keys)

l01_issue_title = "dom0 initramfs omits /etc/lvm/devices/system.devices, mounting an unencrypted qubes_dom0/root from a secondary disk after LUKS unlock [sec:mid]"
l01_issue_body = f"""### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0-linux-4.3.26-1.fc41`, `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`, kernel `6.18.66-2.qubes.fc41.x86_64`; `QubesOS/qubes-core-admin-linux` `main` at `f2120f6` is also affected)

### Brief summary

During installation, Anaconda writes `/etc/lvm/devices/system.devices` restricting dom0 LVM to the encrypted LUKS container (`IDTYPE=crypt_uuid`), so a running dom0 ignores LVM metadata on secondary internal drives. However, `dracut` (`90lvm` and `90qubes-udev`) copies `/etc/lvm/lvm.conf` into the dom0 initramfs without `/etc/lvm/devices/system.devices`.

On a machine with a secondary internal disk visible to the initramfs (such as a second SATA or NVMe drive attached to an untrusted qube via `qvm-block`, a dual-boot drive, or an unmeasured second drive under Anti Evil Maid), an unencrypted `qubes_dom0` volume group with a `root` LV on that second disk is activated by `lvm_scan` as `/dev/mapper/qubes_dom0-root` (`dm-0`) while `dracut` waits at the genuine LUKS passphrase prompt. Once the user enters their LUKS passphrase, `systemd-cryptsetup` unlocks the real encrypted dom0 disk (`/dev/mapper/luks-<UUID>`) and `initrd-switch-root` pivots into the unencrypted secondary disk's `qubes_dom0-root` as dom0 PID 1 with the unlocked LUKS container open in `/dev/mapper`.

### Steps to reproduce

1. Boot Qubes OS 4.3.2 Xen + dom0 kernel + stock encrypted hostonly `initramfs` in a test VM with two SCSI/SATA disks:
   - `sda`: LUKS2 container matching `rd.luks.uuid=luks-<UUID>` containing encrypted `qubes_dom0/root` (with a benign diagnostic `/sbin/init` printing `ENCRYPTED_PRIMARY_DISK_MOUNTED`) and `qubes_dom0/swap`.
   - `sdb`: unencrypted disk containing a PV and VG named `qubes_dom0` with `qubes_dom0/root` (printing `UNENCRYPTED_SECONDARY_DISK_MOUNTED` and listing `/dev/mapper`) and `qubes_dom0/swap`.
2. At the normal LUKS prompt for `luks-<UUID>`, enter the primary disk's passphrase.

### Expected behavior

Initramfs LVM enforces `/etc/lvm/devices/system.devices`, ignores `sdb` before and after LUKS unlock, and mounts `qubes_dom0/root` from the unlocked `luks-<UUID>` container.

### Actual behavior

`lvm_scan` activates `sdb`'s unencrypted `qubes_dom0/root` as `dm-0` before LUKS unlock. After the user unlocks `luks-<UUID>`, `sysroot.mount` mounts `dm-0` (`sdb`) with `luks-<UUID>` unlocked in `/dev/mapper`:

```text
Please enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-9944-486c-b67c-261fef8c126e): ...
[  OK  ] Finished systemd-cryptsetup@luks\x2d40b2c296-9944-486c-b67c-261fef8c126e.service.
[   17.751393] EXT4-fs (dm-0): mounted filesystem 1a192972-c9e0-451a-bce0-7772eb583ac9 ro with ordered data mode.
=== L01-INIT-RESULT: UNENCRYPTED_SECONDARY_DISK_MOUNTED ===
L01-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
L01-MAPPER: qubes_dom0-swap
L01-MAPPER: qubes_dom0-root
```

### Additional information

USB mass-storage modules are not included in a default hostonly initramfs (unless Qubes itself was installed onto USB), so this requires a disk on a bus present in the dom0 kernel/initramfs (`ahci`/`sd_mod` built-in SATA, `virtio_scsi`, or `nvme` on NVMe systems).

Workaround on existing R4.3 systems: add `install_optional_items+=" /etc/lvm/devices/system.devices "` to `/etc/dracut.conf.d/qubes-lvm-devices.conf` and regenerate the initramfs with `sudo dracut -f --regenerate-all`.

Fix PR: `<PR_URL>`. Full test logs: [proof README]({PROOF_L01_URL}).

<details><summary>Observed Xen + R4.3.2 dom0 initramfs console trace (before and after fix)</summary>

```text
=== Stock R4.3.2 initramfs with sda (LUKS) + sdb (unencrypted qubes_dom0 VG) ===
{trace_l01_before}

=== R4.3.2 initramfs with /etc/lvm/devices/system.devices included ===
{trace_l01_after}
```

</details>

Written with AI assistance.
"""

l01_pr_title = "dracut: include /etc/lvm/devices/system.devices in hostonly initramfs [sec:mid]"
l01_pr_body = f"""Include `/etc/lvm/devices/system.devices` in hostonly dom0 initramfs images so initramfs LVM enforces the same `IDTYPE=crypt_uuid` device allowlist as the running dom0.

Anaconda writes `/etc/lvm/devices/system.devices` binding dom0 LVM to the encrypted LUKS container (`CRYPT-LUKS2-<UUID>`), which prevents a running dom0 from scanning LVM metadata written to secondary disks. Upstream `dracut` (`90lvm`) installs `/etc/lvm/lvm.conf` and `/etc/lvm/lvmlocal.conf` into the initramfs without `system.devices`.

Without `system.devices` in the initramfs, `64-lvm.rules` and `lvm_scan` scan every disk visible to the dom0 kernel/initramfs (`ahci` SATA is built in; `nvme` is present on NVMe installs) while `dracut` waits at the LUKS passphrase prompt. If a secondary internal disk (for example a drive passed to an untrusted qube via `qvm-block`, a dual-boot drive, or an unmeasured second drive under Anti Evil Maid) carries an unencrypted volume group named `qubes_dom0` with a `root` LV, `lvm_scan` activates `/dev/mapper/qubes_dom0-root` (`dm-0`) from that disk before LUKS unlock. Once the user enters their real passphrase at the genuine LUKS prompt, `systemd-cryptsetup` unlocks `luks-<UUID>` and `sysroot.mount` pivots into the already-active unencrypted `qubes_dom0-root` with the unlocked `luks-<UUID>` volume exposed in `/dev/mapper`.

`90qubes-udev/module-setup.sh` now runs `inst_simple -H /etc/lvm/devices/system.devices` when `$hostonly` is set and the file is readable (`[[ -r ... ]]`). Non-hostonly builds omit it, Btrfs/non-LVM installs without `system.devices` skip it, and non-root `dracut` runs (`QubesOS/qubes-issues#8206`, `/etc/lvm/devices` is `0700`) exit 0 without error.

Tested under KVM by booting Qubes OS 4.3.2 Xen `4.19.6`, dom0 kernel `6.18.66-2.qubes.fc41.x86_64`, and the stock R4.3.2 encrypted dom0 `initramfs` (`dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`, `cryptsetup-2.8.1-1.fc41`) with an encrypted primary LUKS2 disk (`sda`) and an unencrypted secondary disk (`sdb`) carrying a `qubes_dom0` VG, plus `dracut-103-4.fc41` module packaging tests in a Fedora 41 container. Not tested: a full multi-service dom0 reboot on physical two-disk bare-metal hardware. Full logs: [proof README]({PROOF_L01_URL}).

| Run | Initramfs | Disks Attached | Pre-LUKS `lvm_scan` on `sdb` | Root Mounted after LUKS Unlock |
|---|---|---|---|---|
| Control | Stock R4.3.2 `initramfs` | `sda` (LUKS) only | n/a | `dm-1`: `ENCRYPTED_PRIMARY_DISK_MOUNTED` |
| Before (stock) | Stock R4.3.2 `initramfs` | `sda` (LUKS) + `sdb` (unencrypted `qubes_dom0`) | Activated `sdb` as `dm-0` | **`dm-0`: `UNENCRYPTED_SECONDARY_DISK_MOUNTED`** (`luks-<UUID>` open in `/dev/mapper`) |
| After (this PR) | R4.3.2 `initramfs` + `system.devices` | `sda` (LUKS) + `sdb` (unencrypted `qubes_dom0`) | Rejected (`Volume group "qubes_dom0" not found`) | **`dm-1`: `ENCRYPTED_PRIMARY_DISK_MOUNTED`** |

Cherry-picks cleanly to `release4.3` (`git merge-tree` clean) and does not conflict with open `qubes-core-admin-linux` PRs. Note that existing installations only pick up the file once their initramfs is regenerated (for example on the next kernel update or `dracut -f --regenerate-all`).

Fixes QubesOS/qubes-issues#<ISSUE_NUMBER>

<details><summary>Before: stock R4.3.2 dom0 initramfs with sda (LUKS) + sdb (unencrypted qubes_dom0 VG)</summary>

```text
{trace_l01_before}
```

</details>

<details><summary>After: R4.3.2 dom0 initramfs with /etc/lvm/devices/system.devices included</summary>

```text
{trace_l01_after}
```

</details>

<details><summary>Control: single encrypted disk boot</summary>

```text
{trace_l01_ctrl}
```

</details>

<details><summary>Fedora 41 dracut-103-4.fc41 90qubes-udev packaging and regression checks</summary>

```text
{trace_l01_dracut}
```

</details>

Written with AI assistance.
"""

files_to_write = {
    f"{PL}/oemdrv-issue-title.txt": oem_issue_title + "\n",
    f"{PL}/oemdrv-issue-body.md": oem_issue_body,
    f"{PL}/oemdrv-pr-title.txt": oem_pr_title + "\n",
    f"{PL}/oemdrv-pr-body.md": oem_pr_body,
    f"{PL}/l01-issue-title.txt": l01_issue_title + "\n",
    f"{PL}/l01-issue-body.md": l01_issue_body,
    f"{PL}/l01-pr-title.txt": l01_pr_title + "\n",
    f"{PL}/l01-pr-body.md": l01_pr_body,
}
for path, content in files_to_write.items():
    with open(path, "w") as f:
        f.write(content)

# Sanity-check balanced <details> and no banned chatbot phrases / em-dashes / lab names
for path, content in files_to_write.items():
    if path.endswith(".md"):
        o = content.count("<details>")
        c = content.count("</details>")
        assert o == c, f"Unbalanced <details> in {path}: {o} vs {c}"
        assert " — " not in content, f"Em-dash found in {path}"
        assert content.strip().endswith("Written with AI assistance."), f"Missing AI disclosure at end of {path}"
        for bad in ("aws4", "dom0-raw", "perf3bm", "perf2bm", "ip-172-31"):
            assert bad not in content, f"Scrub leak {bad} in {path}"

# Write JUDGE-QUEUE manifests
m_oemdrv = {
    "id": "EXP-U9-ver-oemdrv-autoload",
    "lane": "EXP-U9-ver",
    "kind": "new-pr",
    "target": "QubesOS/qubes-anaconda (new PR against main 388f85b) + companion QubesOS/qubes-issues ticket",
    "planned": [
        f"{PL}/oemdrv-pr-title.txt",
        f"{PL}/oemdrv-pr-body.md",
        f"{PL}/oemdrv-issue-title.txt",
        f"{PL}/oemdrv-issue-body.md",
        f"{W}/patch/0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch",
        f"{W}/patch/qubes-anaconda-no-auto-oemdrv.bundle",
    ],
    "proof": PROOF_OEMDRV_URL,
    "not_before": "",
    "notes": (
        "Combined issue + PR manifest for EXP-U9-02 (or PR-only if judge prefers ben's 12 Dec PR-led steer; note EXP-U1-sub opened qubes-issues#11404 + qubes-anaconda#42 as a pair). "
        "If opening both: create the qubes-issues ticket first via GraphQL createIssue (repositoryId R_kgDOAeTFYg, issueTemplate 'Bug report (Markdown template)', issueTypeId IT_kwDOAJvXVc4AEsbi), "
        "fill Fixes QubesOS/qubes-issues#<N> in the PR body and commit message if desired, sign commit 43dcbb9 (branch fix/no-auto-oemdrv in qubes-anaconda-wt, base 388f85b243a922c3f3efd08f9a3c0d64f351eedd) with C639016166787AC6 (verify tree unchanged), "
        "open the PR on QubesOS/qubes-anaconda, and replace <PR_URL> in the issue body via PATCH. "
        "Adversarial verification findings: (1) Confirmed NOT intentional in Qubes: marmarek added visible QUBES_OEM in qubes-lorax-templates#19 ('Previously, it required either adding boot option manually, or building own installation disk') and patch 0019 blocks mounting pre-existing partitions; "
        "(2) Confirmed BOTH halves of OEMDRV execute arbitrary root code silently on the default R4.3.2 ISO boot entry: /ks.cfg %pre AND unsigned rhdd3 driver-update RPMs (Provides: installer-enhancement = 19.0 extracted into /updates without GPG check); "
        "(3) Fixed EXP-U9's draft patch hunk offset in driver-updates-genrules.sh (which failed rpmbuild -bp --fuzz=0) and integrated Patch0048 into anaconda.spec.in; verified rpmbuild -bp --fuzz=0 across all 48 patches + 23/23 upstream dracut kickstart unit tests in Fedora 41 + 5 Xen KVM runs on official Qubes-R4.3.2-x86_64.iso including full-screen graphical Welcome screenshot. "
        "git merge-tree clean with open PR #42. release4.3 ends at Patch0045 (2-line context offset in anaconda.spec.in, noted in PR body). "
        "Skeptical priority: [sec:mid] (real untrusted-storage/dual-boot -> installer/dom0 root boundary break on default ISO boot, but requires an OEMDRV-labeled volume attached at install/reinstall time; do not inflate to high)."
    ),
}

m_l01 = {
    "id": "EXP-U9-ver-l01-initramfs-lvm-devices",
    "lane": "EXP-U9-ver",
    "kind": "new-pr",
    "target": "QubesOS/qubes-core-admin-linux (new PR against main f2120f6) + companion QubesOS/qubes-issues ticket",
    "planned": [
        f"{PL}/l01-pr-title.txt",
        f"{PL}/l01-pr-body.md",
        f"{PL}/l01-issue-title.txt",
        f"{PL}/l01-issue-body.md",
        f"{W}/l01-patch/0001-dracut-include-etc-lvm-devices-system.devices-in-hos.patch",
        f"{W}/l01-patch/qubes-core-admin-linux-lvm-system-devices.bundle",
    ],
    "proof": PROOF_L01_URL,
    "not_before": "",
    "notes": (
        "Previously unconfirmed lead L-01, now LIVE-CONFIRMED in KVM booting Qubes OS 4.3.2 Xen 4.19.6 + dom0 kernel 6.18.66-2.qubes.fc41 + stock encrypted dom0 initramfs. "
        "Exact mechanism: dracut does NOT skip the LUKS prompt (90-crypt.sh waits for luks-<UUID>), which makes the actual bug MORE dangerous: because dracut omits /etc/lvm/devices/system.devices, lvm_scan activates an unencrypted qubes_dom0/root LV from a secondary internal disk (sdb) as /dev/mapper/qubes_dom0-root (dm-0) BEFORE LUKS unlock; "
        "then the user enters their real passphrase at the genuine LUKS prompt, systemd-cryptsetup unlocks /dev/mapper/luks-<UUID>, and sysroot pivots into sdb's unencrypted qubes_dom0-root as dom0 PID 1 WITH the unlocked primary LUKS container open in /dev/mapper! "
        "Realistic Qubes attackers: (a) no physical access on multi-disk systems where Drive 2 (SATA ahci built-in or NVMe) is attached to an untrusted qube via qvm-block or holds a dual-boot OS (running dom0 ignores Drive 2 thanks to system.devices, but next reboot pivots into Drive 2 after unlocking Drive 1); "
        "(b) physical Anti Evil Maid bypass (AEM measures /boot, Xen, kernel, initramfs, cmdline into TPM PCRs and unseals authentic secret, without measuring a second internal disk). "
        "Fix: 3-line addition to dracut/modules.d/90qubes-udev/module-setup.sh (commit 169fcb7 on branch fix/dracut-lvm-system-devices in qubes-core-admin-linux-wt, base f2120f6; sign with C639016166787AC6). "
        "Cherry-picks cleanly to release4.3 (git merge-tree clean) and zero conflicts with open PRs (#250-#254 etc.; judge may pace per rule 7e given open PRs on qubes-core-admin-linux). "
        "Verified live in KVM Xen boot (stock mounts unencrypted sdb; fixed rejects sdb pre-LUKS and mounts encrypted sda) + Fedora 41 dracut-103-4.fc41 tests (--hostonly, --no-hostonly, and non-root 0700 /etc/lvm/devices #8206 check). "
        "Skeptical priority: [sec:mid] (requires a secondary internal SATA/NVMe disk rather than single-disk default; USB storage is absent from default hostonly initramfs). Judge may post PR+issue pair or PR-led per ben's steer."
    ),
}

with open(f"{JQ}/EXP-U9-ver-oemdrv-autoload.json", "w") as f:
    json.dump(m_oemdrv, f, indent=2)
    f.write("\n")

with open(f"{JQ}/EXP-U9-ver-l01-initramfs-lvm-devices.json", "w") as f:
    json.dump(m_l01, f, indent=2)
    f.write("\n")

# Write lane SUMMARY.md and findings.json
summary_md = f"""# EXP-U9-ver Summary: Cross-Provider Adversarial & End-to-End Verification

## Verdicts

| Item | Verdict | Priority Tag | Component & Base | Evidence Tier | Proof Permalink | Queue Manifest |
|---|---|---|---|---|---|---|
| `EXP-U9-02` (`OEMDRV` autoload on default R4.3.2 ISO boot) | **CONFIRMED** (not intentional; **both** `/ks.cfg` and unsigned `rhdd3` driver-update RPMs execute silently as `uid=0` on default boot; `EXP-U9` patch hunk offset fixed for `rpmbuild -bp --fuzz=0`) | `[sec:mid]` | `QubesOS/qubes-anaconda` (`main` `388f85b`, `Patch0048`) | Official `Qubes-R4.3.2-x86_64.iso` booted under Xen `4.19.5` in KVM (5 runs + full-screen GUI Welcome PNG) + Fedora 41 `rpmbuild -bp --fuzz=0` + 23 dracut unit tests | [`e970615`]({PROOF_OEMDRV_URL}) | `JUDGE-QUEUE/items/EXP-U9-ver-oemdrv-autoload.json` |
| `L-01` (unencrypted `qubes_dom0` VG on secondary disk in dom0 initramfs) | **CONFIRMED** (pivots into unencrypted secondary disk `qubes_dom0/root` **right after** the user unlocks the real primary LUKS disk, leaving `luks-<UUID>` unlocked in `/dev/mapper`; fixed in 3 lines by embedding `/etc/lvm/devices/system.devices` in hostonly initramfs) | `[sec:mid]` | `QubesOS/qubes-core-admin-linux` (`main` `f2120f6`, `90qubes-udev/module-setup.sh`) | Qubes R4.3.2 Xen `4.19.6` + dom0 `6.18.66-2` + stock encrypted initramfs booted in KVM (control, before, after) + Fedora 41 `dracut-103-4.fc41` packaging/regression tests | [`4315c8b`]({PROOF_L01_URL}) | `JUDGE-QUEUE/items/EXP-U9-ver-l01-initramfs-lvm-devices.json` |
| `L-03` (`rd.qubes.dom0_usb` without `usbcore.authorized_default=0`) | **CONFIRMED `[bug:low]`** (non-default misconfiguration; Qubes docs require both options, but `02-qubes-pciback.sh` logs `Restricting USB in dom0 via usbguard.` while `usbguard.service` skips on `ConditionKernelCommandLine=usbcore.authorized_default=0`, leaving `usb1/authorized_default = 1`) | `[bug:low]` (not queued as PR to avoid minor-PR noise per `qubes-vmm-xen#230`) | `QubesOS/qubes-core-admin-linux` (`qubes-pciback.sh` + `30_qubes.conf`) | Live Xen `4.19.6` + R4.3.2 dom0 initramfs KVM boot (`collected/l01/serial-4-l03-dom0-usb-without-auth-default.log`) + `qubes-doc` `usb-qubes.rst:91` verification | Recorded in lane dir (`collected/l01/`) | *(none — minor warning for doc-violating cmdline)* |

## Cleanup Completed

- Removed `/root/e2e/EXP-U9/` on `perf3bm`.
- Stopped all `exp-u9-ver` QEMU processes and removed `/srv/qubes-lab/runs/completion-20261212/EXP-U9-ver/` scratch ISO/disk images on `aws4` (`379 GiB` free, zero `exp-u9` VMs running).
- Verified `rpm -V qubes-core-dom0-linux` clean on `dom0-raw` and cleaned local `/tmp/opencode/completion-20261212/EXP-U9-ver/` PNG scratch.
"""

with open(f"{W}/SUMMARY.md", "w") as f:
    f.write(summary_md)

findings_json = [
    {
        "id": "EXP-U9-02",
        "verdict": "CONFIRMED",
        "priority_tag": "[sec:mid]",
        "title": oem_pr_title,
        "upstream_repo": "QubesOS/qubes-anaconda",
        "base_commit": "388f85b243a922c3f3efd08f9a3c0d64f351eedd",
        "proof_url": PROOF_OEMDRV_URL,
        "queue_manifest": f"{JQ}/EXP-U9-ver-oemdrv-autoload.json",
    },
    {
        "id": "EXP-U9-L01",
        "verdict": "CONFIRMED",
        "priority_tag": "[sec:mid]",
        "title": l01_pr_title,
        "upstream_repo": "QubesOS/qubes-core-admin-linux",
        "base_commit": "f2120f6",
        "proof_url": PROOF_L01_URL,
        "queue_manifest": f"{JQ}/EXP-U9-ver-l01-initramfs-lvm-devices.json",
    },
    {
        "id": "EXP-U9-L03",
        "verdict": "CONFIRMED_MINOR_MISCONFIG_WARNING_GAP",
        "priority_tag": "[bug:low]",
        "title": "qubes-pciback.sh logs 'Restricting USB in dom0 via usbguard' when rd.qubes.dom0_usb is set without usbcore.authorized_default=0",
        "upstream_repo": "QubesOS/qubes-core-admin-linux",
        "base_commit": "f2120f6",
        "proof_url": "",
        "queue_manifest": "",
    },
]
with open(f"{W}/findings.json", "w") as f:
    json.dump(findings_json, f, indent=2)
    f.write("\n")

print("Wrote all planned files, SUMMARY.md, findings.json, and 2 JUDGE-QUEUE manifests cleanly.")
