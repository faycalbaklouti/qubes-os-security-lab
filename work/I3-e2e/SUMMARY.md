# I3-e2e: qubes-anaconda-addon USB keyboard checkbox, real install + first boot

Status: **FULL**. The one-line fix in `QubesOS/qubes-anaconda-addon` (`kits/i-3/patch/0001-...`, on upstream `main` `d19b7de`, still current on 12 Dec 20:40 UTC) is proven end to end on a fresh Qubes OS 4.3.2 install from the signed ISO (nested KVM VM on e2e1, emulated USB keyboard on xHCI). Evidence tier: live (real installer, real initial setup GUI, real Salt, real reboot, real qrexec decisions).

| Run | Box | Policy | dom0 cmdline after reboot | qrexec when sys-usb's keyboard connects |
|---|---|---|---|---|
| stock 4.3.4-1 (ISO) | unticked | allow | usbcore.authorized_default=0 | allowed to dom0 (bug) |
| patched 4.3.4-1.1 | unticked | deny | rd.qubes.hide_all_usb | denied by policy |
| patched (regression) | ticked | allow | usbcore.authorized_default=0 | allowed to dom0 |

sys-usb was created with the xHCI controller and reached its login prompt; dom0 booted to the LightDM login screen in all runs.

Environment caveats (in the proof README): firstboot ran without an emulated IOMMU, so its "Setup networking" step failed the same way in every run (after the Salt step under test); reboot checks used `intel-iommu`. The first regression attempt hit an LVM activation error during template install and was redone from the same pre-boot disk. dom0 not updated beyond the ISO packages. A root getty on hvc1 was enabled offline after firstboot as test transport.

Outputs (AWS `/srv/qubes-lab/runs/completion-20261212/I3-e2e/`):
- `proof/QubesOS__qubes-anaconda-addon__usb-keyboard/` (README.md, tested-paragraph.md, logs/, screenshots/ (15 + 1), scripts/)
- `issue.md`, `pr.md` (kit texts with the live test result and folded traces; `<PROOF_URL>`, `<PR>`, `<ISSUE>` placeholders kept). Titles still need the `[kind:priority]` suffix from the priority judge.

Kept on e2e1: verified ISO `/srv/e2e/runs/i3/iso/Qubes-R4.3.2-x86_64.iso` (sha256 13bc750b...6776, gpg-verified, with `.asc`/`.DIGESTS`/keys), RPMs in `/srv/e2e/runs/i3/build/out/`, raw screenshots in `/srv/e2e/runs/i3/shots/`. All VM disks deleted.
