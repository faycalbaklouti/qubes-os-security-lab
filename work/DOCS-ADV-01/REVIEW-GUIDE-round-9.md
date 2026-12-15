# DOCS-ADV-01: guide for prose round 9

The combined `docs.patch` rewrites 22 user-facing pages of our own public audit tracker (faycalbaklouti/qubes-os-security-lab). The pages are read by Qubes OS users and maintainers on GitHub. They are not a PR or an issue, so headings, tables and folds are wanted. The rewrite keeps every fact, command, link target and verbatim block of the old pages.

Round 9 uses the same five parts as rounds 6 to 8. Each part patch is `git diff` of its own pages against tracker commit `6ba87e62`. None of the 22 pages changed upstream since the first base `32f9e19e`. Concatenated in the order A to E, the part patches are byte for byte the combined `docs.patch`.

| Part | Pages |
|---|---|
| A | 00a-HIGH, 01-HIGH, 02-HIGH and 04-HIGH in `advisories/01-in-qubes-threat-model-qsb/` |
| B | 05-HIGH, 05-MEDIUM and 06-MEDIUM in the same folder |
| C | 07-MEDIUM, 08-MEDIUM and the README of the same folder |
| D | the four pages of `advisories/03-community-vpn-guides-leaks/` |
| E | the eight pages of `advisories/retracted/` |

## What changed since round 8

Round 8 found about a dozen distinct blocking points, most of them sentences that the rewrite had made broader or narrower than their source. `RESPONSES-round-8-<part>.md` answers every point of your part, blocking and non-blocking, with the source of each fix. `FACTS-round-8.md` (the upstream changes of 15 December 2026) and `FACTS-round-9.md` (the sources of the round-8 fixes) quote the sources verbatim. `delta-round8-to-round9-<part>.patch` shows every change to the pages of your part since round 8.

## How to read the pages

- new page: `/srv/lanes/DOCS-ADV-01/tracker/<path>`
- old page, as published: `git -C /srv/lanes/DOCS-ADV-01/tracker show HEAD:<path>`

## Checks already run on every page

`tools/build.py` compares each page with the old one (verbatim blocks byte-identical, link targets, code spans and numbers). `render_md.py --check` reports 0 errors and 0 warnings on all 22 pages. No table is wider than a 390 px phone screen. `style-check --kind issue` still reports failures that can't be fixed without editing a verbatim block or renaming a file: audit IDs inside verbatim blocks (00a-HIGH, 06-MEDIUM) and model names in the file names of linked review files (08-MEDIUM, VPN 01, VPN 02).
