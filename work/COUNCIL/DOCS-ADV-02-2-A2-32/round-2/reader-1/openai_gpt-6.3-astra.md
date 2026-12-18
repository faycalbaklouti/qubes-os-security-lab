1. This advisory covers a Heads firmware download that bypassed Tor, a boot option that leaves PCI devices attached to dom0, and several smaller fwupd and input-proxy bugs. The Heads fix has shipped, but the PCI fix is still open. None of the findings demonstrated an attack from an untrusted qube.

2. Users who repeat `rd.qubes.hide_pci=` silently leave every device group except the last attached to dom0. Before the Heads fix, users requesting Tor could download firmware over clearnet, although neither production LVFS feed currently offers Heads releases. A user-upgraded Debian 14 update qube with `jcat` 0.2.5 can crash. The input-proxy receiver can free an invalid pointer with `--name`, its fuzzer misses options after the first input, and two helper scripts filter events differently across locales.

3. The Heads fix passes the Tor choice through to the archive download. The PCI fix handles repeated boot options so earlier devices also bind to `pciback`. The Debian patch restores missing VM changes, including the `jcat` fix. The advisory lists additional fwupd checks. The exact input-proxy fixes are not stated in the visible text.

4. Both main fixes honor choices the user already made. The Heads download lost the flag between steps, and the PCI script used a dracut function that returns only one value. The reason for grouping these findings and the input-proxy bugs in one advisory is not stated.

5. I’d check why the opening table mentions only synthetic sysfs evidence for PCI when the page later gives a stronger before-and-after reboot result. I’d also check whether the Heads detection command handles a multiline download call, which stable package first shipped the fix, and whether the final PCI patch reports failed device bindings. Why does the upstream table say the remaining fwupd changes have no user impact when the page documents a Debian 14 crash?

6. I would have skimmed these sentences:

   - “The Heads leak overrides the user's anonymity choice.”
   - “See [Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt).”
   - “The patches are `fwupd-contrib-qubes-2.0.16-3.patch` and `qubes-fwupd-main.patch` for fwupd, `qubes-core-admin-linux-pciback-main.patch` with `r43` for the PCI item, and `qubes-app-linux-input-proxy-main.patch` for the input proxy.”
   - “Tests covered `fwupd-qubes-dom0-2.0.16-3.fc41` in dom0, and `fwupd-qubes-vm` as `2.0.16-3.fc44`, `2.0.16-3+deb13u1` live in `debian-13-xfce`, `2.0.16-2+deb13u1` live in `sys-whonix` and the Qubes apt `forky` `2.0.16-3+deb14u1` in a container.”
   - “Also tested: `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`.”
   - “Container and sanitizer tests are `45/45` Python fwupd tests with Debian 12, 13 and 14 live-LVFS container checks, `53/53` shell tests of `pciback` on `dracut` 103 and 108, and for the input proxy `12/12` GCC and Clang `-Wall -Wextra -Werror` ASan/UBSan/LSan C tests and `23/23` script tests ([build summary](../../verification/verified-patches/frontiers/build-fwupd-input-pciback-SUMMARY.md)).”
   - “Standalone harnesses and static analysis covered fwupd, jcat, `qubes-pciback.sh` and the input proxy, among others.”
   - “Debian 12, Debian 13 and Whonix don't crash.”
   - “Only a user-upgraded Debian 14 update qube crashed in container tests.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.”

7. There is no collapsed “Testing and verification” section. I would read the visible “Fix and how it was tested” section and open the linked PCI reboot proof. The distinction between a synthetic sysfs test and a real reboot matters for the outstanding fix.
