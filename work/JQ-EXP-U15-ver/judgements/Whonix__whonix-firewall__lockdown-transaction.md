# Judgement: Whonix/whonix-firewall new PR (EXP-U15-ver-01-whonix-firewall-lockdown-pr)

Judge: JQ-EXP-U15-ver (separate from the audit and verifier lanes; this session runs on Opus 5.5, so this is also the prose pass).

What a maintainer needs first: what breaks (a failed service restart drops the loaded ruleset before the drop policies arrive), that a user reported it on the Whonix forum and arraybolt3 agreed an atomic swap is better in that case, and what the PR does (one nft transaction, old commands as fallback). The lane draft already led with that; kept.

Proof lines: the table (59/95/62 packets before, 0/0/0 after) is visible; the five folded trace blocks were checked line by line, in order, against the published logs at e4a2e2ab (0 missing lines in each).

Changes against the lane draft:
- Lead: "the gateway filters nothing" -> "traffic from the gateway itself goes out unfiltered" (what was measured; input during the gap was not tested).
- Said that enable-firewall is the same on master (tested on 19.5-1; no commit to the file since 2026-08-07, tag 19.5-1 is 2026-09-29).
- Added a 4-line reproducer with nft monitor, built only from commands the lab ran (scripts/kit/gw-fail-reload.sh, gw-recover.sh, gw-watch-start.sh).
- Impact: "a default gateway sends none" -> "sent none in 18 minutes of use" (the evidence is one 18-minute reject-counter reading).
- Not tested: added the workstation's own lockdown (same function, also changed by this PR).
- Added one sentence on restart duration: the failing restarts took 44-91 s with the PR and 17-50 s without. In every trial systemd failed within 1-2 s of the nft --check error, so the time is rule generation and checking before the lockdown (unchanged code); another idle test qube ran during the fix run. Without the sentence a reviewer comparing the two folded traces (17.21 s vs 44.36 s) would ask.
- Folds kept as they are (before, after + recovery, function + boot): each is a distinct run a reviewer would open.
