# Security and publication policy

This audit publishes its verified findings, traces, patches and retractions here. None of it is confidential, and none of it is official. Qubes Security Bulletins always take precedence over this repository, so install the [official Qubes updates](README.md#1a-official-qubes-updates-for-issues-listed-here) first.

> **Confidentiality:** This audit ran on commercial and third-party AI model APIs. All vulnerability information, source analysis, reproduction details and patches in this repository have likely already been exposed to OpenRouter and its downstream inference providers, DeepSeek, Google, OpenAI and Anthropic. There is no confidentiality guarantee for any finding of this audit.

## Where to start

| If you want to | Go to |
|---|---|
| See the most important findings | [Ranked overview](README.md) |
| Check your system and apply a workaround | [Tested self-checks and workarounds](advisories/WORKAROUNDS.md) |
| Apply a verified patch | [Verified patch suite](patches/verified/README.md): the 405 patch files of 10 December, and later bundles beside them |
| Read the recorded test output | [Traces](traces/README.md) |
| Reproduce a finding | [Reproducers](reproducers/README.md). One of them crashes an isolated net qube on purpose, so read its safety conditions first. |
| See what was sent upstream | [Submissions](docs/submissions.md) |

## Why everything is published

 An embargo would only leave users and maintainers behind anyone who can read the logs of those providers.

So all verified findings, the workarounds  and minimal defensive patches are published here. The users and maintainers of Qubes OS, Xen, Linux and QEMU can apply mitigations immediately.

## Evidence levels

Check the evidence level before you use a finding or a patch. 

Three pages keep live Qubes OS 4.3.2 tests apart from source-bound compiler and sanitizer proofs: the [workaround index](advisories/WORKAROUNDS.md), the [reproducers](reproducers/README.md) and the [verified patch suite](patches/verified/README.md). The [maintainer-triage matrix](verification/maintainer-triage/README.md) separates effects that were observed live from model and static analysis, and source-bound before-and-after tests from patches that were only applied. A deployed fix is **not** proven by a successful dry run, a sanitizer model or a parameter self-check.

The verified patch suite is backed by `-Werror` builds, by sanitizer, `qtest` and container suites, and by live Qubes OS 4.3.2 and upstream verification in [Traces 26 to 66](traces/README.md). Traces 57 to 66 ran on bare metal. Traces 40, 48 and 53 ran in isolated nested-Xen test machines, and 46 and 47 are harness runs on the build host. Traces 49 and 50 ran compiled Win64 and QEMU `master` binaries outside Qubes.

## Withdrawn patches

Never apply a patch that [`patches/WITHDRAWN.md`](patches/WITHDRAWN.md) marks as withdrawn. All 18 historical third-pass and fourth-pass bundles there are withdrawn in full, and so are the two second-pass patches that it lists as still withdrawn. The same page lists the repaired patches that are back in `patches/`.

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

The [issue and PR tracker for maintainers](verification/maintainer-triage/README.md) holds the inventory of 11 December 2026 ([JSON snapshot of 10 December](verification/maintainer-triage/github-issues-2026-12-10.json)), with a newer count of 14 December at its top. It tracks 37 issues in `QubesOS/qubes-issues`, plus one linked only in its log, and 38 PGP-signed security and bug-fix pull requests to `QubesOS/*`. Many of them have changed state since.  For the other linked issues, such as `#9717` and `#11308`, follow the links in the tracker.

## Contacting the Qubes security team

This audit contacts the Qubes security team only when an issue is demonstrated end to end, or when exact verification steps let the maintainers establish the claimed impact on their own.

## Official Qubes bulletins

Four Qubes Security Bulletins cover issues that this repository also describes.

| Bulletin | What it covers, and the fixed version |
|---|---|
| [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt)<br> 4 December 2026 | XSA-543, the same Xen grant-unmap check as the `11327-01` patch of this repository. The audit never demonstrated `11327-01` and makes no claim about who reported it. Fixed in Xen `4.19.6-7`. |
| [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt)<br> 5 December 2026 | Global clipboard injection. It credits `hippalecryon`, then `faycalbaklouti`. Fixed in `qubes-gui-daemon` `4.3.20`. |
| [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt)<br> 5 December 2026 | The `#11316` window-border bypass. It credits `faycalbaklouti`. Fixed in `qubes-gui-daemon` `4.3.20`. |
| [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt)<br> 11 December 2026 | XSA-544 and XSA-546, the Linux backend bugs of `#11315` and `#11328`. This audit claims no credit for either. Fixed in the dom0 kernels `7.3.7-2`, `6.18.66-2` and `6.12.120-2`. |

[Section 1a of the overview](README.md#1a-official-qubes-updates-for-issues-listed-here) shows how to check for these updates and install them.

## Credentials

This repository never holds credentials, API keys, SSH private keys or private host access material in readable form. One encrypted archive, `ops/secrets/resume-secrets.tar.gpg`, holds such material so that the work can continue on a new workstation. It is encrypted with GnuPG (AES-256), and its passphrase is not in this repository, as [its documentation](ops/secrets/README.md) explains.

Models used: text of this page by Claude Fable 5.2 and Claude Fable 5.1, with edits by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
