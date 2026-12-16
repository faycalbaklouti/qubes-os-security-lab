# RESUBMIT-V3-anaconda-addon: summary

Lane dir on the lab host: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-anaconda-addon/`. Writer: Claude Opus 5.5, the writer gate's choice while Claude Fable 5.2 access is constrained; all 100 assistant messages of this lane's transcript up to this summary are `anthropic/claude-opus-5-5`.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-anaconda-addon#30](https://github.com/QubesOS/qubes-anaconda-addon/pull/30) `[sec:mid]` | keep: the code is the change I would write (one statement in the function that owns the state, in the idiom of the mouse line); see `PR-30/DECISION.md` | one commit, `10761f1d` on `main` `d19b7de`, tree `51f5b22529273bfb2925b467ab387565e5f9703c`; nothing to split, because the repository has no tests | 1 file changed, 3 insertions(+) before and after (same commit) | no test suite or fixtures in the repository; GitLab pipeline 3190551200 passed (sources, build, install, repro for host-fc41); `py_compile` clean; shape round ship | end-to-end proof of 12 Dec still holds (the patched RPM's spoke file is the PR head's file byte for byte); README rewritten with the per-step models, to publish from `proof-for-publish/QubesOS__qubes-anaconda-addon__usb-keyboard/` | `JUDGE-QUEUE/items/RESUBMIT-V3-anaconda-addon-PR-30.json` (`pr-keep`, no bundle, no `reply_file`, no `title_file`) |

## Proof folder to publish

- `proof-for-publish/QubesOS__qubes-anaconda-addon__usb-keyboard/` as `proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/`, the same name as the published folder. `publish_proof.py` deletes the folder before copying, so the lane copy holds all 43 files of the published folder byte for byte and changes only README.md (sha256 lists compared on the lab host; the publisher's dry run copies 1,105,948 bytes, nothing scrubbed or skipped). The body's `PROOF_URL` is that README's permalink.
- README.md written by Claude Opus 5.5 (this lane). It keeps every hash, version, command and trace line of the 12 Dec page. It adds the 16 Dec re-check, the CI pipeline, links to every screenshot and log, the three code-only points the body states, the per-step `Models used:` line and the disclosure sentence. It drops the cloud provider name and the host kernel version (checker FAIL `internal`) and an internal kickstart disk label.
- `style-check --kind issue` on the old README: 5 failures, 40 warnings. On the new one: 0 failures, 3 warnings (answered below).

## Models, per step (from the records named)

| Step | Model | Record |
|---|---|---|
| Finding (30 Nov, DOM0-REM-01) | a source-audit lane configured for Gemini 4 Carbon; the model that answered isn't recorded | tracker `verification/adversarial-review/02-gemini-carbon-remaining-dom0-code.md`, first commit `ac8aa9f5`; RESUBMIT-ATTRIB names no finder |
| Patch `10761f1d` (12 Dec) | Claude Opus 5.5 | RESUBMIT-ATTRIB `attribution.json` (session JQ23-I3, 4 messages, all `anthropic/claude-opus-5-5`) |
| Patch written again from `main`, same bytes (14 Dec) | Claude Fable 5.2 | lane RESUBMIT-CODE-anaconda-addon `NOTES.md` and `PR-30/DECISION.md`; its transcript is on aws4, which didn't answer ssh at 03:2x UTC, so its model mix wasn't re-read |
| End-to-end runs and the first proof README (12 Dec) | Claude Opus 5.5 | RESUBMIT-ATTRIB (session I3-e2e, 295 messages, all `anthropic/claude-opus-5-5`) |
| Answer in the review thread (12 Dec) | Claude Opus 5.5 | RESUBMIT-ATTRIB (lane R2) |
| Security-grounds edit of the PR body (14 Dec) | Claude Opus 5.5 | RESUBMIT-ATTRIB (SEC-GROUNDS-20261214) |
| Shape review of tree `51f5b225` (15 Dec) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (in the Fable 5.2 slot), all ship | `COUNCIL/RESUBMIT-CODE-anaconda-addon-30/round-1/SUMMARY.md` |
| Decision, checks of the unchanged branch, FACTS.md, PLAN.md, push.md, proof README, disclosure sentence, restorations, queue item (16 Dec) | Claude Opus 5.5 | this lane's transcript, no fallback |
| Shape review of tree `51f5b225` (16 Dec) | GPT 6.3 Astra (actual `gpt-6.3-astra`), ship | `COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30/round-1/SUMMARY.md` |
| PR description (16 Dec) | Claude Opus 5.5 (`prose_writer.py`, clean context, `MODEL.txt`: `claude-opus-5-5`); cuts and reader check by GPT 6.3 Astra in two rounds | `/srv/prose-writer/RESUBMIT-V3-anaconda-addon-PR-30/MODEL.txt`, `COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30-body/round-1..2/SUMMARY.md` |

No Gemini model wrote anything that ships from this lane. The finding's first-pass text named the missing statement; the submitted code is Claude's (Opus 5.5, then Fable 5.2 from `main` with the same bytes). The body ends with the one-sentence disclosure; the proof README carries the per-step `Models used:` line.

## Council record

- `COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30/round-1` (shape, removal-only, tree `51f5b225` in `TREE.txt`): `RESULT: clean`, `VERDICT: ship`, 0 blocking points; five observations answered in `RESPONSES.md`, no change.
- `COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30-body/round-1` (prose, cut-only plus reader): `RESULT: clean`. Revised and sent to round 2 because the cut text's testing fold had seven sentences and one cut turned an untested case into what read like a result (`RESPONSES.md`).
- `round-2`: `RESULT: clean`. Final `PR-30/body.md` is its cut text with two security-grounds wordings restored and two skimmed sentences deleted (`RESPONSES.md`).
- No plan round: the brief's keep path has the shape round as the last review of the code, and `PR-30/PLAN.md` records the options and the maintainers' preference with evidence.
- Writer runs: the first hung and hit `prose_writer.py`'s 1800 s limit; the second said "can type into dom0" (not shown) and was not used (`PR-30/body-writer-1.md`); the third, with a `--task` line, is the text that went to the council (`PR-30/body-writer.md`).

## Checker warnings and their answers

- Body (`PR-30/logs/style-pr-body.txt`): 0 failures, 1 warning. W12, two possessives in "When sys-usb's keyboard connected, dom0's qrexec log showed it allowed to dom0.": kept, because it is the restored what-was-shown sentence as the writer wrote it and both possessives name qubes, which W12 allows.
- Commit message (`PR-30/logs/style-commit-msg.txt`): 0 failures, 0 warnings.
- Shape (`PR-30/logs/style-shape.txt`): 0 failures, 0 warnings; tree `51f5b225`, 3 changed non-test lines.
- Proof README (`PR-30/logs/style-proof-readme.txt`): `models-line`: this is the proof page, where the per-step list belongs. S11 and S6 on the `Models used:` line: the checker accepts model names only on that one line, so the list stays one line, and the dates in parentheses say which session did each step.

## Final check (qubes-code-quality C8; the signature row is the judge's)

| # | Result |
|---|---|
| 1 | guide read at 01:51:13 UTC (`NOTES.md`); no edit in the repository |
| 2 | demonstrated security issue (`sec:mid`, end to end); no unanswered review; QubesOS disclosure rule followed; not retired or issue-first; no duplicate (`dup-check.txt`) |
| 3 | `main` `d19b7de` is the base and the source of the tested stock file (sha256 `7935a4e0...`) |
| 4, 5 | owner note and duplication counts in `PR-30/DECISION.md` (`self.qubes_data.allow_usb_keyboard =`: 0 places on base, 1 on head) |
| 6 | shape round raised nothing to change; shortstat the same before and after |
| 7 | 3 changed non-test lines, one statement |
| 8 | no linter or tests in CI; CI build, install and repro passed; `py_compile` clean; no packaging change |
| 9 | no fixtures in the repository; the live stock and patched runs are the before and after arms (the reverted tree is `main`'s file) |
| 10 | built as shipped (RPM) and run on a fresh 4.3.2 install: stock, patched, and patched with the box left ticked |
| 11 | commit-msg 0/0; one commit, no trailers |
| 12 | shape review by another family: ship for `51f5b225`; shape check 0 FAIL, 0 WARN |
| 14 | nobody asked for a change; the diff didn't grow |
| 15 | n/a |
| 16 | body passed D6 and `style-check` (0 FAIL; WARN answered above) |

## Follow-ups, not queued by this lane

- Companion item `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408` (issue-edit, another lane): its trace fold shows `$ rpm -q ...` and `$ journalctl -b | grep ...` lines, but the published logs are script output with `##` headers. A judge may want those lines quoted as the logs print them.
- Tracker notes of the 15 Dec lane still stand and stay in the tracker (non-security): the text-mode initial setup has no keyboard option, and systems installed before the fix keep `allow` (a WORKAROUNDS candidate that needs its own end-to-end check).
- Tooling: `prose_writer.py` retries on another route when a run returns no text, but a hang raises `TimeoutExpired` after 1800 s without trying the second route.

## Resources

No VM, qube, lab or lock was started or taken by this lane. GitHub data came from the snapshot (taken 00:55 and 03:03 UTC) and anonymous `git ls-remote`/`git clone`; no GitHub API call. GitLab's public API gave the CI record.


## Revision of 16 Dec: one-line statement (fepitre's review)

fepitre (maintainer) asked on 16 Dec 12:58 UTC, in review comment 4946199391 (ryrona2's thread on qubes_os.py line 759): "Please amend or add black lint job like other repos but definitively as different PR when it comes to reformatting." This repository doesn't enforce a line limit, so the amend puts our statement on one line like its neighbours in `apply()` and changes nothing else. No black lint job: he wants reformatting in a different PR, and non-security PRs are stopped.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-anaconda-addon#30](https://github.com/QubesOS/qubes-anaconda-addon/pull/30) `[sec:mid]` | amend as asked: the statement joined to one line, nothing else | one commit, `675ffc75` (unsigned) on `main` `d19b7de`, tree `543bd61259c6f61196a34863846694f77c2e7501`, same message, author date kept; no test suite in the repository, so no test commit | 1 file changed, 3 insertions(+) -> 1 file changed, 1 insertion(+) | `ast.dump` identical at both heads (sha256 4fd127d8...); `py_compile` OK on every file; noarch RPM builds (Fedora 42 builder image, dist .fc41); commit-msg and shape checks 0/0; shape round ship | the 12 Dec end-to-end proof still holds (AST-identical tree); proof folder adds the section "The one-line revision of 16 Dec" with logs/50-52 and ast_check.py (47 files) | `items/RESUBMIT-V3-anaconda-addon-PR-30-oneline.json` (pr-revision) and `items/RESUBMIT-V3-anaconda-addon-PR-30-oneline-reply.json` (reply, in_reply_to 4946199391, depends_on the revision) |

- Body and title unchanged: no sentence in `PR-30/body.md` describes the wrapping (sha256 782adff5..., the posted body).
- Shape round: `COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30-oneline-shape/round-1`, GPT 6.3 Astra (actual gpt-6.3-astra), ship, 0 blocking; TREE.txt and RESPONSES.md written. Duplication count `self.qubes_data.allow_usb_keyboard =`: 0 on base, 1 on head.
- Reply: "Amended: the statement is on one line like its neighbours, and the PR reformats nothing else." plus `Written with AI assistance (amend and checks by Claude Opus 5.5, reply drafted by Claude Fable 5.1, both reviewed by GPT 6.3 Astra).` Written by prose_writer.py (MODEL claude-fable-5-1) with the qrexec#154 revision reply and "Done." as examples (a third example would have been made up, so I left it out). Round `COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30-oneline-reply/round-1`: clean, one cut ("now "), and the final text is the cut text byte for byte. style-check --kind reply: 0 failures, 0 warnings.
- Proof README: style-check --kind issue gives 0 failures and 3 warnings, the same three as before, all on the per-step models line (models-line, S11, S6); the page needs that line. The two FAILs in my first draft ("the judge", "shape review") were reworded.
- FACTS.md: "three lines as black wraps it" updated to the one-line form.

Models for this revision (this session's transcript, `anthropic/claude-opus-5-5`, no fallback): amend, AST check, py_compile, RPM build, push.md, proof README section, RESPONSES.md, queue items: Claude Opus 5.5. Reply text: Claude Fable 5.1 via prose_writer.py. Shape review and reply cut/reader round: GPT 6.3 Astra.

Comment-checker hook: it fired on `shape-inputs/head-gui_spokes_qubes_os.py`, a verbatim `git show` of the upstream file; the comments were already there, nothing was edited.
