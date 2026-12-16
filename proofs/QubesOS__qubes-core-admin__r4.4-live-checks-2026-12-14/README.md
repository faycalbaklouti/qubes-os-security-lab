# Qubes OS 4.4 development lab of 14 December 2026: versions, and the deferred-template checks that passed

Both runs used Qubes OS 4.4.1 (development). The [audit notes][audit] link each finding's proof folder.

## The two runs

| Run | Logs from (UTC, 14 December 2026) | dom0 boot ID | Purpose |
|---|---|---|---|
| First | 17:09 to 19:29 | `dd0eb0cf-7552-4e84-ad92-4d162043bd03` | the audit's tests |
| Second | 19:49 to 20:18 | `08909bdd-6fa8-4040-9589-b14b2d54e843` | the findings again, in a fresh copy of the same image, with controls |

Both runs installed Qubes OS 4.4.1 (Rdevel) from the 14 December 2026 development image in a KVM virtual machine with 16 GiB of memory. KSM was off in dom0 in both runs, and on in the host, as the second run recorded. No result here depends on timing or memory. Both runs used the image's packages without checking `current-testing` or `security-testing` for newer ones.

| Package | Version, both runs |
|---|---|
| `qubes-core-dom0` | 4.4.1-1.96 |
| `qubes-core-dom0-linux` | 4.4.1-1.30 |
| `qubes-core-qrexec-dom0` | 4.4.2-1.23 |
| `python3-qubesadmin` | 4.4.3-1.64 |
| `qubes-core-admin-addon-whonix` | 4.4.0-1.4 |
| `qubes-core-admin-addon-kicksecure` | 4.3.2-1.6 |
| `xen-hypervisor` | 4.22.0-1.18 |
| dom0 kernel | 6.18.66-2.qubes.33 |
| `qubes-core-agent` in `fedora-44-xfce` | 4.4.2-1.42 |

The templates were Fedora 44 Xfce, Debian 13 Xfce and Whonix 18 Gateway and Workstation.

## Installed files and upstream

The second run hashed the installed Python files that the findings involve and the same files on upstream `main` ([lab-probe.txt](logs/verification/lab-probe.txt), [source-hashes.txt](logs/verification/source-hashes.txt)). All of them match, except `qubes/vm/qubesvm.py`. The installed copy is the file from qubes-core-admin `main` at e4f81ba1. Upstream `main` then got one more commit to it, 54618967, which renames a call made when a qube asks to reboot. The proof pages link the source on `main` at [fb2b66d8][main], which has the same files apart from that commit.

| Repository | Revision read |
|---|---|
| qubes-core-admin | `main` e4f81ba1 (installed) and fb2b66d8; `release4.3` d092db8b for comparison |
| qubes-core-agent-linux | `main` 573c5c05 |
| qubes-core-admin-addon-whonix | `main` cc2b3689 |
| qubes-core-admin-addon-kicksecure | `main` a889f199 |

## Deferred template changes: checks that passed

Only the first run performed these checks. The second re-read the clone log.

| Check | Result | Record |
|---|---|---|
| An app qube's template changed while it runs | its root volume, `/qubes-base-template` and the OS stayed on the old template until shutdown; the next start used the new one | [d1_appvm.py.log](logs/first-run/d1_appvm.py.log), lines 12-56 |
| Changed, then changed back while running | `active_template` went back to its default, and a third change pinned it again | same log, lines 35-44 |
| Firewall rules and own tags across the change | the firewall rule was still listed after the change (line 24), and the qube's own tag stayed in every state, through the shutdown and the next start (lines 12-55) | same log |
| `active_template` through the Admin API | setting and resetting it are refused, from dom0 too | same log, lines 30-34 |
| A named disposable's template changed while it runs | its root and private volumes and its default disposable template switched at shutdown, and it booted the new template | [d2_disp.py.log](logs/first-run/d2_disp.py.log), section A |
| A halted disposable template changed while a named disposable on it runs | the running named disposable kept its root volume until its own shutdown | same log, section B |
| A running qube with a pending change, cloned | the clone was created halted on the new template and booted it | [d4_clone.py.log](logs/first-run/d4_clone.py.log), lines 15-36 |

## Two observations

Neither is classified as a bug.

- While a named disposable runs, its feature lookup for the active template follows its disposable template. When the halted disposable template got a new template, the running named disposable, still on Debian, answered `fedora` (line 55 of [d2_disp.py.log](logs/first-run/d2_disp.py.log)).
- Changing a named disposable's template doesn't remove the features and tags it copied from its first disposable template (line 41 of the same log). The copy happens once, when the disposable is created ([dispvm.py, lines 425-445][copy]).

## Not covered

- Qubes OS 4.3, which refuses a template change while the qube runs.
- Real hardware.
- Newer packages than those of the 14 December image.

## Files

- [logs/first-run/00-lab-versions.log](logs/first-run/00-lab-versions.log): the first run's versions, qubes, global properties and storage.
- [logs/verification/lab-probe.txt](logs/verification/lab-probe.txt): the second run's versions, KSM state, installed-file hashes, qubes and the Whonix policy.
- [logs/verification/source-hashes.txt](logs/verification/source-hashes.txt): the same files on upstream `main`, and the commits after e4f81ba1.
- [logs/first-run/](logs/first-run/): the deferred-template checks.

The logs shorten test qube, feature and file names and omit private host names and paths. No other edits were made. The scripts aren't included. The logs show commands, return codes and output. Steps performed directly by the scripts show only a result or nothing. Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube.

[main]: https://github.com/QubesOS/qubes-core-admin/tree/fb2b66d8a11b8d11ded97decce978ce9b18c6f28
[copy]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L425-L445
[audit]: ../../docs/audits/exp-u36-2026-12-14.md

Nothing on this page was checked by hand.

Models used: the lab, versions and deferred-template checks of the first run by Claude Fable 5.2, the lab, versions and hashes of the second run by Gemini 4 Neon and Gemini 4 Carbon, the review of both runs by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, the review of the plan for these pages by GPT 6.3 Astra, and the review of this page by Gemini 4 Neon and GPT 6.3 Astra.

Written with AI assistance.
