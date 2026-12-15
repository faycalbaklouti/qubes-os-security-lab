# HELD: EXP-U10-ver-wayland-combined-pr (QubesOS/qubes-gui-agent-wayland)

Judge lane: JQ19-U10, 2026-12-12. Decision: hold (tracker only). Nothing posted. Proof stays published:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1d43207f7e7cd6f4aea719b090b2accb237d05f7/proofs/QubesOS__qubes-gui-agent-wayland__clipboard-popup-dump-ack/README.md

## Why held

1. Dormant, unshipped repo with our PR already waiting. No upstream commits since Oct 2023 on `for-review`; the
   compositor is experimental 0.0.1 and not shipped in Qubes 4.3. Our PR #1 (opened 2026-12-11) has no
   maintainer reaction. A second PR there adds noise nobody is positioned to review.
2. Five fixes in one PR (two clipboard aborts/stall, a popup focus assert, dump-ack queue leak, a systemd unit
   typo) across C and Rust. That breaks "one problem per PR" and would have to be split before review anyway.
3. Harness-only (wlroots 0.16.2 in a container, cargo check). Not run in a Wayland AppVM, so rule 6a allows at
   most a draft, and a draft in a dormant repo is pure queue weight.

## Unblock criteria

- A maintainer activity signal on qubes-gui-agent-wayland (a commit, or a review/merge of PR #1), or a
  maintainer asking for Wayland agent fixes.
- Then: split into separate PRs (unit typo alone first, it is trivially reviewable; then dump-ack leak; then
  clipboard; then popup focus), each run in a booted Wayland test qube if the agent can be installed there,
  otherwise opened as drafts that say so.
