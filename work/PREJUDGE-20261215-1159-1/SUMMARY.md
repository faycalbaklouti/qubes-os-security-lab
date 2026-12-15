# PREJUDGE-20261215-1159-1: verdict on REV-999-DEDUP (QubesOS/qubes-core-admin#999)

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, all 98 assistant messages of this run; the earlier attempt was
also Opus 5.5 only and wrote no files). Nothing was pushed, posted or mailed, and nothing under JUDGE-QUEUE other than
`verdicts/REV-999-DEDUP.json` was touched.

| item | decision | reason | style-check (spaCy 3.8.21, style_check.py 520918e5) |
|---|---|---|---|
| REV-999-DEDUP | post | The rewrite answers Marek's review: the duplication is gone and the firewall loads on domain-load, and his `_expire_rules()` sketch goes back to him as one question. Code, body, title and reply are the exact bytes of clean shape round 3 and body round 5 (body with only the proof links filled), and no Gemini model touched a submitted file. | commit-msg 0 FAIL / 1 WARN; shape 0 FAIL / 2 WARN; pr-body 0 FAIL / 1 WARN; reply 0 FAIL / 0 WARN |

Approved: tree `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` (head `b9dea620`, parent `54618967`), body sha256
`0b301fd28041301701ea8b47de9fa01cf135df35baa295280975a4a07cfc9778`, reply sha256
`10f034699fd816f711ac47e8d8cff689fce4517a2699dcfc8e61ba30297958f3`, title
`firewall: schedule rule expiry on load and clone [sec:mid]`. At the final anonymous read (13:20 UTC), the PR head
was `cbb0d313` and the newest activity by anyone else was Codecov at 2026-12-11T20:06:36Z (the newest by a person is
Marek at 19:37:26Z).

## Answers to the warnings

- commit-msg `prefix`: `firewall:` is an established prefix in the history of `qubes/firewall.py`, for example
  "firewall: save firewall.xml with utils.replace_file()" and "firewall: drop loader for R3 (version 1) firewall.xml".
- shape `size` (44 non-test lines): the timer has to be armed from `load()`, `clone()` and `save()`, and the firewall has
  to load on domain-load. The body explains both, and this is the size that came out of removing the duplication
  (+589 -26 before).
- shape `old-tests` (2 removed lines): `test_006_auto_expire_rules` never ran its timer (offline mode,
  `loop.time()` as the timestamp). The body and the commit message both say so.
- pr-body `S6 long_sentence`: it is on the `Models used:` line, which has a fixed one-line form.

## Checks

1. Maintainers' latest word: pass. Marek asked for less duplication (r4892618763) and for always loading the firewall
   on domain-load (r4892909983). Both are done. His suggested shape was tentative, and the old head had implemented it
   literally, so the reply asks him about it. Nothing newer was posted on the PR.
2. Timing: pass. No fixed wait applies, and nothing newer than the reviews exists.
3. Council: pass. Shape round 3 is clean (3 of 3 ship) on patch `5fd893c0`, which equals the planned patch and the
   patch regenerated from the bundle. Body round 5 is clean on the identical reply and title. The body differs from
   round 5's `f8e3ea0a` only by the filled proof links: reversing the substitution gives identical bytes.
4. Authorship: pass. The code is by Fable 5.2, from an Opus 5.5 draft, as the body discloses. The texts are by Opus 5.5
   after Fable's provider failures. The Gemini 4 Neon span in REV-999-DEDUP (49 messages) wrote only internal notes
   and ran Fable's existing packaging script. All transcripts are on aws2; `lanes4` does not resolve from this host.
5. Code: pass. The bundle verifies, and its tree matches. It is one commit with the faycalbaklouti author and committer
   and no Co-authored-by. Main's five newer commits don't touch the four changed files.
6. Text: pass. The tag matches qubes-issues#11319, and no SEC-KIND-XFAM change exists. The security grounds follow
   the two-sentence summary. All 22 links resolve at tracker commit `c4d15cec`, and the proof page backs every number,
   plus the update-restart claim through its spec link. The model line matches the transcripts, attribution.json and
   the proof README. The last line is `Written with AI assistance.`, and the body has 61,904 characters.
7. Duplicates: pass. #1000, #1015 and #1036 cover different cases.
8. Reply: pass. It has no FAIL and no WARN. The executor posts it as a top-level comment. Marek is the only human
   reviewer, so the reply still reads correctly there.

## Model record

| step | model |
|---|---|
| all checks, verdict and this summary | Claude Opus 5.5 |

## Files

- `style-check-judge.txt`: the full output of the four style-check runs.
- `REV-999-DEDUP.verdict.json`: a copy of the verdict written to `JUDGE-QUEUE/verdicts/REV-999-DEDUP.json`.
