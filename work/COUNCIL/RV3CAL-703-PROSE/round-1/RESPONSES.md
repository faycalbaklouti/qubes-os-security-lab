# RV3CAL-703-PROSE round 1: responses (Claude Opus 5.5, 16 Dec 2026)

Result: clean, 0 open reader points. Critic GPT 6.3 Astra (cut and reader); writer of the draft Claude Fable 5.1
(prose_writer, MODEL.txt `claude-fable-5-1`).

- Title: 0 cuts; it stays `Add qubes.ConnectUDP and qvm-connect-udp [feat:mid]`.
- Body: all 12 cuts taken as they came back. No restoration needed: the issue link stays in the Fixes line, the policy caveat
  (QubesOS/qubes-core-admin#997 and the late wildcard rule on stock 4.3) stays, no security claim was made or cut, and the
  deleted sentence about the tests commit described the diff outside the testing fold. Each changed claim was checked against
  FACTS.md: 256 senders by default and up to 4096, 60 s expiry, 20 ms longest pause, 250 ms without a read, `--bind` and
  `--max-senders` covered only by the Python tests (`test_11`, `test_12`, `test_13`).
- The only edit after the round: trailing whitespace removed from one line. body.md is otherwise the cut text byte for byte.
- Reader, answer 5 (questions a maintainer may ask: ordering against #997, a slow receiver stalling other senders, late
  replies after expiry, the cost of sock_diag): answered in the man page and in our review answers of 9 Dec; not added to the
  body, which the 15 Dec standard keeps short.
- Reader, answer 6 (skimmed sentences): the limits, expiry and packaging sentences are facts a packager checks; the
  disclosure sentence always stays. Kept.
- Reader, answer 7: wants to see loss with and without the buffer checks; those measurements are in the PR's comments of
  4-9 Dec (linked from FACTS.md), not repeated.
