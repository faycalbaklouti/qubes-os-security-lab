# Lane A: coverage and freshness ledger (12 December 2026)

Every QubesOS org repository, every lab repository and every audited sibling project now has a status. Nothing shipped in Qubes OS R4.3 is unaudited. The real gaps come from new upstream activity. Three Xen advisories (XSA-549, XSA-550 and XSA-551) were published on 11 December 2026 at 20:40 UTC. They aren't in the tracker yet, and neither `qubes-vmm-xen` `release4.3` nor `main` carries them. XSA-549 is the same bug as our advisory 45. There are also 13 new `qubes-core-admin` commits, a rewrite of the experimental `qubes-vhost-frontend`, and small changes in `qubes-linux-utils` and `qubes-desktop-linux-manager`.

All 238 lab repositories were fetched (`git fetch --quiet origin`: 238 OK, 0 failed; remote refs only). Sibling repositories outside the lab were compared through the GitHub compare API (read-only).

## Counts

| Group | Records | AUDITED | PARTIAL | NOT_AUDITED | NOT_SECURITY_RELEVANT |
|---|---|---|---|---|---|
| QubesOS org repos in `/srv/qubes-lab/repos` | 123 | 123 | 0 | 0 | 0 |
| QubesOS org repos not in the lab dir | 94 | 25 | 2 | 28 | 39 |
| Non-QubesOS repos in `/srv/qubes-lab/repos` (Whonix, Kicksecure, contrib, Mirage) | 81 | 81 | 0 | 0 | 0 |
| `/srv/qubes-lab/community-repos` | 34 | 34 | 0 | 0 | 0 |
| Sibling projects (Heads, TrenchBoot, Dasharo, TrouSerS, xen.git, QWT-NG, Gizooyx, Whonix installer, Mirage dependents, quBSD, kernel/QEMU rows, forum guides) | 37 | 37 | 0 | 0 | 0 |
| **Total** | **369** | **300** | **2** | **28** | **39** |

All 217 QubesOS org repos are covered (123 + 94). AUDITED means a review document exists. For lab repos the audited commit is the newest commit that a review document or pin cites and that is an ancestor of the upstream branch. Only one audited commit (`qubes-initial-setup` `release4.3`) isn't cited by a review document, and that branch differs from `main` only by a README change. Every component in `qubes-builderv2` `example-configs/qubes-os-r4.3.yml` (109 components) is AUDITED.

None of the 28 NOT_AUDITED repos is built for R4.3. They are archived, obsolete forks, R4.2-or-older packaging (R4.2 has been unsupported since 2026-06-21), or build and test infrastructure. Details are in `coverage-ledger.json`.

## Prioritized gap list

### (b) New upstream commits since the audit, cross-boundary first

| # | Repo / item | Range to review | Surface | Why it matters |
|---|---|---|---|---|
| 1 | xen.git `staging`: XSA-549 `0822fd6794` | `f0afc445e945..fd1959f8f6f5` (20 commits; security-relevant ones listed in rows 1 to 3) | HVM guest to Xen (`xen/arch/x86/hvm/intercept.c`) | XSA-549 (published 2026-12-11) is our advisory 45 (vIOAPIC MMIO straddle) and RFC kit-04-xen-02. The fix isn't in `qubes-vmm-xen` `release4.3` `9a0e6ec` or `main` `9b0525d`. Update advisory 45, check for a Qubes QSB, and check whether `xsa549.patch` applies to 4.19.6-7. |
| 2 | xen.git: XSA-550 `5bbc5247c3` | same | 32-bit HVM/PVH guest to Xen (`xen/common/compat/memory.c`), host `BUG()` | Not in tracker; check R4.3 4.19 applicability and the Qubes patch queue. |
| 3 | xen.git: XSA-551 `2bd1a40c2a`, plus non-XSA `1c07278d90` (special pages in `guest_remove_page()`) and `45e1a4bf06` (soft reset on dying domain) | same | XSA-551 is PV-only. `1c07278d90` covers shared-info and grant frames for HVM and PV. | Triage XSA-551 as likely not reachable in R4.3 (no PV domUs by default). `1c07278d90` and `45e1a4bf06` look like hardening follow-ups to XSA-548. Also, `qubes-vmm-xen` `release4.3` has `0510-xsa543.patch` but no `xsa548`, so confirm whether Qubes needs XSA-548. |
| 4 | `qubes-linux-kernel`: XSA-545 and XSA-547 (published 2026-12-09) | `origin/main` `e5a69ec` (7.3.7-2) | pciback config reads, netback DoS | `main`, `stable-6.12` and `stable-6.18` carry only `xsa544-*` and `xsa546` patch files. Confirm that 545 and 547 are fixed by the base versions or aren't needed. QSB-129 covers only 544 and 546. Cross-check advisories 00d and 01 against QSB-129. |
| 5 | `qubes-core-admin` `main` | `e27c86b604ad..d6f47cb426bf` (20, 13 non-merge) | dom0 qubesd: `qubes/device_protocol.py` and `qubes/ext/block.py` (`bd79526338`, `60e9f9a933`: `device_id` must be a qrexec-safe argument), `qubes/api/misc.py` (`ddaa788800`: `qubes.NotifyTools` rejects non-ASCII), `qubes/vm/qubesvm.py` (`9078bc63fd`, `f94d372e5c`: QubesDB gone or not ready; `c41164514b`: lifecycle waiter), `templates/libvirt/devices/pci.xml` (`2ae2cf7`: permissive/no-strict-reset False, which may be our advisory 42 landing upstream) | Untrusted device backends and qubes reach these paths. |
| 6 | `qubes-core-admin` `release4.3` | `16d5a7333423..a1bc31ab8920` (1, "Adjust for pylint 4.2") | touches `api/admin.py`, `app.py`, `backup.py`, `storage/lvm.py`, `vm/qubesvm.py` | Confirm it changes no behavior. |
| 7 | `qubes-linux-utils` | `caf6beb0f4a5..3272160ced6a` (1, `meminfo-writer.c`) | qube to dom0 qmemman (meminfo via xenstore) | Small, but on a boundary. |
| 8 | `qubes-desktop-linux-manager` | `d5aefb9de99c..c3585049d551` (5) | dom0 GUI writes policy for `ctap.GetInfo` and `ctap.ClientPin` (`a8d226d9b8`), ansible handler (`4af2dd187f`), devices widget reload (`fd020bca3d`) | Policy correctness for U2F RPCs; device-name rendering (compare with PR #366). |
| 9 | `QubesOS/qubes-vhost-frontend` `xenbus` | audited `3c14c57b1621` is no longer an ancestor (force-push). Review `890f0694ddef` against it (35 ahead, 6 behind). | guest MMIO, xenbus and xenstore to backend (`src/mmio.rs`, `xs.rs`, `xdm.rs`, `frontend.rs`; includes `a589dfb620` "Validate offsets and lengths coming from the guest") | Experimental and not shipped, but "Make the fork official" (12 Dec) suggests it is heading for release. |
| 10 | `QubesOS/vhost` `xen-frontend` | `4c3ab320fafc..479090d4e285` (6) | vhost-user-frontend robustness and seccomp removal | Pairs with item 9. `vhost` `main` also has 6 commits not on `xen-frontend`. |
| 11 | `QubesOS/rust-vmm-xen` `virtio-pvh` | `a521dc7f11d6..96695ad21678` (diverged, 2 new) | `xen-ioctls` evtchn eventfd wrapper, `xen-store` | Unshipped. |
| 12 | `QubesOS/xen` `dev-qubes` (PARTIAL) | 56 Qubes commits on top of staging (tip 2026-11-22) | hypervisor/toolstack for the next release | The R4.3 4.19 patch queue was audited; these dev commits have no recorded review. `qubes-vmm-xen` `main` (4.22.0) is 8 commits past `release4.3`. |
| 13 | `BawdyAnarchist/quBSD` | `7e92efc69bdb..f433e66c89b8` (20) | `qb-cmd`, `exec.prepare`, `lifecycle.sh`: jail to host | Our PR #14 was rebased on `f433e66`. Confirm the fix still covers the rewritten `qb-cmd`. |
| 14 | `linuxboot/heads` | `b03f445903af..ca3541e7732a` (2, Makefile only) | none | No review needed. |
| 15 | `qubes-secpack` | `61a418d387ff..808dbca88743` (QSB-129) | no code | Record QSB-129 in the tracker and cross-reference advisories 00d and 01. |

### (a) NOT_AUDITED or PARTIAL with security-relevant code

| # | Repo | Surface | Size | Priority |
|---|---|---|---|---|
| 16 | `qubes-builder-github` | GitHub webhook service: comments trigger builds and uploads (`webhooks/services/process_comment.py`, `trigger_build.py`). Supply chain if still deployed. | 5 files, 14 KiB | Medium-low; first check whether builderv2 replaced it |
| 17 | `qubes-builder` (v1) | git tag and key verification, build scripts; supply chain for EOL releases | about 160 KiB | Low |
| 18 | `qubes-rpm` | 30 rpm header-parsing hardening backports for dom0 rpm, which parses packages fetched by the UpdateVM. Branches `release4.0` and `release4.1` only (EOL). | 30 patches | Low |
| 19 | `qubes-libwnck3` | dom0 window-icon handling for icons that come from qubes (8 patches). R4.2 only. | 8 patches | Low |
| 20 | `qubes-openssh` | 65 OpenSSH patches; R4.2 only; not an inter-qube interface | 65 patches | Low |
| 21 | `qubes-xorg-x11-drv-amdgpu`, `-intel` | dom0 X driver patches; R4.2 only | 10 patches | Low |
| 22 | `qubes-plymouth` | dom0 boot prompt patches; local only; R4.2 only | 9 patches | Low |
| 23 | `qubes-python-u2flib-host` | U2F device list patches; not in R4.2 or R4.3 | 11 patches | Low |
| 24 | `qubes-alsa-lib` | 3 config patches; not in R4.2 or R4.3 | 3 patches | Low |
| 25 | `tests-hw-setup` | test-lab Salt and testbed API | small | Low (infra) |
| 26 | `qubes-g2g-report` | CI report generator | 20 KiB | Low (infra) |
| 27 | `qubes-builder-windows`, `qubes-windows-tools-cross` | legacy Windows build scaffolding | small | Low |
| 28 | `qubes-linux-repo-archlinux` (plus archived `qubes-linux-yum`, `qubes-linux-deb`) | server-side repo publishing scripts | small | Low |
| 29 | `qubes-vmm-xen-win-pvdrivers-xenbus` / `-xeniface` | obsolete forks (2015, 2022) replaced by the audited `qubes-vmm-xen-windows-pvdrivers` | 1.9 MiB C | None unless still shipped |
| 30 | Archived: `qubes-dbus`, `qubes-desktop-linux-kde-*`, `xfce4-garcon`, `qubes-gcc`, `qubes-python-pillow`, `qubes-pungi`, `qubes-builder-centos`, `old-qubes-python-u2flib-host` | not shipped | n/a | None |

## Method and limits

The audited commit for each lab repo comes from, in order of preference: a review document that cites a newer ancestor commit (for example `sub-a8` and `sub-a7` on 2026-12-11), the 2026-12-10 census, or the 2026-12-09 pins. Most audited commits match the 12-09 pin and are cited by later review documents. Earlier pins (12-02 to 12-04) show larger deltas, recorded per repo as `commits_since_first_pin`. Those deltas are cited by later reviews (pc-control proofs, `sub-a3`, `sub-a8`), so they are not listed as gaps.

Packaging repos outside the lab were classified from their GitHub file trees (patch and code file names and counts) and from builderv2 R4.2 and R4.3 configs. No code was audited in this lane. Siblings on non-GitHub forges (TrouSerS, tpm-tools, Alpine qports) weren't checked for freshness. The core-wg and shared-memory-ring rows were also not rechecked.

## Files

- `coverage-ledger.json`: 369 records (status, evidence, audited commit, upstream heads, new-commit counts, notes)
- `freshness.json`: 11 ranges with subjects and touched files
- Inputs and helpers: `freshness-raw.json`, `review-refs.json`, `doc-hits.json`, `missing-trees.json`, `siblings-freshness.json`, `fetch.log`, plus the scripts `*.py`
