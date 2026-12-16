# RESUBMIT-V3-ISSUES-qi-4: issue bodies for QubesOS/qubes-issues #11408, #11412, #11386, #11387 and #11398

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council (qubes-code-quality not needed, no code changed) 2026-12-16T01:34Z

This lane rewrote the bodies of five of our open issues to the 15 and 16 Dec standard. It posted, edited and commented nothing. A judge applies each queue item in place.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [#11408](https://github.com/QubesOS/qubes-issues/issues/11408) | Written. Title and `[sec:mid]` unchanged. Short body that points to the open fix QubesOS/qubes-anaconda-addon#30, with one fold of decisive lines. | Round 1 clean (GPT 6.3 Astra cut and reader, 0 open points) | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408.json` |
| [#11412](https://github.com/QubesOS/qubes-issues/issues/11412) | Written. New title without the `qubesctl:` prefix, still `[sec:mid]` and still naming the untrusted backup. Points to the open fix QubesOS/qubes-mgmt-salt#50. | Round 1 blocking (the fix was not said in words), fixed. Round 2 clean. | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412.json` |
| [#11386](https://github.com/QubesOS/qubes-issues/issues/11386) | Written. Title and `[sec:low]` unchanged. The issue's script was re-run on 16 Dec against stock and against PR #15. Its new proof folder is waiting to be published (PROOF_URL). | Round 1 blocking (same point), fixed. Round 2 clean. | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386.json` |
| [#11387](https://github.com/QubesOS/qubes-issues/issues/11387) | Written. Title and `[sec:low]` unchanged. Now about the tag check only. The steps were re-run on 16 Dec against stock and against PR #41. Its new proof folder is waiting to be published (PROOF_URL). | Round 1 blocking (same point), fixed. Round 2 clean. | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387.json` |
| [#11398](https://github.com/QubesOS/qubes-issues/issues/11398) | Written. New title without the `split-gpg:` prefix, still `[sec:low]`. DemiMarie's one comment quotes nothing and disputes nothing. No PR exists, so the body links the tested patch and ends with a direct question to the maintainers. | Round 1 clean (0 open points) | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398.json` |

## What the judge needs to know

- Every body passes `style-check --kind issue` with 0 failures and 0 warnings. The output is in each folder's `style-check.txt`.
- No sentence of any body was quoted by a person, so no text had to be kept word for word.
- Each body is the last round's cut text, with only these required facts restored: the "I reproduced this" ground in #11408, #11412, #11386 and #11398, the "accepted that hash and extracted a dummy tarball" result in #11386, and the boundary clause in #11398. Every restoration is recorded in that round's RESPONSES.md.
- Before publishing, replace PROOF_URL in #11386 and #11387 with the permalinks of `proof-for-publish/QubesOS__qubes-issues__11386-steps-20261216/` and `proof-for-publish/QubesOS__qubes-issues__11387-steps-20261216/`. Both READMEs pass the style check with no FAIL. The one WARN on each is the per-step model list, which belongs on a proof page. The #11386 page also warns that its first sentence names `.DIGESTS`, the file the bug is about.
- The fix lines for #11386, #11387 and #11412 describe the open PRs in one clause each. If RESUBMIT-CODE-mgmt-salt, or the reply to DemiMarie on qubes-builder-gentoo#15, changes a PR's approach, that clause needs one more round.
- These items replace the held qi-8 items for #11408 and #11412 and the held qi-5 item for #11386.

## Runs done by this lane (16 Dec 2026, aws2, Ubuntu 24.04, GnuPG 2.4.4, Git 2.43, KSM on, no timing dependence)

- #11386: the stock `c668a71` script accepted the appended hash and extracted the dummy tarball (`chroot/MODIFIED`). PR #15 at `5c2610a` stopped with `Wrong checksum` and extracted nothing.
- #11387: the stock `b166e17` check accepted the moved tag (`rc=0`) and the signed tag (`rc=0`). PR #41 at `e122cb9` rejected the moved tag (`Tag header mismatch`) and accepted the signed tag once it was checked out.

## Models per step (from RESUBMIT-ATTRIB/attribution.json and this lane's transcript)

| Issue | Finding | Verification | Review | Text (this rework) |
|---|---|---|---|---|
| #11408 | unknown | Claude Opus 5.5 | Claude Opus 5.5; GPT 6.3 Astra (council) | Claude Opus 5.5 |
| #11412 | Gemini 4 Carbon | Claude Opus 5.5, Gemini 4 Neon | Claude Opus 5.5; GPT 6.3 Astra (council) | Claude Opus 5.5 |
| #11386 | unknown | Claude Opus 5.5 (earlier and the 16 Dec re-run) | unknown; GPT 6.3 Astra (council) | Claude Opus 5.5 |
| #11387 | Gemini 4 Carbon | Claude Opus 5.5 (earlier and the 16 Dec re-run) | Claude Opus 5.5; GPT 6.3 Astra (council) | Claude Opus 5.5 |
| #11398 | unknown | Gemini 4 Carbon | unknown; GPT 6.3 Astra (council) | Claude Opus 5.5 |

This lane ran on Claude Opus 5.5 throughout, because Fable was unavailable at lane start (family.note). prose_writer.py reported `model=claude-opus-5-5` for all five bodies. I made the plans, fact sheets, proof READMEs, mechanical edits and restorations, also on Claude Opus 5.5. No text was written by Gemini.


## 16 Dec hold answers (resume after the pre-judges' holds)

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T03:05Z (qubes-code-quality not needed, no code changed)

The pre-judges held all five items, mainly because the proof pages had no per-step model list. Each item now has a full `models` record (finding, verification, proof page where this lane made it, review, text, kind judgement), taken from attribution.json with DEEP-ATTRIB.md and from this lane's transcript. This lane published nothing: the pipeline writes the proof pages' model tables from those records and moves the body links to that commit. Every PLAN.md now has a section that answers the hold, and each one went through a plan round before any text changed.

| Issue | What changed | Council (item ...-hold) | Queue item |
|---|---|---|---|
| [#11386](https://github.com/QubesOS/qubes-issues/issues/11386) | Disclosure now says "AI agents found the bug, ran the steps and wrote this text". The records show an AI finder but not its model, so the sentence doesn't name Gemini 4 Carbon (the plan critic's point). | Plan round 1 blocking (3 points: 1 accepted, 2 rejected with reasons). Prose round 2 clean. | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386.json`, updated |
| [#11387](https://github.com/QubesOS/qubes-issues/issues/11387) | Only the models record. Title and body unchanged byte for byte. | Plan round 1 blocking (2 points: 1 accepted, 1 rejected). No prose round, because no text changed, as the pre-judge said. | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387.json`, updated |
| [#11398](https://github.com/QubesOS/qubes-issues/issues/11398) | The title (no `split-gpg:` prefix) is now through the council. Body tightened by the cuts. | Plan round 1 blocking (3: 1 accepted, 2 rejected). Round 2 blocking (a title read alone can't say what the fix does). Round 3 on title and body as read: clean. | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398.json`, updated |
| [#11408](https://github.com/QubesOS/qubes-issues/issues/11408) | Took the optional point. The Workaround line now says dom0 denied the request under that rule on the fixed install, and that changing the rule alone wasn't tested. | Plan round 1 blocking (1, rejected with reason). Prose round 2 clean. | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408.json`, updated |
| [#11412](https://github.com/QubesOS/qubes-issues/issues/11412) | New title, "Untrusted backup qube named disp-mgmt-<target> gets root in <target> [sec:mid]" (68 characters before the tag, was 103). The quoted Salt sentence now links its doc page. | Plan round 1 blocking (Gemini 4 Neon; GPT 6.3 Astra failed. 2 points: 1 accepted, 1 rejected). Round 2 blocking (title alone). Round 3 on title and body as read: clean. | `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412.json`, updated |

Notes for the judge:
- Each plan round had one point I rejected: "check the generated proof-page table before approving". This lane can't do that, because the orchestrator said not to publish. Every item's notes ask the pre-judge to check the generated table against the item's `models` record.
- Restorations after cuts, all recorded in RESPONSES.md: the "I reproduced this" clause in #11386, #11398, #11408 and #11412, and "that includes the target" in #11412. In #11398 I also restored the boundary sentence "The backend then vouches for the key towards other qubes that use it.", because style-check failed the security grounds without it. The same restore put back its split lead and its one-possessive wording from the round-2 input. After that, style-check gives 0 failures and 0 warnings on all five bodies with their titles.
- #11412: the last round's reader asked whether paranoid mode is required or only what was tested. I left the text as it is, because a normal restore trusts the backup by design. This is noted in round-3 RESPONSES.md.
- Nobody has quoted any of the five bodies. The snapshot of 16 Dec 03:03 UTC shows no new activity on any of them.
- `issue-as-read.md` in #11398 and #11412 is the round-3 review artifact (title plus body). It isn't posted.

Models in this resume: every step of this lane (plans, council answers, edits, restorations, models records, this summary) ran on Claude Opus 5.5. That is 39 assistant messages, all anthropic/claude-opus-5-5, with no fallback. Council critics: GPT 6.3 Astra in every round, except #11412's plan round, which Gemini 4 Neon did after GPT 6.3 Astra failed. No text was written by Gemini.

