# Defensive fixes for the HVM stubdomain, libvirt XML and suspend paths

This bundle fixes six defects in the code that builds and runs HVM qubes. It has 13 commits in four repositories. None of the defects is a QSB. Each is a functional or hardening bug. Two have a security flavour, the display binding to dom0 and a hidden address shown to the guest, and both need a setup that an administrator chose. The patches stay in our tracker and are not submitted anywhere.

## What is in the bundle

| Repository | Patches | Fixes |
|---|---|---|
| `qubes-core-admin` | 9 | HVM display, visible network settings, reboot during shutdown, memory size, block targets |
| `qubes-vmm-xen-stubdom-linux` | 1 | kernel log clearing in the stubdomain init |
| `qubes-vmm-xen` | 1 | stubdomain suspend failure in patch 0610 |
| `qubes-core-libvirt` | 2 | schema for the Qubes attributes, patch series list |

The `patches` directory has one folder per repository with the `git format-patch` files in apply order. Fix commits and `tests:` commits are separate. The file `trees.json` holds the base commit, the head commit and the tree hash of each repository. The script `verify.sh` applies the patches to clean clones and runs the checks in `harnesses`.

## The six fixes

**1. GuiVM display.** The libvirt template wrote a `qubes` graphics element without a `domain` attribute when the qube had no GuiVM or its GuiVM was stopped. libvirt then passes domain 0 to the stubdomain, so its GUI channel bound to dom0. The template now writes the element only when the GuiVM runs. A qube that starts while its GuiVM is down gets no display until its next start. I did not make `start()` start the GuiVM or refuse to start.

**2. Visible network settings.** With a fake address, gateway or netmask set, the stubdomain DHCP server still gave the guest the real address and gateway. It now gets the visible values. The visible netmask is a dotted quad even for a prefix length such as `24`, which `udhcpd` can't parse. The same value goes to `/qubes-netmask`, which the Windows agent reads. I left out a guard for a missing visible address. The address is `None` only without a netvm, and the option is written only with one.

**3. Shutdown and memory.** A guest that rebooted in answer to `shutdown()` was restarted because of `allowed_reboots`. Now `qubesd` remembers the shutdown request and skips that handling. The template also wrote a `maxMemory` below `memory`, which libvirt rejects. It wrote one for PV and PVH qubes with a PCI device as well. Both cases now get the fixed memory size. A qube with a PCI device also reports no memory hotplug, so the xenstore entry matches the XML.

**4. Kernel log.** The stubdomain init read `/proc/kmsg` to drop the boot messages that show the KASLR layout. That moves only the reader's position. The init now runs `dmesg -c` before it starts QEMU, so the BusyBox applet is enabled and linked. This clears the buffer for `dmesg` and for `SYSLOG_ACTION_READ_ALL`. A reader that opens `/dev/kmsg` from the start still sees every record, so the fix is partial.

**5. Stubdomain suspend.** Patch 0610 suspends the guest and then its stubdomain. When the second step returned an error, the guest stayed in `SHUTDOWN_suspend` while `qubesd` reported it as running. This covers a stubdomain without PV control support and one that does not suspend in time. The patch now resumes the guest in that case. I edited patch 0610 in place instead of adding a patch, because it holds the code that creates the failure. The later patches still apply. In `xl save` the caller also resumes the guest, so that path may log one extra resume error.

**6. Schema, series list and block targets.** The libvirt schema rejected the XML that `qubesd` writes. The emulator without a path did not allow `cmdline`. The `qubes` graphics element required `domain`. Both are now accepted. The list in `series-qubes.conf` named 18 files that do not exist, and it now matches the spec file. Two CD-ROM assignments both got `xvdd`. More than three extra volumes collided with `xvdi`. Each block device now gets its own target.

## Left out

- The relative `hvmloader` path in the template still fails the schema. The libxl driver relies on that name, so I did not change it.
- The `xengt` video model has no libvirt support, and patch 1202 ignores sysfs errors. Nothing here changes either.
- The first `qubes-core-admin` patch removes the graphics line from 11 expected XML strings, because those tests use no GuiVM. It has to ship with the fix to keep the tests green.
- The PV control timeout and the explicit `frontend-dev` collision are described in the review section.
- Three repositories have no unit tests. Their checks live in `harnesses`.

## How it was checked

The file `verification.log` is the output of `verify.sh`, run from a copy of this directory. Every patch set applied to its base commit and gave the tree hash in `trees.json`. In `qubes-core-admin` the touched test modules pass with 124 passed and 8 skipped. The `black` formatter is clean. The seven new tests fail on the base sources.

The other checks are in the log. The `dmesg` check is a model of the kernel cursors. The schema checks run `xmllint` against both schema versions. The file `libxl_dom_suspend.o` compiles on Xen 4.22.1 with the patch series.

I did not boot a stubdomain, build the stubdomain root filesystem or run any patch on a live Qubes OS system. The checks are unit tests, template renders, patch application and one compile. The test `test_000_load` in `qubes/tests/vm/init.py` fails on the base commit in this environment. It is not part of the bundle.

## Review

A second model family reviewed the patches read-only and found four problems. I fixed three. The shutdown request flag was not cleared when `start()` handled a missed stop event. A qube with a PCI device still got a memory hotplug entry in xenstore. The reboot test could pass without the fix. I also made the commit message of the Xen patch name the failures it covers.

Two findings stay open. The first is in the Xen patch. When a PV control suspend request times out, the existing code in patch 0610 returns success. A stubdomain that never suspended is then reported as suspended, and the new resume call does not run. That is a separate defect and needs its own change. The second is in the block template. An explicit `xvdd` or `xvdi` frontend can still collide with an automatic target.

Written with AI assistance: Gemini 4 Carbon found the defects. Claude Sonnet 5.5 wrote the patches, tests, harnesses and this README. GPT 6.3 Astra and Gemini 4 Neon reviewed them. A script ran the checks in `verification.log`.
