# L5b-qubes-core-admin-addon-whonix-32-body: done

Target: https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32 (in-place body edit, posted 2026-12-13T02:25Z with add_traces.py through `JQ-L5b/apply.py`).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/README.md

## Gates
1. PR open, not draft, head `94a3dc3df92456281ad5876870fd11b782f996b9` = the head the proof built. 0 comments, reviews or threads; nothing quoted or answered. Matrix inbox checked: no invisiblethingslab.com message after 00:25Z (latest ITL entries 12 Dec 15:29 and 17:58), so nothing asks us to stop or slow down on QubesOS repos.
2. Proof: base cc2b3689 and head 94a3dc3d RPMs installed in turn in nested Qubes OS 4.3.2 dom0 (dom0 TZ America/New_York), with clones of whonix-workstation-18 / whonix-gateway-18. Before: `qubesdb-read /qubes-timezone` in the Whonix AppVM prints America/New_York. After: templates get anon-timezone=1 after a qubesd restart, the AppVM read fails (rc=2). Regressions: template switch to fedora-44-xfce and back, opt-out survives restart, kicksecure=1 skipped, gateway boots; stock RPM restored with rpm -V clean. Passes.
3. Clarity: the live body's first four paragraphs were already clear and are kept byte for byte (the lane draft only reworded them). Only the Verification section changed.

## What changed against the live body and the lane draft
- Verification now has the few decisive lines visible, a plain list of the regression results, an explicit "Not tested live" line (fresh qvm-template install / feature-set path, StandaloneVMs, disposables), the proof link, and three folds (before, after, regressions + restore).
- Removed the unit-test counts ("8 tests ... 6 fail before, 8/8 pass", main and release4.3): those tests are out of tree and no published log backs the numbers (not in this proof, not in Trace 54, not in the patch evidence folders), so per the maintainer-review skill rule (publish, rerun or cut) the claim was cut. pylint 10.00/10 and black clean stay, backed by the proof's unit-ci.log; the long pylint report fold became one sentence.
- Gateway: the draft said the gateway "bootstrapped Tor to 100% (done)", but the trace also shows `systemctl is-active tor@default` -> `inactive`. The body now gives both facts with the log's timing (bootstrap line 15 s after qrexec came up; the is-active check ran right after boot).
- Lab qube names (e2e-l5-ws/gw/wst/gwt/fed) mapped to test-* names and the internal run path to /root/e2e/ in folds and key lines. "Written with AI assistance." stays last; "Fixes QubesOS/qubes-issues#11308" kept.

## Rendered check
Live body identical to the dump (13919 chars), OPEN, head unchanged, <details> 3/3, fence lines 8, disclosure last. GitHub render: 3 <details>, 4 <pre>, no stray fence. Logged with log_action.sh.
