1. A local dom0 user can make `qubes-guid` write past a heap buffer while it still runs as root. The advisory documents the crash and a tested one-line fix. No privilege escalation or cross-qube impact was demonstrated.

2. On 64-bit systems, the parser allocates four bytes per numeric property but writes eight. A long list makes the daemon abort before the qube's window appears. Short lists can corrupt memory without a visible failure. Default Qubes installations use string properties and need no workaround.

3. The current upstream PR allocates `sizeof(long)` bytes per value. It leaves empty-item handling and the privilege-drop sequence unchanged.

4. The allocation must match the size of the values the parser writes. Changing just the allocation fixes the demonstrated overflow without changing how the parser handles malformed input.

5. Which linked patch matches the current PR? The page says the broader patch supersedes the one-line fix, but the latest PR implements only the one-line fix. I'd also check which package version users should look for once the fix ships, and whether the statement that only dom0 users can supply the option needs qualification for untested `sys-gui` installations.

6. I would have skimmed these sentences:

   - “A live check of a default Qubes OS 4.3.2 dom0 on 2 December 2026 found that `/etc/sudoers.d/qubes` grants `%qubes ALL=(ALL) NOPASSWD: ALL`, as default Fedora app qubes do.”
   - “Its revision of 16 December 2026 is one commit on `main` `4d8c2519` that changes one line in `gui-daemon/xside.c` (tree `4e9650aa4770fa462ebe3ca1119480165ae83de9`).”
   - “Earlier build attempts with Ubuntu GCC 13 on 2 December stopped on an unrelated `xside.c` `strncpy` warning.”
   - “A separate check tested for cross-qube instruction pointer (`PC`) control in these GUI-agent, audio and notification bugs on Qubes OS 4.3.2.”
   - “No tested case gave cross-qube `PC` control before the fixes, under Fedora's `-fstack-protector-strong -fcf-protection=full`, and all subtests pass after them (`PC_CONTROLLED = 0`).”
   - “On 2 December 2026 the scope was corrected, and on 12 December 2026 the file name changed from `27-HIGH-LOCAL` to `27-LOW-LOCAL` to match the evidence.”
   - “A root exploit has still not been demonstrated.”
   - “Models used: finding and verification by Gemini 4 Neon, live runs by Claude Opus 5.5, older patches by a model the records don't name, pull request revision by Claude Opus 5.5, its review by GPT 6.3 Astra, text by Claude Opus 5.5.”

7. There is no collapsed “Testing and verification” section. The visible before-and-after table answers my first questions. I'd open the 16 December proof to confirm that the installed RPM contained the exact revision under review and that ordinary window properties still worked.
