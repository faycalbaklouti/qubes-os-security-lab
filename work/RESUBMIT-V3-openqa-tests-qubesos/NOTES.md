# RESUBMIT-V3-openqa-tests-qubesos: lane notes

Lane model: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider anthropic). It is the writer chosen while Fable 5.2 access is constrained.

- skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T03:39Z
- guide read: openqa-tests-qubesos 2026-12-16T03:40Z (`qubes-code-quality/references/repos/openqa-tests-qubesos.md`, read at `75ca7bd`, the current `main`)

## PR #70

- PR head seen: `077adcd14c34e875e142e5c8c766977e427af154` (`git ls-remote` refs/pull/70/head and the fork branch, 16 Dec 03:43Z); base `main` `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`.
- Snapshot: `GITHUB-SNAPSHOT/QubesOS__openqa-tests-qubesos__70.json`, taken 2026-12-16T03:03:15Z: no comments, no reviews.
- Decision: keep (PR-70/DECISION.md).
- Code author checked in `/srv/lanes/EXP-U46-FABLE-PR/out.jsonl`: the four edits of `repo/api/gitlab_api.py` and the commit are `anthropic/claude-fable-5-2` messages.

### Duplication counts (C3.7)

`artifacts/download`: 2 places on base, 1 on head. `unzip`: 2 on base, 0 on head. The rename step ("get rid of 'repo' dir nesting"): 2 on base, 1 on head. `iter_content(chunk_size=8192)`: 2 on base, 1 on head. M is never greater than N.

### Mechanical checks on the branch

- `style-check --kind commit-msg`: 0 failures, 1 WARN: `'api:' is not among this repository's prefixes`. Answer: marmarek uses `api:` for this file in 10 commits on `main` (6e1b08e, b2e354d, 718080f, 4a652e3, 95d7fe9, 5efc906, 500d959, a2a47a4, 639e4c2, 3a7ab82), and in 500709b, which changed the same lines. The repository's guide lists `api:` among its prefixes. The checker's prefix list is incomplete, and the subject stays.
- `style-check --kind shape --git <checkout> --base origin/main`: 0 failures, 1 WARN: 73 changed non-test code lines (C3.1). Answer: 26 of them are the two removed copies that the helper replaces, and no smaller change fixes both effects (DECISION.md, "Why the code stays").
- `python3 -m py_compile api/gitlab_api.py`: ok on base and head. `pyflakes` 4.1.0 (venv, Python 3.12.3): the same single pre-existing warning on both (`job_details` assigned but never used).

### Review findings triage (C3.8)

No review on the PR. The rounds of this lane:

- Shape round 1 (`COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-shape/round-1`), GPT 6.3 Astra: `ship`, 0 blocking points, on tree `e407fbde`. Every point is answered in its RESPONSES.md, and nothing goes into a tracker item. Shortstat before and after: 1 file changed, 47 insertions(+), 26 deletions(-).
- Plan rounds 1 and 2 (`COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-plan/`), GPT 6.3 Astra: 3 blocking points, then 1, all about the text (test set-up out of the visible grounds, one fold per run, modes and times). All were accepted and applied in PLAN.md and FACTS.md. No third plan round: the skill decides after the plan round, and the prose round checks the text.

### Text

- Examples for the writer: PR #49 and #46 (ben-grande) and #51 (deeplow), the most recent merged bodies of maintainers and regular contributors that explain a change (`PR-70/examples/SOURCES.md`).
- `--diff` got `final.patch`, which holds the commit message and the diff, because the writer card says to start from the commit message of a one-commit PR.
- Writer run 1 (`body.writer.try1.md`, model claude-opus-5-5) copied an error from my FACTS.md: its "Before" fold said the run had queued another PR's command before each case, but in `before-main.log` only the first crafted case ran with a queued command. I fixed FACTS.md (and added "no semicolons") and ran the writer again, instead of editing its text.
- Writer run 2 (`body.writer.try2.md`, claude-opus-5-5): accurate, and every line in its code blocks is verbatim from the published logs. But `style-check --kind pr-body` failed it (`style-body.try2.txt`): FAIL security-grounds, missing attacker and boundary. The detector looks in the first two paragraphs for words such as "untrusted", "malicious" or "attacker", and "boundary" or "across"; its only match for what was shown was "no run tested it", the wrong claim. FACTS.md now asks for these words, for sentences under 30 words and for under about 220 visible words, and the writer ran a third time.
- Writer run 3 (`body.writer.try3.md`, claude-opus-5-5): style-check 0 FAIL, 1 WARN (W11). Its code blocks are verbatim. But three visible claims went past the evidence: the GitLab CI-configuration fact lost its scope ("in the three projects I checked"); it said 500709b dropped `zipfile` "because of those Arch links", while the commit says only that `zipfile` doesn't support symlinks; and it said "a check after `unzip`" misses the 0311 case, while the proof (`function-check/check-after-unzip.log`) shows it only for a walk with `os.walk()` (a `find` check that tests its exit status would refuse the archive instead). Its first sentence also stated the capability and hedged only in the next sentence. My FACTS.md also said only one of the three real archives carries the Arch symlinks: in `before-main.log` both qubes-core-qrexec and qubes-continuous-integration do. I added a "Required wording" section to FACTS.md and ran the writer a fourth time.
- Writer run 4 (`body.writer.try4.md`, claude-opus-5-5): style-check 0 FAIL, 2 WARN (W11, three code names in the cause sentence and in the 500709b sentence; `style-body.try4.txt`). It kept every required qualifier, and its code blocks are verbatim. But its testing fold said "both unpack versions gave the expected result on 59 archives". The check reports "0 not as expected with the patched code": `main`'s code published the crafted archives. That came from an ambiguous sentence in my FACTS.md, which I fixed, together with a concrete two-identifier rule for the two W11 sentences. Then the writer ran a fifth time.
- Writer run 5 (`body.writer.md`, claude-opus-5-5): taken. I read every sentence against the proof: the capability sentence is conditional ("If an untrusted pull request author controls the repo archive, ..."), the GitLab fact keeps "in the three projects I checked", 500709b carries only its own reason, the after-`unzip` check is named as a walk, and the function check is credited to the new helper only. All 9 code blocks are verbatim from `before-main.log`, `after-fix.log`, `reverted.log`, `function-check/result.md` and the proof README. Every number and fact in the visible text and the testing fold appears in the proof README (checked with a script). The lane added the disclosure sentence: `body-round1.md`. style-check: 0 failures, 0 warnings, 301 visible words, INFO items only (`style-body-round1.txt`). render_md.py --check: 0 errors, 0 warnings.
- The writer runs are not council rounds. The fact sheet changed between runs, and each run started in a clean context. I never edited a writer's text.
- Prose round 1 (`COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-body/round-1`, GPT 6.3 Astra): clean, 16 cuts, the reader restated the lead. I took 15 cuts and rejected cut 4, which made "`repo/`'s contents" (W12; style-check WARN on the cut text, none on the writer's sentence). I deleted the two 500709b sentences the reader skimmed (no required fact) and kept the disclosure. The result, `body-round2.md`, gets 0 failures and 0 warnings from style-check. It went to round 2 because it differs from the cut text, as RESUBMIT-V3-anaconda-addon did for PR #30.
- Prose round 2 (`.../PR-70-body/round-2`, GPT 6.3 Astra): clean, 7 cuts, the reader restated the lead. I took 6 cuts and rejected cut 4, which split a sentence of the testing fold and gave it six sentences (the standard allows three to five, plus the link). The two non-disclosure sentences the reader skimmed hold required facts (what was shown, the behaviour change), so they stay. Final `PR-70/body.md`, sha256 `35da31398e414da1839cf3a770908c875cca46b0620f6a0a62a717e73abb6e5a`: style-check 0 failures, 0 warnings, 251 visible words; render_md.py 0 errors, 0 warnings; all 57 non-empty code lines verbatim from the published logs or README. No third round: the only difference from round 2's cut text is one sentence that round reviewed in its input.
- Re-check before queueing (04:32 UTC): `main` 75ca7bdb and PR head 077adcd unchanged (`git ls-remote`); snapshot 04:07:35Z shows no comment or review; no queue item with this id.
- Hold fix 1, 16 Dec (Claude Opus 5.5): skills qubes-description-quality and clear-human-communication in effect from this lane's 03:39Z load, no compaction since the resume. PROOF_URL replaced with the proof README permalink (HTTP 200). style-check pr-body: 0 FAIL, 0 WARN. render_md.py --check: 0 errors. The models_step.py table is left for the orchestrator (the verdict file makes the tool skip the item). Item updated in place.
