# The verifier's runs for the audit of documentation recipes and forum guides

A second model family checked every finding on its own Qubes OS 4.3.2 system and through read-only checks elsewhere. It confirmed eight findings, strengthened finding 01 and refuted finding 03's claim about default installs. See the [audit findings](../../docs/audits/exp-u51-2026-12-14.md).

## What each log covers

| Log | Finding | What it shows |
|---|---|---|
| [second-lab-1.log](second-lab-1.log), part 0 | 03 | 0a and 0b: with leftover top files, a highstate rewrites the USB input policy. 0c: with them disabled, the GUI domain page's highstate leaves it alone. |
| [second-lab-1.log](second-lab-1.log), part 1 | 01 | 1A: after `rwx` is changed to `ro`, `sys-gui` still creates a qube and sets a global property. 1B: the same after the pillar key is removed. |
| [second-lab-2.log](second-lab-2.log), 1C to 3 | 01 | 1C: after the documented revert and a new setup with `ro`, write access stays. 2: deleting the lines by hand refuses the write calls. 3: the page as written again. |
| [second-lab-2.log](second-lab-2.log), R1 to R3 | 01 | A plain qube created later with the name `sys-gui` gets the rights after the documented revert, and not after the workaround. |
| [second-lab-2.log](second-lab-2.log), S1a to S1c | 01 | The verifier's prototype tested where the fix belongs. The upstream change has [a separate test record][fix]. |
| [second-lab-2.log](second-lab-2.log), part 3 | 04, 09 | A template has no net qube and reaches any server through the updates proxy. `pvgrub2-pvh` is not a package, `grub2-xen` and `grub2-xen-pvh` are. |
| [kali-and-repodata-checks.log][kali] | 08, 09 | The Kali key from `keys.openpgp.org` has no user ID, and the 2012 key can't verify today's index. The repository metadata of Qubes OS 4.3 for the pvgrub packages and for the contrib repository. |
| [source-and-repo-checks-excerpt.log][src] | 01, 02, 03 | The upstream commits, the source lines cited on the finding pages, the empty top directories of two bare-metal systems, a look at another lab's USB qube, and `git apply --check` of the six patches. |

## How to read the logs

In part 1, the live calls of steps 1A and 1B printed nothing, but the dom0 checks after them show the effect: the test qube existed, and `stats_interval` was 6. After each check, the script removes that qube and sets `stats_interval` back to 3 (lines 106-118 of [second-lab-1.sh](second-lab-1.sh)), so each step starts clean. Part 1 ends during step 1C, without an end line. Part 2 starts with the live calls of 1C, on the state that part 1 left, while a test qube from part 1 still existed. So its create call reached qubesd and failed only with `VM created-by-gui already exists`, and its property change worked.

The USB qube of the other lab had only QEMU's emulated controller. See [finding 02](../QubesOS__qubes-doc__usb-controller-address/README.md) for the passthrough run.

The excerpt omits two unrelated sections: model counts from the finder's transcript and a style check of an unsent draft.

## Setup

- A private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `aab5f20d-b801-4e36-ba25-5314e6b8789c`. Xen 4.19.6, dom0 kernel 6.18.64-1, `qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15, `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1, `qubes-mgmt-salt` 4.2.4-1, `qubes-core-admin-client` 4.3.36, `qubes-core-dom0-linux` 4.3.26. KSM was on at the host and off in dom0.
- Two bare-metal Qubes OS 4.3.2 systems, with KSM off, and another Qubes OS 4.3.2 system in a virtual machine. Each was only read.
- The Kali and repository checks ran on a Linux host, against the real Kali archive and the Qubes OS repositories on 14 December 2026.
- Nothing here depends on timing or memory. Whether dom0 had every update from `security-testing` was not checked.

## Files

- [second-lab-1.sh](second-lab-1.sh), [second-lab-1.log](second-lab-1.log), [second-lab-2.sh](second-lab-2.sh), [second-lab-2.log](second-lab-2.log): the live runs. The scripts change dom0 and the Salt formula. Run them only on a scratch installation.
- [kali-and-repodata-checks.log](kali-and-repodata-checks.log), [source-and-repo-checks-excerpt.log](source-and-repo-checks-excerpt.log): the other checks.

Lab and host names and work paths were replaced with neutral ones, such as `bare-metal-2` and `<workdir>`. Nothing else was changed.

[fix]: ../QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md
[kali]: kali-and-repodata-checks.log
[src]: source-and-repo-checks-excerpt.log

Models used: verification runs and scripts by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
