---
name: qubes-maintainer-review
description: Use whenever reviewing upstream Qubes OS pull requests, replying to Qubes maintainers or contributors, opening Qubes issues, or submitting companion security/bug-fix PRs across QubesOS/* repositories. Codifies verification gates, inline diff commenting, radical brevity, zero-spam editing, and Qubes cross-component technical checks learned from live maintainer interactions.
---

# Reviewing & Communicating with Qubes OS Maintainers

Use this playbook before posting **any** pull request review, inline code comment, issue reply, or upstream PR across `QubesOS/*`. Every rule below comes directly from real maintainer interactions (`@marmarek`, `@HW42`, `@hippalectryon-0`, `@piotrbartman`, and community reviewers).

---

## 0. Scope Gate: Only Engage on PRs/Issues Tied to Our Qubes OS Security Lab Work

- **Never post unsolicited reviews or comments on unrelated upstream PRs or issues.** Only comment on, review, or open upstream PRs/issues that are **directly tied to our Qubes OS security lab findings, reported issues, or companion fixes** (for example, maintainer PRs fixing our reported issues such as `qubes-gui-daemon#188`/`#189`, `qubes-gui-agent-linux#278`/`#279`, `qubes-desktop-linux-manager#361`, or our own open issues/PRs).
- Do **not** drop unsolicited code/security reviews onto general community feature or bug-fix PRs that merely touch nearby code (`#48`, `#79`, `#43`, etc.) unless the user explicitly instructs posting on that specific PR. If asked to inspect adjacent PRs for awareness, keep the analysis internal in the lab unless explicitly asked to comment on them.

---

## 1. Non-Negotiable Verification Gate (Never Waste Maintainer Time)

1. **Apply the Qubes security team's contact bar to every claim:**
   - Only report a bug, regression, or security issue when **(a)** you reproduced it end to end (ASan/UBSan/LSan binary, failing-before/passing-after `pytest` or `Xvfb` harness, or live Qubes OS `dom0` + guest VM trace), **or (b)** your comment gives exact, minimal steps and the expected output so a maintainer can verify it in under a minute.
   - Never claim security impact beyond what was demonstrated. If a defect has no demonstrated cross-boundary security impact, frame it plainly as a correctness, crash, or defense-in-depth bug.
2. **Verify every lead at the decisive source line before posting:**
   - Never trust static-analysis or subagent summaries blindly. Open the exact file and commit (`head.sha` of the PR and `origin/main` of every interacting component) and actively try to refute the claim first.
   - Real examples of false leads caught only by source + runtime verification:
     - `XGetWindowProperty(..., XA_ATOM, ...)`: `libX11` returns `nitems = 0` on `type != XA_ATOM`, so claiming `XA_STRING` overflows is wrong — the real bug is `type == XA_ATOM` paired with `format == 8` (`nitems = 40` in a 41-byte buffer).
     - `MSG_CLIPBOARD_DATA` VM-to-VM copies: `qubes-guid` rejects the `256,001` sentinel at `xside.c`, so VM-to-VM copies never reach `256,001` — the real `> 256,000` trigger is `get_qubes_clipboard()` in `dom0` (`LogDialog` up to `1 MiB`, `qui-updates`, `copy_to_global_clipboard`).
     - Xen `@releaseDomain/<domid>`: supported in Xen >= 4.22 C `xenstored`, **not** hallucinated — the real subtlety is that Xen 4.22 OCaml `oxenstored` lacks `XENSTORE_SERVER_FEATURE_WATCHDEPTH`, accepts `@releaseDomain/<domid>` with `OK`, and never fires it.
     - `libxenstore` `xs_open(0)`: both `get_socket()` (`SOCK_CLOEXEC`) and `get_dev()` (`O_CLOEXEC`) already set close-on-exec.

---

## 2. Format & Placement: Prefer Direct Inline Diff Comments

1. **Anchor comments directly to diff lines whenever possible:**
   - When an issue is inside or immediately adjacent to a PR's changed hunks, post **inline diff code comments** (`comments: [{"path": "...", "line": ..., "side": "RIGHT", "body": "..."}]` on `POST /repos/{owner}/{repo}/pulls/{pull_number}/reviews`) rather than burying file/line references in a long top-level comment.
   - Use multi-line `start_line` + `line` with a GitHub ```` ```suggestion ```` block whenever the fix is a small, self-contained replacement so the maintainer can inspect or apply it directly in the diff view.
   - Why this matters: Qubes maintainers (`@HW42`, `@marmarek`) iterate directly inside inline diff threads (e.g. `qubes-gui-daemon#189`), where surrounding code is already visible and resolved threads collapse cleanly.
2. **Keep the top-level review body tiny:**
   - If all points fit inline on the diff, leave the top-level `body` to **1–2 sentences** (what commit/environment was tested) or empty.
   - Put points in the top-level `body` **only** when they involve untouched files or cross-repository interactions outside the PR's diff hunks (for example, `qubes_config/widgets/gtk_utils.py` missed by a `qui/clipboard.py` PR).

---

## 3. Radical Brevity & Plain Human Style (Zero "AI Wall-of-Text")

Maintainers explicitly push back on multi-page, heavily formatted reviews (`qubes-core-vchan-xen#48`: *"has some hints that may be useful, but indeed, it's really hard to read"*; `qubes-issues#11331`: *"Please open separate issues for separate problems"* and avoid stacked edit/retraction logs).

Enforce these writing rules on every comment, review, issue, and PR:

- **Hard length budgets:**
  - **Inline code comment:** 3–10 lines. State the bad input/state -> what breaks -> minimal 3–8 line fix or `suggestion` block.
  - **Full PR review (even with multiple findings):** ~15–30 lines (~1.5–3 KB max), never 8–12 KB walls of prose.
  - **Follow-up reply in a thread:** 1–2 short paragraphs (2–6 sentences).
- **One issue per ticket / one logical change per PR:**
  - Never bundle multiple components or unrelated bugs into a single `qubes-issues` ticket or PR.
- **Cut all audit scaffolding and filler:**
  - Never include internal tracking IDs (`W2-5-01`, `M5-02`, `F1/F2`), severity banners (`[HIGH — Availability]`), horizontal-rule dividers between every paragraph, or stacked `"Update / Withdrawn"` notes.
  - Write like a concise C/Python peer contributor: name the function, show the concrete numbers (e.g. `vm_window->x = -100, width = 200, update(10, 10, 180, 180)` -> `x` shifts to `100` with `w = 180`, painting `100..279` over the right 2px border), and show the minimal fix.
- **Do not drown PR regressions in pre-existing nits:**
  - Focus on bugs **in or triggered by the PR**. Mention out-of-scope pre-existing bugs in the same file at most as a 1–2 line parenthetical note at the end, or save them for a separate focused issue/PR.

---

## 4. Zero-Spam Workflow, Maintainer Triage & Humility

1. **Pre-flight check before every post:**
   - Query the PR's current `state`, `head.sha`, existing `reviews`, `comments` (inline), and issue `comments` right before posting.
   - Never re-review an unchanged `head.sha` you already reviewed.
   - Submit external reviews with `"event": "COMMENT"` bound to `"commit_id": head_sha` (matching Qubes contributor norms) rather than blocking `"REQUEST_CHANGES"`.
2. **Edit in place instead of posting correction follow-ups:**
   - If a review or comment is too dense or needs a link/refinement before anyone has quoted it, edit it in place (`GraphQL` `updatePullRequestReview` for review bodies, `PATCH /repos/.../pulls/comments/{id}` for inline comments, `PATCH /repos/.../issues/comments/{id}` for issue comments). In-place edits send **zero extra notification emails**.
   - Once a maintainer has quoted part of a comment in a reply, do **not** rewrite the quoted text out from under their reply.
3. **Respect maintainer scope decisions — without silently dropping real breakages:**
   - When a maintainer says secondary items (such as minor memory/FD leaks during an urgent security fix on `qubes-gui-daemon#188`) belong in follow-up PRs, accept that immediately and do not argue.
   - Only reply (in 2–3 sentences) if a deferred item also contains an unspotted **functional breakage or security regression** (for instance, `.` missing in `load_clipboard_metadata`'s `sscanf` scanset wedging all copy/paste for dotted VM names like `debian-12.1`).
4. **Be candid and human if readability is criticized:**
   - Complex state-machine and cross-component bugs are genuinely hard to compress. If a maintainer or author notes that a review was hard to read, apologize plainly without defensiveness (*"Sorry for the wall of text earlier — these interactions are tricky to condense, and I'm trying my best to keep reviews and comments as clear and readable as possible"*) and trim the review in place.

---

## 5. Easing Maintainer Load with Surgical Companion PRs

- **When NOT to open a PR:** Never open a competing PR touching the exact function a maintainer is actively iterating on in an open PR (`#188`, `#189`, `#278`, `#279`, `#361`). Give a clean inline snippet they can fold straight into their branch.
- **When TO open a companion PR:** When a maintainer's PR exposes or depends on a small fix in a **separate repository** or **non-overlapping file** with no open PR yet — e.g.:
  - `QubesOS/qubes-gui-daemon#190`: 5-line raise of `BUFFER_SIZE_MAX` in `gui-common/double-buffer.c` (untouched by `#188`/`#189`) so 4K/64 MiB clipboard images from `qubes-desktop-linux-manager#361` don't crash `qubes-guid`.
  - `QubesOS/qubes-manager#484`: matching `qubesmanager/clipboard.py` size limit + `.image` truncation + `.metadata` update alongside `qubes-desktop-linux-manager#361`.
- **Companion PR checklist before opening:**
  1. Single logical change, minimal diff, zero merge conflict with open maintainer PRs.
  2. Deterministic **pre-fix FAIL (behavioral assertion, not import/attribute error) -> post-fix PASS** test (`-Wall -Wextra -Werror -fsanitize=address,undefined` for C; `pytest` + `pylint` `10.00/10` for Python).
  3. 4–8 line plain-English PR body linking the companion PR/issue.
  4. Secret & lab-hygiene scan (`zero` tokens, keys, internal paths, or lab host IPs/IDs).

---

## 6. Qubes OS Cross-Component Pitfall Checklist

When auditing or reviewing Qubes PRs, check these recurring cross-repo boundaries:

1. **Global Clipboard (`qubes-gui-daemon`, `qubes-gui-agent-linux`, `qubes-desktop-linux-manager`, `qubes-manager`, `qubes-desktop-linux-common`):**
   - Check **all** `dom0` writers (`qubes-guid`, `qui/clipboard.py`, `qubes_config/widgets/gtk_utils.py`, `qubesmanager/clipboard.py`, `qubes-dom0-copy-to-clipboard`).
   - `.source` vs `.metadata` consistency: `qubes-guid` reads `clipboard_holds_image()` and `xevent_timestamp` from `.metadata`, while `evaluate_clipboard_policy()` reads `.source`. Updating `.source` without updating `.metadata` and truncating `.image` pastes stale VM images under the new `.source` policy identity.
   - File locking & permissions: `/var/run/qubes` is `2770 root:qubes`. Writers that may run as `root` must hold `/var/run/qubes/appviewer.lock` and set `umask(0007)` (`0660`) so `qubes-guid` (`user:qubes`) does not hit `EACCES` -> `exit(1)`. Write `.source` **last** in place (never `os.replace`, which breaks `qui-clipboard`'s `pyinotify` watch).
   - X11 timestamps: X11 `CARD32` `Time` wraps at $2^{32}$ ms (~49.7 days), while LP64 Xlib `Time` is 64-bit `unsigned long` (`0` timestamp underflows `0UL - T >= 1UL << 31`).
   - Valid qube names allow `.` (`[A-Za-z][A-Za-z0-9_.-]*`, e.g. `debian-12.1`).
2. **GUI Agent / Daemon X11 & SHM Handling (`vmside.c`, `xside.c`, `double-buffer.c`):**
   - `/usr/bin/qubes-gui` in Linux qubes runs as `uid=0` `root` (`KillMode=control-group`, no `Restart=`), while `Xorg :0` and apps run as `uid=1000` `user`: calling `errx(1)` on recoverable wire/clipboard anomalies kills the entire guest GUI session and all open windows; prefer draining vchan bytes and warning when safe.
   - Always validate `act_type == expected && act_fmt == 32` after `XGetWindowProperty` before indexing as `Atom *` / `unsigned long *` on LP64, while treating `act_type == None` (`nitems = 0`) cleanly on unset properties, and always `XFree` non-NULL `data` even when `nitems == 0`.
   - In `xside.c` `do_shm_update()`, test all three backing modes (`shmseg`, `g->screen_window` with negative `vm_window->x`/`y` and off-screen coordinates, and no-image windows) plus docked tray modes (`TRAY_BORDER`, `border2`, `TRAY_BACKGROUND`, `TRAY_TINT`) with `w == 0 || h == 0`.
3. **Xen / `libvchan` / `qrexec`:**
   - Check `qrexec_process_io()` (`libvchan_wait() < 0` aborts before draining buffered ring stdout/exit status) and `ppoll_vchan()` level-triggered `epoll` wakeups (pending events on `evtchn_fd` or `xs_fileno` must be drained on every exit path).
   - Treat shared-ring indices (`shr->prod`, `shr->cons`) as untrusted peer-writable memory subject to TOCTOU between pre-checks and `libxenvchan_*()`.
   - Remember `qrexec-daemon` installs `SIGTERM` with `sa_flags = 0` (relies on `EINTR`), and `SHUTDOWN_suspend` fires `@releaseDomain` without setting `XEN_DOMINF_dying`.
4. **Qrexec RPC Wrappers & Multi-Distro Packaging:**
   - Pass `--` before `"$@"` in `/etc/qubes-rpc/*` scripts invoking `argparse` CLIs (qrexec arguments allow leading `-`, e.g. `+--discoverable`).
   - Escape qrexec arguments over UTF-8 **bytes**, not Unicode codepoints (`ord(c) > 0xFF` breaks fixed-width `_xx` hex escapes).
   - Check `qubes-core-qrexec`'s `policy.RegisterArgument` global single-qube uniqueness per `+argument`, and check `.qubesbuilder` distro Python versions (e.g. Debian 12 `vm-bookworm` uses Python 3.11).
