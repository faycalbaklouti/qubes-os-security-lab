# PREJUDGE-20261216-1042-1

Judge: Claude Opus 5.5 (`claude-opus-5-5`, no fallback in this session). I wrote none of the judged code or texts. Nothing was posted, pushed or edited. No council round was re-run, no subagent was started, and nothing was created under `claimed/`, `held/` or `done/`.

skills loaded: qubes-description-quality, qubes-code-quality, qubes-submission-council (clear-human-communication rules in context) 2026-12-16T10:46Z

Final live read (anonymous API): 2026-12-16T10:55:32Z, GitHub snapshot `taken_at` 2026-12-16T10:33:46Z. All six PRs are open, on the heads the items name, with no human activity newer than the items.

| Item | Decision | Reason | style-check (body / commits / shape) |
|---|---|---|---|
| RESUBMIT-V3-core-agent-windows-PR-20-body | hold | The security grounds say Calculator and cmd.exe "both ran as Administrator". The proof page and its screenshot show only the cmd.exe window as Administrator, and Calculator (a UWP app) doesn't run elevated. Lane RESUBMIT-V3-core-agent-windows: correct FACTS.md, run prose_writer.py again and one cut-only round as `...-PR-20-body-r2`. In the same pass, fix the Testing-fold sentence that counts the quoted https URL and the over-4096-byte URL as non-URL requests. | 0 FAIL, 4 WARN / n/a (body edit) / n/a |
| RESUBMIT-V3-core-qrexec-2-PR-257 | post | Council complete: the orchestrator's keep decision (10:16Z) answers plan points 1-2, and round-3 RESPONSES.md now exists. The tree is babe5c6d, with the fix and the tests in separate commits. Body and title are the last cut text with only the proof link filled in. | 0 FAIL, 2 WARN / 0 FAIL (1 and 3 WARN) / 0 FAIL, 2 WARN |
| RESUBMIT-V3-desktop-linux-common-PR-83 | hold | Title round 2 has no RESPONSES.md. Its cut dropped "menu" although the title plan chose "tag only", the orchestrator said nothing else changes, and D6 row 11 asks for the commit subject. Lane RESUBMIT-V3-desktop-linux-common: write round-2/RESPONSES.md restoring "menu" (title = fix subject + `[perf:low]`) or stating why not, or the orchestrator accepts the cut title by name. | 0 FAIL, 3 WARN / 0 FAIL 0 WARN x2 / 0 FAIL 0 WARN |
| RESUBMIT-V3-desktop-linux-manager-PR-363 | post | One-line fix plus a separate test commit on the shape-reviewed tree f9766858. The body is the last cut text byte for byte, as the 09:42Z decision requires. marmarek asked for no change, and the body makes no security claim. | 0 FAIL, 2 WARN / 0 FAIL 0 WARN x2 / 0 FAIL, 1 WARN |
| RESUBMIT-V3-desktop-linux-manager-PR-365 | post | Owner fix (the existing metadata writer moved into the shared copy helper) with tests in their own commit on c99c7c8f. The body is the last cut text byte for byte and names the overlap with HW42's #361. | 0 FAIL, 4 WARN / 0 FAIL 0 WARN x2 / 0 FAIL, 2 WARN |
| RESUBMIT-V3-desktop-linux-manager-PR-366 | post | Escapes the four markup sinks, with tests in their own commit on f3968f9a. The body is the last cut text byte for byte and answers marmarta's request with the live run and screenshots. | 0 FAIL, 1 WARN / 0 FAIL 0 WARN x2 / 0 FAIL, 1 WARN |

## WARN answers

- PR-20 body: `lead` names `qubes.OpenURL`, the permission the attacker holds. W11 is the three scheme prefixes of the allow-list. Both S6 hits are on the one-sentence disclosure.
- #257 body: `lead` names the command and option the user types, which is the symptom. S6 is on semicolons in the Testing fold's cut text, which can't be edited after the cut.
- #257 commits: all S11 hits are the detector reading the option `--buffer-size` as a dash (false positive).
- #257 shape: `same-stmt` is there because the retry needs its own default assignment. `old-tests` counts 2 lines that add a `preexec_fn` parameter to the existing helpers.
- #83 body: T1 and W11 are on the cut critic's own sentences, and S6 is on the disclosure.
- #363 body: W12 is the cut text's wording, kept by the 09:42Z decision. S6 is on the disclosure. #363 shape `test-copy`: the test builds the page with the same setup as its neighbours.
- #365 body: lead, T1 and W12 are all on the cut text's first sentence, kept by the 09:42Z decision. S6 is on the disclosure. #365 shape: `size` 67 is the existing writer moved unchanged (30 lines removed in qui-clipboard). `prod-copy` flags the similar open/write lines of the existing helper.
- #366 body: S6 is on the disclosure. #366 shape `old-tests`: the 3 removed lines are the docstring, the `make_device` signature and a per-test description.

## Evidence

- Verdicts: `R/JUDGE-QUEUE/verdicts/<id>.json`, written through a temp file and renamed only after re-checking the body sha256, bundle sha256, tree_hash and title on the lab host (`install.py` here).
- style-check outputs and the commit messages checked: `style/` in this folder.
- Transcripts on aws2: RESUBMIT-V3-core-agent-windows 1772, RESUBMIT-V3-core-qrexec-2 1616, RESUBMIT-V3-desktop-linux-common 804 and RESUBMIT-V3-desktop-linux-manager 952 assistant messages, all `claude-opus-5-5`. lanes4 doesn't resolve; no item depends on it.
- Bundles: fetched into fresh clones of the upstream repositories. Every head tree equals `tree_hash`. Fix commits hold no test files and test commits only test files. Author and committer are faycalbaklouti noreply, with no trailers.

## Models used (this lane)

| Step | Model |
|---|---|
| all checks, verdicts, this summary | Claude Opus 5.5 (`claude-opus-5-5`), no refusal fallback |
