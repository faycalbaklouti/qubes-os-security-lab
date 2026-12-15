The graphical initial setup ignores it when the user unticks "Automatically accept USB keyboard". On the installed system, dom0 still accepts keyboard input from sys-usb without a prompt, as if the box had stayed ticked.

Security grounds: a compromised sys-usb controls that keyboard input, so it could type commands into dom0 as if it were the user. The bug affects users who untick the keyboard box, as its [label]({LABEL}) advises when a non-USB keyboard is available. By default, initial setup creates sys-usb and ticks that box when it detects a USB keyboard. Shown: with the box unticked on a fresh Qubes OS 4.3.2 install from the signed ISO, dom0 logged the keyboard request from sys-usb as allowed by the qrexec policy. I didn't test typing from sys-usb into a dom0 window.

When the user leaves the Qubes OS screen, `apply()` saves every box on it except the keyboard box. So the setup service keeps that box's start value, whatever the user chose. `apply()` now saves the keyboard choice like the mouse choice, treating a greyed-out box as off. So if initial setup detected a USB keyboard, the keyboard box will come back unticked after the user unticks sys-usb, leaves the screen, returns and ticks sys-usb again.

I tested the fix in a KVM virtual machine with an emulated USB keyboard. Before the first boot, one copy of the fresh install kept `qubes-anaconda-addon-4.3.4-1` from the ISO. Two other copies got an RPM built from `main` plus this commit. With the fix, after a reboot dom0 denied the keyboard request from sys-usb with the box unticked and allowed it with the box left ticked. In all three runs, sys-usb started with the USB controller and dom0 reached the login screen.

Updating the addon doesn't change systems already installed with the box unticked. They keep the `allow` policy line and `usbcore.authorized_default=0`. Logs, scripts, package hashes and screenshots: {BASE}/README.md

<details><summary>Commands used in all three runs</summary>

After the first boot, [scripts/offline.sh]({BASE}/scripts/offline.sh) opened the dom0 disk on the test host, mounted its root at `$MNT` and ran [scripts/inspect.sh]({BASE}/scripts/inspect.sh), whose commands only read files:

```sh
{inspect}
```

After a reboot, [scripts/live-check3.sh]({BASE}/scripts/live-check3.sh) ran as root in dom0:

```sh
{livecheck}
```

</details>

<details><summary>Before: stock 4.3.4-1 from the ISO, box unticked</summary>

This first boot had no emulated IOMMU, so setup's later "Setup networking" step failed. That step comes after the one that writes the policy, and the reboot check below ran with an IOMMU.

Complete output of inspect.sh after the first boot ([logs/30-stock-after-firstboot.txt]({BASE}/logs/30-stock-after-firstboot.txt)). The only change is the mount point, shown as `$MNT`:

```
{log30}
```

In the first reboot, sys-usb stalled for 13 minutes early in its kernel boot ([logs/41-stock-after-reboot-sysusb.txt]({BASE}/logs/41-stock-after-reboot-sysusb.txt)), so this check is from the second reboot. Complete output of live-check3.sh ([logs/44-stock-reboot2-sysusb-input.txt]({BASE}/logs/44-stock-reboot2-sysusb-input.txt)):

```
{log44}
```

</details>

<details><summary>After: patched, box unticked</summary>

This first boot had no emulated IOMMU, so setup's later "Setup networking" step failed. That step comes after the one that writes the policy, and the reboot check below ran with an IOMMU.

Complete output of inspect.sh after the first boot ([logs/31-patched-unticked-after-firstboot.txt]({BASE}/logs/31-patched-unticked-after-firstboot.txt)). The only change is the mount point, shown as `$MNT`:

```
{log31}
```

This check is from the second reboot. With the fix, the kernel command line has `rd.qubes.hide_all_usb` instead of `usbcore.authorized_default=0`, so dom0 doesn't use the USB keyboard, even at the disk passphrase prompt. The keyboard was detached for the passphrase and attached again before sys-usb started, as the proof README describes. Complete [logs/45-patched-unticked-reboot2-sysusb-input.txt]({BASE}/logs/45-patched-unticked-reboot2-sysusb-input.txt): the lines before `## boot_id` show sys-usb running and its console at the login prompt, and the rest is the output of live-check3.sh.

```
{log45}
```

</details>

<details><summary>Regression: patched, box left ticked</summary>

This first boot had no emulated IOMMU, so setup's later "Setup networking" step failed. That step comes after the one that writes the policy, and the reboot check below ran with an IOMMU.

Complete output of inspect.sh after the first boot ([logs/32-patched-ticked-after-firstboot.txt]({BASE}/logs/32-patched-ticked-after-firstboot.txt)). The only change is the mount point, shown as `$MNT`:

```
{log32}
```

Complete [logs/46-patched-ticked-reboot-sysusb-input.txt]({BASE}/logs/46-patched-ticked-reboot-sysusb-input.txt): the lines before `## boot_id` show sys-usb running, its console at the login prompt and the installed addon package, and the rest is the output of live-check3.sh.

```
{log46}
```

</details>

<details><summary>CI: GitLab pipeline 3190551200</summary>

GitLab's record of the pipeline that ran on this PR, read with these commands on 15 Dec 2026 (`G` is `https://gitlab.com/api/v4/projects/QubesOS%2Fqubes-anaconda-addon`). The pipeline ran on GitLab's merge of this commit into `main`. The job logs are 41 KB to 496 KB each, too long for this description: [sources](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176783/raw), [build](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176784/raw), [install](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176785/raw), [repro](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176786/raw).

```
{ci}
```

</details>

Fixes QubesOS/qubes-issues#11408

{MODEL_LINE}

Written with AI assistance.
