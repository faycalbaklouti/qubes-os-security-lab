# PLAN: QubesOS/qubes-anaconda-addon#30 under the 15 Dec standards

Written by Claude Opus 5.5, 16 Dec 2026, before the body was generated.

## Problem

Unticking "Automatically accept USB keyboard" in the graphical initial setup has no effect, so dom0 keeps accepting the USB keyboard of sys-usb (`[sec:mid]`, QubesOS/qubes-issues#11408). The PR's one commit fixes it. What doesn't meet the 15 Dec standards is the text: the body has 485 visible words, with testing narration in the visible part and full traces in the folds. The disclosure is the old bare line, and the proof page has no per-step model list.

## Code options

1. Keep commit `10761f1d` as it is (tree `51f5b225`): one statement in the function that owns the state, in the idiom of the mouse line above it. Trade-off: none found; the 12 Dec end-to-end proof covers these exact bytes.
2. Rewrite `apply()` as a loop over `bool_options`, like the text-mode spoke. Trade-off: it touches a dozen lines that aren't the bug, and the GUI widgets don't map one to one onto option names.
3. Add text-mode parity, or repair already installed systems. Trade-off: each is a separate change (a missing feature, or a one-time manual fix), so it stays out of this PR.

Maintainers' preference: option 1. The guide records 1-file, single-purpose commits (median 1 file per commit), and the code skill rules C3.1-C3.3 ask for the smallest change in the owner. No maintainer asked for anything on this PR.

Tests: the repository has no test suite or fixtures, so there is no test commit to split out. The one commit passes the repository's CI (GitLab pipeline 3190551200).

## Text options

1. Regenerate the body with `prose_writer.py` from FACTS.md, the diff and three recent maintainer-written, merged PR bodies of this repository (#26 by ben-grande, #25 by marmarek, #23 by ben-grande). The visible part holds the security grounds (attacker, boundary, precondition, what was shown), the cause and the change, and the one behaviour change a reviewer needs (greyed-out box saves as off). Testing goes into the bold "Testing and verification" fold in three to five sentences, with one plain fold of decisive lines from logs 44, 45 and 46. Then `Fixes`, then the one-sentence disclosure.
2. Edit the current body down by hand. Trade-off: the 15 Dec rule says regenerate from facts and the final diff, not append or trim (D2.9), and the writer must be a clean context.
3. Use the commit message alone as the body, as the writer card allows for one-commit PRs. Trade-off: a `sec` item needs the four security grounds in its first lines (D4.1, user 14 Dec), and the commit message doesn't carry them.

Maintainers' preference: option 1. In this repository merged bodies are short plain paragraphs with an issue line (guide section 6: median 11.5 words, 0 headings, 19 of 26 reference issues). marmarek's 15 Dec steer puts testing into its own bold spoiler and keeps the visible part to what and why for the package maintainer.

## Proof page

The proof at tracker `608db4e1` still holds: the patched RPM's spoke file is the PR head's file (sha256 `b47816b7...`). But the page lacks the per-step model list, and it fails `style-check --kind issue` on lab-host names and KSM wording. `publish_proof.py` replaces a folder as a whole. So the plan is to copy the whole published folder unchanged into `proof-for-publish/QubesOS__qubes-anaconda-addon__usb-keyboard/` and rewrite only its README.md, keeping every fact, hash and trace line. The body links the new README through PROOF_URL.

## Councils

- `RESUBMIT-V3-anaconda-addon-PR-30` round 1: `--kind shape` on tree `51f5b225`, the last review of the code.
- `RESUBMIT-V3-anaconda-addon-PR-30-body` round 1 (2 and 3 only if the reader can't restate the lead): `--kind prose`, cut-only plus reader test, on the writer's text with the disclosure sentence appended.
- No plan round: the code stays, and the shape round reviews it; the text plan above follows the writer card and the 15 Dec brief.

## Decision

Code option 1 (keep, `pr-keep`), text option 1, and the proof README rewrite in place.
