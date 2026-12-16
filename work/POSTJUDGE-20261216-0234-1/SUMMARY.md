# POSTJUDGE-20261216-0234-1: verdicts for two issue-edit items

skills loaded: qubes-description-quality qubes-submission-council (clear-human-communication, qubes-code-quality, qubes-maintainer-review referenced) 2026-12-16T02:37:11Z

Judge model: anthropic/claude-opus-5-5 (this session's transcript: 83 assistant messages so far, all claude-opus-5-5, no fallback). I wrote no submitted text and changed no item, body or other lane's file.

| Item | Decision | Reason | style-check (exact bytes) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386 (QubesOS/qubes-issues#11386, issue-edit) | hold | Check 11 fails. The linked proof page lists only "verification run and this page by Claude Opus 5.5", with no models for the finding, the issue text, the council review or the kind judgement. The disclosure sentence also leaves out that an AI found the bug (Gemini 4 Carbon per DEEP-ATTRIB). Fix: lane RESUBMIT-V3-ISSUES-qi-4 publishes the README with a per-step model list, updates the permalink and settles the finding in the disclosure with one short prose round. Then a fresh live read is enough for a re-judge. | 0 failures, 0 warnings; INFO only (S2, W7, S3 at [low]) |
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387 (QubesOS/qubes-issues#11387, issue-edit) | hold | Check 11 fails for the same reason: the proof page doesn't list the finding (Gemini 4 Carbon), text (Claude Opus 5.5), council review (GPT 6.3 Astra) or kind judgement (Claude Opus 5.5). Fix: the same lane publishes the README with the per-step list and updates the permalink. Only the URL changes, so no new council round is needed. | 0 failures, 0 warnings; INFO only (S2, S3 at [low]) |

Style-check output: style-11386.txt and style-11387.txt in this folder. There are no WARNs to answer. The INFO items are low-level re-read prompts, and I read them as acceptable (the heavy subject is the attacker's role, and "are affected" sits in the scope line).

Every other check passes on both items: kind, duplicates (ours and others', every state), the maintainers' latest word (0 comments, live read at verdict time, our anonymous quota at 42), timing, second family, authorship, council (round 2 clean, body equal to the cut text apart from the recorded restoration and the permalink), security grounds, priority (sec:low agrees), every claim visible in the proof logs and the source permalinks, template headings. Code checks don't apply. The per-check notes are in each verdict's "checks".

What I checked beyond the lane's record:
- #11386: repro.sh in the proof is byte-identical to the issue's script. The cause permalink shows gpg --verify followed by awk over the whole .DIGESTS file, and the http default sits at line 26. Neither R4.3 template repository lists a Gentoo template.
- #11387: release4.2 is the active branch and PR #41's base. master is a 2023 branch without the eclass, so the issue's version line is right. The fix's "accepts the signed release tag" needs the checkout that Portage does, which the proof page explains.
- The item records the #11386 finding as "unknown". DEEP-ATTRIB links it to Gemini 4 Carbon session ses_d9bc181d..., which would make the finder Gemini and the verifier Claude.

## Models per step (from transcripts and records)

| Step | #11386 | #11387 |
|---|---|---|
| Finding | Gemini 4 Carbon (DEEP-ATTRIB; attribution.json says unknown) | Gemini 4 Carbon |
| Verification | Claude Opus 5.5 (TR-issues, 12 Dec; lane re-run 16 Dec) | Claude Opus 5.5 (QI-fix, 12 Dec; lane re-run 16 Dec) |
| Kind judgement | Claude Opus 5.5 (SEC-KIND-XFAM, 172 messages, all Opus) | same |
| Text | Claude Opus 5.5 (lane transcript on aws2: 305 assistant messages, all claude-opus-5-5; prose_writer model=claude-opus-5-5) | same |
| Council critique | GPT 6.3 Astra (rounds 1-2, cut and reader) | same |
| This judgement | Claude Opus 5.5 | Claude Opus 5.5 |

No mail items were listed, and no council round was re-run.
