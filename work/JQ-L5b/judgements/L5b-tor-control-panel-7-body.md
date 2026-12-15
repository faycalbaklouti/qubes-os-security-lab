# L5b-tor-control-panel-7-body: done

Target: https://github.com/Kicksecure/tor-control-panel/pull/7 (in-place body edit, posted 2026-12-13T02:35Z with add_traces.py through `JQ-L5b/apply.py`).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/README.md

## Gates
1. PR open, not draft, head `7d03d4939c58025b560c9d8c13d405c05b858ff0` = the head the proof built. 0 comments, reviews or threads; nothing quoted or answered.
2. Proof: `.deb` builds of base 1c65cc0f and head 7d03d493 in a whonix-gateway-18 clone, five `leaprun tcp-write-torrc` cases as user. Before: every case rc=0, file overwritten (arbitrary exec plugin line even passes tcp-validate-torrc and tor --verify-config), spurious unicode-show error on clean input. After: valid_clean rc=0 with empty stderr; the four bad cases rc=1 with the expected errors and the file untouched. Regression on head: obfs4 bridge config validated, Tor bootstrapped to 100% over real obfs4 bridges, panel shows obfs4; parser check accepts obfs4/snowflake lines. Passes with the caveat below written into the body.
3. Clarity: replaced paraphrased "log lines" with real ones and stated a timeout the draft hid.

## What changed against the lane draft
- The draft's base key lines (`-> wrote 'L5NotATorOption 1'` etc.) were paraphrases formatted like log output. The visible block now quotes real lines from before-base.log / after-head.log; the other base cases are summarised in one plain sentence.
- The regression log shows the test client's `leaprun tcp-write-torrc` call timing out after 20 s (TimeoutExpired, rc=1) before the file check; the draft said only that the config "passed" and Tor bootstrapped. The body now says the call timed out although the file held the sent configuration, and that the later FIFO cases (reworked client) returned normally on both builds. The lane's unpublished raw base log shows the same older client also timing out on base, so this looks like a test-client artefact; the body doesn't cite that unpublished log.
- Added the low-priority framing from #6 (user is in group debian-tor and can already send SETCONF) and kept the old body's 10-config sandbox claim by pointing to #6 where those runs are.
- Screenshots: kept only the obfs4 panel (normal use with the new validation); dropped the direct-connection panel (adds nothing) and the unused base panel.
- Folds: before, after, regression, parser check (8 lines, covers snowflake acceptance that the live run didn't exercise). ANSI codes stripped; lab qube names e2e-l5-gw / e2e-l5-gw2 -> test-gw / test-gw2 and the internal run path -> /root/e2e/ in the folded traces (the screenshot title bar still shows the qube name).

## Rendered check
Live body identical to the dump (26141 chars), OPEN, head unchanged, <details> 4/4, fence lines 10, disclosure last. GitHub render: 4 <details>, 5 <pre>, 1 <img> (raw URL checked: HTTP 200, image/png, 79081 bytes). Logged with log_action.sh.
