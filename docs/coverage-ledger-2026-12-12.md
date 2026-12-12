# Coverage ledger, 12 December 2026

Every QubesOS repository, every lab repository and every audited sibling project now has a recorded status. Nothing that Qubes OS R4.3 ships is unaudited. All 238 lab repositories were fetched on 12 December 2026; siblings outside the lab were compared through the GitHub API.

| Group | Records | Audited | Partial | Not audited | Not security relevant |
|---|---|---|---|---|---|
| QubesOS repositories in the lab | 123 | 123 | 0 | 0 | 0 |
| QubesOS repositories outside the lab | 94 | 25 | 2 | 28 | 39 |
| Other lab repositories (Whonix, Kicksecure, `QubesOS-contrib`, Mirage) | 81 | 81 | 0 | 0 | 0 |
| Community repositories | 34 | 34 | 0 | 0 | 0 |
| Sibling projects (Heads, TrenchBoot, Dasharo, TrouSerS, `xen.git`, QWT-NG, Whonix installer, Mirage dependents, quBSD, kernel and QEMU, forum guides) | 37 | 37 | 0 | 0 | 0 |
| **Total** | **369** | **300** | **2** | **28** | **39** |

"Audited" means a review document in this repository covers the repository at a named commit. Every component in `qubes-builderv2` `example-configs/qubes-os-r4.3.yml` (109 components) is audited.

## Not audited (28)

None of them is built for R4.3. They are archived repositories, obsolete forks, packaging for R4.2 or older (R4.2 has been unsupported since 21 June 2026), or build and test infrastructure. Examples: `qubes-builder` (v1), `qubes-rpm` (`release4.0` and `release4.1` only), `qubes-libwnck3`, `qubes-openssh`, `qubes-plymouth` and the X driver forks (R4.2 only), `qubes-python-u2flib-host` and `qubes-alsa-lib` (not in R4.2 or R4.3), the old `qubes-vmm-xen-win-pvdrivers-xenbus` and `-xeniface` forks (replaced by the audited `qubes-vmm-xen-windows-pvdrivers`), and test-lab tools such as `tests-hw-setup` and `qubes-g2g-report`.

`qubes-builder-github` is also not built for R4.3: it is a plugin for the v1 builder. R4.2 and later upload packages through `qubes-builderv2`'s `Upload-component`, and its replacement `qubes-builderv2-github` was audited at `4d5630ed`.

## Partial (2), now checked

| Repository | Result |
|---|---|
| `QubesOS/xen` `dev-qubes` (56 Qubes commits on upstream `staging`) | 55 commits are identical (47 by `git patch-id`) or only cosmetically different from the audited R4.3 patch queue. One, `0bc9cd4722` (domid allocation), brings back the `domctl_lock` leak of [advisory 37](../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md) and adds a debug-build `ASSERT` on qube destroy. Only dom0 can trigger either, and the branch does not ship. |
| `QubesOS/qubes-vhost-frontend` (history rewritten) | Re-checked at `xenbus` `890f069`: three availability-only bugs, confirmed with a harness. Unreleased code for the virtio-gpu preview; no Qubes OS 4.3 user is affected. Details in [advisory 62](../advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md#refuted-and-downgraded-claims). |

## New upstream activity since the audit

| What | Result |
|---|---|
| Xen XSA-549, XSA-550, XSA-551 (11 December 2026) | Same bugs as advisory 45 and patches `11327-03` and `11327-05`; credited to others. See the [Xen re-check](../verification/xen-recheck-2026-12-12/README.md). |
| `qubes-core-admin` `main`, 13 new commits | No security bug. The `release4.3` cherry-pick `a1bc31ab` dropped 9 docstring lines; [`qubes-core-admin#1018`](https://github.com/QubesOS/qubes-core-admin/pull/1018) restores them. `e26d1027` logs 10 to 16 lines per failed qube call; minor, not sent. |
| `BawdyAnarchist/quBSD` `qb-cmd` rewrite (`f433e66`) | PR #14 still covers all of issue #13. |
| `linuxboot/heads` (2 commits) | Makefile only. |
