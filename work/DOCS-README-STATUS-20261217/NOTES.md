# DOCS-README-STATUS-20261217: lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-17 03:30 UTC

Host aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Model of every turn: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL=claude-opus-5-5); `family.note` says Fable was unavailable at lane start.

Base: tracker `main` at f3a27e56da4a (17 Dec 03:43 UTC); README.md and advisories/UPSTREAM-STATUS.md are byte-identical to the lab checkout at 6e15b725 that the facts were read from.

## Sources of every stated fact (checked 17 Dec 2026, 03:35 to 03:55 UTC)

| Fact | Source |
|---|---|
| qubes-anaconda-addon#30 merged into `main` by marmarek, 2026-12-16T20:39:30Z | GitHub API pulls/30 (`merged_at`, `merged_by`, `base.ref`) |
| qubes-issues#11408 closed as completed by marmarek, 2026-12-16T20:39:30Z, label `devel-host-cur-test` | GitHub API issues/11408 |
| No R4.3 anaconda-addon package with the fix | updates-status: newest `anaconda-addon v4.3.4 (r4.3)` from 2026-09-10; repo tags: newest v4.3.4; fix commit 60965dbc26 is after it on `main` |
| qubes-builderv2#275 by fepitre merged by marmarek, 2026-12-16T14:54:59Z | GitHub API pulls/275 |
| qubes-issues#11391 closed as completed by marmarek, 2026-12-16T14:54:59Z | GitHub API issues/11391 |
| Our qubes-builderv2#273 closed unmerged, 2026-12-16T14:55:55Z | GitHub API pulls/273 |
| qubes-issues#11392 and qvm-create-windows-qube#102 open, no comments or reviews | GitHub snapshot of 02:43 UTC |
| freedomofpress/securedrop-workstation#2071 open (micahflee approved on 16 Dec) | GitHub snapshot of 02:43 UTC |
| Wyng #311 opened by tasket 2026-12-11 14:39 +01:00, closed by tasket 2026-12-13 21:56 +01:00 with "Patches have been pushed to 08beta and 09alpha." | Codeberg API issues/311 and its timeline |
| `08beta` holds 736a4b1654 (11 Dec) and b0e1597237 (13 Dec); `09alpha` holds a25784208b (11 Dec), not b0e1597237 | Codeberg API commits?sha=08beta and ?sha=09alpha |
| Both branches raise "Option --encrypt=off is required to access un-encrypted archives." when the archive is unencrypted | diffs of 736a4b1654 and a25784208b |
| Newest Wyng tag v0.8.1, 2026-05-31 | Codeberg API tags |
| github.com/tasket/wyng-backup/issues/311 answers 404 | HTTP GET |

## Checks

- Status page counts: every heading matches its entries, and the per-state sums match the summary table (11, 3, 19, 13, 36, 16; total 98).
- `git apply --3way --check` of patch.diff on a clean tree at f3a27e56: both files apply cleanly.
- style-check `--kind issue` before and after: README 0 failures and 5 warnings both times, UPSTREAM-STATUS.md 0 failures and 1 warning both times; the only difference is the word count.
- render_md.py `--check` before and after: README 0 errors and the same 12 warnings on the same lines; UPSTREAM-STATUS.md 0 errors, 0 warnings.
- Screenshots of the three edited rows and the edited Wyng entry at 1280 and 390 px, light and dark: `/srv/lanes/DOCS-README-STATUS-20261217/render/shots/` on aws2, all looked at.
