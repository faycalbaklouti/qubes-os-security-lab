# Rounds 6 and 7, first attempt (14 Dec 17:51-18:10 UTC), not counted

- Round 7 (prose) was started with the old PR body as context file `in/gh/pr-body.md` and the new body as artifact `pr-body.md`.
  council.py copies inputs by base name, so the context overwrote the artifact in `inputs/`, and the one critic that answered
  (openai/gpt-6.3-astra) judged the body that is posted now, not the new one (its points name the `-r` check and the old folds).
  The run was stopped; its files are in `round-7.attempt1-wrong-input/`.
- Round 6 (reply) had no critique yet (all critics waiting for a slot) and was stopped so that the limitation sentence could be
  corrected first: "A root VG with a PV outside those LUKS devices" claimed more than L1 shows (L1 has the root LV on the
  outside PV); the texts now say "A root LV on a PV outside those LUKS devices".
- Both rounds were run again under the same numbers with distinct input names (the old body as `old-pr-body-696df560.md`).
