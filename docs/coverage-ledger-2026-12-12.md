# Coverage ledger, 12 December 2026

The ledger records the status of every QubesOS repository, cloned repository and audited sibling project. The audit covered everything Qubes OS R4.3 ships.

The audit cloned 238 repositories and fetched them all again on 12 December 2026: 123 from QubesOS, 81 from Whonix, Kicksecure, `QubesOS-contrib` and Mirage, and 34 from the community. The audit compared other sibling projects through the GitHub API.

| Group | Records | Status |
|---|---:|---|
| QubesOS repositories, cloned | 123 | All audited |
| QubesOS repositories, not cloned | 94 | 25 audited, 2 partial, 28 not audited, 39 not security relevant |
| Other cloned repositories (Whonix, Kicksecure, `QubesOS-contrib`, Mirage) | 81 | All audited |
| Community repositories | 34 | All audited |
| Sibling projects | 37 | All audited |
| **Total** | **369** | **300 audited, 2 partial, 28 not audited, 39 not security relevant** |

The sibling projects are Heads, TrenchBoot, Dasharo, TrouSerS, `xen.git`, QWT-NG, the Whonix installer, Mirage dependents, quBSD, the kernel and QEMU, and the forum guides.

"Audited" means a review document in this repository covers the repository at a named commit. The audit covered all 109 components in `qubes-builderv2` `example-configs/qubes-os-r4.3.yml`.

## Not audited (28)

R4.3 builds none of these archived repositories, obsolete forks, packages for R4.2 or older, or build and test tools. R4.2 has been unsupported since 21 June 2026. Examples:

- `qubes-builder` (v1)
- `qubes-rpm` (`release4.0` and `release4.1` only)
- `qubes-libwnck3`, `qubes-openssh`, `qubes-plymouth` and the X driver forks (R4.2 only)
- `qubes-python-u2flib-host` and `qubes-alsa-lib` (not in R4.2 or R4.3)
- the old `qubes-vmm-xen-win-pvdrivers-xenbus` and `-xeniface` forks, replaced by the audited `qubes-vmm-xen-windows-pvdrivers`
- test-lab tools such as `tests-hw-setup` and `qubes-g2g-report`

R4.3 excludes `qubes-builder-github` because it's a v1 builder plugin. Since R4.2, `qubes-builderv2` uploads packages in `Upload-component`. The plugin's replacement, `qubes-builderv2-github`, was audited at `4d5630ed`.

## Partial (2), now checked

### `QubesOS/xen`, branch `dev-qubes`

Of 56 Qubes commits on upstream `staging`, 55 match the audited R4.3 patch queue (47 by `git patch-id`) or differ only cosmetically.

One commit, `0bc9cd4722` (domid allocation), brings back the `domctl_lock` leak of [advisory 37](../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md). It also adds a debug-build `ASSERT` on qube destroy. Only dom0 can trigger either, and the branch does not ship.

### `QubesOS/qubes-vhost-frontend`

After the history rewrite, the audit rechecked `xenbus` at `890f069`. A harness confirmed three availability-only bugs. The code is unreleased and serves the virtio-gpu preview, so no Qubes OS 4.3 user is affected. See [advisory 62](../advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md#refuted-and-downgraded-claims).

## Upstream activity since the audit

| What | Result |
|---|---|
| Xen XSA-549, XSA-550 and XSA-551 (11 December 2026) | The same bugs as advisory 45 and patches `11327-03` and `11327-05`, credited to others. See the [Xen re-check](../verification/xen-recheck-2026-12-12/README.md). |
| `qubes-core-admin` `main`, 13 new commits | No security bug. The `release4.3` cherry-pick `a1bc31ab` dropped 9 docstring lines, and the open PR [`qubes-core-admin#1018`](https://github.com/QubesOS/qubes-core-admin/pull/1018) restores them. `e26d1027` logs 10 to 16 lines per failed qube call. Minor; not sent. |
| `BawdyAnarchist/quBSD` `qb-cmd` rewrite (`f433e66`) | Our PR [quBSD#14](https://github.com/BawdyAnarchist/quBSD/pull/14) still fully covers our issue [quBSD#13](https://github.com/BawdyAnarchist/quBSD/issues/13). |
| `linuxboot/heads` (2 commits) | Makefile only. |

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
