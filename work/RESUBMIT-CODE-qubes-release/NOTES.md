# NOTES RESUBMIT-CODE-qubes-release

host: <lab-host> boot_id f5499e3c-8777-430a-b19c-e05bdad32330
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-14T22:06:11Z
guide read: qubes-qubes-release (references/repos/qubes-qubes-release.md + families/packaging-system.md) 2026-12-14T22:06:11Z

session 2026-12-15 (model claude-opus-5-5, writer gate pick while Fable 5.2 is constrained)
skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council 2026-12-15T11:17:19Z
guide read: qubes-qubes-release (references/repos/qubes-qubes-release.md + families/packaging-system.md) 2026-12-15T11:17:19Z

session 2026-12-15 (model claude-opus-5-5, long-lived session, resume 5)
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-15T11:35:55Z
guide read: qubes-qubes-release (references/repos/qubes-qubes-release.md + families/packaging-system.md) 2026-12-15T11:35:55Z
host check 2026-12-15T11:52:32Z: this lane runs on aws4 (<lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330), not aws2; heavy jobs here need lab-capacity.sh first

progress 15 Dec (ai-gateway-anthropic/claude-opus-5-5 and anthropic/claude-opus-5-5; code edits and commit message at 13:29-13:43 UTC by anthropic/claude-opus-5-5):
- decision: rewrite (shrink) - PR-38/DECISION.md; plan PR-38/PLAN.md; council round 1 (plan) blocking, answered in /srv/lanes/council/RESUBMIT-CODE-qubes-release-pr38/round-1/RESPONSES.md
- commit 71baea672482d9ac3f2c44230e7c664a2d5d269b tree 69a15574b156aa73b0fb6f0fbf7db5df46351a5c on main f5da609; shortstat +12/-3 (PR head b15804d +14/-6); cherry-pick onto release4.3 clean (b0dc9e5)
- duplication: places deciding new-install trust 1 base / 2 head / 1 revision; key-file lists in spec 1/2/1; places removing keys 1/1/1
- CI builds (builderv2 r4.3:build:host-fc41 via podman on aws2): r43rev, mainrev, mainstock, r43head all exit 0; file lists identical to stock; scriptlets differ only in %posttrans; install-job exit 0 everywhere
- container arms (7): stock removes nothing; revision removes; PR head loses the devel key when qubes-repo-devel is installed during the delay; revision keeps it
- live run aws4-lab-dom0 boot_id 67a87fa9 14:20-14:41 UTC under /root/e2e/LOCK: 4 arms as expected, restore clean (rpm -V clean, fresh-install key set, repo-devel removed); SWAP.log START/SWAP/REVERT/END lines written; lane files removed from the lab
- proof folder proof-for-publish/QubesOS__qubes-qubes-release__38 (README style-check 0/0)
- pending: council round 2 (patch) waiting for a critic slot since 14:07 UTC; then shape round, FACTS.md, push.md, bundle, queue item, SUMMARY.md, STATUS
