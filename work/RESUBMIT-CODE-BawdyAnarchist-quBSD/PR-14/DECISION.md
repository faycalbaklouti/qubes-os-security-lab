# BawdyAnarchist/quBSD#14: keep the code

Decision: keep the commit on the PR as it is. No new commit, no push. The PR body needs to be written again by the prose step (see the end).

Written by Claude Opus 5.5 in lane RESUBMIT-CODE-BawdyAnarchist-quBSD on 15 Dec 2026. The writer gate chose Opus 5.5 because Fable 5.2 access is constrained. After the lane's first run stopped, Claude Opus 5.5 read the PR, the base and the code again at 14:10Z the same day; the decision stands, and three statements below were corrected (activity check, test coverage, checker reference).

## What is on the PR

| | |
|---|---|
| PR | https://github.com/BawdyAnarchist/quBSD/pull/14, open, not a draft, mergeable |
| Head | `286891d54e1e81392872bb0bddd7c9bd98072251`, one commit, parent `ff1a077` |
| Tree | `30ed3291b92d969a1ac5044eb8c32c7bcec36df2` |
| Diff | `c_code/xephyr-xclip.c`, 2 insertions, 2 deletions |
| Commit | author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, signed by the judge on 12 Dec, no trailers |
| Activity by others | none: no review, no review comment, no issue comment, no label (snapshots of 15 Dec 11:00Z and 13:08Z; PR `updatedAt` 2026-12-12T16:28:14Z; head and `main` unchanged by `git ls-remote` at 11:43Z and 13:42Z) |
| Base | `main` moved from `ff1a077` to `54b18b3` (shell scripts and docs only, no commit under `c_code/`); `git merge-tree --write-tree main pr14` exits 0 |

Nobody asked for a change, so there is no reply and nothing to revise in answer to a review.

## The bug and the owner (C1.2)

`xephyr-xclip` hands clipboard data from one Xephyr nest to another only after a paste typed on the host keyboard. It tracks Ctrl and Shift from host XI2 raw events. The release branch sets the two flags to 1 instead of 0, so they stay set after the first press. After that, a plain `v` (or `Insert`) in the focused nest opens the 50 ms paste window like Ctrl+V (or Shift+Insert). A client in that nest that requests CLIPBOARD right after the keystroke gets the data although the user never pasted. The project's spec (`c_code/xephyr-xclip-spec.md`, "Isolation by Design") says this check is what stops "a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action".

The first version of the broker (`605900a`, 28 Jul 2025, then `c_code/xephyr_xclip.c`) set the flags to 0 on release. The rewrite in `7f33a8b` (1 Aug 2025, "Bug fixes and script rename") moved them into `g_clip` and wrote 1. The PR puts back what the first version did.

1. Owner: `process_x_events()` in `c_code/xephyr-xclip.c`, the `XI_RawKeyPress` and `XI_RawKeyRelease` branches. They are the only code that writes `g_clip.ctrl_dn` and `g_clip.shift_dn` (lines 761, 763, 771, 773). Lines 764 and 766 read the flags to arm `g_clip.t_paste`; the `SelectionRequest` case checks `t_paste` at line 791.
2. Existing helpers: none needed. The flags, the keymap `g_keys` and the branch already exist; its comment says "Reset after release".
3. Siblings: the press branch sets 1, so the release branch mirrors it with 0. `reset_g_clip()` leaves the flags alone, which is right: they follow the physical keys, not the clipboard lease. `handle_focus_change()` sends synthetic releases to the old nest's display, which doesn't touch the host raw-event state. `c_code/qubsd_xclip.c` (the older i3 tool) has no modifier tracking.
4. Places this patch changes: line 771 and line 773, one constant each.

Duplication (C3.7): `g_clip.ctrl_dn =` 2 places on base, 2 on head; `g_clip.shift_dn =` 2 on base, 2 on head (`logs/identity-checks.txt`). No new loop, condition, helper or `except`-like path.

Size (C3.1): 4 changed non-test lines. Nothing smaller fixes it.

## Why keep it

These two lines are what I would write. The bug is two wrong constants in the code that owns the state, and the commit changes exactly those. That is also the size of change the maintainer asks for in their own instructions for LLM help, kept in the spec: "You will NEVER spit out dozens or hundreds of lines of code on your own" and "Maintain my comments, stylism, spacing" ([`c_code/xephyr-xclip-spec.md` lines 125-127](https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip-spec.md?plain=1#L125-L127)). I looked at three other shapes and rejected each:

| Option | Why not |
|---|---|
| Ask the server for the modifier state when `v` arrives (`XkbGetState` or a pointer query) | More code, a round trip per key, and a design change the bug doesn't need |
| Track left and right Ctrl and Shift separately | Releasing one while the other is held now denies the paste. That fails closed, is rare, and is beyond the bug |
| Also clear the flags in `reset_g_clip()` | Wrong: the flags follow physical keys, not the lease |

## Must keep working (C1.5)

Ctrl+V and Shift+Insert paste, middle-click paste (the `Button2` branch, untouched), copy detection through XFixes (untouched), the clipboard following focus (untouched), lease expiry (untouched), and denial when no key or only a plain `v` was pressed. The 12 Dec FreeBSD runs cover all of these except middle-click paste and lease expiry: `clip-test.sh` asks for the clipboard a few seconds after each copy and never clicks. The diff touches neither the `Button2` branch nor `reset_g_clip()`.

## Tests and proof (C4)

The repository has no test suite and no CI (no `.github/`, no CI file; `staged/qb-test` is an unrelated shell tool). The daemon is built by hand with the commands in its file header. The 12 Dec proof (lane QUBSD-14, Claude Opus 5.5) built stock and fix with the documented debug command (`cc -DDEBUG -Wall -Wextra -Werror -std=c11`, FreeBSD clang 21.1.8, no warnings). It ran the real daemon on FreeBSD 14.5-RELEASE-p5 with Xvfb as the host display and two Xephyr nests, 3 runs per case: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md

No new run is needed, because every input of that run is unchanged (`logs/identity-checks.txt`):

| Arm | File blob | Same as the 12 Dec run |
|---|---|---|
| Stock, current `main` `54b18b3` | `076d9a39` | yes: identical to `ff1a077`, which was tested ("served" after a Ctrl tap and `v`) |
| Fix, PR head `286891d` | `b9da3c19` | yes: identical to the proof's patch applied to `ff1a077` ("denied") |
| Fix reverted | `076d9a39` | yes: identical to stock |

The daemon is built from this one file, so the binaries would be the same.

## Commit message

`style-check --kind commit-msg --repo BawdyAnarchist/quBSD`: 0 failures, 0 warnings (51 characters). The checker has no profile for this repository (no `BawdyAnarchist/quBSD` entry in its `repo_style.json`), so the "median 38, p90 58" it prints next to the repository's name is its overall profile, and it had no prefix rate to compare with. The repository's own log gives median 37 and no component prefixes (`REPO-NORMS.md`). `style-check --kind shape`: 0 failures, 0 warnings on tree `30ed3291`.

No commit in this repository has a body (0 of 1,769); ours has four lines saying what was wrong. That costs a maintainer nothing, so it stays.

The subject starts with `xephyr-xclip:`, a component prefix this repository's log doesn't use (5 of 1,769 subjects have any `Word:` prefix, all "Bugfix:" or "Overhaul:"). I kept it. The maintainer's own subjects are free-form: 550 start lowercase and 1,203 capitalised, and they run from 4 to 581 characters (median 37 over the whole log). The one outside PR the maintainer merged (#11) used plain subjects, and the checker passes. Rewording would need a new commit, re-signing and a force-push on a PR nobody has reviewed, and no user would see a difference. The shape critics were asked about this.

## The PR body (for the prose step, not this lane)

The body has to be written again from `FACTS.md`. Its second paragraph is PR history ("I dropped those hunks and rebased onto `ff1a077`" and the old head's `chflags` bug), which D2.5 and D2.9 leave out. It also has no `Models used:` line (D2.1 item 5). The title stays the commit subject plus the tag.

## Who wrote what

- Patch: Claude Opus 5.5 cut the PR down to these two lines on 12 Dec (lane QUBSD-14, commit `e818bf6`; the judge JQ10, also Claude Opus 5.5, re-signed it as `286891d` and pushed it), per RESUBMIT-ATTRIB `attribution.json`. The two lines first appeared in the PR's original 11 Dec commit, whose writer the attribution record doesn't name.
- On 15 Dec Claude Opus 5.5 wrote the change again from `main` in this lane without reading the PR's diff and got the same file (blob `b9da3c19`, `logs/rewrite-from-main.txt`). So the code that ships is the 15 Dec rule's fallback writer's; the writer gate chose Opus 5.5 (`family.note`).
- Commit message: Claude Opus 5.5 (lane QUBSD-14, 12 Dec), kept as is.
- Shape review: council round 1 (`--kind shape`) on tree `30ed3291`, by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (two families other than the code's author, each answered by its own model): all `ship`, 0 blocking points. Every point is answered in `COUNCIL/RESUBMIT-CODE-BawdyAnarchist-quBSD-14/round-1/RESPONSES.md`.

## Not part of this PR

Nothing new to record. The spec says the copy lease lasts 10 seconds; the code's `COPY_LEASE_MS 20` gives 20 seconds. That's a documentation mismatch with no user impact, so I left it out. The `[sec:high]` tag on issue #13 is already on the priority judge's re-judge list (SEC-GROUNDS-20261214).
