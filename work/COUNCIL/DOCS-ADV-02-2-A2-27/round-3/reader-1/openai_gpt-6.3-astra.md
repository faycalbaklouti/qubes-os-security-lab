1. A local user can make `qubes-guid` corrupt heap memory while it still runs as root. The advisory documents the crash and a one-line fix. Neither privilege escalation nor an attack from another qube was demonstrated.

2. A user or script in dom0 or a GUI qube that passes a long list of numeric window properties can make `qubes-guid` abort before the window appears. Default Qubes installations use this option only for strings.

3. The revised upstream PR allocates `sizeof(long)` bytes per numeric value instead of four. It leaves the existing behavior for empty list items unchanged.

4. On 64-bit Linux, the parser writes eight bytes per value. Matching the allocation to the type fixes the overflow without changing how the parser handles input.

5. I’d resolve the contradiction between “only dom0 users reach it” in the status table and the opening paragraph’s inclusion of GUI qubes. I’d also check which patch the reader should install, since the repository recommends a broader fix than the upstream PR and gives rerun instructions for a superseded patch.

6. I skimmed these sentences:

   > Patch 26 leaves the privilege drop unchanged.

   > Earlier build attempts with Ubuntu GCC 13 on 2 December stopped on an unrelated `xside.c` `strncpy` warning.

   > On 5 December 2026 `malloc(nelements * 4)` was still present in upstream `main` (`4.4.0`) at `4d8c2519ec` (`xside.c:4666`) and in `v4.3.20` `0542143e1b` (`xside.c:4405`).

   > A separate Qubes OS 4.3.2 test checked cross-qube instruction pointer (`PC`) control for the GUI-agent, audio and notification bugs.

   > No tested case gave cross-qube `PC` control before the fixes, under Fedora's `-fstack-protector-strong -fcf-protection=full`, and all subtests pass after them (`PC_CONTROLLED = 0`).

   > On 2 December 2026 the scope was corrected, and on 12 December 2026 the file name changed from `27-HIGH-LOCAL` to `27-LOW-LOCAL` to match the evidence.

7. There’s no collapsed “Testing and verification” section. The visible before-and-after table answers my main questions. I’d open the 16 December proof to confirm that the installed build matches the revised upstream PR and that the window received all 1000 values.
