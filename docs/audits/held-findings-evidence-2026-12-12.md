# Audit notes: evidence for six findings held on 12 December 2026

None of the six findings held without proof on the [coverage page][coverage] showed a security impact. Five are small bugs. The sixth, U8-03, is documented design, apart from a reported hang of the kind that an open issue already tracks. All six stay in this tracker.

The findings come from four audits: U6 on network qubes, U7 on policy and cross-component chains, U8 on Mirage, backups and split tools, and U12 on templates and contrib packages. The verifier's corrections take precedence over the first reports. For U8-03, the later submission review takes precedence over the verifier.

## Findings

| Finding | Verdict | Tag | Record |
|---|---|---|---|
| U6-01: `harden-network-interfaces` doesn't set its two IPv6 header limits | confirmed with Qubes OS in KVM, then on bare metal by a later audit; no separate verifier | `bug:low` | [proof][p-u6] |
| U7-02: a waiting preloaded disposable keeps the old features and `default_dispvm` of its template | confirmed on bare metal; the tested patch was rejected | `bug:low` | [proof][p-u7] |
| U8-03: `--verify-only` on a crafted local backup was reported to write through a symlink and to hang on a FIFO header | reported from a harness; the live log was withdrawn; the symlink part is documented design | none; the verifier proposed `sec:mid` | [below](#u8-03-verifying-a-crafted-backup) |
| U8-05: Split Browser bookmarks planted by a disposable open privileged pages in later disposables | confirmed in two live runs on 14 December, with no security impact | `bug:low` | [audit notes][u53], [proof][p-u85] |
| U8-06: `qubes-dist-upgrade` runs a script from the folder of the user as root, and stage 5 can crash | reported from a harness; downgraded, as default qubes have passwordless root | `bug:low` | [below](#u8-06-the-in-place-upgrade-tool) |
| U12-04: `initialize_home` follows symlinks when it fixes ownership, and Nautilus Recent passes encoded paths | seen on bare metal in a temporary directory, not through a template switch; the verifier judged it on the source | `bug:low` | [proof][p-u12] |

The verifier proposed each tag, or the finder where no verifier ran. No separate priority review ran. Nothing went upstream: the Qubes maintainers [asked][devel] to prioritize user reports over bugs found by analysis, and the symlink part of U8-03 is documented design.

## Why no security impact is claimed

- U6-01. The service is off by default. The only observed effect was a net qube accepting packets addressed to itself with two kinds of IPv6 extension header.
- U7-02. No qube can cause it. It follows a settings change in dom0, and it affects only the one or two disposables already waiting.
- U8-03. The backup passphrase doesn't protect against a backup made by someone who knows it, and the manual page says to restore such a backup with `--paranoid-mode`. The reported FIFO case only makes the command hang.
- U8-05. In both live runs, the planted bookmarks opened browser settings pages and files of the fresh disposable, and the planted scripts did nothing ([audit notes][u53]).
- U8-06. Default qubes give the user passwordless root, so a script that the user can replace and root then runs crosses no boundary there. Only qubes with a separate root password are affected.
- U12-04. All Qubes-built templates use UID 1000, and default qubes have passwordless root. The Nautilus part is a functional bug.

## U8-03: verifying a crafted backup

For a backup file stored in dom0, the U8 audit reported two problems when `qvm-backup-restore --verify-only` reads a crafted archive:

1. A symlink in the archive lets the check write a file outside its temporary folder. This needs an archive encrypted with the restore passphrase.
2. A FIFO in place of the backup header makes the command hang before any passphrase check.

On 12 December, the finder tested both cases in a harness with GNU tar, scrypt and the restore code versions listed below. It reported that the stock code overwrote a test file outside the folder and hung for more than 2.5 seconds on the FIFO, and that both cases passed with its patch. The harness left no output file.

The verifier repeated the test on Qubes OS 4.3.2 in KVM, reported both effects, proposed `sec:mid` and wrote another patch. The submission reviewer found discrepancies between the log and the raw output. An unrelated test build of qubes-core-admin-client replaced the stock package, the log omitted a failed run and misreported one restore result. The log is unpublished and unused here. Nobody reran the test.

The submission reviewer held the finding as documented design. The [manual page][manpage] says that the passphrase doesn't protect against a backup created maliciously, for example by someone who knows the passphrase. To restore such a backup, it says to use `--paranoid-mode`. The symlink write needs exactly such a backup. The FIFO hang needs no passphrase, but it only affects a backup file stored in dom0 and only stops the command. It's the same kind of problem as the open [qubes-issues#11401][11401].

No later commit touched the backup code. The manual page also says that the header is processed before its integrity is verified, "and that step is designed to be safe". The reported FIFO hang happens in that step.

The audit's [working data][work] holds the notes of the finder, the verifier and the submission reviewer, with the harness and both patches.

## U8-06: the in-place upgrade tool

U8 reported two bugs in `qubes-dist-upgrade` 4.2.5, which upgrades Qubes OS R4.2 to R4.3:

1. Stage 4 [runs the upgrade script][du509] of a template or standalone qube as root, from the folder `~/QubesIncoming/dom0` of the user in that qube. That user can replace the script before it runs.
2. Stage 5 [reads the first interface][ms10] of each assigned device without checking that there is one. A PCI device without interfaces, such as an offline device, causes an `IndexError` that stops stage 5.

The finder ran both real scripts in a simulated dom0 and qube. The harness left no output file. The verifier confirmed the code and downgraded the first bug to `bug:low` because default qubes have passwordless root. It also corrected the finder's patch, which fed the script to bash on standard input, where a package manager started by the script could read it. Neither ran a real upgrade. Both patches are in the audit's [working data][work].

## Corrections to the first reports

- U7-02: the verifier confirmed the bug and rejected the patch, as its [record][p-u7] describes.
- U8-03: the verifier's live log was withdrawn and its `sec:mid` proposal rejected.
- U8-05: the finder rated it medium, and the verifier proposed `sec:mid` from a harness. The live runs of 14 December showed no security impact.
- U8-06: the finder rated it a user-to-root issue, and the verifier downgraded it.
- U12-04: the finder reported a live run. It used a temporary directory in a live qube, not a template switch.
- The U8 verifier mostly used the finder's model family. The submission reviewer provided an independent check using another family.

## What was audited

| Finding | Component and version tested | `main` on 16 December | Where it ran |
|---|---|---|---|
| U6-01 | qubes-core-agent-linux 4.3.48, `573c5c05` | `573c5c05`, the same | KVM and container; bare metal on Debian 13 |
| U7-02 | qubes-core-admin 4.3.53; `release4.3` `271eeb6a` and `main` `d6f47cb4` for the unit tests | `fb2b66d8`, the same code | bare metal; KVM for the patch review |
| U8-03 | qubes-core-admin-client 4.3.36 and `main` `9bd168a0` | `e0746d6f`, restore code unchanged | harness |
| U8-05 | qubes-app-split-browser 0.17.5, `3bf9c085` | `3bf9c085`, the same | harness; later KVM and bare metal |
| U8-06 | qubes-dist-upgrade 4.2.5, `2e507773` | `2e507773`, the same | harness |
| U12-04 | qubes-core-agent-linux 4.3.48, `573c5c05` | `573c5c05`, the same | bare metal, in a temporary directory; source |

Both environments ran Qubes OS 4.3.2. KSM was off in bare-metal dom0 and on at the KVM host. A harness runs the real upstream code outside Qubes. No result here depends on timing or memory accounting.

## Checked, nothing found

[Table 2][table2] of the coverage page lists the other checks that held up. Two relate to these findings:

- With the template unchanged, the waiting disposable was used, and only the features that track preloading differed between it and its template ([log][u7-log]).
- The U7-02 verifier found that runtime features such as `os-version` and `supported-service.*` don't make normal Fedora and Whonix disposables look outdated. The raw log is unavailable, but the [working data][work] quotes the verifier's results.

[coverage]: ../uncovered-territories-coverage-2026-12-12.md#table-3-held-tracker-only-retracted-or-withdrawn
[table2]: ../uncovered-territories-coverage-2026-12-12.md#table-2-surfaces-that-held-up
[p-u6]: ../../proofs/QubesOS__qubes-core-agent-linux__harden-network-interfaces-ipv6-limits/README.md
[p-u7]: ../../proofs/QubesOS__qubes-core-admin__preload-keeps-old-features/README.md
[p-u12]: ../../proofs/QubesOS__qubes-core-agent-linux__initialize-home-chown-and-nautilus-recent/README.md
[p-u85]: ../../proofs/rustybird__qubes-app-split-browser__planted-bookmarks/README.md
[u53]: exp-u53-2026-12-14.md
[u7-log]: ../../proofs/QubesOS__qubes-core-admin__preload-keeps-old-features/logs/swap-run.log
[work]: ../../work/README.md
[devel]: http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html
[manpage]: https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/doc/manpages/qvm-backup-restore.rst?plain=1#L32-L38
[11401]: https://github.com/QubesOS/qubes-issues/issues/11401
[du509]: https://github.com/QubesOS/qubes-dist-upgrade/blob/2e5077735aaba6dd9bdceba331f6406ff14805f5/scripts/qubes-dist-upgrade-r4.3.sh#L509
[ms10]: https://github.com/QubesOS/qubes-dist-upgrade/blob/2e5077735aaba6dd9bdceba331f6406ff14805f5/scripts/qubes-dist-upgrade-r4.3-minimal-sys.py#L10-L14

Models used: Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro ran the U6 audit sessions. Claude Fable 5.2 found U7-02, and Gemini 4 Carbon found the U8 and U12 findings. Gemini 4 Carbon verified U7-02, Gemini 4 Neon and Claude Opus 5.5 verified U8, and Claude Opus 5.5 verified U12-04. Claude Opus 5.5 did the submission review for U8. The later audits that their records name made the reruns. Text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
