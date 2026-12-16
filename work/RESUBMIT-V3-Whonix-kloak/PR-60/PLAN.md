# PLAN: Whonix/kloak#60 rework (code and text)

## Problem

`find_wl_compositor` (runs as root at `kloak.service` start) writes `XDG_RUNTIME_DIR`
(read from the compositor's `/proc/<pid>/environ`) and `WAYLAND_DISPLAY` (a socket name
listed in that directory) into `/run/kloak_wl_compositor_data`, which `kloak.service`
reads as a systemd `EnvironmentFile`. A newline in either value adds extra assignments to
that file (shown live on base bf7ab35, Debian 13.8, kloak 0.9.2-1; issue #59, tagged
`[bug:low]`, judge agreed). The current PR head 2c0d2db6 (one commit, +11 lines) checks
both values after a socket was selected and aborts the scan. The session that wrote that
commit is unrecorded, so the code must be written again in this lane.

## Owner

The state is the set of candidate values `scan()` collects: `xdg_runtime_dir_set`
(filled at lines 272-287, which already skips empty or undecodable values with
`continue`) and `wayland_socket_list` (filled at lines 290-306, which already filters
names with `startswith("wayland-")`). Both filters exist; the bug is that they are too
loose. Places this patch will change: those two filters, nothing else.

## Options

A. Keep the current shape: two `re.fullmatch` checks after selection that log
   "Unsafe ..." and `return False` (+11 lines). Same tree as today if retyped, so the
   12 Dec end-to-end proof still holds. Cost: a second place that decides which values
   are acceptable, next to the two filters that already do; a hostile entry that sorts
   first aborts the whole scan instead of being skipped.
B. Tighten the two existing filters: add a value to `xdg_runtime_dir_set` only if it
   fullmatches `/[A-Za-z0-9._/-]+` (replaces the `!= ""` test, which the pattern
   covers), and accept a socket only if its name fullmatches `wayland-[A-Za-z0-9._-]+`
   (replaces `startswith("wayland-")`). One short comment says why (the values go into
   an EnvironmentFile). Unsafe entries are skipped silently like the file's other
   unusable entries, and a bad entry can't hide the real compositor's socket. About
   +3/-2 lines. Needs a new end-to-end run (new tree).
C. Quote or escape the values when writing the file. Rejected: systemd's EnvironmentFile
   quoting rules are easy to get wrong, and an allow-list is the simpler choice.

## Maintainers' preference (evidence)

- The file's own idiom is to skip unusable entries silently: lines 269-271, 282-285,
  297-301, 307-311 ("Logging not desirable here ...").
- Aaron Rainbolt, the file's main author (9 of the last 11 commits to it),
  reverted a redundant check with "Revert misguided fix, adjust AGENTS.md to avoid
  future suggestions of this kind" (11544e5): a check that surrounding logic already
  covers is not wanted. Option A adds a second check beside the existing filters.
- kloak keeps no tests in this repository: its AGENTS.md says tests "live in the
  AI-maintained dist-ai repo, not here". So the PR stays one fix commit; the regex
  cases go on the proof page as a standalone check, not into the repo.

## Choice

B. One commit, message in the repository's plain style, `Fixes #59`. Title kept:
`find_wl_compositor: validate runtime dir and Wayland socket [bug:low]`.

After round 1 (GPT 6.3 Astra; RESPONSES.md): allow-list kept (point 1 rejected with
reason, the limit is stated in the facts); a mixed run added (real labwc plus a hostile
socket in the same session); text uses the bold testing fold plus one plain trace fold.

## Verification plan

Build `kloak` .deb from base bf7ab35 and the new head in a Debian 13 KVM guest on the
lab host, install each, rerun the 12 Dec harness (`kloak-e2e.sh`): case 1 newline in
the socket name (AppArmor enforcing), case 2 newline in `XDG_RUNTIME_DIR` (profile in
complain mode), case 3 real labwc on tty1 with the uinput grab check. Arms: base, head,
base again (revert). Plus a standalone check of both patterns (valid `wayland-0`,
`wayland-labwc`, `/run/user/1000`; newline, relative path, slash in name rejected).

## Text

The body comes from `prose_writer.py` (FACTS.md, final diff, three merged kloak PR
bodies), then one cut-only prose round. Visible: what breaks and the change in two short
paragraphs. Bold "Testing and verification" fold: three to five sentences plus the
decisive lines. Then `Fixes #59` and the one-sentence AI disclosure added by me.
