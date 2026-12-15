The graphical initial setup ignores your choice when you untick "Automatically accept USB keyboard". On the installed system, dom0 still accepts keyboard input from sys-usb without a prompt, as if the box had stayed ticked.

Security grounds: a compromised sys-usb controls that keyboard input, so it could type commands into dom0 as if it were the user. The bug affects users who keep sys-usb and untick the keyboard box. Setup selects sys-usb by default unless Qubes OS runs from a USB disk. The keyboard box starts ticked when setup detects a USB keyboard, so unticking it is a non-default choice. Its [label]({LABEL}) discourages leaving it ticked when a non-USB keyboard is available. On a fresh Qubes OS 4.3.2 install with the box unticked, dom0 accepted a keyboard connection from sys-usb. I didn't test typing from sys-usb into a dom0 window.

When the user leaves the Qubes OS screen, `apply()` saves every check box except the keyboard box. So the setup service keeps the detected default: on if setup found a USB keyboard, off otherwise. `apply()` now saves the keyboard box the same way as the USB mouse box above it.

While the sys-usb box is unticked, the keyboard box is greyed out, and `get_selected()` reads a greyed-out box as unticked. So setup now saves the keyboard box as off in that state, as it already does for the mouse box. If you untick the sys-usb box, leave the screen and tick it again, you will have to tick the keyboard box again.

I tested it on a fresh Qubes OS 4.3.2 install from the signed ISO, in a KVM virtual machine with an emulated USB keyboard. Before the first boot, I kept qubes-anaconda-addon-4.3.4-1 from the ISO on one copy of the installed disk and installed an RPM built from `main` plus this commit on the others. "Use a qube to hold all USB controllers" stayed ticked in every run.

With the fix and the box unticked, the keyboard policy was `deny` instead of `allow`, and after a reboot dom0 refused the keyboard from sys-usb. With the box left ticked, the fixed install still got `allow`, and dom0 accepted the keyboard. In all three runs sys-usb started with the USB controller, and dom0 reached the login screen.

Updating the addon doesn't fix systems already installed with the box unticked, because initial setup doesn't run again. Logs, scripts, package hashes and screenshots: {BASE}/README.md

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

This check is from the second reboot. With the fix, the USB keyboard can't type the disk passphrase, so it was detached for the passphrase and attached again before sys-usb started, as the proof README describes. Complete [logs/45-patched-unticked-reboot2-sysusb-input.txt]({BASE}/logs/45-patched-unticked-reboot2-sysusb-input.txt): the lines before `## boot_id` show sys-usb running and its console at the login prompt, and the rest is the output of live-check3.sh.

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

<details><summary>From the code, not run: a sys-usb created after setup</summary>

Setup [enables the `qvm.usb-keyboard` pillar]({TASKS_ON}) when the keyboard box is saved as on, and [leaves pillars enabled]({TASKS}) after it finishes. Without the fix, that happened whenever setup detected a USB keyboard, even when it didn't create sys-usb. So a sys-usb created later with Salt would also accept the keyboard, because [qvm/sys-usb.sls]({SALT}) takes its keyboard policy from that pillar. With the fix, the pillar is enabled only when the keyboard box is ticked and not greyed out, as for the mouse.

</details>

<details><summary>CI: GitLab pipeline 3190551200</summary>

The pipeline ran on the merge of this commit into `main`. Below is its GitLab API record, read on 15 Dec. The job logs are 41 KB to 496 KB each, too long for this description, so they are linked: [sources](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176783/raw), [build](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176784/raw), [install](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176785/raw), [repro](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176786/raw). Each ends with "Job succeeded".

```
{ci}
```

</details>

Fixes QubesOS/qubes-issues#11408

{MODEL_LINE}

Written with AI assistance.
