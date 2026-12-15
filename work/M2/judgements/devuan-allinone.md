# Judgement: followups/devuan-allinone.txt (reply to <179706232691.2821643.16917241167608985966@proton.me>)

Reader: waterfish, who got a 2-patch series this morning claiming "5 of 5 leaked as shipped, 0 of 5 with 2/2".
What they need first: which claims were wrong and whether they should still apply anything.

Good as drafted: opens with the two errors in plain words; verbatim S3 output and the apt failure are the right
proof lines; scope ("not tested") is honest; no defensiveness, no model names.

Changes:
1. First paragraph: name the exact wrong statement ("5 of 5 as shipped, 0 of 5 with 2/2") so the reader can map it
   to the first mail, then say what still holds (2/2 as sent, locked passwords, nodev) before what v2 changes.
2. Results table: the draft mixes units in cells ("0/5 blocked out", "0/3, 3/3 allowed") and wraps a cell over three
   lines. Replace with a fixed-width table, one column pair per build (blocked / allowed), values copied from the
   README results table (stock and v2 logs).
3. Add the one caveat the draft dropped that matters for 2/2: the updates-proxy forwarder now starts a few seconds after
   qrexec, so an update right after boot can fail once ("Unable to connect to 127.0.0.1:8082"). Seen once in the
   sent-series run; it worked a moment later.
4. Say the first mail's "a template built from scratch wasn't tested" is no longer true, and give the direct link to
   the fixed script (`07` v2), since the first mail linked the broken one.
5. Proof link: README permalink at tracker e64f3f0.
6. Wrap prose at 72 columns; verbatim log lines kept as they are even when longer.
