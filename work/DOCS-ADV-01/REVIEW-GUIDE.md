# DOCS-ADV-01: guide for the prose round on docs.patch (round 5)

The artifact `docs.patch` rewrites 22 user-facing pages of the public audit tracker (faycalbaklouti/qubes-os-security-lab): nine advisories and the README of `advisories/01-in-qubes-threat-model-qsb/`, three reports and the README of `advisories/03-community-vpn-guides-leaks/`, and seven retracted reports and the README of `advisories/retracted/`. The user asked for better prose and a clearer rendered page; every fact, command, link target and verbatim block has to stay. These are pages of our own tracker, read by Qubes OS users and maintainers on GitHub, not a PR or an issue.

Round 3 had three valid critiques with 14 blocking points. `round-3-RESPONSES.md` answers every point and quotes the fixed wording. Round 4 judged the same `docs.patch` but returned no valid critique: one critic ended after its opening line and two ran past the 900-second limit. This round judges the same artifact again, byte for byte.

`delta-round3-to-round4-words.txt` shows everything that changed since round 3 as a word-level diff, with removed words as `[-old-]` and added words as `{+new+}` (20 files, 188 hunks).

## How to read it

The diff is large (about 640 KB) because every page is rewritten. Reading the pages directly is easier:

- new page: `/srv/lanes/DOCS-ADV-01/tracker/<path>`
- old page: `git -C /srv/lanes/DOCS-ADV-01/tracker show HEAD:<path>`
- the list of paths: `/srv/lanes/DOCS-ADV-01/FILES.txt`

The base is tracker commit `dc221b98`. None of the 22 pages changed upstream since the first base `32f9e19e`, so `HEAD:<path>` is the page as published.

You don't need to read `docs.patch` in full. Please check every round-3 blocking point against the page it names (round-3-RESPONSES.md quotes the new wording), read the word-level delta, and read two pages completely, old against new. Round 3 read 04-HIGH, 07-MEDIUM, VPN 01, VPN 02, the retracted index, RETRACTED-00c, RETRACTED-06 and 06-MEDIUM most closely; if you can, pick two others, for example 00a-HIGH, 02-HIGH, 05-MEDIUM, RETRACTED-00e or RETRACTED-03. Then write your whole answer, with the four sections, as your final message.

## What to judge

1. Claims. For every claim of an old page, the new page must carry the same claim with the same evidence tier (live, assisted, nested VM or bare metal, sanitizer, model, source reading), the same limits (not shown, not tested) and the same versions and dates. Name any claim that became stronger, weaker or vaguer, or that is missing.
2. The intended changes of meaning listed below. Say whether each is justified.
3. Prose: the D0 checks at word, sentence and text level, in the pages' own form (an advisory page, not a PR body: headings, tables and folds are wanted here).
4. Structure of the rendered page: what the reader sees first, tables, folds and their summaries. Three screenshots are attached: the top of the folder-01 index before and after at desktop width, and the top of 06-MEDIUM after at phone width. All 22 pages were rendered on desktop and phone, light and dark, and no table is wider than a 390 px screen.

## Intended changes of meaning

Each comes from a source inside the tracker, the GitHub snapshot or a public package or kernel source named here.

- Upstream states are dated 15 December 2026 (GitHub snapshot taken 13:08 UTC): qubes-issues#11318, #11319, #11320, #11321, #11351, #11368 and #11325 are open; the pull requests qubes-core-admin#1000 and #999, qubes-core-agent-linux#704 and #705, qubes-gui-daemon#193 and #198 are open.
- qubes-gui-daemon#193 (08-MEDIUM): marmarek reviewed it at 11:53 UTC on 15 December with one inline comment, "This is quite complicated interaction. Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?". 08-MEDIUM says the pull request is "open and in review" and gives his question in "The fix"; the folder-01 index says "in review".
- qubes-gui-daemon#198 (05-HIGH): DemiMarie commented on 14 December, "That actually might fix some other audio-related issues. pacat-simple-vchan certainly should not block." 05-HIGH quotes the second sentence.
- Package states are dated 15 December 2026 (repository index of yum.qubes-os.org r4.3, checked 13:20 UTC): `current` has kernel `6.18.64-1`, `qubes-gui-daemon` `4.3.18-1` and `xen-hypervisor` `4.19.6-5`; security-testing has `6.18.66-2`, `4.3.20-1` and `4.19.6-7`; current-testing has the same and also kernel `6.18.68-1`.
- 01-HIGH, 06-MEDIUM and the folder-01 index: `6.18.68-1` is built from Linux 6.18.68 (qubes-linux-kernel `stable-6.18`, commit `5545bd8` "Update to kernel-6.18.68", which also reverts the two direct XSA patches). The kernel.org `ChangeLog-6.18.68` (14 December 2026) contains both XSA-544 commits ("xen/blkback: avoid freeing xenbus-device before end of use", "xen/events: take xenbus device reference for events"), XSA-546 ("xen-netback: serialise multicast filter list updates across queues") and XSA-547 ("xen-netback: reset the hash configuration when the control ring goes away", upstream `d369d8cad458`). So 06-MEDIUM no longer says "Until a Qubes kernel ships commit `d369d8cad458`": the hash cache panic is fixed in that testing package, and the module options stay the candidate mitigation until a net qube runs such a kernel.
- The round-3 fixes, as RESPONSES.md lists them. The ones that change meaning: 04-HIGH (the stock backup omitted `firewall.xml`, shown live on bare metal; the old "fails open" claim is gone), 05-MEDIUM (the live test used an earlier revision of the patch; the current files need two earlier patches; "after the restart and a 25-second wait" instead of "25 seconds past expiration"), VPN pages (captures were in `sys-net`; section 8, step 2 of the workarounds page), RETRACTED-00f (five of the nine patches are superseded), RETRACTED-06 and RETRACTED-19 (the old paths don't resolve; the file names keep the old names so a search finds them), and the Jinja2 and XML sentences scoped to what was tested.
- Kept from earlier rounds: 05-HIGH reports both bare-metal series (2 of 2, and 1 of 6 with the delayed detach in 6 of 6); 05-MEDIUM follows the patch notes on the `11318` dependency; 08-MEDIUM says Trace 52 supersedes the old comments inside two verbatim command blocks; 06-MEDIUM says "panicked", because Trace 25 is one run; RETRACTED-19 says patch 03 is a placeholder without a diff; VPN 03 quotes HW42 word for word; the folder-01 index uses the corrected WORKAROUNDS anchor (`...sys-audiopolicy-11-december-2026`).
- Internal finding IDs, lane names, model names and lab qube names are out of the visible text; model names appear only in the final "Models used" line. File names in link targets and verbatim blocks keep them, so `style-check --kind issue` still reports failures there that can't be fixed: audit IDs inside verbatim blocks (00a, 06-MEDIUM) and model names inside link targets of review files (08-MEDIUM, VPN 01, VPN 02).
- Model lines: built from the review ledgers and from the transcripts of the writing sessions. Every page names Claude Fable 5.2 for the text. Pages that Claude Fable 5.1 or Claude Opus 5.5 edited say "with edits by" those models. Short edits by a Claude Sonnet 5.5 session were rewritten by Opus 5.5, so Sonnet wrote none of the text.
- WORKAROUNDS.md anchors: the pages link seven anchors of `advisories/WORKAROUNDS.md`. They resolve at the base commit. Another lane is rewriting WORKAROUNDS.md and has no deliverable yet, so the anchors must be checked again when both changes are applied.

## Checks already run on every page

`tools/build.py` (verbatim blocks byte-identical after removing list indentation; link targets, code spans and numbers compared with the old page), `style-check --kind issue`, `render_md.py --check` (0 errors and 0 warnings on all pages) and a measurement of every table at 390 px width with the render tool's fonts (0 too wide).
