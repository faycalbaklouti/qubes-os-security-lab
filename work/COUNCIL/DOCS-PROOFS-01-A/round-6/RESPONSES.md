# Responses to round 6, part A (quBSD, qubes-os-helper, qubes-core-wg)

Three valid critiques: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. The revision is by Claude Opus 5.5.

## Blocking

1. All three critics: the two summaries of the earlier head, "left appjails without their flags" (rebased record) and "leaves appjails without their `schg` flags" (first-head record). Accepted, fixed. My round-5 fix narrowed section 2 but missed these two sentences. Both now say that on `86d7cc8` two directories of the tested appjail had no `schg` flag; section 2 names them (`/bin` and `/etc`) and gives the securelevel.
2. Carbon, first-head record: "upstream covered these changes in its own commits". Accepted, fixed: "upstream fixed these bugs in its own commits (`ac75170` to `ff1a077`), as the audit's comment on quBSD#13 lists", with a link to that comment, which says per item what upstream fixed.

## Non-blocking

Accepted and fixed:

- Rebased record: backticks around the plain `v` in the lead.
- First-head record: the `-Werror` sentence now reads "A native Clang `-Werror` build of `xephyr-xclip.c` is also reported for this run, but its log is not in this folder."; the clipboard bullet under Not covered says "the automated probe gave no result for the broker".
- quBSD#13: "a paste gate that stays open"; the X-resources sentence is split so each verb has its own object ("the resolver config of the jail is now written from inside it").
- X11 probe: `jail_attach` without the "(3)", which read as a manual section; "The code of the fixed probe starts the shell ...", and "The probe calls `which` and `pkg` from that shell."
- qubes-os-helper#2: "the FIFO and crafted-hardlink archives are refused".
- qubes-core-wg#2: the lead says what "fail-closed" meant in each case (the old tunnel kept for a refused config, only the kill switch for a refused archive); T1 and T3 say "printed" for the error strings.

Declined, with the reason:

- Shorter title for the rebased record: the proposed "plain `v` pastes after Ctrl is released" drops which head was tested; the title stays.
- Delete "The same run found two more things, in sections 2 and 3 below.": kept as a signpost, because the page has three numbered sections with different subjects.
- quBSD#13 lead starting with the environment: the lead states the result first by the plan, and the environment follows in the same paragraph.
- qubes-os-helper#2 tense and "attacker" phrasing, and the qubes-core-wg#2 tense of the DNS sentence: past tense is used for what a specific run showed (D0 S4).
- Name the two extra `.log` files: the style checker fails text that contains their names; they stay linked through the folder.
- Keep the shared decisions: no change.

## Checks after the fixes

In the lane SUMMARY.md: fact guard, `render_md.py --check`, style-check and the 390 px table check on all 26 pages.
