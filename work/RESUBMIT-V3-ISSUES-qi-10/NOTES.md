# RESUBMIT-V3-ISSUES-qi-10 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16 03:50 UTC (model: claude-opus-5-5, writer gate: Fable unavailable at lane start)

- Duplicate check: the five items are edits of our own open issues. Other queue items for them: RESUBMIT-ISSUES-qi-4-qubes-issues-11377 and -11380 (held 16 Dec 00:01 UTC, never posted, superseded by this lane). RESUBMIT-CODE-desktop-linux-manager-366 is the PR revision for #11384's fix, not an issue edit.
- No comments on any of the five issues (snapshot 2026-12-16T03:03Z), so no sentence a person quoted exists; no maintainer dispute.
- All five fix PRs are open: qubes-core-qrexec#261, qubes-video-companion#48, #49, qubes-desktop-linux-manager#366, qubes-gui-agent-wayland#1.
- Kinds stay bug:low (no SEC-KIND-XFAM verdict for these; none crosses a boundary under the Qubes threat model: own-qube DoS, missing exit behind an ask policy, dom0 listing failure (DoS), cosmetic menu markup by the device-providing qube, own compositor memory sent to dom0 on a user copy in an unshipped package).
- Shared labs had no room for a fresh steps run (16 Dec 03:5x UTC: aws3/aws4 lab dom0s unreachable, e2e1 labs ~145 MB free and locked), so #11377 uses the 14 Dec steps-as-written run of the earlier rework (evidence only, its text is not reused) and the other four use the commands their PR proofs ran, with qube names replaced by roles.
- R4.3 VM repos (current, current-testing, unstable; fc43, fc44, fc45) list no qubes-gui-agent-wayland or compositor package (checked 16 Dec).
