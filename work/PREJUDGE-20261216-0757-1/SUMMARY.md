# PREJUDGE-20261216-0757-1: summary

Judge: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider anthropic), every message of this session, with no refusal fallback. I wrote none of the judged code or text and edited nothing in the items, lanes, bodies or bundles.
skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council clear-human-communication 2026-12-16T08:00Z.
Final reads: GitHub snapshot taken 07:20Z, anonymous API at 08:14Z (PR, comments, reviews, inline comments, linked issue timeline for all six), `git ls-remote` of every PR head at 08:18Z. Verdicts were written at 08:19:45Z and placed via temp file and rename at 08:20Z.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-Whonix-qubes-whonix-PR-11 ([Whonix/qubes-whonix#11](https://github.com/Whonix/qubes-whonix/pull/11)) | hold | Code and tree `6efcc31f` are ready. In the body, sentence 1 gives a setting and names the script instead of the user-visible problem (D2.1, D6 row 3), and the disclosure has a semicolon. Lane RESUBMIT-V3-Whonix-qubes-whonix runs body round 2 (two are unused), keeps the tree and re-queues. | commit-msg 0/0; shape 0 FAIL, 1 WARN (size 42, reason given); pr-body 0 FAIL, 3 WARN (lead names code, T1 framing opener, S6 semicolon) |
| RESUBMIT-V3-antievilmaid-2-PR-50 ([QubesOS/qubes-antievilmaid#50](https://github.com/QubesOS/qubes-antievilmaid/pull/50)) | post | Same tree `448417784ed0` as the head and the proof, rewritten by Claude Opus 5.5 in its own session. Clean plan, patch and shape rounds; the body is the round-3 cut with only the proof-link repoint. | commit-msg 0/0; shape 0/0; pr-body 0 FAIL, 2 WARN (lead names code, T1 framing opener) |
| RESUBMIT-V3-app-linux-usb-proxy-2-PR-66 ([QubesOS/qubes-app-linux-usb-proxy#66](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/66)) | post | The Claude Fable 5.2 code is unchanged (tree `8de59312`), split into a fix commit then a test commit, each tested. Clean shape round; the body is the round-3 cut with the proof placeholder filled. | commit-msg 0/0 on both commits; shape 0/0; pr-body 0/0 |
| RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11 ([arkenoi/qubes-win-idd-driver#11](https://github.com/arkenoi/qubes-win-idd-driver/pull/11)) | post | Both commits are rewritten by Claude Opus 5.5 (the Gemini patch is gone); the shape round says ship on `378c6916`. Body and title are the cut texts with two recorded fact restorations; the four security grounds come first. | commit-msg 0/0 on both commits; shape 0 FAIL, 1 WARN (size 53, 39 of 57 lines deleted); pr-body 0 FAIL, 1 WARN (S6 semicolon) |
| RESUBMIT-V3-core-admin-2-PR-1041 ([QubesOS/qubes-core-admin#1041](https://github.com/QubesOS/qubes-core-admin/pull/1041)) | post | A body-only edit as ORCHESTRATOR-DECISIONS.md asks: it removes the security-grounds framing the user flagged, gives the one-sentence disclosure, and repoints the links. Code and head stay at `452403495fdd` while ben-grande decides. | pr-body 0 FAIL, 2 WARN (testing-visible, on paragraphs ben-grande quoted and the decision froze) |
| RESUBMIT-V3-core-admin-5-PR-1011 ([QubesOS/qubes-core-admin#1011](https://github.com/QubesOS/qubes-core-admin/pull/1011)) | hold | Code and tree `1639582a` are ready. body.md joins two pairs of Testing-fold sentences after the last prose round, which is more than a fact restoration. Lane RESUBMIT-V3-core-admin-5 either uses `cut-body-r2.md` plus the restored "Halted qubes may still share an address." or runs body round 3, then re-queues with every body round in the models record. | commit-msg 0/0 on both commits; shape 0/0; pr-body 0/0 |

## Answers to the WARNs on items I let through

- **antievilmaid #50, lead and T1:** sentence 1 states the user-visible problem. Its only names are `grub2-mkconfig`, the command users run, and the warning text ben-grande reported. All three prose rounds are used, so the lane's answer stands; a round 4 would need the orchestrator.
- **arkenoi #11, S6:** the semicolon joins what goes and what stays in mgmt/10. The cut-only round kept it, and it doesn't change the meaning.
- **arkenoi #11, shape size 53:** 39 of the 57 changed lines are deletions. The shape round found nothing to remove.
- **#1041, testing-visible ×2:** both paragraphs are in ben-grande's quotes. The orchestrator froze them until the code revision or close that follows his answer.

## Checks that needed a decision

- **Whonix #11, round-3 patch blocking point:** the point was the unfinished live run. The lane's RESPONSES.md answers it, and the finished logs exist (lane `PR-11/e2e/`, published `logs/boot-*.log`), so I counted it as answered.
- **Whonix #11, legal checkbox:** the organisation's PR template has a legal checkbox that the live body lacks too. Only the account holder can accept it (for the user).
- **antievilmaid #50, BEN-11415-FIX transcript:** that transcript is on aws4, which times out. The reused proof README rests on the 15 Dec judge's check of that lane's writer transcripts (no Gemini turn). The code itself was rewritten here, and the transcript shows the lane's own edit of `etc/grub.d/19_linux_xen_tboot`.
- **#1041, queued body hash:** the body's sha256 changed after queueing (`85814eb6` to `7d650d06`). Replacing `135db2a4` with `f9fb0954` in the round-2 input gives the current file byte for byte.
- **#1011, w2a Gemini span:** in w2a attempt 1, the 68 Gemini 4 Neon messages only read `net.py`, wrote internal notes and built an RPM for #997. None edits the shipped code.
- **arkenoi #11, issue #10 edit:** issue #10's queued edit (RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10) still describes the old head. It needs its update before it goes out.
- **#1011, owed correction:** the correction of our 11 Dec comment on QubesOS/qubes-issues#11365 is still owed, as a separate item.

## Duplicates

None. Each linked issue (Whonix/qubes-whonix#10, #11415, #11339, arkenoi #10, #11418, #11365) has only our PR. The one other cross-reference, QubesOS/qubes-linux-pvgrub2#18, patches a different repository.

## Models for each step of this lane

| Step | Model |
|---|---|
| reading items, records, councils and transcripts | Claude Opus 5.5 |
| bundle, tree, merge and style checks, proof-link checks | Claude Opus 5.5 |
| verdicts and this summary | Claude Opus 5.5 |

No council round was re-run and no subagent was started.

## Files

- `style/<item>/`: the commit-msg, shape and pr-body outputs.
- `verdicts/`: copies of the six verdict files.
- `NOTES.md`: the skills line.
