# Finding 02: the installer runs `/ks.cfg` from any attached volume labelled `OEMDRV`, with no option and no prompt

Severity: MEDIUM (code execution as root in the installer; needs an attacker-written
storage volume to be attached when the installer boots).
Default configuration: yes, the default boot entry of the official R4.3.2 ISO.

## What is wrong

Qubes has its own, visible way to start an unattended install: a volume labelled
`QUBES_OEM` adds a GRUB entry "OEM installation (with kickstart file)" and selects
it (`qubes-lorax-templates#19`). The installer also still carries the older
anaconda mechanism, which has no visible sign at all. The installer initrd of the
official ISO contains:

```
usr/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh
    "")
        if [ -z "$kickstart" ] && [ -z "$(getarg inst.ks=)" ]; then
            when_diskdev_appears "$(disk_to_dev_path LABEL=OEMDRV)" \
                fetch-kickstart-disk "\$env{DEVNAME}" "/ks.cfg"

usr/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh
    # Only process OEMDRV in non-interactive mode
    DD_OEMDRV="LABEL=OEMDRV"
```

When the user picks the normal "Install Qubes OS R4.3.2" entry (no `inst.ks`), any
block device whose filesystem label is `OEMDRV` is mounted, `/ks.cfg` on it becomes
the kickstart, and the same volume is searched for driver-update packages. A
kickstart may contain only `%pre` and `%post` scripts. They run as root, the
installation stays interactive, and the GRUB menu and the installer screens look
as usual.

## Who can use it

Anyone who can write a small filesystem to a storage device that is attached while
the installer boots. During installation there is no USB qube; every device is
handled by the installer directly.

- A USB stick, SD card or external disk that was earlier attached to a compromised
  qube (`sys-usb`, or the qube that used the device). Writing to such a device is
  what those qubes are allowed to do; Qubes treats the device as untrusted
  afterwards. A backup disk left plugged in during a reinstall, in order to restore
  from it afterwards, is the plain case.
- Another operating system on the same machine, or a previous compromised
  installation, which leaves an `OEMDRV` volume on an internal disk. Qubes'
  installer already refuses to mount old partitions for this reason
  (`0019-Do-not-mount-pre-existing-partitions-and-do-not-dete.patch`: "if previous
  system was compromised, it may try to exploit some of the parsing code ... to
  survive across re-installation"). Here no parsing bug is needed.

The `%post` script runs in the new system, so the result is a dom0 that is
compromised from its first boot although it was installed from a verified ISO.

Limits, stated plainly: an attacker who already controls the boot firmware, or the
install medium itself, does not need this. A device that pretends to be a keyboard
could also type into the installer. The finding is about plain storage, which
Qubes users are told is safe to carry between trust domains as long as nothing
parses it in dom0.

## Evidence

KVM on an AWS host with nested virtualisation, official `Qubes-R4.3.2-x86_64.iso`
(sha256 `13bc750b...726776`, PGP-verified copy), booted with Xen and the kernel
arguments of the default menu entry plus `console=hvc0` to read the result. A
16 MiB USB mass-storage stick holds one file, `/ks.cfg`, with one `%pre` script
that prints a marker.

| Run | Initrd | Stick label | Extra argument | Marker printed |
|---|---|---|---|---|
| `with` | official | `OEMDRV` | none | yes: `... running in the installer as uid=0 (root)` |
| `without` (control) | official | `NOTOEM` | none | no |
| `patched-with` | official + patched hooks | `OEMDRV` | none | no; the installer starts normally |
| `patched-explicit` (regression) | official + patched hooks | `OEMDRV` | `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` | yes, as asked |

Logs: `poc/oemdrv-results.log` (each run was left for at least three minutes after
the installer started). Scripts: `poc/oemdrv.sh`, `poc/f2-patch.sh`,
`poc/f2-overlay.sh`. The two hook files as shipped are in `poc/`. Not run: a full installation through the graphical installer
with a `%post` script, the driver-update half of the mechanism, and real hardware.
The driver-update path is shown by source only.

## Fix

`patch/0001-dracut-do-not-use-OEMDRV-volumes-automatically.patch`, in the layout of
the anaconda source so it can join the `qubes-anaconda` patch series. It removes the
automatic `OEMDRV` kickstart rule and the automatic `OEMDRV` driver-update source.
`inst.ks=...`, `inst.dd=...` and the `QUBES_OEM` GRUB entry are untouched, so
unattended installs keep working when they are asked for.

The patched hooks were tested by appending them to the official initrd (a second
cpio archive; the kernel unpacks it over the first). The `anaconda` package itself
was not rebuilt, and a complete installation with the patched initrd was not run
(the installer was only observed up to its start).

Open question for maintainers: whether anyone relies on `OEMDRV` driver disks with
Qubes. If so, only the kickstart half could be removed.

## Workaround

Before booting the installer, unplug every storage device except the install
medium and check the target machine's internal disks for a volume labelled
`OEMDRV` (`lsblk -o NAME,LABEL` from the installer's shell on tty2, or
`blkid -L OEMDRV`).

## Duplicate check

Not in the tracker (advisories 01 to 65; the only `OEMDRV` hits are lab scripts).
GitHub search on 12 Dec 2026: no `OEMDRV` issue in `QubesOS/qubes-issues`. The open
`QubesOS/qubes-doc#1751` documents the visible `QUBES_OEM` entry and does not
mention `OEMDRV`. The behaviour is documented upstream by Fedora and RHEL as a
feature of anaconda.
