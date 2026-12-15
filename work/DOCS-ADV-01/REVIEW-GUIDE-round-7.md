# DOCS-ADV-01: guide for prose round 7

The combined `docs.patch` rewrites 22 user-facing pages of our own public audit tracker (faycalbaklouti/qubes-os-security-lab). The pages are read by Qubes OS users and maintainers on GitHub. They are not a PR or an issue, so headings, tables and folds are wanted. The rewrite keeps every fact, command, link target and verbatim block of the old pages.

Round 6 judged the full pages in five parts, and round 7 uses the same parts. Each part patch is `git diff` of its own pages against tracker commit `dc221b98`. Concatenated in the order A to E, the part patches are byte for byte the combined `docs.patch`.

| Part | Pages |
|---|---|
| A | 00a-HIGH, 01-HIGH, 02-HIGH and 04-HIGH in `advisories/01-in-qubes-threat-model-qsb/` |
| B | 05-HIGH, 05-MEDIUM and 06-MEDIUM in the same folder |
| C | 07-MEDIUM, 08-MEDIUM and the README of the same folder |
| D | the four pages of `advisories/03-community-vpn-guides-leaks/` |
| E | the eight pages of `advisories/retracted/` |

## What changed since round 6

Round 6 found 25 blocking points in total. Most of them were claims that the rewrite had widened, narrowed or moved. `RESPONSES-round-6.md` answers every point of your part, with the source that each fix rests on. `delta-round6-to-round7.patch` shows every change to the pages of your part since round 6, as a unified diff of the built pages.

## How to read the pages

- new page: `/srv/lanes/DOCS-ADV-01/tracker/<path>`
- old page, as published: `git -C /srv/lanes/DOCS-ADV-01/tracker show HEAD:<path>`

The sources named in `RESPONSES-round-6.md` are files in the tracker checkout, `/srv/lanes/DOCS-ADV-01/tracker`. You don't need to search the rest of it.

## Checks already run on every page

`tools/build.py` compares each page with the old one (verbatim blocks byte-identical, link targets, code spans and numbers). `render_md.py --check` reports 0 errors and 0 warnings on all 22 pages. No table is wider than a 390 px phone screen, and no table row is longer than 400 characters. `style-check --kind issue` still reports failures that can't be fixed without editing a verbatim block or renaming a file: audit IDs inside verbatim blocks (00a-HIGH, 06-MEDIUM) and model names in the file names of linked review files (08-MEDIUM, VPN 01, VPN 02).
