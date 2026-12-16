# Round 1 (shape) responses, QubesOS/qubes-core-agent-windows#20

Tree reviewed: `8e31a0db68ea83db4edcb7db0c7487eb33b067a0` (commit `feeff7069b990967d3cf9ed579bea2c88dd58d01`, message reworded from the tested commit `ff064ef2`, same tree). Author of the code: Claude Opus 5.5. Critic: GPT 6.3 Astra (another family), `ship`, no blocking point.

- NB 1 (keep the validation and the failure reporting omeg reviewed): agreed, no change.
- NB 2 (`wWinMain()` owns the request, keep both extra bytes): agreed, no change.
- NB 3 (no shared validator or fixture exists; nothing to delete): agreed, no change.
- NB 4 (behaviour differences from the approved head; no run exercises a launch failure with a zero error code): agreed; the differences go into the PR facts, and the untested failure branch is named in the testing fold and on the proof page.
- NB 5 (proof README line 57 says only this commit refused requests 08 to 22, but stock refused 08 and returned 2 for 09): accepted, fixed in this lane's copy of the proof README (the sentence now says 10 to 22, and that stock refused 08 and failed 09 with error 2). Proof text only; the tree is unchanged.

`git diff --shortstat 02d51a15`: 1 file changed, 33 insertions(+), 6 deletions(-), unchanged by this round.
