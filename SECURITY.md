# Security and publication policy

This audit publishes its verified findings, traces, patches and retractions here. None of it is confidential, and none of it is official. Qubes Security Bulletins always take precedence over this repository, so install the [official Qubes updates](README.md#1a-official-qubes-updates-for-issues-listed-here) first.

> **Confidentiality:** This audit ran on commercial and third-party AI model APIs. All vulnerability information, source analysis, reproduction details and patches in this repository have likely already been exposed to the providers of those models and to the inference services behind them.

## Where to start

| If you want to | Go to |
|---|---|
| See the most important findings | [Ranked overview](README.md) |
| Check your system and apply a workaround | [Tested self-checks and workarounds](advisories/WORKAROUNDS.md) |
| Apply a verified patch | [Verified patch suite](patches/verified/README.md): the 405 patch files of 10 December, and later bundles beside them. The end-to-end proofs and defensive patch bundles are in [`proofs/`](proofs). |
| Read the recorded test output | [Traces](traces/README.md) |
| Reproduce a finding | [Reproducers](reproducers/README.md). One of them crashes an isolated net qube on purpose, so read its safety conditions first. |
| See what was sent upstream | [Submissions](docs/submissions.md) |

## Why everything is published

An embargo would only leave users and maintainers behind anyone who can read the logs of the AI providers this audit used.

## Evidence levels

The [maintainer-triage matrix](verification/maintainer-triage/README.md) separates effects that were observed live from model and static analysis, and source-bound before-and-after tests from patches that were only applied. A deployed fix is **not** proven by a successful dry run, a sanitizer model or a parameter self-check.

The verified patch suite is backed by `-Werror` builds, by sanitizer, `qtest` and container suites, and by live Qubes OS 4.3.2 and upstream verification in [Traces 26 to 66](traces/README.md). Traces 57 to 66 ran on bare metal. Traces 40, 48 and 53 ran in isolated nested-Xen test machines, and 46 and 47 are harness runs on the build host. Traces 49 and 50 ran compiled Win64 and QEMU `master` binaries outside Qubes.

## Withdrawn patches

Never apply a patch that [`patches/WITHDRAWN.md`](patches/WITHDRAWN.md) marks as withdrawn. All 18 historical third-pass and fourth-pass bundles there are withdrawn in full, and so are the two second-pass patches that it lists as still withdrawn.

The verified patch suite replaces the historical [third-pass](patches/third-pass/README.md) and [fourth-pass](patches/fourth-pass/README.md) drafts.

## Refuted and downgraded claims

A claim that does not survive hostile verification stays on record as refuted, downgraded or limited in scope. Retracted advisories are kept in [`advisories/retracted/`](advisories/retracted/README.md). These ledgers hold the records, and they also list every review and audit run that a provider output filter stopped.

| Ledger | Pass or period |
|---|---|
| [Second-pass hostile review](verification/adversarial-review/07-second-pass-hostile-review.md) | Second pass |
| [Third-pass deep-hunt ledger](verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) | Third pass |
| [Fourth-pass memory-corruption ledger](verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) | Fourth pass |
| [Patch and saturation ledgers](verification/verified-patches/saturation/README.md) | Cross-family reviews, 3 and 4 December 2026 |
| [Post-saturation ledger](verification/verified-patches/post-saturation/README.md) | 5 to 9 December 2026 |
| [Expansion ledger](verification/verified-patches/expansion/README.md) | The 204 repositories and 34 community repositories, 9 and 10 December 2026 |

## Reports sent upstream

The [submissions page](docs/submissions.md) lists every issue and pull request this audit opened, with its current state.

The [issue and PR tracker for maintainers](verification/maintainer-triage/README.md) holds the inventory of 11 December 2026 ([JSON snapshot of 10 December](verification/maintainer-triage/github-issues-2026-12-10.json)), with a newer count of 14 December at its top.

## Contacting the Qubes security team

This audit contacts the Qubes security team only when an issue is demonstrated end to end, or when exact verification steps let the maintainers establish the claimed impact on their own.

## Official Qubes bulletins

Eight Qubes Security Bulletins cover issues that this repository also describes.

| Bulletin | What it covers, and the fixed version |
|---|---|
| [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt)<br> 4 December 2026 | XSA-543, the same Xen grant-unmap check as the `11327-01` patch of this repository. The audit never demonstrated `11327-01` and makes no claim about who reported it. Fixed in Xen `4.19.6-7`. |
| [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt)<br> 5 December 2026 | Global clipboard injection. It credits `hippalecryon`, then `faycalbaklouti`. Fixed in `qubes-gui-daemon` `4.3.20`. |
| [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt)<br> 5 December 2026 | The `#11316` window-border bypass. It credits `faycalbaklouti`. Fixed in `qubes-gui-daemon` `4.3.20`. |
| [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt)<br> 11 December 2026 | XSA-544 and XSA-546, the Linux backend bugs of `#11315` and `#11328`. This audit claims no credit for either. Fixed in the dom0 kernels `7.3.7-2`, `6.18.66-2` and `6.12.120-2`. |
| [QSB-130](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt)<br> 15 December 2026 | XSA-537 and XSA-538, found by the Xen Project and described in [80-HIGH-UPSTREAM](advisories/02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md) and [81-HIGH-UPSTREAM](advisories/02-outside-threat-model-worth-fixing/81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md). Fixed in Xen `4.19.6-8`. |
| [QSB-131](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-131-2026.txt)<br> 15 December 2026 | XSA-552, the race on the vCPU time area that the `11327-02` patch of this repository fixes. XSA-552 credits an automated scan run by AMD. The audit's claim about the race stays [retracted](advisories/retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md). Fixed in Xen `4.19.6-9`. |
| [QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt)<br> 17 December 2026 | The title-bar and frame cover of `#11351`, which this audit reported. The bulletin names no reporter. Fixed in `qubes-gui-daemon` `4.3.21`. |
| [QSB-133](https://github.com/QubesOS/qubes-secpack/blob/30d049f/QSBs/qsb-133-2026.txt)<br> 29 December 2026 | XSA-553, a PV guest kernel making Xen call a NULL put-FPU hook, which crashes the host. The [x87 page-table proof](proofs/xenproject__xen__ptwr-x87-null-put-fpu/README.md) of 21 December reproduced the crash before the XSA. XSA-553 credits an automated scan by AMD, so this audit claims no credit. Fixed in Xen `4.19.6-10`. |

## Credentials

This repository never holds credentials, API keys, SSH private keys or private host access material in readable form. One encrypted archive, `ops/secrets/resume-secrets.tar.gpg`, holds such material so that the work can continue on a new workstation. It is encrypted with GnuPG (AES-256), and its passphrase is not in this repository, as [its documentation](ops/secrets/README.md) explains.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Earlier text of this page | Claude Fable models, edits by Claude Opus 5.5, cuts by Gemini 4 Neon |
| Review of that text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 |
| This revision | Claude Sonnet 5.5, checked with scripts for links, tables and style, and reviewed by Gemini 4 Carbon |

</details>

Written with AI assistance: Claude Sonnet 5.5 rewrote this page and Gemini 4 Carbon reviewed it for a second model family.
