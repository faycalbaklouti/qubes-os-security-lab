# RESPONSES: RESUBMIT-V3-core-vchan-xen-PR-49-body, round 1 (prose)

Author: anthropic/claude-opus-5-5. Critic and reader: openai/gpt-6.3-astra.
Written 2026-12-16 in answer to the pre-judge hold (automatic round 1). The body queued at 06:05Z
differed from `cut-body.md` in three places with only one reason recorded. Each difference, and
each reader quote from answer 6, is answered here. The text that answers these points goes
through body round 2 (with the new title), and the posted text is round 2's result.

## Cuts (10 applied by the script)

| # | Cut | Outcome |
|---|---|---|
| 1 | split "libvchan opens libxenctrl ... blocks that hypercall" | taken |
| 2 | "Current installs are unaffected because Qubes ships unrestricted privcmd." | taken |
| 3 | split the dom0/stubdomain sentence | taken |
| 4 | DELETE "dom0 is detected by "control_d" in /proc/xen/capabilities." | **restored**, see below |
| 5 | "if the build headers and running kernel both support it" | taken |
| 6 | "Builds with today's headers omit the ioctl." | taken |
| 7 | split the libvchan_is_open() limit sentence | taken |
| 8 | DELETE "Each qube ran either the stock VM kernel or ..." | taken |
| 9 | "With restricted privcmd, qubes boot on this branch but not on main." | taken |
| 10 | "dom0 matched main, including #48's peer-death handling." | **reverted, now with its reason** (see below) |

Cut 4, restored. The sentence says which domains keep today's path. That is the behaviour change
a dom0 reviewer checks first: the domctl dying check and the @releaseDomain watch from #48 must
stay in dom0, and the end-to-end run found that the first rule ("keep the old path if
/proc/xen/capabilities can't be read") moved every qube onto it (SUMMARY.md, "The end-to-end run on
tree ebfac222"). The critic's reason, "visible in the diff", is true of every behaviour sentence.
The cutter's prompt says a behaviour change is never cut, so this is the one fact restored. It was
already named in the lane SUMMARY.

Cut 10. The queued body had "including the peer-death handling from #48" instead of the cut text,
with no reason recorded. The reason, recorded now: the plan round (body-plan round 1, N5) pointed
out that a reference with a possessive (`#48's`) is worse for linking and reading (W12), and I
hadn't verified that GitHub autolinks it. So "from #48" stays, and it goes through body round 2
as part of the reviewed input. (An earlier version of this answer said the cut text was taken.
That was wrong.)

Whitespace. `cut-body.md` has two double spaces where the script joined sentences ("unchanged.  Other",
"qubes.  With"). They render the same on GitHub. The queued body used single spaces, and the
round-2 input keeps single spaces. This is formatting only, with no word changed.

PROOF_URL. It is replaced by the published proof permalink (tracker e6bda3776427), as the
publisher did before.

## Reader

Answers 1-4 restate the lead, the change and the reason correctly, so no gap.

Answer 5 asks why an open failure fails the check while restricted privcmd without the ioctl can
leave a caller waiting, and whether to merge before Linux has the ioctl. The text keeps that
limit visible ("A caller can keep waiting after its peer is destroyed"), and the first case is
the cut-6/7 paragraph. Whether to merge first is the maintainer's decision, and the body leaves
it to them. No text change.

Answer 6, first quote: "I sent it to xen-devel as an RFC on 11 Dec and have had no reply."
**Dropped.** It is none of the facts that a cut must not remove: no security grounds (this is
`bug`), no behaviour change, not the untested case. The limit that changes the merge decision is
the sentence before it, "No upstream Linux has IOCTL_EVTCHN_STATUS yet", and that stays. The RFC's
lore link, and the fact that nobody had replied when the runs were made, are on the linked proof
page (README lines 58-62), so nothing is lost. "have had no reply" is also a status that gets
stale once someone answers. The queued body kept it with no recorded reason. That was a mistake.

Answer 6, second quote: the `Written with AI assistance: ...` sentence. It always stays (brief and
D2.1). It is checked for truth against the lane records: Claude Fable 5.2 with Gemini 4 Neon and
Carbon found the bug (lane EXP-U49). Claude Opus 5.5 wrote the patch and ran the builds and the
bare-metal tests. Opus 5.5 wrote the text through prose_writer.py, and GPT 6.3 Astra made the cuts.
No step was checked by hand.

Answer 7 asks which header, kernel and privcmd combinations ran, and whether peer destruction ran
without the ioctl. The Results table answers both ("branch, today's headers ... still waiting at
60 s"). No change.
