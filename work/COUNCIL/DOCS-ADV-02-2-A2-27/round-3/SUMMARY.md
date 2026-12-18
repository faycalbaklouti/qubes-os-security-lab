# Council DOCS-ADV-02-2-A2-27, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 41 s |
| reader 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-27/round-3/cut-27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md` (17 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The GUI daemon that dom0 starts for each qube writes past the end of a heap buffer when a dom0 user passes it a long list of numeric window properties." WITH "Passing qubes-guid a long list of numeric window properties in dom0 overflows a heap buffer."
- REPLACE "In a default dom0, the members of group `qubes`, who may run the setuid binary, already have passwordless root, so this is dom0 attacking itself." WITH "In default dom0, `qubes` members can run the setuid binary but already have passwordless root."
- REPLACE "It is still worth fixing: the overflow happens in a setuid-root binary before it drops privileges, and the abort keeps a qube's windows from appearing." WITH "The overflow happens before the setuid-root binary drops privileges."
- REPLACE "When it parses `-p PROP=c:v1,v2,...` on 64-bit Linux, `parse_cmdline_prop()` allocates `4 * nelements` bytes instead of `sizeof(long) * nelements` (`8 * nelements` bytes)." WITH "On 64-bit Linux, `parse_cmdline_prop()` allocates 4 bytes per `-p` cardinal instead of 8."
- REPLACE "exit 134 too with the revision of 16 December" WITH "exit 134 (16 December revision)"
- REPLACE "What qubes-guid does as root before it drops privileges" WITH "What qubes-guid does as root"
- REPLACE "An earlier lab branch commit, `8812a28`, fixed the allocation locally." WITH "Lab commit `8812a28` fixed the allocation locally."
- REPLACE "# Run in the environment being evaluated, not just in a source checkout:" WITH "# Run in dom0 or the GUI qube being checked:"
- DELETE "Three fixes exist, and only the first is upstream:"
- DELETE "Like patch 26, it fixes only the allocation."
- REPLACE "Patch 26 changes neither token validation nor the privilege-drop sequence." WITH "Patch 26 leaves the privilege drop unchanged."
- REPLACE "The ASan and UBSan harness used upstream `parse_cmdline_prop()`" WITH "The ASan/UBSan harness tested upstream `parse_cmdline_prop()`"
- REPLACE "A separate test checked whether these GUI-agent, audio and notification bugs gave cross-qube instruction pointer (`PC`) control on Qubes OS 4.3.2." WITH "A separate Qubes OS 4.3.2 test checked cross-qube instruction pointer (`PC`) control for the GUI-agent, audio and notification bugs."
- REPLACE "`#11330a` (`qubes-guid -p`) is a local command-line flag only (`Class B`, `0` guest reachability)." WITH "`#11330a` (`qubes-guid -p`): Class B, no guest access."
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a local clone:"
- REPLACE "On 18 December 2026 the test record was corrected. The page said that no full daemon or RPM rebuild and no live run of the setuid binary had been done." WITH "Correction, 18 December 2026: this page wrongly reported no full daemon or RPM rebuild and no live run of the setuid binary."
- REPLACE "The fourth-pass review, the reproducer and the traces (links)" WITH "Fourth-pass review, reproducer and traces"

### Reader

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
