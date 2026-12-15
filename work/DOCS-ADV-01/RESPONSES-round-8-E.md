# Round 8, part E: answers (folder retracted)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:00 to 22:30 UTC. All three critics answered.

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | GPT 6.3 Astra and Gemini 4 Neon | RETRACTED-00f: the patch index is said to have the upstream commits for all superseded patches except `11327-02`, but it lists none for `11327-01`. | Fixed: "The [XSA mapping](../../verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md) gives the upstream commits for all of them except `11327-02`." The mapping has `a1bb3efd35` / `e1ceabe19e` for XSA-543 and the commits for XSA-542, 548, 550 and 551. |
| 2 | GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon | RETRACTED-06: "Trace 28 is the live run." | Fixed: "[Trace 28] shows the IPv4 rule loaded in a live net qube. It records no traffic test of that rule." |
| 3 | GPT 6.3 Astra | RETRACTED-03: "Restored tags and features are not filtered" generalizes. | Fixed: "Two restored settings are not filtered." The next sentences name them: the tag `backup-restore-mgmt` and the feature `tag-created-vm-with`. |

## Non-blocking points

- GPT, RETRACTED-00c, "A rebase onto those versions no longer needs them" can be misread: deleted. The two sentences before it map each patch to its version.
- GPT, RETRACTED-00f, the upstream fix of `11327-07`: now "which is not an XSA and which the index lists for `stable-4.22` only".
- GPT and Neon, RETRACTED-00e, the long subject: now "So both runs, labeled before and after the fix, executed the fixed standalone code."
- Neon and Carbon, RETRACTED-00f, "rebased onto a version with that fix" though Qubes backports: now "carries that fix, from a backport or a newer Xen release". Carbon, line 5: now "Four of the six source candidates on this page ...".
- Neon and Carbon, RETRACTED-00c, "What is established now" above the XSA-552 paragraph: the column is now "What the re-check of 12 December 2026 established".
- Neon, RETRACTED-00c, "makes the same change": now "One of its two patches changes `map_guest_area()` in the same way as `11327-02`."
- Neon and Carbon, README, XSA-552 without a link or credit: now "Upstream later fixed the grant part as XSA-543 ([QSB-126]). The time-area race followed as [XSA-552] on 15 December 2026. Both advisories credit an automated scan run by AMD." (advisory-552 CREDITS; the xsa-542-551 mapping for XSA-543). XSA-552 adds that Anthropic's OSS-Scanner service reported the issue later; the row leaves that to the linked advisory, to keep the row short.
- Neon, RETRACTED-03, "It also has the test logs": now "The patch index also has the test logs."
- Neon and Carbon, RETRACTED-19, "The narrower defect in tag handling": now "The narrower defects in tag and feature handling stay documented there ...".
- Carbon, RETRACTED-00e, four linked patches in the subject: now "Four original patches are withdrawn: [18], [19], [20] and [21]."
- Carbon, present-tense status lines: RETRACTED-00b and 00e now say "were verified as unpatched". RETRACTED-03 already ties its defects to the commits read (`afb1946`, `5b0fa85`) and stays.
- GPT, all retracted pages, structure: kept.
