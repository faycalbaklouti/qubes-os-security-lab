# Plan: tracker pages for the Debian, minimal and GNOME template audit (14 December 2026)

## Problem

The audit compared the Debian 13, minimal and GNOME templates with `fedora-44-xfce` and tried Flatpak and GNOME Software in templates. Its results exist only in two lab folders: a first pass (Claude Opus 5.5) and a second, independent pass (Gemini 4 Neon). The tracker has nothing on it yet. Both passes found no security issue. They agree on three low-priority bugs, and the second pass refuted one part of a fourth.

## What I checked before planning

I read every raw log and compared it with both summaries. The source lines and commits were checked in the upstream clones. The states of the upstream items were read on 14 December. Where a summary says more than its log shows, the page follows the log. Examples that change what gets written:

- The first pass's copy log for finding 1 lacks the two runs with the rebuilt library. They are in its full run log, which is what gets published.
- The second pass's direct sender check returned 127 (command not found). Its dom0 policy log shows the service each sender chose, so that is the evidence used.
- The first pass names `573c5c05` as `release4.3` of qubes-core-agent-linux and `340edd2` as `main` of qubes-desktop-linux-common. They are `main` and one of our own PR commits. The pages use `e1cf5585`, `573c5c05` and `992d022`.
- The first pass's "305 shared paths, 98 differ only in the first line" (Debian against Fedora agent packages) has no saved log. I reran the comparison on the published packages and publish that script and log (366 shared paths, 86 differ in the first line only, none beyond it).
- The dom0 side of the Flatpak menu checks is in the follow-up logs of the Debian clone only. The main Flatpak logs looked at a wrong dom0 path. The page says so.
- Three things the first pass states have no log (an icon that stayed generic twice, the mounts after PR #709, the content of the benign Flatpak entry in dom0). They are left out or named as not shown.

## Decisions

1. **No advisory page.** No finding has an attacker, a boundary and a demonstrated break, so nothing goes under `advisories/`. The audit page says this in its first paragraph and gives the reason for each finding.
2. **Verdicts.** Findings 1, 3 and 4: confirmed, `bug:low`, tracker only. Finding 2: packaging and availability confirmed, `bug:low`; the claim that the plugin's quit-on-close hook never attaches on Debian 13 is refuted, with the reason (the first pass's helper closed GTK's unmapped 1x1 window before the real window existed).
3. **One audit page**, `docs/audits/exp-u40-2026-12-14.md`. The file name is given; the heading and text don't use the lab ID. Order: result, what was audited and how (versions, commits, test tiers, KSM per host), the findings table (verdict, tag, where it went, proof link), the earlier results rerun on Debian 13, the checks that found nothing with their evidence level (run live, read from code, checked again by the second pass), what was not covered.
4. **Seven proof folders**, each with one README and one copy of its raw files:
   - `QubesOS__qubes-linux-utils__debian13-file-name-allowlist` (finding 1)
   - `QubesOS__qubes-gnome-software-plugin__debian-package-and-quit-on-close` (finding 2, with the refuted part and both runs)
   - `QubesOS__qubes-core-agent-linux__drop-unsolicited-na-debian-only` (finding 3)
   - `QubesOS__qubes-desktop-linux-common__appmenus-invalid-utf8` (finding 4)
   - `QubesOS__qubes-core-agent-linux__debian13-reruns` (earlier results and our open PRs on Debian 13)
   - `QubesOS__templates__debian-minimal-gnome-comparison` (inventories, tables, confinement, minimal templates, package comparison)
   - `QubesOS__templates__flatpak-and-gnome-software` (updates proxy, OSTree signatures, menu entries, icons)
5. **Each README**: the result first, then setup with versions and KSM state per run, how to reproduce, the before/after table or the observation, what was not tested, how names in the logs were changed, the file list.
6. **Raw files**: logs and scripts copied once. Long run logs are cut at their own section headers, so each part keeps its header with time and boot ID. Replaced: lab host names, the lab prefix of test qube names, lab paths. Scanned afterwards for IPv4 addresses, `ip-N-N-N-N` names, instance IDs and the host aliases; SUMMARY.md records the patterns and "0 hits". The READMEs describe roles and never print the original names.
7. **The tested patch for finding 1** (two lines in `debian/rules`) is published as `patch-tested/`, named as written in the first pass by Claude Opus 5.5, tested in three arms, not sent upstream. The README says its commit message also names dom0 as a receiver, which no run covered.
8. **Disclosure**: each page ends with one `Models used:` line (first pass, second pass, the reruns and text by this lane, the council critics) and `Written with AI assistance.`
9. **Checks before handoff**: `render_md.py` (desktop, phone, `--check`) on every page, `style-check --kind issue` on every page, the council on the combined `docs.patch`, `git apply --check` on a fresh clone with the sha256 of every raw file compared after applying.

## Options

- **Reruns on Debian (decision 4, fifth folder).** A: one new folder for the Debian reruns. B: add a `debian-13/` subfolder to each existing proof folder (`...__qubes-open-desktop-entry`, `...__forwarding-waits-for-firewall`, `...__703` to `__711`). C: only the audit page, with links to the lab logs copied under `docs/audits/`.
  A keeps one log in one place: the three run logs each cover several earlier results. B spreads one log over nine folders and edits READMEs that other lanes refresh. C leaves a tested claim without a proof folder. I choose A; SUMMARY.md lists the back-links the documentation lanes can add to the existing folders.
- **Template comparison and Flatpak (sixth and seventh folder).** A: two folders. B: one. They answer different questions with different logs from different hosts, so A.
- **Refuted part of finding 2.** A: keep it in the finding's folder with both runs side by side. B: a separate page under `advisories/retracted/`. It was never published and never a security claim, so A.

## What the tracker's owner would prefer, with evidence

- A README that leads with the result and ends with limits and a "Names in the log" section: `proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/README.md`.
- An audit page that opens with the verdict and uses small tables: `docs/community-devuan-template-audit.md`.
- Verified facts only, refuted claims shown as refuted: the tracker's AGENTS.md, section 4 (claim bar).
- New files only, no edits to index pages: the task brief.

## Choice after the council's first round (recorded 14 December)

All three critics chose option A in each set. Changes taken from their points, answered one by one in `round-1/RESPONSES.md`:

- The rerun folder is named `QubesOS__templates__debian13-reruns`, because it also holds a qrexec rerun.
- Finding 2 is `bug:low` for the Debian package only. That no R4.3 repository ships the plugin is context, not a bug.
- The refuted part is worded as the logs show it: the first test sent a close request to an unmapped 1x1 window.
- The traffic test on the minimal templates is its own inconclusive result.
- Raw files: this audit's ID, the IDs of earlier audits, both qube-name prefixes and the short tag are replaced in content and file names, in byte dumps too, with tags of the same length. Two lines another audit wrote to a shared log are left out. The scan covers 221 files and reports 0 hits; other dotted quads are listed (all package versions).
- No model names in page bodies. KSM state is given per run, with one sentence saying that no result depends on timing or memory accounting.
- The package comparison is reported with all five numbers.
- Page order: result, findings table, earlier results on Debian 13, checks that found nothing, not covered or inconclusive, how it was audited.

## Resumed on 15 December (Claude Opus 5.5, after Fable 5.2 and Fable 5.1 sessions ended)

The pages were written by Fable 5.2 and checked against the logs again by Fable 5.1. This session changed only what a check showed: the finding-2 title (`Architecture: all` means architecture independent, not built for all architectures), two sentences with three or more identifiers in the comparison README, a note that GitHub shows the unpacker log as binary (two NUL bytes that end SELinux labels, kept byte for byte), a line on the audit page and the Flatpak README naming the three first-run claims that no log shows, and the `Models used:` lines. docs.patch is built with `git diff --binary` on tracker `078ae753` and applies byte-exact to a fresh clone.

## Resumed again on 15 December (Claude Opus 5.5, fifth session)

Round 4 ended incomplete, with one valid critique (GPT 6.3 Astra) and three blocking points, all about claims worded more firmly than the logs allow. This session fixed them and the non-blocking points (`round-4/RESPONSES.md`), moved the checkout by fast-forward to tracker `dc221b98` (no overlap with the 233 files), and runs round 5 as the rerun of round 4. Options and choices are unchanged.

Outcome: rounds 5 and 6 were incomplete as well (one valid critic each); round 7, the fourth complete round, had one blocking point, which was fixed; round 8, the arbiter round, was clean with all three critics. The delivered pages are byte for byte round 8's artifact, on tracker `a532617a`. All three critics chose option A in each set again.
