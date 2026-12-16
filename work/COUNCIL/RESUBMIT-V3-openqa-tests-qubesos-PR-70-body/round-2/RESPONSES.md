# RESPONSES: RESUBMIT-V3-openqa-tests-qubesos-PR-70-body, round 2 (prose)

Author of these responses: Claude Opus 5.5 (lane RESUBMIT-V3-openqa-tests-qubesos), 16 Dec 2026. Input: `PR-70/body-round2.md` (round 1's cut text with the changes in round 1's RESPONSES.md), with `PR-70/FACTS.md` and `PR-70/prose-round2-note.md` as context. Critic: GPT 6.3 Astra (cut: 7 cuts applied, 0 not found; reader: lead restated). RESULT: clean.

Final text: `PR-70/body.md` (sha256 `35da31398e414da1839cf3a770908c875cca46b0620f6a0a62a717e73abb6e5a`), this round's cut text with the one change below.

## Cuts

Taken, 6 of 7: cuts 1, 2, 3, 5, 6 and 7. I checked each against the proof page, and each keeps its claim. Cut 5 says the API queued `comment 2`: the state file the API writes holds that comment (`{"repo": ..., "comment": {...}}`), so it stays accurate.

Rejected, 1 of 7: cut 4, which split "On `main` and after reverting the fix, three crafted archives got HTTP 200 and exposed server files, and two more left a partial build behind." into two sentences. Reason: the testing fold then has six sentences. The 15 Dec standard allows three to five, plus the link to the full logs. The sentence stays as round 2 reviewed it, so the fold has five sentences and "Full logs: PROOF_URL.".

## Sentences the reader skimmed (answer 6)

1. "The API published symlinks to `/etc` and openQA's configuration files unchanged.": kept. It is the second half of what was shown (security grounds), and it explains why the fix refuses every other symlink, not only a symlinked `repo`.
2. "Modes now come from the service umask.": kept. It is the behaviour change, and the next sentence ("With the default umask 0022, ...") rests on it.
3. The disclosure sentence: stays, as the round requires.

## The reader's other answers

- Answer 5 (confirm that an author controls the archive; check whether a repository needs executable files, kept times or other symlink layouts): the text marks the control as an inference ("I expect"), and the proof page gives its evidence and says no pull request was opened. The modes and times change is visible. The six real archives on the proof page have no symlinks other than the two Arch ones. In each of them every directory has mode 0755 and every file 0644 (`real-archives.log`), the modes that umask 0022 gives. Nothing to change.
- Answer 7 (whether the test started from a pull request or from a supplied archive; which real repository the regression check used): the fold says GitHub and GitLab were local stand-ins, and the regression fold names the qubes-core-qrexec job. Nothing to change.

## Checks on the final text

- `style-check --kind pr-body --repo QubesOS/openqa-tests-qubesos --title "api: refuse unexpected symlinks in a repo artifact [sec:low]"`: 0 failures, 0 warnings (`PR-70/style-body.txt`).
- `render_md.py --check`: 0 errors, 0 warnings (`PR-70/render-check-body.txt`).
- Each of the 57 non-empty lines in the 9 code blocks appears verbatim in the published logs (`before-main.log`, `after-fix.log`, `reverted.log`, `function-check/result.md`) or the proof README.

No third round: the only difference from this round's cut text is one sentence that this round's cut critic and reader saw in its input.
