# DOCS-ADV-01: guide for prose round 6, in five parts

The combined `docs.patch` rewrites 22 user-facing pages of the public audit tracker (faycalbaklouti/qubes-os-security-lab). These are pages of our own tracker, read by Qubes OS users and maintainers on GitHub, not a PR or an issue. The user asked for better prose and a clearer rendered page, and every fact, command, link target and verbatim block has to stay.

Rounds 4 and 5 judged the whole 641 KB patch at once, and the Gemini critics ran past the 900-second limit both times. So round 6 judges it in five parts, one council item each. Each part patch is `git diff` of its own pages. Concatenated in path order, the five part patches are byte for byte the combined `docs.patch` (checked with `cmp`).

| Part | Pages |
|---|---|
| A | 00a-HIGH, 01-HIGH, 02-HIGH and 04-HIGH in `advisories/01-in-qubes-threat-model-qsb/` |
| B | 05-HIGH, 05-MEDIUM and 06-MEDIUM in the same folder |
| C | 07-MEDIUM, 08-MEDIUM and the README of the same folder |
| D | the four pages of `advisories/03-community-vpn-guides-leaks/` |
| E | the eight pages of `advisories/retracted/` |

## What happened since round 5

Round 5 had one valid critique, from GPT 6.3 Astra, with 8 blocking points. Both Gemini critics timed out. `round-5-RESPONSES.md` answers every point and quotes the new wording. `delta-round5-to-round6.patch` shows every change since round 5, as a unified diff of the built pages.

One change since round 5 was not asked for by a critic. On 15 December 2026 the pull request qubes-core-admin#999 was replaced by one smaller commit, head `31f2251218f7` (GitHub snapshot of 14:13 UTC). 05-MEDIUM now says so and describes the pull request from its proof folder, `proofs/QubesOS__qubes-core-admin__999/README.md` at the base commit. That proof's final patch and the pull request change the same four files by the same line counts (21/12, 58/2, 21/0 and 11/0), and the patch has the commit's author date, 14 December 2026 13:05:55 UTC. The proof says the live runs used a package built from an earlier revision of the 4.3.53 backport, and that the two changed files that `qubesd` runs have the same hashes in that revision and in the final one.

## How to read it

The part patches are large because every page is rewritten. Reading the pages directly is easier:

- new page: `/srv/lanes/DOCS-ADV-01/tracker/<path>`
- old page: `git -C /srv/lanes/DOCS-ADV-01/tracker show HEAD:<path>`

The base is tracker commit `dc221b98`. None of the 22 pages changed upstream since the first base `32f9e19e`, and none changed in the twelve tracker commits after `dc221b98` (checked on 15 December 2026 at 15:23 UTC).

## What to judge, for the pages of your part only

1. The round-5 points and the #999 change that concern your part: are they resolved, and is the new wording correct?
2. The delta for your part: did a change introduce an error or a claim beyond its evidence?
3. The pages, old against new: every claim of an old page must stay on the new page with the same evidence tier (live, assisted, nested VM or bare metal, sanitizer, model, source reading), the same limits (not shown, not tested) and the same versions and dates. Name any claim that became stronger, weaker or vaguer, or that is missing.
4. Prose, by the D0 checks at word, sentence and text level, in the pages' own form: these are advisory pages, so headings, tables and folds are wanted.
5. The rendered page: what the reader sees first, tables, folds and their summaries. Screenshots are attached. All 22 pages were rendered at desktop and phone width, light and dark, and no table is wider than a 390 px screen.

Put under BLOCKING only what would mislead a reader, or a fact that the old page, the tracker, the GitHub snapshot or the named public source does not support. Put preferences under NON-BLOCKING. Then write your whole answer, with the four sections, as your final message.

## Intended changes of meaning

Each comes from a source inside the tracker, the GitHub snapshot or a public package or kernel source named here.

- Upstream states are dated 15 December 2026. The GitHub snapshot of 14:13 UTC has qubes-issues#11318, #11319, #11320, #11321, #11351, #11368 and #11325 open, and the pull requests qubes-core-admin#1000 and #999, qubes-core-agent-linux#704 and #705, qubes-gui-daemon#193 and #198 open.
- qubes-gui-daemon#193 (08-MEDIUM): marmarek reviewed it at 11:53 UTC on 15 December with one inline question, "Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?". The pages keep it as a question.
- qubes-gui-daemon#198 (05-HIGH): DemiMarie commented on 14 December, "pacat-simple-vchan certainly should not block."
- Package states are dated 15 December 2026, from the repository index of yum.qubes-os.org r4.3 at 13:20 UTC: `current` has kernel `6.18.64-1`, `qubes-gui-daemon` `4.3.18-1` and `xen-hypervisor` `4.19.6-5`. security-testing has `6.18.66-2`, `4.3.20-1` and `4.19.6-7`. current-testing has the same and also kernel `6.18.68-1`.
- Kernel `6.18.68-1` is built from Linux 6.18.68 (qubes-linux-kernel `stable-6.18`, commit `5545bd8`). The kernel.org `ChangeLog-6.18.68` of 14 December 2026 contains the XSA-544, XSA-546 and XSA-547 commits. So 06-MEDIUM says the hash cache panic is fixed in that testing package, while `6.18.66-2` has only XSA-546 of the two netback fixes.
- The round-5 fixes, as `round-5-RESPONSES.md` lists them. The ones that change meaning: 04-HIGH (the example needs a single rule; other rule sets use example A or B of the workarounds page), 05-HIGH (the checks cover audio in dom0 and were not tested with a separate audio qube), 05-MEDIUM (two earlier patches on `main`, one on `release4.3`), 07-MEDIUM (each range paired with the port it misses), the folder-01 README (the qube, not the stubdomain, keeps the mapping; Trace 27 tested the multicast race live with all three patches installed; Trace 46 covers the pages that existed on 10 December, which excludes the microphone report; the GUI, Python and `nf_tables` pages are named one by one) and RETRACTED-00f (XSA-548 fixed the same defect, and a follow-up commit in Xen staging addresses the root cause).
- Kept from earlier rounds: 05-HIGH reports both bare-metal series. 08-MEDIUM says Trace 52 supersedes the old comments inside two verbatim command blocks. 06-MEDIUM says "panicked", because Trace 25 is one run. VPN 03 quotes HW42 word for word. The folder-01 index uses the corrected WORKAROUNDS anchor (`...sys-audiopolicy-11-december-2026`).
- Internal finding IDs, lane names, model names and lab qube names are out of the visible text, and model names appear only in the final "Models used" line. File names in link targets and verbatim blocks keep them, so `style-check --kind issue` still reports failures there that can't be fixed: audit IDs inside verbatim blocks (00a-HIGH, 06-MEDIUM) and model names inside link targets of review files (08-MEDIUM, VPN 01, VPN 02).
- Model lines are built from the review ledgers and from the transcripts of the writing sessions. Every page names Claude Fable 5.2 for the text, and pages that Claude Fable 5.1 or Claude Opus 5.5 edited say "with edits by" those models.
- The pages link seven anchors of `advisories/WORKAROUNDS.md`. They resolve at the base commit. Another lane is rewriting WORKAROUNDS.md, so the anchors must be checked again when both changes are applied.

## Checks already run on every page

`tools/build.py` (verbatim blocks byte-identical after removing list indentation; link targets, code spans and numbers compared with the old page), `style-check --kind issue`, `render_md.py --check` (0 errors and 0 warnings on all 22 pages) and a measurement of every table at 390 px width with the render tool's fonts (0 too wide).
