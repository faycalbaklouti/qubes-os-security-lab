1. This advisory covers a Heads firmware download that bypassed Tor, a boot option that can leave PCI devices attached to dom0, and several firmware updater and input-proxy bugs. It explains who is affected, how to check for the problems, and which fixes have reached upstream.

2. Users who repeated `rd.qubes.hide_pci=` can leave devices they meant to isolate under dom0’s control. Before the merged fix, Heads users requesting Tor could download firmware over clearnet, although the current LVFS feeds offer no Heads releases. Users who upgraded their update qube to Debian 14 can hit a crash. The input proxy has an invalid free with `--name`, and its fuzzer misses options after the first input. The user-visible effect of the locale-dependent filtering is not stated.

3. The Heads fix preserves the Tor choice for the firmware download. The advisory links patches for the Debian packaging, PCI and input-proxy problems, and lists additional fwupd checks. How the final PCI and input-proxy patches work is not stated in the visible text.

4. Passing `--whonix` through both download steps respects the user’s anonymity choice. Combining PCI addresses into one option works because the boot script reads only one value. The rationale for grouping the other fixes and hardening changes together is not stated.

5. I’d check whether the final PCI patch was tested on a real boot with multiple devices, since the cited live test used a fake sysfs and the later runs used a superseded prototype. I’d also ask which package version contains the Heads fix, whether the affected-version checks distinguish missing files from unpatched installations, and what supports the categorical claim that no qube can trigger any of these bugs.

6. I skimmed these sentences:

   - “The PCI item needs the boot option to be repeated.”
   - “The VMs were `debian-13-xfce` with `2.0.16-3+deb13u1` and `sys-whonix` with `2.0.16-2+deb13u1` ([Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt)).”
   - “The patches are `fwupd-contrib-qubes-2.0.16-3.patch` and `qubes-fwupd-main.patch` for fwupd, `qubes-core-admin-linux-pciback-main.patch` with `r43` for the PCI item, and `qubes-app-linux-input-proxy-main.patch` for the input proxy.”
   - “The tested packages and sources were `fwupd-qubes-dom0-2.0.16-3.fc41` in dom0, and `fwupd-qubes-vm` as `2.0.16-3.fc44`, `2.0.16-3+deb13u1` live in `debian-13-xfce`, `2.0.16-2+deb13u1` live in `sys-whonix` and the Qubes apt `forky` `2.0.16-3+deb14u1` in a container.”
   - “They also included `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`.”
   - “The check covered the fwupd and jcat, `qubes-pciback.sh` and input-proxy code among others, with standalone harnesses and static analysis.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.”

7. There’s no collapsed “Testing and verification” section. I’d read the visible “Fix and how it was tested” section and open Trace 37 to distinguish the evidence for the final PCI fix from the prototype results.
