# RESUBMIT-V3-Kicksecure-open-link-confirmation: summary

Writer and lane model: Claude Opus 5.5 (`claude-opus-5-5`, every assistant message in this lane's transcript). Fable 5.2 access is constrained; the writer gate picked Opus 5.5.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Kicksecure/open-link-confirmation#6](https://github.com/Kicksecure/open-link-confirmation/pull/6) `[bug:low]` | rewrite (small): the check moved into `preparation()`, the dead `--` hunk and the one-caller function dropped | 1 (`41ff6c8e`, tree `85d18851`), fix only; the repository keeps its tests in `org-ai-assisted/dist-ai` | `+24/-1` -> `+19/-1` | dist-ai suite 63/63, 5/5, 1/1 on base, old head and new head; container harnesses (8 argument cases, TemplateVM redirect); Qubes OS 4.3.2 three arms | `proof-for-publish/Kicksecure__open-link-confirmation__6-v3/` | `JUDGE-QUEUE/items/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6.json` (`pr-revision`) |

## What happened

- Duplicate check: only our own #6 and issue #5 exist (submissions.md, judge queue). The #5 body edit has its own item (`RESUBMIT-V3-ISSUES-other-4-open-link-confirmation-5`); nothing was duplicated.
- Decision (PR-6/DECISION.md): the old head added `reject_option_like_input()` with one caller and a `--` in `qubes_redirect()` that couldn't take effect. The new commit puts the same refusal in `preparation()`, which owns the input, and adds "For a file, use its absolute path." to the dialog. Every line was written in this lane.
- Council: round 1 plan (GPT 6.3 Astra, 5 blocking points, all answered: Firefox ESR wording, extra argument cases, matched dialog pair, legal checkbox left to the user); round 2 shape on tree `85d1885197c24e7147d31867289de7e482fe67f8` (ship); round 3 prose cut-only with reader test (clean; one behaviour-change fact restored: options passed on purpose, such as `--new-window`, are refused too). RESPONSES.md in every round.
- End to end on Qubes OS 4.3.2 (throwaway `whonix-workstation-18` qube, no net qube, Tor Browser; current upstream helper-scripts and msgcollector in all arms). Stock: `x-www-browser-rc=0`, `Name=olcv3_base` in profiles.ini. Patched: `NO_PROFILE_olcv3_head`, also for an option after a URL (exit 124 because the refusal dialog waits for OK until the harness timeout). Reverted: `Name=olcv3_revert`. Regression: a normal URL starts Tor Browser and the Confirm Open dialog is unchanged. Three full-screen screenshots, checked by eye.
- Lab notes: the main lab's dom0 sat at the login greeter (no GUI session), so the run moved to e2e1-lab2 (logged-in session). Two earlier attempts were void (a dpkg timeout, then no display) and aren't on the proof page. Every qube I created (`olc6v3-ws` on both labs) is removed, and the work files on both dom0s are deleted.

## Models used for each step (for the judge's model table)

| step | model |
|---|---|
| finding | unknown (attribution.json after DEEP-ATTRIB) |
| verification | Claude Opus 5.5 (this lane); the 13 Dec run on the old head (Gemini 4 Carbon, L5b) is superseded |
| code | Claude Opus 5.5 (this lane); the replaced commit was Claude Opus 5.5 for 14 of 16 lines |
| review | earlier: unknown; this council: GPT 6.3 Astra (plan, shape, prose rounds) |
| text | Claude Opus 5.5 (prose_writer.py and lane edits), cut by GPT 6.3 Astra; proof README Claude Opus 5.5 |
| kind judgement | unknown for the original tag; `[bug:low]` kept unchanged by Claude Opus 5.5 |

## Style-check WARNs answered

- Commit message: 0 FAIL, 0 WARN.
- Shape (`--kind shape`): 0 FAIL, 3 WARN (`prod-copy`, `same-stmt` x2). They point at the script's own error-dialog idiom: each error site sets `title`/`msg`/`question`/`button` and calls `generic_gui_message.py`, and there is no helper (blockquote line 4 places on base, 5 on head; error dialogs 8 on base, 9 on head). A helper would refactor eight call sites beyond this bug.
- Body (`--kind pr-body`): 0 FAIL, 1 WARN (W11 on the sentence naming `xdg-open`, Python's `webbrowser` and `qubes.OpenURL`; those three names are what a maintainer checks).
- Proof README (`--kind issue`): 0 FAIL, 0 WARN.

## For the judge

- The org's PR template has a "Legal agreements accepted" checkbox. The body leaves it out (the account owner's statement); ask the user.
- Not done: the rendered check of the proof README (`/srv/lanes/tools/render_md.py` fails on aws2: `mdit_py_plugins` missing).
- KSM was on at the outer KVM host of the Qubes run (in `environment.txt`; the checks are functional).

## Tracker follow-ups (non-security, no submission)

- A dist-ai test for the new refusal (`org-ai-assisted/dist-ai`, `usr/share/open-link-confirmation-tests/`) would let the repository's CI cover it.
- When a dialog of the script is killed, the ERR trap opens an "open-link-confirmation bug" dialog (`pkill-dialog-check.sh`); this is the base behaviour, not a regression, and only a note.

## Hold of 16 Dec answered (body-r2)

The pre-judge held the item because the final body had a clause about browser options passed on purpose (`x-www-browser --new-window <url>`) that no critic had reviewed and no run had shown. I followed ORCHESTRATOR-DECISIONS.md (2026-12-16T12:03Z):

- Run: I added one case, `--new-window https://example.org/`, to the container argument harness. It ran on the same `debian:trixie` image with the same base and revision trees (commit `41ff6c8e`, tree `85d18851`). On the base, the stand-in browser gets `[--new-window] [https://example.org/]` and the exit code is 0. With this commit the exit code is 1, the browser isn't called, and the `Link Confirm Open ERROR` dialog appears. On the proof page, `logs/argument-cases-container.log` now has 8 cases and `argument-cases-harness.sh` has the new case. The README table says 8 cases. `check-ignore` printed nothing for any file. The 7-case log and the old body, FACTS.md, proof README and queue item are kept in `PR-6/prev-r3/`.
- Text: FACTS.md has the fact and the run. `prose_writer.py` (claude-opus-5-5) regenerated the body (`PR-6/body-writer.md`). I edited it before the round: trailer order, the testing fold, the Qubes decisive-lines fold and a new container fold for `--new-window`, and the disclosure sentence. Then one cut-only round ran: `COUNCIL/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6-body-r2/round-1`, GPT 6.3 Astra, 8 cuts, reader clean, RESPONSES.md written. `PR-6/body.md` is that round's `cut-body.md` byte for byte (sha256 `504810f0...`), with nothing restored. The plan note is `PR-6/PLAN-body-r2.md`.
- Unchanged: the code, the commit, the bundle, the tree and the title, so plan round 1 and shape round 2 still apply.
- Style-check on the final body: 0 FAIL, 3 WARN. The `lead` WARN fires because sentence 1 names `-`. This is the behaviour itself, and the sentence names no file or function. The two W11 WARNs: line 3 names `xdg-open`, Python's `webbrowser` and `qubes.OpenURL`, which are the three callers a maintainer checks. Line 5 names `preparation()` and the dialog title, which a reviewer looks for in the diff. The cut round kept both sentences. Proof README (`--kind issue`): 0 FAIL, 0 WARN.
- For the judge: the proof folder changed (README, harness, container log), so publish it again before PROOF_URL is replaced.

| step (body-r2) | model |
|---|---|
| `--new-window` run, FACTS.md, proof README update, pre-round edits, RESPONSES.md | Claude Opus 5.5 (this lane, `PI_MODEL=claude-opus-5-5`) |
| body regeneration | Claude Opus 5.5 via prose_writer.py |
| cut and reader round | GPT 6.3 Astra |
