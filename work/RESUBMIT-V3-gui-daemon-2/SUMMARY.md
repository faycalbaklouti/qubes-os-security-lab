# RESUBMIT-V3-gui-daemon-2: summary

Lane: rework of our open PRs QubesOS/qubes-gui-daemon#200, #201, #191, #195 and #196 to the standard of 15 Dec 2026. Writer: Claude Opus 5.5 (the writer gate's choice; Fable 5.2 constrained, Fable 5.1 didn't answer). This lane's transcript has 771 assistant messages, all `claude-opus-5-5`, with no refusal fallback (`/srv/lanes/RESUBMIT-V3-gui-daemon-2/out.jsonl` on aws2). Every critic round ran on GPT 6.3 Astra (`gpt-6.3-astra`).

| PR | keep or rewrite | commits | diff before → after (vs base) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #200 `[bug:mid]` | rewrite: abort fix and leak fix, coalescing dropped | 2 (`93966b43`, `eb8b39e4`) | 65+ 45- → 15+ 7- | no C harness in the repository; every commit builds with -Werror, 0 warnings; bare-metal run of this tree (15 Dec) reused, traced to this tree by the tested RPM's `.text` | `proof-for-publish/QubesOS__qubes-gui-daemon__200-revision/` | `JUDGE-QUEUE/items/RESUBMIT-V3-gui-daemon-2-PR-200.json` (pr-revision, tree ef5f0f0a) |
| #201 `[bug:mid]` | keep the design; code written again; three comments reworded (same machine code); new messages | 2 (`54984bbb`, `3dfd414a`) | 18+ 16- → 18+ 16- | builds with -Werror, 0 warnings; `.text` of qubes-guid equals the tested head's; earlier lock-screen frames and the 15 Dec stacking run reused | `proof-for-publish/QubesOS__qubes-gui-daemon__201-stacking/` + tracker 135db2a4 `xfce4-screensaver-popups` | `...-PR-201.json` (pr-revision, tree ad887d7d) |
| #195 `[bug:low]` | rewrite to the plain `optional { require { } }` form; same compiled module | 1 (`98e11393`) | 13+ 6- → 12+ 6- | RPM builds, CIL identity (153b6ebf) with the tested module; dom0 install run of this tree (15 Dec) reused | `proof-for-publish/QubesOS__qubes-gui-daemon__195-revision/` + tracker c2ab57bd `195` | `...-PR-195.json` (pr-revision, tree 6b441e87) |
| #191 `[bug:low]` | rewrite to one line on current main | 1 (`29b5a2e8`) | 22+ 24- → 1+ 1- | new bare-metal run, 16 Dec: main, this tree, main again; normal start | `proof-for-publish/QubesOS__qubes-gui-daemon__191-revision/` | `...-PR-191.json` (pr-revision, tree 4e9650aa) |
| #196 `[bug:low]` | keep (code written again, identical tree); new message | 1 (`d14b8cb2`) | 21+ 11- → 21+ 11- | builds with -Werror; new run on real hardware, 16 Dec (right entry on desktop 2, main exits); 12 Dec bare-metal proof reused | `proof-for-publish/QubesOS__qubes-gui-daemon__196-revision/` + tracker 135db2a4 `196` | `...-PR-196.json` (pr-revision, tree be36f272) |

No PR changes a test file: the repository has no C test harness (guide, section 3), so there was nothing to split into test commits. No commit touches Python, so CI's black check and the microphone tests are unaffected.

## For the orchestrator

- **Withdrawal recommended by the critics for #191 and #196.** The plan critics (and lane w2a on 15 Dec) recommend closing #191 and #196 under C0.2/C0.4: found by code analysis, no user report, no known way to hit them in normal use (#191 needs a dom0 user passing `-p ...=c:`; for #196 no window manager is known to produce the state). This lane prepared both revisions because the brief lists them and the user's 16 Dec rule brings already submitted PRs to the standard. Whether to push or close them is your call; the items say so in `notes`.
- **perf2bm's package lock is held by an orphan.** `python3 /root/e2e/RV3CA3-1006/bin/rec.py` (lane RESUBMIT-V3-core-admin-3) still holds `/root/e2e/LOCK` after that lane logged END and "LOCK released" (07:08 and 07:17 UTC). I didn't touch it. It blocked this lane's #196 run, so that run used no package swap, and RESUBMIT-V3-desktop-linux-manager was queued behind it.
- **The w2a and w2b code was not reused.** Those lanes' transcripts aren't on aws2 (`ssh aws4` didn't answer), so every line was written again in this lane. Their decisions and proof runs were reused where the tree (or, for #200 and #201, the machine code) matches.

## Proof folders to publish

All under `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-gui-daemon-2/proof-for-publish/`, READMEs written by Claude Opus 5.5 in this lane:

- `QubesOS__qubes-gui-daemon__200-revision/`
- `QubesOS__qubes-gui-daemon__201-stacking/`
- `QubesOS__qubes-gui-daemon__195-revision/`
- `QubesOS__qubes-gui-daemon__191-revision/`
- `QubesOS__qubes-gui-daemon__196-revision/`

No file name matches the tracker's .gitignore: `git check-ignore -v` matched only the `!proofs/**/*.log` re-include rule. No binary files. `style-check --kind issue` gives 0 failures on each README; the warnings are long or dense method sentences about scripts and package names (W11, S6, S11, W12; `style-proof-readme-*.txt`), left as they are on proof pages.

## Model record (steps)

See each item's `models` field. In short:

| Step | #200 | #201 | #195 | #191 | #196 |
|---|---|---|---|---|---|
| finding | unknown | a person (#10465) | people (#10373) | Gemini 4 Neon | unknown |
| verification | Claude Opus 5.5 (w2b 15 Dec, L2 12 Dec; binary match here) | Claude Opus 5.5 (IF9, w2b; `.text` match here) | Claude Opus 5.5 (w2a 15 Dec, L2 12 Dec; CIL match here) | Claude Opus 5.5 (this lane, 16 Dec); earlier Opus 5.5 and Gemini 4 Neon | Claude Opus 5.5 (L2 12 Dec, this lane 16 Dec) |
| code | Claude Opus 5.5, this lane | Claude Opus 5.5, this lane | Claude Opus 5.5, this lane | Claude Opus 5.5, this lane | Claude Opus 5.5, this lane |
| review | GPT 6.3 Astra (3 rounds); earlier GPT 6.3 Astra, Gemini 4 Neon, Opus 5.5 | GPT 6.3 Astra (3 rounds); earlier the same plus judge Opus 5.5 | GPT 6.3 Astra (3 rounds); earlier Gemini 4 Neon, Opus 5.5 | GPT 6.3 Astra (3 rounds) | GPT 6.3 Astra (2 rounds); earlier Gemini 4 Carbon, Opus 5.5 |
| text | Claude Opus 5.5 (prose_writer), cuts GPT 6.3 Astra | same | same | same | same |
| kind judgement | orchestrator `[bug:mid]`, critic agreed | `[bug:mid]`, SEC-KIND-SWEEP and critic | orchestrator `[bug:low]` | orchestrator `[bug:low]` | orchestrator `[bug:low]` |

Commit messages, DECISION, PLAN, FACTS, push notes, proof READMEs, test scripts and this summary: Claude Opus 5.5 (this lane).

## Checker warnings and their answers

- Commit messages: all 0 failures, 0 warnings, except #195's subject prefix `selinux:` (WARN). It's kept because it names the changed directory and is the PR's existing title.
- Shape: #200 `same-stmt` ×4. These are the six existing `pa_stream_cork()` call sites, which now call the helper; the number of call sites didn't grow. #201 `size` 34 and #196 `size` 32 are explained in DECISION.md (comment lines, the moved raise, the help text; the `work_area` pointer that keeps `scratch` for `XFree()`).
- Bodies: `lead` (#200, #191, #195, #196). Each first sentence names the program, option or package the reader must recognise, and a cut-only round can't reorder it. `W11` (#195) names the policy constructs moved. `S6` (#201) is the disclosure, which must stay one sentence. Every body: 0 failures.

## Duplicate check

docs/submissions.md lists each PR once (ours). JUDGE-QUEUE items, claimed, done, held and prejudge hold no other item for #191, #195, #196 or #200. For #201 they hold `done/IF9-qubes-gui-daemon-10465` (which opened it) and the held TIGHTEN-POSTS and SEC-KIND-SWEEP items, both superseded by this one. No new PR, issue or comment is planned.

## Tracker notes

`TRACKER-NOTES.md`: seven out-of-scope findings (pacat reconnect windows, a duplicate record watch, flood logging, a `pa_context_drain()` reference, the CORK log line, the `-p` empty-item assert, the start-up limit of #196). None is a security issue, and all stay in the tracker.

## Hosts and cleanup

perf2bm, Qubes OS 4.3.2 on real hardware, KSM off. Run #191 used the package lock and restored the stock 4.3.20 set (`rpm -V` clean). Run #196 made no package change. Both throwaway qubes were removed, and `/root/e2e/RV3GD2` and `/var/tmp/rv3gd2` were deleted (SWAP.log 07:33:29Z). Builds ran on aws2 in podman. No lab or VM of this lane is left running.
