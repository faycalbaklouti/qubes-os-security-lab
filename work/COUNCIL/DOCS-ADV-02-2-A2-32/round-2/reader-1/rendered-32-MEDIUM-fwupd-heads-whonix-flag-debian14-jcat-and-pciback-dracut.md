# <a name="fwupd-qubes---whonix-flag-drop--debian-14-jcat-sync-early-boot-qubes-pcibacksh-multi-arg-drop-and-qubes-input-proxy-hardening-non-qsb"></a>Heads downloads that skipped Tor, PCI devices left in dom0 by a repeated boot option, and input-proxy fixes

The Heads updater ignored your request to use Tor for the archive. Repeating the PCI boot option leaves all but the last group of devices attached to dom0.  Combine repeated `rd.qubes.hide_pci=` options into [one comma-separated list](#am-i-affected--immediate-workarounds). 

None of these is a security vulnerability under the Qubes threat model as shown, and none was shown to be triggered from a qube. The Heads leak needs a Heads release on LVFS, and today's production stable and testing feeds (`4,526` and `938` components) contain no `heads.*` entries.  The input-proxy items need a non-default option, concern the fuzzer, or concern locale-dependent filtering in two helper scripts.

 The Heads leak overrides the user's anonymity choice. Maintainers labelled it `privacy` and `P: major`. 

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM and LOW, defence in depth and correctness |
| Threat model | Outside the QSB bar. None was shown to be triggered from a qube. |
| Shown by | A lab-assisted live test for the Heads leak, dom0's shipped script run on a synthetic sysfs for the PCI item, and container and sanitizer tests |
| Upstream | Heads leak fixed and merged. PCI item: issue and pull request open. The rest not sent. |
| Fix | Patches in this repository, two of them merged upstream |
| Workaround | One comma-separated `rd.qubes.hide_pci=` option |

## <a name="verified-findings--explicit-retractions"></a>What goes wrong

### Heads firmware downloads bypassed Tor

When you ran `qubes-fwupdmgr update-heads --whonix`, the tool got the metadata over Tor but downloaded the Heads firmware `.cab` archive through dom0's default update qube, `sys-firewall`. Its second step never received `--whonix`.

A lab-assisted live test on Qubes OS 4.3.2 saw `10` clearnet packets on `sys-net` before the fix and `0` after ([Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt)). The test stubbed `_download_metadata`, `_get_hwids` and `_copy_heads_firmware` to point the real download code at a lab HTTP URL. 

### Debian builds omit ten VM patches

All Debian builds (`bookworm`, `trixie`, `forky`) list only `0001` in `debian-pkg/debian/patches/series` and leave out `0002`–`0011`. Debian 12, Debian 13 and Whonix (`jcat` `0.2.3`) did **not** crash in Qubes VM and Debian 12/13 container tests against live LVFS. See [Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt).

Qubes 4.3 ships no Debian 14 template. In container tests, only a user-upgraded Debian 14 update qube with `jcat` `0.2.5` crashed with `FileNotFoundError` before the fix and passed afterwards.

### More fwupd hardening

The same patch adds:

- swapped RSA/PQ PKCS#7 (`Kind == 3`) signature verification
- `0755` permissions for dom0's cache and `/boot/updates` (`umask(0o022)`)
- mandatory SHA-256 verification of cached archives
- validation of the `version` in the `FwupdHeads` XML
- support for the `cdn.fwupd.org` and `fwupd.org` prefixes of `--url=`
- validation of the update qube name against Qubes naming rules

### A repeated `rd.qubes.hide_pci=` option leaves devices in dom0

The early-boot script `qubes-pciback.sh` reads the option with dracut's single-value `getarg`. With `rd.qubes.hide_pci=00:14.0 rd.qubes.hide_pci=02:00.0` on the kernel command line, the script silently skips `00:14.0` ([Trace 37](../../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt) part [1]). The device stays bound to dom0's driver instead of `pciback`, breaking isolation from dom0.

The unbind/bind loop disables `set -e`, silently ignoring failed writes on all but the last device.

### Input proxy and fuzzer bugs

With the non-default `--name` option, the input proxy receiver frees a string it never allocated. Its OSS-Fuzz harness never reset the `getopt` state, so every input after the first skipped the mouse, keyboard and tablet options. Uevent filtering in two helper scripts depended on the locale.

[collapsed: Files, functions and exact mechanisms]

## <a name="am-i-affected--immediate-workarounds"></a>Am I affected?

Run these read-only checks:

```bash
# 1. In dom0 (check for repeated rd.qubes.hide_pci= flags & unpatched heads_update):
tr ' ' '\n' < /proc/cmdline | grep '^rd\.qubes\.hide_pci='
grep -n '_download_firmware_updates(self.heads_update_url' /usr/lib/python3.*/site-packages/qubes_fwupdmgr.py 2>/dev/null || true

# 2. In a Debian UpdateVM (check whether upgraded to Debian 14 jcat 0.2.5 without patch 0009):
dpkg-query -W fwupd-qubes-vm jcat 2>/dev/null
grep -c 'paths_already_done' /usr/share/fwupd/qubes_fwupdmgr.py 2>/dev/null || true
```

Multiple lines from the first command mean the PCI bug affects you. If the second command prints a download call without `whonix=whonix`, the Heads leak is present. In a Debian update qube, `jcat` `0.2.5` together with a count of `0` from the last command means patch `0009` is missing.

## Workarounds

If several `rd.qubes.hide_pci=` lines appear:

1. Combine all PCI BDFs into a **single comma-separated** option in `/etc/default/grub`, such as `rd.qubes.hide_pci=00:14.0,02:00.0`.
2. Regenerate the GRUB configuration and the initramfs (`dracut -f`), then reboot.
3. In dom0, check with `lspci -k` that every hidden device lists `Kernel driver in use: pciback`.

Before the fix, if you use custom `--url=` Heads metadata over Tor:

1. Run `qubes-prefs updatevm sys-whonix` during the `qubes-fwupdmgr` run. Check that `qubes-prefs updatevm` prints `sys-whonix`.
2. Restore your previous `updatevm` afterwards.

## Fix and how it was tested

The patches are [`fwupd-contrib-qubes-2.0.16-3.patch`](../../patches/verified/frontiers/fwupd-contrib-qubes-2.0.16-3.patch) and [`qubes-fwupd-main.patch`](../../patches/verified/frontiers/qubes-fwupd-main.patch) for fwupd, [`qubes-core-admin-linux-pciback-main.patch`](../../patches/verified/frontiers/qubes-core-admin-linux-pciback-main.patch) with [`r43`](../../patches/verified/frontiers/qubes-core-admin-linux-pciback-r43.patch) for the PCI item, and [`qubes-app-linux-input-proxy-main.patch`](../../patches/verified/frontiers/qubes-app-linux-input-proxy-main.patch) for the input proxy.

Tests covered `fwupd-qubes-dom0-2.0.16-3.fc41` in dom0, and `fwupd-qubes-vm` as `2.0.16-3.fc44`, `2.0.16-3+deb13u1` live in `debian-13-xfce`, `2.0.16-2+deb13u1` live in `sys-whonix` and the Qubes apt `forky` `2.0.16-3+deb14u1` in a container. Also tested: `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`.

 Lab-assisted live runs are [Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt) for the Heads leak and [Trace 37](../../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt) part [1] for the PCI item, where dom0's shipped `qubes-pciback.sh` on a fake sysfs skips `00:14.0` when the option is repeated. The final patch superseded the inline prototype in Trace 37, parts [2] and [3]. On 12 December 2026 a Qubes OS 4.3.2 dom0 in a KVM virtual machine rebooted with `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`. With the stock package, `00:1f.2` stayed on `ahci`. With pull request #251 it was bound to `pciback` ([proof][proof251]).

Container and sanitizer tests are `45/45` Python fwupd tests with Debian 12, 13 and 14 live-LVFS container checks, `53/53` shell tests of `pciback` on `dracut` 103 and 108, and for the input proxy `12/12` GCC and Clang `-Wall -Wextra -Werror` ASan/UBSan/LSan C tests and `23/23` script tests ([build summary](../../verification/verified-patches/frontiers/build-fwupd-input-pciback-SUMMARY.md)). 

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| Heads leak | Fixed. [qubes-fwupd#12][fwupd12] was merged on 10 December 2026 and [fwupd/fwupd#11575][fwupd11575] ("qubes: Download the Heads update over Tor with --whonix") on 11 December 2026. [qubes-issues#11360][i11360] is closed, and its labels show the fixed package in the R4.3 stable repositories. |
| PCI item | [qubes-issues#11359][i11359] and the PGP-signed pull request [qubes-core-admin-linux#251][pr251] are open. Maintainers labelled the issue `P: default`. |
| Other fwupd hunks | Not sent: the manifest records no user or security impact for them |
| Input proxy | Not sent: no gain beyond the documented design, and it overlaps `qubes-app-linux-input-proxy#43` |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

Before and after the fix, no tested input from an untrusted qube took over the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution (`PC_CONTROLLED = 0`). Standalone harnesses and static analysis covered fwupd, jcat, `qubes-pciback.sh` and the input proxy, among others.

[collapsed: Results, proof files and commands to repeat the checks]

## Corrections to this page

Debian 12, Debian 13 and Whonix don't crash. Only a user-upgraded Debian 14 update qube crashed in container tests.

**Retraction on 5-digit Intel VMD (`10000:`) segments:** Linux `drivers/xen/xen-pciback/pci_stub.c` caps PCI segments at `0xffff` on its own, as a 16-bit Xen PCI op. So parsing 5-digit segments, including the prototype in part [2] of Trace 37, has **no passthrough or security impact**.

## Review records

[collapsed: Finding IDs and hostile reviews]

[fwupd12]: https://github.com/QubesOS/qubes-fwupd/pull/12
[proof251]: ../../proofs/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/README.md
[fwupd11575]: https://github.com/fwupd/fwupd/pull/11575
[i11360]: https://github.com/QubesOS/qubes-issues/issues/11360
[i11359]: https://github.com/QubesOS/qubes-issues/issues/11359
[pr251]: https://github.com/QubesOS/qubes-core-admin-linux/pull/251

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.
