---
name: qubes-maintainer-review
description: Use whenever reviewing upstream Qubes OS pull requests, posting inline diff code comments, replying to Qubes maintainers, opening or cleaning up qubes-issues tickets, or submitting companion PRs across QubesOS/* repositories. Codifies scope gates, verification bars, inline-first GitHub review mechanics, single-issue hygiene, zero-spam editing/withdrawal, and Qubes cross-component technical checks.
---

# Reviewing & Communicating with Qubes OS Maintainers

Use this playbook before posting **any** pull request review, inline code comment, issue, issue reply, or PR across `QubesOS/*`. Every rule below distills concrete lessons from live interactions with `@marmarek`, `@HW42`, `@hippalectryon-0`, `@piotrbartman`, and community reviewers.

---

## 0. Scope & Thread-Purity Gate (First Check Before Anything Else)

1. **Never post on unrelated upstream PRs or issues:**
   - Engage upstream **only** on PRs and issues directly tied to our Qubes OS security lab findings, our reported `qubes-issues` tickets, or our companion fixes (e.g. maintainer PRs fixing our reports like `qubes-gui-daemon#188`/`#189`, `qubes-gui-agent-linux#278`/`#279`, `qubes-desktop-linux-manager#361`, or our own PRs `#190`, `#256`, `#484`, `#703`, `#997`).
   - Never post unsolicited code/security reviews on unrelated community or feature PRs (`qubes-core-vchan-xen#48`, `qubes-desktop-linux-common#79`, `qubes-app-u2f#43`, etc.) unless the user explicitly instructs posting on that exact PR. If asked to audit adjacent PRs, keep the reports and harnesses strictly local in the lab.
2. **Never pollute a PR or issue with unrelated defects:**
   - Keep every PR review strictly scoped to bugs **introduced by, left incomplete in, or directly triggered by that PR's change**.
   - Do **not** append `"Outside this diff / Related pre-existing bugs"` laundry lists (`_XEMBED_INFO`, `TARGETS`, `txrx-vchan.c`, commit-message typos, etc.) onto a PR about something else. Keep unrelated defect findings locally in the lab; if they independently meet the verification bar and belong in scope, open a **separate, single-purpose PR or issue** for them.

---

## 1. Non-Negotiable Verification & Upstream-Ownership Gate

1. **The Qubes security team contact & claim bar:**
   - Report a vulnerability or bug only when **(a)** it is demonstrated end to end (live Qubes OS `dom0`/guest trace with a clear before/after observable, or deterministic ASan/UBSan/`pytest`/`Xvfb` reproduction on the real component), **or (b)** the text provides exact, minimal commands and expected output that let a maintainer verify the claim in under a minute.
   - Never state impact beyond what was demonstrated. Frame non-boundary defects plainly as correctness, crash, or defense-in-depth bugs.
2. **Qubes-owned code vs upstream third-party code (`Xen`, `QEMU`, `Linux` kernel):**
   - Do **not** open `QubesOS/qubes-issues` tickets for upstream Xen, QEMU, or Linux kernel source-harness findings that lack a live Qubes reproduction (`#11326`, `#11327`, `#11329` were closed for this reason). Those belong as individual per-patch submissions to upstream (`xen-devel`, `qemu-devel`, Linux subsystem lists).
   - File kernel/hypervisor issues in `qubes-issues` **only** when the bug is either in Qubes-maintained patches/packaging (`#11310`) or demonstrated live on Qubes OS (`#11315` `xen-blkback` UAF, `#11325` `sys-usb-dm` `ioreq` host-page UAF, `#11328` 2-vCPU NetVM multicast panic).
3. **Refute every lead at the decisive source line before posting:**
   - Read the exact function on `head.sha` and `origin/main` across all interacting repos and try to disprove each lead first:
     - `XGetWindowProperty(..., XA_ATOM, ...)`: `libX11` returns `nitems = 0` when `actual_type != XA_ATOM`; only `type == XA_ATOM` with `format == 8`/`16` (`nitems = 40` in a 41-byte buffer) overflows 8-byte `Atom *` indexing.
     - `MSG_CLIPBOARD_DATA`: VM-to-VM copies never deliver `256,001` (`qubes-guid` rejects the sentinel); `> 256,000` bytes on paste comes from `dom0`'s unbounded `get_qubes_clipboard()` (`LogDialog` up to `1 MiB`, `qui-updates`).
     - `@releaseDomain/<domid>`: valid in Xen >= 4.22 C `xenstored`, **not** hallucinated — the real bug is Xen 4.22 OCaml `oxenstored` lacking `XENSTORE_SERVER_FEATURE_WATCHDEPTH`, accepting `xs_watch("@releaseDomain/<domid>")` with `OK`, and never firing it.
     - `libxenstore` `xs_open(0)`: both `get_socket()` (`SOCK_CLOEXEC`) and `get_dev()` (`O_CLOEXEC`) already set close-on-exec.

---

## 2. Inline Diff Code Comments First (Default Review Format)

**Humans read inline diff comments dramatically faster than top-level prose.** In GitHub's *Files changed* view, the code is already right above the comment — you don't have to re-describe file names, function signatures, or line numbers, and maintainers (`@marmarek`, `@HW42`) can reply to or resolve each thread independently.

### Hard Rules for PR Reviews
1. **Default to inline `comments: [...]` with `body: ""`:**
   - Every finding on lines inside a PR's diff hunks **must** be posted as a direct inline diff comment (`side: "RIGHT"`, `line` or `start_line`..`line`), **not** written out in the top-level review `body`.
   - Use a GitHub ```` ```suggestion ```` block (matching the exact leading indentation of `start_line`..`line`) whenever the fix is a clean local replacement of 1–12 lines.
   - Leave the top-level review `body` **empty (`""`)** when all points are anchored inline, or 1–3 sentences **only** when flagging a missed sibling caller in an untouched file that is essential to the PR's own goal (e.g. `copy_to_global_clipboard()` in `gtk_utils.py` on PR `#361`).
2. **Validate diff hunk line numbers first so GitHub never returns `422`:**
   - GitHub rejects `POST /repos/{owner}/{repo}/pulls/{num}/reviews` with `422 Unprocessable Entity` if any `comments[i].line` (or `start_line`) lies outside the PR's unified diff hunks. Always compute the valid `RIGHT`-side lines from `Accept: application/vnd.github.v3.diff` before posting:

```python
import re

def valid_right_lines(diff_text: str) -> dict[str, set[int]]:
    """Return {path: set_of_valid_RIGHT_side_line_numbers} for a PR diff."""
    valid: dict[str, set[int]] = {}
    cur_path = None
    right_ln = None
    for raw in diff_text.splitlines():
        if raw.startswith("+++ b/"):
            cur_path = raw[6:]
            valid.setdefault(cur_path, set())
            right_ln = None
        elif raw.startswith("@@ "):
            m = re.match(r"@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@", raw)
            right_ln = int(m.group(1)) if m else None
        elif cur_path and right_ln is not None:
            if raw.startswith("+") or raw.startswith(" "):
                valid[cur_path].add(right_ln)
                right_ln += 1
            elif raw.startswith("-"):
                pass
    return valid
```

3. **Anatomy of a great inline comment (3–8 lines total):**
   ```markdown
   Shifting `x = -vm_window->x` here after the border check doesn't reduce `w`, so e.g. a `200x200` override-redirect window at `vm_window->x = -100` receiving `(10, 10, 180, 180)` gets `do_border = false`, shifts `x` to `100` with `w = 180`, and paints `dst_x = 100..279` over the right 2px border.

   ```suggestion
           if (vm_window->x < 0 && vm_window->x + x < 0) {
               int shift = -vm_window->x - x;
               w = (w > shift) ? (w - shift) : 0;
               x = -vm_window->x;
           }
   ```
   ```

---

## 3. Radical Brevity, Single-Issue Tickets & Zero AI Slop

Maintainers explicitly push back on multi-page walls of text and bundled tickets (`qubes-core-vchan-xen#48`: *"really hard to read"*; `qubes-issues#11331`: *"Please open separate issues for separate problems"*).

- **Strict length budgets:**
  - **Inline diff comment:** 3–8 lines (+ optional `suggestion` block).
  - **Top-level review (when cross-file context requires one):** ~10–25 lines (~1.5–2 KB max), never 8–12 KB.
  - **Thread reply:** 1–2 short paragraphs (2–5 sentences).
  - **`qubes-issues` ticket:** ~20–35 lines (~1.5–2.2 KB).
- **Strictly one problem and one component per issue and per PR:**
  - Never combine multiple components, repositories, or unrelated bugs into one `qubes-issues` ticket or PR.
  - Never pad a strong live bug (e.g. `#11328`'s 2-vCPU NetVM multicast panic) with secondary source-only nits.
- **Zero internal audit artifacts or meta-chatter:**
  - Strip all internal IDs (`W2-5-01`, `M5-01`, `11317a`), lab VM names (`qdb-test` -> `test-vm`), severity tags (`[HIGH — Availability]`), horizontal-rule dividers between every paragraph, stacked `"Update / Withdrawn"` edit logs, and defensive meta-disclaimers.
  - Use the standard Qubes issue sections (`Qubes OS release`, `Brief summary`, `Steps to reproduce`, `Expected behavior`, `Actual behavior`, and a single `Patch` / `PR` link) in plain, direct developer English.

---

## 4. Zero-Spam Editing, Scope Triage & Withdrawal Mechanics

1. **Pre-flight check before every post:**
   - Query `state`, `head.sha`, existing `reviews`, inline `comments`, and issue `comments` right before posting. Never re-post on an unchanged `head.sha`.
   - Use `"event": "COMMENT"` bound to `"commit_id": head_sha` rather than blocking `"REQUEST_CHANGES"`.
2. **Edit in place (zero notification emails) instead of posting follow-ups:**
   - Inline diff comment: `PATCH /repos/{owner}/{repo}/pulls/comments/{comment_id}`
   - Top-level PR review body: GraphQL `updatePullRequestReview(input: {pullRequestReviewId: $node_id, body: $body})`
   - Issue or issue comment: `PATCH /repos/{owner}/{repo}/issues/{num}` or `/issues/comments/{id}`
   - **Never** rewrite text that a maintainer has already quoted in a reply.
3. **Removing accidental off-scope comments or reviews cleanly:**
   - Issue comments & inline diff comments can be hard-deleted (`204 No Content`) via `DELETE /repos/{owner}/{repo}/issues/comments/{id}` or `/pulls/comments/{id}`.
   - GitHub's API forbids `deletePullRequestReview` on already-submitted (`non-PENDING`) reviews. To remove an accidental submitted review cleanly without email spam:
     1. Replace `body` with a 1-line withdrawal (`*(Withdrawn — unrelated to our audit; sorry for the unsolicited noise.)*`) via GraphQL `updatePullRequestReview`, **and**
     2. Collapse/hide it in the GitHub UI via GraphQL:
        `mutation($id: ID!) { minimizeComment(input: {subjectId: $id, classifier: OFF_TOPIC}) { minimizedComment { isMinimized } } }`
     3. Preserve all underlying technical analysis and test harnesses locally in the lab.
4. **Respect maintainer prioritization & show candid humility:**
   - When a maintainer defers secondary items (such as minor memory/FD leaks during an urgent security fix on `#188`), accept that immediately; reply (in 2–3 sentences) **only** if a deferred item hides a functional breakage (e.g. `.` missing in `load_clipboard_metadata`'s scanset wedging copy/paste for dotted VM names like `debian-12.1`).
   - If complex state-machine explanations draw readability criticism, apologize simply and candidly (*"Sorry for the wall of text — these interactions are gnarly to condense, trying my best to keep reviews and comments as readable as possible"*) and tighten the comment in place.

---

## 5. Easing Maintainer Load with Surgical Companion PRs

- **Do NOT open competing PRs** on files/functions a maintainer is actively modifying in an open PR (`#188`, `#189`, `#278`, `#279`, `#361`) — give inline `suggestion` blocks instead.
- **DO open small, conflict-free companion PRs** for standalone fixes in untouched files or sibling repositories that unblock or complete security-lab fixes:
  - `QubesOS/qubes-gui-daemon#190`: 5-line `BUFFER_SIZE_MAX` raise in `gui-common/double-buffer.c` for 4K/64 MiB clipboard images.
  - `QubesOS/qubes-manager#484`: matching `qubesmanager/clipboard.py` size cap + `.image` truncation + `.metadata` update alongside `#361`.
  - `QubesOS/qubes-core-qrexec#256`: `qrexec-daemon` `policy_pending` OOB read & signal-killed policy child slot cleanup for `#11331`.
- **Every companion PR must:** touch only one logical problem, pass deterministic **pre-fix behavioral FAIL -> post-fix PASS** tests (`-Wall -Wextra -Werror -fsanitize=address,undefined` for C; `pytest` + `pylint 10.00/10` + `black -l80 --check` + `mypy` + **in-process Codecov coverage** for Python — subprocess-only tests without importing the module under `coverage` fail `codecov/patch` & `codecov/project`), update explicit file manifests in **both** `rpm_spec/*.spec*` and `debian/*install` whenever adding a new `.py` or test file, **PGP-sign every commit** (`policy/qubesos/code-signing` requires every commit in a `QubesOS/*` PR to carry a valid OpenPGP signature from a key published on `hkps://keyserver.ubuntu.com` and GitHub), keep commit subjects `<= 60` chars with a `Fixes: QubesOS/qubes-issues#NNNN` trailer, check `git apply --3way --check` against other open PRs in the same repo, carry a 4–8 line plain-English description, and pass secret/lab-ID scanning.

### Empirical `@marmarek` & `@HW42` PR Review Preferences (Mined from 1,600+ Inline Reviews)
- **`@marmarek` triggers to preempt:**
  - **No lazy suppressions or test scaffolding in prod code:** Avoid `# pylint: disable=broad-except` (catch explicit `(OSError, ValueError, qubes.exc.QubesException)` instead) and never add `getattr(self.vm, ...)` workarounds to production code for incomplete test mocks — extend `TestVM` / `mock_app.py` instead.
  - **Raise `qubes.exc.*` (`QubesValueError`, `QubesPropertyValueError`), not raw `ValueError`**, on user/API-reachable paths (raw `ValueError` logs as an unhandled 500 error in `qubesd`).
  - **Parity & multi-distro compatibility:** Preserve `has_firewall()` / default XML-absence invariants across `AppVM` and `DispVM`, sync `.rst` manpages (`tool(1)` header for `pandoc`), avoid `sudo` (breaks minimal templates) and unconditional `$DISPLAY` assumptions, check `@anyvm` vs `dom0` (`@anyvm` excludes `dom0` in qrexec policy v2), and in C prefer `= { 0 }` initializers at struct declarations over separate `memset(&s, 0, sizeof(s))` calls (`qubes-core-qubesdb#86`).
- **`@HW42` triggers to preempt:**
  - **Honest threat-model framing & minimal invariants:** Never frame non-boundary bugs (`dom0 -> clipboard`, intra-VM `client -> gui-agent`) as security vulnerabilities; prefer the smallest single-pass C/Python invariant (`strsep` over two-pass `strtok` + `assert`, explicit `uint8_t padding[3]` in wire structs over temporary copy structs) with zero dead defensive branches.
  - **Exact `<stdint.h>` / `<inttypes.h>` types & `<err.h>` paths:** Use fixed-width types (`uint32_t`, `PRIu32`, `1U << 31`, `%zu`), geometric (`2x`) buffer growth to avoid `O(N^2)` reallocations on stalled peers, and split any unrelated cleanup into a separate commit or PR.

---

## 6. Qubes OS Cross-Component Technical Checklist

1. **Global Clipboard (`qubes-gui-daemon`, `qubes-gui-agent-linux`, `qubes-desktop-linux-manager`, `qubes-manager`, `qubes-desktop-linux-common`):**
   - Check all `dom0` writers (`qubes-guid`, `qui/clipboard.py`, `qubes_config/widgets/gtk_utils.py`, `qubesmanager/clipboard.py`, `qubes-dom0-copy-to-clipboard`).
   - `.source` vs `.metadata`: `clipboard_holds_image()` and `xevent_timestamp` come from `.metadata`, while `evaluate_clipboard_policy()` reads `.source`. Writing `.source` without updating `.metadata` and truncating `.image` pastes stale VM images under the new `.source` policy identity.
   - `/var/run/qubes` (`2770 root:qubes`): hold `appviewer.lock`, ensure `umask(0007)` (`0660`) when running as `root` so `qubes-guid` (`user:qubes`) never hits `EACCES` -> `exit(1)`, and write `.source` **last** in place (never `os.replace`, which breaks `pyinotify`).
   - X11 `Time`: 32-bit `CARD32` on the wire (~49.7-day wrap) vs 64-bit `unsigned long` on LP64 (`0UL - T >= 1UL << 31` underflow).
   - Valid VM names allow `.` (`[A-Za-z][A-Za-z0-9_.-]*`, e.g. `debian-12.1`).
2. **GUI Agent / Daemon X11 & SHM (`vmside.c`, `xside.c`, `double-buffer.c`):**
   - `/usr/bin/qubes-gui` runs as `uid=0` `root` (`KillMode=control-group`, no `Restart=`), while `Xorg :0` and apps run as `uid=1000` `user`: `errx(1)` on recoverable wire payloads kills all open windows in the qube; drain vchan bytes and warn instead.
   - Check `act_type == expected && act_fmt == 32` after `XGetWindowProperty` before 8-byte `Atom *` / `unsigned long *` casts on LP64; clamp `nitems = 0` when `act_type == None` (unset property); always `XFree` non-NULL `data` even when `nitems == 0`.
   - In `do_shm_update()`, test all 3 backing modes (`shmseg`, `g->screen_window` with negative `vm_window->x`/`y` and off-screen coords, and no-image windows) plus docked tray modes with `w == 0 || h == 0`.
3. **Xen / `libvchan` / `qrexec`:**
   - `qrexec_process_io()` treats `libvchan_wait() < 0` as fatal before draining unread ring data; level-triggered `epoll` fds must drain both `evtchn_fd` and `xs_fileno` on every exit path.
   - Shared-ring `shr->prod` / `shr->cons` are untrusted peer-writable memory (TOCTOU between pre-checks and blocking `libxenvchan_*()`).
   - `qrexec-daemon` installs `SIGTERM` with `sa_flags = 0` (expects `EINTR`); `SHUTDOWN_suspend` fires `@releaseDomain` without setting `XEN_DOMINF_dying`.
4. **Qrexec RPC Scripts & Multi-Distro Targets:**
   - Always pass `--` before `"$@"` in `/etc/qubes-rpc/*` wrappers around `argparse` CLIs; escape qrexec arguments over UTF-8 **bytes** (`ord > 0xFF` breaks 2-digit `_xx` escapes); check `policy.RegisterArgument` global `+arg` uniqueness across qubes and Debian `vm-bookworm` Python 3.11 compatibility.
