# EXP-U9 summary: installer, first boot, LUKS, dracut and repository trust (Qubes OS 4.3.2)

Two new findings were confirmed, both in the default installer of the official
R4.3.2 ISO, both with a tested fix. Three leads stayed unconfirmed and are listed
as such. Nothing was posted anywhere.

## Confirmed findings

| # | Severity | Component | What breaks | Boundary | Default | Evidence | Fix |
|---|---|---|---|---|---|---|---|
| 01 | LOW to MEDIUM (hardening) | `qubes-anaconda` `50-qubes.ks` (in `anaconda-core-41.35-3.fc41`), with `qubes-release-4.3-6` | The installer imports every key in `/etc/pki/rpm-gpg` into dom0's RPM keyring. dom0 then accepts packages signed with the Devel key or the Community Templates key as its own updates. | UpdateVM or mirror to dom0 packages | yes | Live: three installs show the five keys; the real `qubes.ReceiveUpdates` call from the UpdateVM on the nested lab accepted a devel-signed package and refused two controls; read-only check on bare metal. KVM: full install, stock five keys, patched three keys. | one-file patch for `qubes-anaconda`, tested by a full install |
| 02 | MEDIUM | installer initrd (`anaconda` dracut hooks, unpatched by Qubes) | With the default boot entry, `/ks.cfg` on any attached volume labelled `OEMDRV` is used as kickstart. Its scripts run as root and nothing on screen shows it. | storage written by an untrusted qube or another OS, to the installer and the new dom0 | yes | KVM with the official ISO: marker printed as uid 0 with the label, not without it; with the patched hooks not printed, and an explicit `inst.ks=` still works. | two-hook patch in anaconda source layout, tested on the official initrd; package not rebuilt |

Honest limits:

- Finding 01 shows that dom0 accepts such packages. No dom0 code execution was
  shown; that needs a private key or a harmful genuine devel build.
- Finding 02 needs a prepared storage device to be attached when the installer
  boots. A full graphical installation with a `%post` script was not run, and the
  driver-update half is shown by source only.
- KSM was on in the nested lab and on the KVM host. Neither result depends on
  timing or memory accounting.

## Leads that were not confirmed

| Lead | State |
|---|---|
| L-01: an unencrypted volume group named `qubes_dom0` on a second internal disk could be activated by the initramfs before the LUKS prompt | not tested; needs access to the inside of the machine |
| L-02: dracut copies the root password hash into the initramfs on the unencrypted `/boot` | seen on the nested lab only because its kickstart set a root password; the default is a locked root account |
| L-03: `rd.qubes.dom0_usb` without `usbcore.authorized_default=0` leaves that controller unrestricted while the log says usbguard restricts it | unit conditions evaluated with systemd on bare metal; not booted |

Details are in `covered-clean.md`, section 6.

## What held up

Full list with file and line references: `covered-clean.md`.

- `qubes-anaconda-addon` 4.3.4: kickstart parsing, failure handling, default
  network settings, `sys-usb` defaults, hiding USB controllers, Whonix and
  disposable options.
- Qubes' anaconda patches: no mounting of old partitions, no installer options or
  `resume=` carried into the installed system, root locked by default, no network
  in the installer.
- dom0 initramfs: controllers are hidden before any driver loads, no network
  modules, usbguard blocks everything but hubs and pure HID devices, no USB or
  card-reader storage drivers in the stock image, only the named root and swap
  volumes are activated.
- LUKS2 defaults: `aes-xts-plain64` with a 512-bit key, `argon2id`, no hibernation,
  swap inside LUKS.
- Repositories: `gpgcheck=1` and HTTPS metalinks everywhere, the update receiver
  refuses unsigned packages and unknown keys, templates use their own keyring.

Known items met again and not re-reported: the USB keyboard checkbox (i-3, advisory
03, with two notes for its owner), the `rd.qubes.hide_pci` handling (advisory 32),
the ISO builder and HTTP metalinks (advisory 63), the visible `QUBES_OEM` boot entry
(`qubes-doc#1751`).

## Files

| Path | Content |
|---|---|
| `findings.json` | machine-readable list |
| `covered-clean.md` | audited surfaces, versions, open leads, what was not audited |
| `finding-01/` | report, PoC scripts and logs, patch |
| `finding-02/` | report, PoC scripts and logs, patch |
| `leads/` | script and log for L-03 |

## Texts that still need the prose pass

The two commit messages in the patches are drafts. No issue or pull request text
was written.

## Hosts and clean-up

- Nested lab dom0: one `qubes.ReceiveUpdates` test from `sys-net` (the UpdateVM).
  Nothing was installed; `/var/lib/qubes/updates` is empty again; a temporary
  folder in `sys-net` was removed. Logs stay in `/root/completion-20261212/EXP-U9/`.
- `perf3bm`, `perf2bm`: read-only queries. Two small devel packages and logs are in
  `/root/e2e/EXP-U9/` on `perf3bm`.
- KVM host (`aws4`) and build host (`aws2`): throwaway VMs stopped; disk images,
  the ISO copy, the unpacked initrd and the source clones removed. About 216 MB of
  small images and logs remain under `/srv/qubes-lab/runs/EXP-U9/` on `aws4` and
  1 MB on `aws2`. The raw serial logs of all six VM runs are copied into
  `finding-01/poc/raw/` and `finding-02/poc/raw/`.
