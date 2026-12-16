# RV3CAL-704-OWN round 1 (shape, tree 3e2c1a389d96caff1d85c3e9a883ef02bf49e08b): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux, session of 16 Dec 2026 06:16Z), who wrote every firewall.py
line of this tree in that session. Critic: GPT 6.3 Astra (another family). Result: clean, ship.

Why a new council item instead of round 4 of RV3CAL-704: the code under review is new (the pre-judges held the earlier tree
for its authorship and asked for the firewall.py change to be written again), so its shape review starts as round 1 of its
own item; RV3CAL-704 rounds 1-3 judged the earlier tree d043d638.

`git diff --shortstat` against main: earlier tree d043d638 2 files changed, 120 insertions(+), 26 deletions(-) (non-test
+28 -10); this tree 2 files changed, 125 insertions(+), 31 deletions(-) (non-test +34 -15). The growth comes from the
parser's original-direction dict (8 lines out, 8 in, in place of three added branches and a guard) and two comments on
non-obvious mappings. Nobody asked for a smaller revision; the reason is in SHAPE-CONTEXT.md (C3.1).

- Smallest fix: agreed, the production diff does only the numeric range compare and the portless handling.
- Ownership: agreed; `is_blocked()` decides, the parser and `conntrack_drop()` don't repeat the decision, one caller.
- Reuse: agreed; `prepare_rules()` maps in the other direction and has no matcher to call; tests reuse
  `TestNftablesWorker`, `WorkerCommon` and the `BytesIO` subprocess pattern.
- Deletions: none; agreed.
- Scope: agreed. "The supplied tests establish command selection, not live deletion": the live run on the installed
  package is repeated for this tree on bare-metal Qubes OS 4.3.2 (proof folder `logs/live/`).
