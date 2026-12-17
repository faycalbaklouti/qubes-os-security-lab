# Test results on the final tree 763c7a60a4ba1e923e64b416f178d08ffd7ba61d (commit e86e28f2)

## End to end, run A (real Whonix <version> gateway + two workstations, KVM; run B in progress)

| Case | shipped 3:14.4-1 | stock master | fix | fix reverted |
|---|---|---|---|---|
| 40_bisq: HS_DESC events workstation A got about B's onion and B's two HSFETCHes | 39 | 37 | 0 | 37 |
| 40_onionshare: events A got about B's onion | - | 34 | 0 | 34 |
| B visits an onion over SOCKS that A never looked up: A sees it | - | RECEIVED | nothing | - |
| Limit: A HSFETCH X + SIGNAL NEWNYM, then B visits X: A sees it | - | RECEIVED | RECEIVED (limit) | - |

Owner delivery (must keep working): in every Bisq case B got its own UPLOADED (15 or 16 of 16 uploads before its DEL_ONION; the fix arm's 16th upload result had not arrived when B sent DEL_ONION at 11.7 s, the other arms' last result came at 9.4-10.6 s and their DEL_ONION at 12.7-16.9 s), RECEIVED for the existing onion and FAILED for the never-published one. stem's await_publication (OnionShare) completed in 3.2 s (stock), 3.2 s (fix), 3.4 s (reverted). `--complain` with the fix: A got all 39. Default profile only, stock and fix: GETINFO version, status/circuit-established, net/listeners/socks (rewritten to 127.0.0.1:9150) and SIGNAL NEWNYM answer 250, SETEVENTS HS_DESC answers 510. Browsing from both workstations: IsTor true, HTTP 200, stock and fix.

## Harness (real onion-grater, mock tor)

fix 43/43; master 19/43 and fix reverted 19/43 (24 failures each: every leak, split, FAILED-routing, DEL_ONION, refused-HSFETCH and bound check). Includes: FAILED UPLOAD_REJECTED owner only, NOT_FOUND asker only, UNEXPECTED both; IGNORE reaches nobody; eviction after 1000 newer lookups; PrivateKey redaction kept; loopback client gets all; second connection of the same qube gets none of the first one's events. Artificial ordering (owner's event in the same write as the reply, which tor doesn't do): owner lost 30/40 UPLOADED and 29/40 RECEIVED with the fix.

## Repository tests as CI runs them

dist-ai 09c734bc in debian:trixie-slim: `dist-ai-tests-all --core --component onion-grater` PASS and `onion-grater-tests-e2e` 15/15, on master and on the fix (the core suite ran on tree 1611e188; it tests profile matching, which the final revision didn't touch; it is re-run on 763c7a60 for the proof).

## Mechanical shape check

`style-check --kind shape`: 0 failures, 2 warnings: size (84 changed lines, 46 code lines; no smaller change keeps Bisq 2, Haveno and OnionShare working), same-stmt (`response_rewriter = _response_rewriter`, the file's existing chaining idiom, twice on master).
