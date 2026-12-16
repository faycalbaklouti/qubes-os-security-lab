# BawdyAnarchist/quBSD#14: keep the fix, write it again in this lane, commit it again

Decision: keep the change exactly as it is: the two assignments in the key-release branch set 0 instead of 1. None of the lanes that wrote it left a transcript that a judge can read on aws2, so I wrote the two lines and the commit message again in this session. I based them on the same parent, `ff1a077`. The file comes out byte-identical (blob `b9da3c19`), so the tree stays `30ed3291`. That is the tree the 12 Dec FreeBSD run tested and the 15 Dec shape round reviewed. The new commit's subject drops the `xephyr-xclip:` component prefix, which this repository's log never uses. Queue kind: `pr-revision` (a new commit with the same tree). The title follows the new subject and keeps `[sec:low]`. The body is written again by `prose_writer.py` from FACTS.md.

Written by Claude Opus 5.5 (the writer gate's choice while Fable 5.2 access is constrained, `family.note`) in lane RESUBMIT-V3-BawdyAnarchist-quBSD on 16 Dec 2026, host `qubes-lab-aws2`.

## What is on the PR now

| | |
|---|---|
| PR | https://github.com/BawdyAnarchist/quBSD/pull/14, open, not a draft, `mergeable: MERGEABLE` (snapshot 16 Dec 03:03Z); `refs/pull/14/merge` exists (`5b8aa89`) |
| Head | `286891d54e1e81392872bb0bddd7c9bd98072251` on `fix/host-eval-and-xephyr-clipboard` (our fork), one commit, parent `ff1a077` |
| Tree | `30ed3291b92d969a1ac5044eb8c32c7bcec36df2` |
| Diff | `c_code/xephyr-xclip.c`, 2 insertions, 2 deletions |
| Activity by others | none: no review, no review comment, no issue comment, no label (snapshot 16 Dec 03:03Z; PR `updatedAt` 2026-12-12T16:28:14Z) |
| Base | `main` is `19a380f` (16 Dec); the PR was made on `ff1a077`. The 39 commits in between touch shell scripts, docs and old files, none under `c_code/`; `main:c_code/xephyr-xclip.c` is still blob `076d9a39`, and its lines 771 and 773 still set 1 |

Nobody asked for a change, so there is no reply.

## The bug and the owner (C1.2)

`xephyr-xclip` hands clipboard data from one Xephyr nest to another only after a paste typed on the host keyboard. It tracks Ctrl and Shift from the host display's XI2 raw key events. The release branch sets the two flags to 1 instead of 0, so after the first press they stay set until the broker restarts. From then on a plain `v` (or `Insert`) typed into the focused nest arms the 50 ms paste window like Ctrl+V (or Shift+Insert). A client in that nest that asks for CLIPBOARD right after the keystroke gets the data copied in another nest, although the user never pasted. The spec says this check is what "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" (`c_code/xephyr-xclip-spec.md` line 123). The maintainer said the same on issue #9 (24 Jul 2025): the broker "doesnt actually expose the clipboard to any other display until the user inputs a raw Keypress event only detectable on :0".

The broker's first version (`605900a`, 28 Jul 2025, then `c_code/xephyr_xclip.c`) cleared both flags on release (`ctrl_is_down = 0`, `shift_is_down = 0`, its lines 727-730). `git blame` puts the 1s at `7f33a8b` (1 Aug 2025, "Bug fixes and script rename"), which moved the flags into `g_clip`. The fix puts back what the first version did.

1. Owner: `process_x_events()` in `c_code/xephyr-xclip.c`, its `XI_RawKeyPress` and `XI_RawKeyRelease` branches (lines 759-773 on `main`). They are the only code that writes `g_clip.ctrl_dn` and `g_clip.shift_dn` (lines 761, 763, 771 and 773; the only other mention is the declaration at lines 107-108). Lines 764 and 766 read the flags to arm `g_clip.t_paste`, and the `SelectionRequest` case checks `t_paste` against `PASTE_XI_MS` at line 791.
2. Existing helpers: none needed. The flags, the keymap `g_keys` and the release branch already exist, and the branch's comment says "Reset after release".
3. Siblings: the press branch sets 1, so the release branch mirrors it with 0. `reset_g_clip()` (line 164) clears the lease state, including `t_paste` at line 185, but not the modifier flags. That is right, because they follow the physical keys, not the lease. `handle_focus_change()` (line 499) sends synthetic `KeyRelease` and `ButtonRelease` events to the old nest's display (lines 513-535). Those never reach the host's XI2 raw-event stream, which is selected on the host display (line 249). `c_code/qubsd_xclip.c`, the older i3 tool, has no modifier tracking.
4. Places this patch changes: line 771 and line 773, one constant each.

## Why keep the design (C1.4, C3.1, C3.3)

Two wrong constants in the code that owns the state, fixed in place, is what I would write. It is also the size of change the maintainer asks of LLM help in the spec ("You will NEVER spit out dozens or hundreds of lines of code on your own", "Maintain my comments, stylism, spacing", line 127). I looked at other shapes and rejected each one:

| Option | Why not |
|---|---|
| Ask the server for the modifier state when `v` arrives (`XkbGetState` or a pointer query) | More code and a round trip per key, a design change the bug doesn't need |
| Track left and right Ctrl and Shift separately | With the fix, releasing either Ctrl key clears the shared flag, so a `v` typed while the other Ctrl key is still held is denied (the same for Shift). That fails closed, the first version behaved the same, and nobody reported it |
| Also clear the flags in `reset_g_clip()` | Wrong: the flags follow the physical keys, not the lease |

## Why write it again in this lane

The brief accepts reused code only from a Claude lane whose transcript a judge can read on aws2 (`/srv/lanes/<lane>/out.jsonl`). The record for #14 (`RESUBMIT-ATTRIB/attribution.json`, updated in place by DEEP-ATTRIB) gives:

| Who | What | Transcript on aws2 |
|---|---|---|
| unknown | the original 11 Dec commit, which first had these two lines among many other hunks | none ("patch ... unknown" for the 08:20 push; the original writer isn't named) |
| Claude Opus 5.5, lane QUBSD-14 (OpenCode session `ses_d95192217ffeznVG7NzPT12GWE`, 12 Dec) | cut the PR down to these two lines, commit `e818bf6` | no `/srv/lanes/QUBSD-14` |
| Claude Opus 5.5, judge JQ10 (`ses_d94ec629cffen0ED1QMJgPWCfk`, 12 Dec) | re-signed `e818bf6` as `286891d` and pushed it | no `/srv/lanes/JQ10` |
| Claude Opus 5.5, lane RESUBMIT-CODE-BawdyAnarchist-quBSD (15 Dec) | wrote the change again from `main` and got the same blob | no `/srv/lanes/RESUBMIT-CODE-BawdyAnarchist-quBSD`; its notes say it ran on another host |

So the code counts as unverified, and I wrote every changed line again in this session: two constants in a checkout of `ff1a077`, edited with the editor, not by a script over ssh. The result must be blob `b9da3c19`, and `logs/rewrite.txt` records that it is. With the same parent, the tree is the same.

## Why a new commit, and its message (C5.1, C5.3)

The commit message is text that lands in the maintainer's history, and the same lanes without a readable transcript wrote it. I wrote it again here too. Rewriting the message means a new commit, so the subject now follows the repository's log. Of 1,774 non-merge commits on `main` `19a380f`, 5 subjects carry a `Word:` prefix (4 "Bugfix:" or "bugfix:", 1 "Overhaul:"), and none carries a component prefix. Most subjects are capitalised (1,207 of them). The earlier lane kept the prefix only to avoid a force-push, and its push.md said to drop it "if a maintainer later asks for a change that needs a new commit". The new subject is "Reset Ctrl/Shift state on key release in xephyr-xclip" (53 characters), echoing the branch's own comment ("Reset after release"). The body has five wrapped lines saying what was wrong. No commit in this repository has a body (0 of 1,774), but a short one costs the maintainer nothing and explains the change without the PR.

Author and committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. No trailers, and no signature: the judge signs.

Not rebased: GitHub reports the PR as mergeable, `main` hasn't touched the broker, and staying on `ff1a077` keeps the tree that was tested and shape-reviewed. The force-push displaces no review comments, because the PR has none. The judge checks `refs/pull/14/head` first and pushes with `--force-with-lease` against `286891d` (push.md).

## Tests and commits (C4.1, C4.7)

The repository has no test suite and no CI. There is no `.github/`, `.cirrus.yml`, `.gitlab-ci.yml`, `.travis.yml` or Makefile on `main`, and `usr/local/libexec/qubsd/staged/qb-test` is an unrelated shell tool. The broker is built by hand with the commands in its file header. So the PR is one fix commit with no test commit, and there is nothing to split. The fix commit builds on FreeBSD: the 12 Dec run compiled these exact bytes with the header's debug command (`cc -DDEBUG -Wall -Wextra -Werror -std=c11`, FreeBSD clang 21.1.8, no warnings). It can't be built on Linux, because it uses kqueue (`<sys/event.h>`, line 40). Adding a test harness to a repository without tests would be new machinery nobody asked for (C3.2).

## Proof (C4.2, C4.4): reused, because every input is unchanged

The 12 Dec proof (lane QUBSD-14, Claude Opus 5.5) ran the real broker on FreeBSD 14.5-RELEASE-p5, with Xvfb as the host display, two Xephyr nests and `xdotool`, 3 runs per case: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md (since 16 Dec, tracker commit `6a2a079` adds the models table of #13 to the same page; the runs are unchanged).

| Arm | File blob | Same as the 12 Dec run |
|---|---|---|
| Stock: `main` `19a380f` | `076d9a39` | yes, identical to `ff1a077`, the tested stock: "served" 3 of 3 after a Ctrl tap and a plain `v`, and 3 of 3 after a Shift tap and `Insert` |
| Fix: the new commit | `b9da3c19` | yes, identical to the proof's `0001-xephyr-xclip.patch` applied to `ff1a077` (re-checked in this lane): "denied" 3 of 3 in both cases, while Ctrl+V and Shift+Insert were still served |
| Fix reverted | `076d9a39` | not run on its own: its source is the stock file that was run, and no separate command or result exists for it |

The tested source files are byte-identical to the ones that ship, and the broker is built from this one file. No new end-to-end run is needed ("Don't redo a proof that still holds"), and no proof-for-publish folder.

## Must keep working (C1.5)

Ctrl+V and Shift+Insert paste, and denial when no key or only a plain `v` was pressed: covered by the 12 Dec runs on both builds. Not covered: middle-click paste (the `Button2` branch, untouched) and lease expiry (`reset_g_clip()`, untouched), because `clip-test.sh` asks a few seconds after each copy and never clicks. Copy detection through XFixes and the clipboard following focus are untouched, but the runs exercise both (each try copies in `:11` and focuses `:12`).

## Counts

- Duplication (C3.7): `g_clip.ctrl_dn =` has 2 places on base and 2 on head, and `g_clip.shift_dn =` has 2 and 2. No new loop, condition or helper.
- Size (C3.1): 4 changed non-test lines. Nothing smaller fixes it.
- `git diff --shortstat ff1a077 <head>`: `1 file changed, 2 insertions(+), 2 deletions(-)` before (`286891d`) and after (new commit). The diff did not grow.

## Kind and priority

`[sec:low]`, unchanged. Judge JQ10 (Claude Opus 5.5) set it on 12 Dec, moving it from the lane's proposed `[bug:low]`. The 15 Dec priority re-judge of #13 (PRIORITY-REJUDGE-20261215, Claude Opus 5.5) chose the same tag, and the queued edit of #13 (RESUBMIT-V3-ISSUES-other-1-quBSD-13) uses it too, so the issue and its fix share the tag (D4.1a). The grounds are in FACTS.md: a program in the focused jail's nest reads what the user copied in another jail's nest without a paste, which crosses the isolation the broker's spec promises. Low, because the broker is opt-in (built by hand and started from xinitrc; nothing in `Install/` or `usr/` mentions it) and the read needs a recent copy and a `v` typed into that jail.

## Issue line

`Related to #13` (council round 1, blocking point 5). The queued edit (RESUBMIT-V3-ISSUES-other-1-quBSD-13) turns #13 into the issue for this bug alone, but it may land after this body. Until then #13 lists six items, and two of them, which our 12 Dec comment calls low priority, aren't this PR. One of the two, host-side `chflags` through a `/compat` symlink, got the `[ -L "$R_MNT/compat" ]` check in the maintainer's `d2f7fdf` (12 Dec). `Related to` is true in both states and leaves closing #13 to the maintainer.

## Who wrote what in this lane

- Code (the two lines, written again) and the commit message: Claude Opus 5.5, this lane.
- DECISION.md, PLAN.md, FACTS.md, push.md, RESPONSES.md, the bundle and the queue item: Claude Opus 5.5, this lane.
- PR body: `prose_writer.py` (its writer model in `MODEL.txt`), then the council's cut-only prose round. The disclosure sentence is mine.

## Not part of this PR

- The spec says the lease lasts 10 seconds. `COPY_LEASE_MS 20` multiplied by 1000 at line 169 gives 20 seconds. That is a documentation mismatch with no user impact, so there is no note.
- Both Ctrl keys share one flag, and so do both Shift keys. That fails closed, as shown above.
