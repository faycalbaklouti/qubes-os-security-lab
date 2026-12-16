BLOCKING: none

NON-BLOCKING:
- The smallest fix is to record accepted onion services and lookups per connection and filter descriptor events against that state. The diff does only that. | Keep the three parts: recording, classification and delivery.
- `FilteredControlPortProxySession` owns the state in `usr/lib/onion-grater:279-280,296-299`. The reply rewriter at `738-763` updates it, `is_my_hs_desc_event()` at `414-444` decides ownership, and `event_cb()` at `472-487` enforces it. Lines `602-603` explain retention across reconnects. | No duplicate ownership calculation or scheduling to remove.
- I searched the reconstructed base for `HS_DESC`, `HSFETCH`, `ONION`, lookup limits, `is_my_stream()` and response rewriters. There is no existing onion ownership helper. `proxy_line()` at `344-361` and the rewriter chain at `765-801` already provide the reply hook. | Keep the assignment at `763`. The repeated assignment flagged by the checker installs a different rewriter.
- No test files changed. The external tests described in `FINAL-TESTS.md:7-16` check observable delivery, rejection, eviction and redaction. None merely exercises a guard. | Delete no tests or functional branches. The artificial ordering test documents a limitation rather than a live regression.
- Remote subscriptions now distinguish connections from the same workstation and retain only the last 1,000 accepted lookups. Previously requested addresses can still reveal later lookups by another workstation (`FINAL-TESTS.md:10`). | Keep that limitation explicit. No command permissions, configuration defaults, operators or existing tests changed.
- `DECISION.md:14-18` describes 76 additions and treats every `FAILED` event alike. The reviewed tree `763c7a60a4ba1e923e64b416f178d08ffd7ba61d` has 84 additions and distinguishes failure reasons at `usr/lib/onion-grater:428-444`. | Discard the stale figures and description when preparing the submission.

CHOICE: n/a

VERDICT: ship
