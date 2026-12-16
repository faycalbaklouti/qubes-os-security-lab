BLOCKING: none

NON-BLOCKING:
- Smallest fix | In file mode, pass the requested name to `receive()` and reject any non-root member whose normalized path differs. The production diff does only that.
- State ownership | `main()` selects the mode and computes the name at `qubes-dispvm-fetch:330–346`, then passes it at `401–402`. `receive()` owns archive acceptance at `132–135` and applies the sole new filter at `148–149`. No duplicate computation or scheduling.
- Existing helpers | I searched both script versions and both test fixtures for name validation, mode selection, duplicate handling and download cases. `check_member_name()` at `81–106`, `slug()` at `109–111`, `O_EXCL` at `175` and the empty-transfer check at `418–419` already cover the other requirements. The tests reuse `f()` and `special()` at `tests/evil.py:5–12` and `check()` at `tests/hostile.sh:5–21`.
- Deletions | None. `tests/evil.py:13–14` preserves the original fixture for all 25 existing cases, explaining the shape warning. The three cases at `58–60` and `tests/hostile.sh:47–50` exercise successful receipt, rejection of an extra file and rejection of a renamed file. None tests only a guard. The supplied log shows both rejection cases failing before and after revert, and all 28 passing on tree `d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed`.
- Public behavior | The check precedes link and `.git` skipping at `qubes-dispvm-fetch:150–157`, so differently named entries of those types now reject the entire file transfer too. This matches `README.md:57–58`. No existing operators, CLI defaults, limits, Git or automatic-mode behavior, or test expectations change.

CHOICE: n/a

VERDICT: ship
