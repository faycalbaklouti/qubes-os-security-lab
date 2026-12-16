# Shape round 1 responses: author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra). VERDICT: ship. BLOCKING: none.
Tree reviewed: d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed (commits 9637d26d125e7b94802a2fdf4b66245ed68e3ebd, c870e24454455651495e4b41437e54af2a7157a9). This is the tree that ships; nothing was edited after the round.

N1 Smallest fix: nothing to change.
N2 State ownership: nothing to change; one filter at the owner, no duplicate computation.
N3 Existing helpers: nothing to change.
N4 Deletions: none. The `old-tests` warning of the mechanical check is the one changed fixture line in `tests/evil.py`: the shared `ok/readme.txt` entry is now written for every case except the three download cases, so the 25 existing cases get the same archive as before.
N5 Public behaviour: as intended and documented in the README bullet; nothing to change.
