# L4-wg2-core-wg-2-body: done (JQ24-wg2, 12 Dec 2026 ~20:48 UTC)

Target: https://github.com/James333666999/qubes-core-wg/pull/2 (head a4e4b88, 0 comments, 0 reviews; checked again right before the edit)
Action: one in-place PATCH of the PR body (updated_at 2026-12-12T20:48:07Z). Title unchanged ([bug:mid]). Logged in ACTIONS.md.
Body: 15.3k chars (planned version was 32.7k with 7 folds), 3 balanced folds. Posted text: JQ24-wg2/jq24-body.md; old body: JQ24-wg2/jq24-2-old-body.md.

What changed vs the planned body and why:
- Lead split into 2 plain sentences (what broke), then a short list of what the PR changes, instead of one 90-word sentence.
- Result table extended to T1-T5, kill switch, normal use and IPv6 (T4/K/R/IPv6 were only in prose), stock T1 cell notes that the injected table survives `qvpn use srv1`.
- Decisive T1 lines (stock 10 cleartext SECRET frames, PR "invalid IPv4 DNS", 0 frames) kept visible above the folds.
- Tar check framed as hardening in its own paragraph: busybox tar on stock already skips the `..` symlink and strips `../`, only the absolute symlink is extracted; PR refuses the whole archive (behaviour change stated).
- Hand-packed tar for the PR gateway (PR mkvpn.sh refuses the bad configs), make test 48/48 on both, rootfs checksum refusal stated in one paragraph.
- Untested scope kept: real VPN provider, qcwg-new.sh dom0 flow, qvif hotplug races (make test only).
- 7 folds -> 3: T1-T3 stock+PR; T4/T5/kill switch/normal use/uplink capture stock+PR; build + checksum + make test. Repeated status dumps, responder hit lists, boot banners, duplicated tar listing and ANSI colour codes trimmed, with "[...]" markers; full raw logs behind the eff29ae proof link. Internal lane path /tmp/l4wg2-* shortened to /tmp/tampered*.gz (noted in the fold).
- Removed the stale "Traces 60 and 63" sentence (earlier v1/v2 images).
- No lab host or qube-prefix names; "Written with AI assistance." last.

Issue #1: left unchanged. Item 7 already says "Hardening: validate tar tvf entries ..." and claims no exploit, so it does not overstate the live result; no one has quoted it, but an edit would add noise without fixing anything.
Rendered page checked once: table and 3 folds render, "Fixes #1." still links #1 under Development.
