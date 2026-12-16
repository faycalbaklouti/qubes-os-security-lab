# QubesOS/qubes-desktop-linux-manager#363: decision

Decision: rewrite (shrink), queued as pr-revision. Written by Claude Opus 5.5 in this lane (RESUBMIT-V3-desktop-linux-manager); every changed line typed in this session.

- The PR head (931a8ba1) adds `math.isfinite()` plus a 0-100 clamp. The clamp changes finite values the bug doesn't involve. The existing `except ValueError` clause in `handle_err_line()`, the owner, already skips unparsable lines; adding `OverflowError` to it fixes the symptom with one line.
- Same design as the earlier rework (lane RESUBMIT-CODE-desktop-linux-manager, Claude Opus 5.5; its aws2 transcript is no longer on aws2, so the code was typed again here). The final tree equals that rework's shape-reviewed tree f97668588633a3800c426f279ca6a8b58eba5f47, so its live proof proofs/QubesOS__qubes-desktop-linux-manager__363-r2 holds and is not repeated.
- Commits: fix alone, then the test that needs it (rule of 15 Dec). No Co-authored-by trailer.
- Title: "updater: ignore infinite progress values [bug:low]" (commit subject; `updater:` is the prefix the log uses for qui/updater, 50 to 2).
- No reply: marmarek's 9 Dec comment set the review order and asked for no change.
- shortstat vs main: head 2 files +38 -1 (5/1 production); revision 2 files +36 -1 (1/1 production).
