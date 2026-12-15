# Answers to council round 12 (FINDINGS-EXP-U54, prose)

Round 12 was clean: three valid critiques, all "ready", and no blocking point. It judged the changes made after the clean round 11: Gemini 4 Carbon added to every `Models used:` line, and four non-blocking points of round 11. The author of these answers is Claude Opus 5.5, through the writer gate.

The pages are published exactly as round 12 judged them, so no point below changes the text. Each critic marked its points as optional ("leave as-is unless another edit reopens the file", "no change needed before publication"). The documentation lanes that keep the tracker pages current can pick them up in their next refresh of these pages, which goes through its own council round.

`git diff --shortstat`: 70 files changed, 9313 insertions, unchanged since round 12 started.

## Non-blocking points

| # | Point | Outcome |
|---|---|---|
| Astra N1 | Advisory line 27: "Because of this separate bug, dom0 showed no pending update for the template" would avoid repeating "in drop 1". | Not applied, because the text stays as judged. The current sentence is accurate, and Astra's verdict is "ready". Recorded for the next documentation refresh. |
| Astra, CHOICE | Astra could not find commit `4f3a093e` of `qubes-core-agent-linux`, which `RESPONSES-round-10.md` and `RESPONSES-round-11.md` cite. | Not on any page. `4f3a093e` (3 December 2026) is the head of the lab host's copy of `qubes-core-agent-linux`, which is fetched from upstream every 6 hours. Astra confirmed the same defaults in the packaged `qubes-sysinit.sh`. |
| Neon N1 | Audit notes line 5 uses "paths" in two senses: input paths from other qubes and file system paths. | Not applied, because the text stays as judged. Neon: "Leave as-is unless another edit reopens the file." Recorded for the next documentation refresh. |
| Neon N2 | The drop 2 page lists the text step before the review step in its `Models used:` line, unlike the other 11 pages. | Not applied, because the text stays as judged. Neon: "Leave as-is unless another edit reopens the file." Both orders name every model. Recorded for the next documentation refresh. |
| Neon N3 | The subject "an app qube that gets no IPv6 address from dom0" is ten words long (S2). | Not applied. Neon: "No change needed before publication." Neon also confirms that the round 11 answers about "By the source" and the pointer to the list of source changes hold. |
| Carbon N1 to N6 | Keep the reopened model lines, the advisory edits, the "paths" wording, the declined round 11 suggestions, the checks and the trade-offs. | No change. |

## Checks

- A checksum check of the evidence snapshot after round 12 found all 70 files unchanged.
- The patch that goes out is the text that round 12 judged: `docs.patch` was built from the clone before round 12 started, and the clone has not changed since.
