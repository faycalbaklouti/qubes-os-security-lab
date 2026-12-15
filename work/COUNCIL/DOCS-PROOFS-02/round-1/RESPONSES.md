# DOCS-PROOFS-02, round 1 (plan): responses

All three critics chose option B with changes. Every point is answered below. "Accepted" names the change; "rejected" gives the reason and its evidence.

## Claude Opus 5.5

Blocking 1, lab qube names in command blocks and excerpts. Accepted. Role names replace the lab qube names everywhere on a page: prose, tables, the two hand-written command blocks (whonix#32 "Reproduction commands", the #543 command list) and new log excerpts. Each page that does so says in one sentence that the raw logs keep the names the qubes had on the shared test machine, and tells them apart by name suffix without printing a name. Guards (a) and (d) compare after that recorded substitution. `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` with no FAIL on all 26 pages is a hand-over gate. The two changed command blocks are listed in SUMMARY.md with their diffs, because the brief for this item says existing trace blocks stay byte for byte; these two are command lists written by hand, not log output, and PROOF-RULES asks for role names in published excerpts.

Blocking 2, the review slot. Accepted. The line takes finding, patch and review from the attribution record of the upstream item, verification from the lane that produced the proof folder, then "text by Claude Fable 5.2, text review by" the critics of this council. A step that happened without a model record reads "by a model the records don't name". A step with no record that it happened is left out.

Blocking 3, no place for regression checks, restoration and unit results. Accepted. The reading order gets `## Regression checks` after the result: what was checked to still work and the clean-up state, each with its log. Unit, lint and CI results get one or two lines with a log link under "What was tested", or their own short section where the page has a table of them.

Blocking 4, the sample lead. Accepted. The lead states the observation in terms of what the change is meant to do, and names builds exactly (the package built from `main`, the shipped package, the package built from the pull request). The whonix#32 lead becomes: "With the package built from `main`, a Whonix-Workstation qube got the dom0 timezone from QubesDB. With the package built from the pull request, Whonix-Workstation and Whonix-Gateway qubes no longer get it, and a Fedora qube still does."

Non-blocking:
- "was not repeated". Accepted: "The test used cloned Whonix 18 templates. It did not install a template with `qvm-template install`."
- split-ssh wording. Accepted in substance: two sentences, the qube named, no semicolon: "The client qube is already allowed to use the key. The restrictions the user configured for the key are not applied." The old limit stays as a fact (no other qube gains access to the key).
- #543 wording. Rejected for the one sentence. The hold note of the pending upstream edit names the exact text the page must carry ("Not tried: a restore with a modified restore disposable."), and a judge will compare the page with it. The page uses that sentence and explains the lab step in plain words above it.
- Internal sources on the page. Accepted. A page cites only upstream items, with dates. The sources of each state are listed in SUMMARY.md.
- "never sent upstream" and its reason. Accepted. Each of the four issues is checked on GitHub before the page says anything about it, and the reason is given in plain words.
- #540 and #541 titles. Accepted: the quoted titles go, the pull request is linked.
- Heading anchors. Checked: no page in the tracker and no body in the snapshot of our upstream posts links a heading anchor of these 26 pages, and every upstream link to them is pinned to a commit. Old heading texts are kept where the section survives.
- Hashes in a fold. Accepted: inside a fold, values are a fenced `text` block, one artifact per line. The measuring script opens every fold first.
- KSM sentence. Accepted: the sentence that states KSM also says whether timing or memory is measured.
- Three-column cap. Accepted: the 324 px measurement decides, and a comparison that still overflows becomes a list or prose.

## GPT 6.3 Astra

Blocking 1, lab names. Accepted, as under Opus 1. Excerpts prefer output lines without qube names.

Blocking 2, the excerpt check. Accepted. Guard (d) now requires every excerpt to be complete lines, in order, of one log in the folder (the one linked next to it; the README is excluded), with each gap marked by a `[...]` line. The result rows are still read against their logs by hand.

Blocking 3, retention against corrections. Accepted. Guards (b) and (c) get the same exception rule: an old number, limit or reference that the sources contradict is replaced, and SUMMARY.md records the old text, the new text and the source. Everything else stays.

Non-blocking:
- One patch, 26 paths, per-page review, anchors. Accepted; SUMMARY.md has one entry per page.
- Sample sentences 1 to 3. Accepted in substance (see Opus 4): the baseline names the Workstation qube, the Fedora control is its own sentence, and the template-switch check stays apart from it. First person is not used on these pages: they are records of the audit, not posts by a person, and the tracker's pages added on 14 December use none.
- Status near the lead, with direct links. Accepted: the #161 merge, the commit that supersedes #273 and each upstream item are linked. The #273 page says which revision it tested.
- Narrow comparisons, unmatched checks as sentences. Accepted, including the USB page: boot failures and attach-round failures stay apart, and the simulated devices and the untested SuperSpeed hardware are named.
- Environment, KSM, commands, limits and files per page. Accepted. The split-ssh comment and the separate page are linked, the unpublished paths and the private summary go, #540 and #541 get stable links, and sibling and external links are checked.
- Security-kind wording. Accepted for split-ssh (the page names the three restrictions that were tested). For #543 see Opus above.
- Attribution per step. Accepted, see Opus 2.
- Rendering checks. Accepted: both widths, both themes, folds closed and open, page-wide overflow included.

## Gemini 4 Neon

Blocking 1, lab names. Accepted, as under Opus 1, with the note worded so that it prints no lab name.

Blocking 2, model line. Accepted, as under Opus 2. The verification model of the original run stays (Gemini 4 Carbon on seven pages), and Claude Fable 5.2 is named for the text only.

Blocking 3, guard (b) without exceptions, boot ids. Accepted. Guard (b) has the exception rule. Boot ids leave the pages and stay in the raw logs, as on the page added on 14 December; a page that used one to show that all runs shared a boot says that in words.

Blocking 4, overflow with folds open and outside tables. Accepted. The script reports any table, any element outside code boxes and the page itself that is wider than its container, at 390 px and 1280 px, with folds closed and open. "What was tested" uses a table only where it fits; full hashes go into a fenced block inside the fold.

Blocking 5, KSM on container runs. Accepted. A page states KSM only as its own text or logs record it, in the place the record names (the outer host for the container and nested runs, dom0 for bare metal), and the same sentence says that no timing or memory figure is measured where that is the case.

Blocking 6, sample prose and security grounds. Accepted. The samples are rewritten as above. A page behind a `sec` item states in its lead who the attacker is and what they control, which boundary is crossed, the precondition and what was shown (split-gpg2#43, the split-gpg trusted-key page, builder-archlinux#83, the builderv2 copy-out page). A page that says no security impact is claimed keeps that sentence and its reason.

Non-blocking:
- Optional slots for regression, unit results and media. Accepted (Opus 3); existing screenshots are embedded with alt text where they show the result.
- Guard (c) and decorative code spans. Accepted: plain-word labels, lab names and output moved into excerpts are expected exceptions and are listed.
- American spelling. Rejected. These pages belong to our tracker, whose prose is British by a wide margin (the sibling item DOCS-PROOFS-01 counted "behaviour" 74 to 19 on its base commit), and the pages added on 14 December use it. New prose avoids words that differ where it can.
- Edge cases. Accepted: a page without an upstream item is titled by component, closed and superseded states are dated events, reasons for unsent patches avoid process words, and every upstream issue, pull request and commit named is a link.
- Verification list. Accepted: the exact checker command is in the plan, sibling and external links are checked, and `git diff --stat` must show only the 26 files.
- Prose of PLAN.md. Accepted for the pages, where the checker reports these constructions. The plan is an internal note and is not published.

## Choice

Option B as revised above. Norms cited: https://github.com/QubesOS/qubes-posts/pull/146 (user-facing material at the head), https://github.com/QubesOS/qubes-doc/pull/1589 and https://github.com/QubesOS/qubes-doc/pull/1677 (a list or prose where a table renders badly on a phone), https://github.com/QubesOS/qubes-doc/pull/1676 (no duplicated material), https://github.com/QubesOS/qubes-doc/pull/1768 (role or placeholder qube names in commands).
