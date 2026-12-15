# Plan: publish the audit of qubes-builderv2's job graph, caches and CI in the tracker

Base: tracker 57913c40 for rounds 1 and 2, now fast-forwarded to the tracker HEAD (BASE.txt). Writers: Claude Fable 5.2
(the pages and the round-1 revisions), Claude Fable 5.1 (round-2 revisions and the stand-in page), Claude Opus 5.5
(corrections before round 3; the writer gate moved the lane off Fable). Nothing here is sent upstream.

## Problem

The audit has one security finding (in the openQA trigger API, not in the builder), two builderv2 hardening
notes, one refuted lead and a list of clean surfaces. None of it is in the tracker. The verifier corrected the
finder (its fix was rejected, the evidence moved from a harness to a real openQA instance), an independent review
narrowed two of the verifier's statements, and a later lane wrote the fix that will be sent.

## What every claim was checked against

- Raw logs of the finder and the verifier, read in full, and the logs of the later review and implementation lanes.
- The code at the audited commits, fetched here: qubes-builderv2 12fc331b, qubes-builderv2-github 4d5630ed,
  qubes-continuous-integration 47b178b8, openqa-tests-qubesos 75ca7bdb, qubes-linux-utils a760ba7c.
- My own re-runs on those commits: the two builderv2 unit checks, the finder's list-deps patch, the validator's
  unit test, `git apply` of the fix on 75ca7bdb (tree e407fbde), and the proof's function-level check against the
  fixed and the unfixed file.
- docs/submissions.md, the hourly GitHub snapshot and the JUDGE-QUEUE for the submission state: the fix for
  finding 1 is QubesOS/openqa-tests-qubesos#70 (opened 14 Dec 22:02 UTC, tree e407fbde, no comment or review in the
  snapshot of 15 Dec 09:56 UTC); no PR or issue exists for findings 2 and 3, which stay in the tracker.

## Decisions

1. Pages: one advisory (finding 1), one audit notes page (findings 2 and 3, corrections, the refuted lead, clean
   surfaces), five new proof folders, and links to the published proof folder of the fix.
2. Advisory folder and name: `advisories/02-outside-threat-model-worth-fixing/75-LOW-openqa-trigger-api-repo-artifact-symlinks.md`.
   Folder 02, because the component is a QubesOS repository (not a third-party project, so not folder 04) and the
   finding is about project infrastructure, not an installed Qubes OS (so not folder 01). LOW follows the
   `sec:low` verdict of the independent review. Number 75: the next free number at the base is 66, but twelve
   findings lanes write advisories at the same time. At 21:1x UTC lanes FINDINGS-EXP-U32, -U38, -U41 and -U49
   held 66, 67 and 68 in their trees (68 had been my first choice at 20:27 UTC), and five more lanes had not
   chosen yet. 75 stays clear of the numbers they will take one by one. If it is taken when the patch is
   applied, the file can be renumbered: SUMMARY.md lists every place that names it.
3. Finding 1's proof folder: the implementation lane prepared `proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/`
   for its PR, with a README by Claude Fable 5.2 and the newest end-to-end run. Options: (a) a second folder with
   my own README for the same runs (a duplicate that the PR's publisher would then overwrite); (b) no folder and a
   link that stays dead until the PR is posted; (c) the same folder, byte for byte. Chosen in rounds 1 and 2: (c).
   Since then the folder was published with PR #70 (tracker commit 4c136ed6, with a newer README), so the patch no
   longer carries a copy and the pages link the published folder. That is option (c) without the copy.
4. The audit's own runs for finding 1 (the finder's harness, the verifier's run with Apache, the two fixes that
   were not sent) are a different tested claim: they back the corrections on the audit page. They get one folder,
   `proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks-audit-runs/`. The reviewer's second function
   check and the trimmed variant of the second fix stay out: nothing on the pages rests on them.
5. Findings 2 and 3 get one folder each. The original check scripts were not kept, so each folder has a small
   script I wrote and ran on the audited commit, its output, and the verifier's log (its part for that finding).
6. The refuted lead gets its own folder (bare-metal log, the validator's test run). The existing folder
   `proofs/QubesOS__qubes-builderv2__copy-out-isolation/` belongs to PR #274 and is not edited: documentation
   lanes are rewriting existing proof pages right now, and my patch adds files only.
7. Clean surfaces: only statements I could match to the code at the audited commits go on the page, each marked
   as source reading. The cache table is cut to the columns I checked.
8. Scrub of raw files: `perf3bm` becomes `bare-metal host 2` and `qubes-lab-aws2` becomes `lab host` (the same
   strings the tracker's publishing tool uses), the lane name in three log labels becomes a plain word, the test
   qube `e2e-exp-u46-cage` becomes `build-cage`. Nothing else changes; boot IDs stay, as in the other proof logs.
   Two logs are renamed so that file names carry no internal word. Each README lists its replacements.
9. No new patch is written here. The finder's list-deps patch is published as tested, with the verifier's
   objection (it also rejects `python3:any`), which I confirmed.
10. Council: prose rounds on the Markdown pages (advisory, audit page, five READMEs), with an evidence index as
    context. The published folder of the fix had its own council in the implementation lane and is context only.
    Round 3 names Claude Opus 5.5 as author, because it made the last corrections.
11. Layout: the pages must read on a phone. Tables keep two columns and no long unbreakable code; the audited
    repositories, the fix results and the copy-out cases are lists. Checked with render_md.py at 390 px.

12. The allow-list check (round 2): the advisory reads `USER_ALLOWLIST` from the environment of the running
    service, because a line in `/etc/default/gitlab-api` can be commented out, empty, or not loaded yet. The command
    was tried on a transient systemd unit that loads an environment file the same way; that run gets its own proof
    folder, `proofs/QubesOS__openqa-tests-qubesos__user-allowlist-check/`, so that the advisory can link it.

13. Round 4 was clean with two valid critiques (Gemini 4 Neon and Gemini 4 Carbon); GPT 6.3 Astra and the
    Anthropic slot gave no answer. Two of Neon's non-blocking points were wrong facts (the CI credential sentence
    and the stage that reads the chroot cache), so all of its points were fixed, by Claude Opus 5.5, and round 5
    judges the changed pages with the delta as context. The tracker base is now `dc221b98`.
14. Round 5 (valid critiques from GPT 6.3 Astra and Gemini 4 Neon; Gemini 4 Carbon timed out) blocked on one
    sentence of the list-deps README that had been there since round 1: it said `is_safe_dep()` keeps paths out,
    while the builder accepts file paths on purpose. That point and every non-blocking one were accepted and
    fixed. Round 6 is the one arbiter round that the council skill allows after round four: it asks whether each
    fix resolves its point the way the maintainers would want.
15. Round 6 (first run incomplete at 13:39 UTC because aws2 had reached its cap of 128 inotify instances; re-run at
    13:44 after the cap was raised) blocked on one point that a round-5 fix had brought in: the label branch of
    the trigger API was overstated. The arbiter round is followed: that point and Neon's two non-blocking points
    are fixed. Round 7 judges the final text, so that the delivered text is exactly what a council round saw.
16. Round 7 was clean (all three critics ready). Two non-blocking points were fixed: the advisory named "the two
    calls" without saying where the second one is, and the audit page left the HTTP 400 answer of the label
    branch implicit. Round 8 judges that text; after it, the text is not changed again unless a critic shows an
    error.

## Left out

Existing index pages (README.md, advisories/README.md, proofs/README.md, WORKAROUNDS.md): the documentation lanes
add the links.
