# L5b-privleap-12-body: done

Target: https://github.com/Kicksecure/privleap/pull/12 (in-place body edit, posted 2026-12-13T02:20Z with add_traces.py through `JQ-L5b/apply.py`).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a7940bf6b4c5fe9b9ea256fd90e29695378ef20e/proofs/Kicksecure__privleap__12/README.md

## Gates
1. PR open, not draft, head `643255e82a77467a41b7dd6b390fceb066862595` = the head the proof built. 0 comments, reviews or threads; nothing quoted or answered.
2. Proof: `.deb` builds of base f78dcfdd and head 643255e8 in whonix-workstation-18 and whonix-gateway-18 clones (the lane's 02_debs_head.log shows the head privleap.py hash 9eaf5bda in both templates). Before: `leaprun l5-second` echoes the stdin marker; duplicate keys accepted (last wins). After: no stdin; duplicate key -> "Multiple 'StreamStdin' keys" and "Failed initial config load!". Regression: privleapd active again after removing the test files; shipped anondate-verified-only-* actions rc=0 on the gateway. Passes.
3. Clarity: the draft showed the parse error but not its consequence. The head log shows privleapd failing to start (systemd gives up after restarts). The body now says so and notes that the base parser already fails the load the same way for duplicate AuthorizedUsers, AuthorizedGroups, TargetUser and TargetGroup (privleap.py lines 1636-1664 at base), so a maintainer can judge the behaviour change.

## What changed against the lane draft
- Lead rewritten in plain words, including the effect (later actions pass the caller's stdin to their command) and "last one wins" for duplicates (observed on base).
- Added the config-load failure and the consistency with the existing duplicate-key checks; added `main: CRITICAL: Failed initial config load!` to the visible key lines.
- The 2-line parse_config_file() unit fold became one sentence (it repeats the live result; the log stays in the proof).
- Kept the existing autopkgtest caveat from the old body in one sentence.
- Lab qube names e2e-l5-ws / e2e-l5-gw -> test-ws / test-gw in the folded traces. Three folds: before, after, regression.

## Rendered check
Live body identical to the dump (12759 chars), OPEN, head unchanged, <details> 3/3, fence lines 8, disclosure last. GitHub render: 3 <details>, 4 <pre>, no stray fence. Logged with log_action.sh.
