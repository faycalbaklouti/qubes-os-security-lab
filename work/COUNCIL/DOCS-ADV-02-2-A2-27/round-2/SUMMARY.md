# Council DOCS-ADV-02-2-A2-27, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 42 s |
| reader 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-27/round-2/cut-27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The GUI daemon that dom0 starts for each qube writes past the end of a heap buffer when a dom0 user passes it a long list of numeric window properties." WITH "When a dom0 user passes a long list of numeric window properties, `qubes-guid` writes past a heap buffer."
- REPLACE "In a default dom0, the members of group `qubes`, who may run the setuid binary, already have passwordless root, so this is dom0 attacking itself." WITH "In default dom0, `qubes` members can run the setuid binary and already have passwordless root."
- REPLACE "It is still worth fixing: the overflow happens in a setuid-root binary before it drops privileges, and the abort keeps a qube's windows from appearing." WITH "The setuid-root binary overflows the buffer before dropping privileges, and the abort prevents the qube's windows from appearing."
- REPLACE "On a bare-metal Qubes OS 4.3.2 dom0, installed RPM builds of the daemon behaved like this" WITH "Installed RPM builds on bare-metal Qubes OS 4.3.2 dom0"
- REPLACE "On x86-64 Linux (`LP64`), `sizeof(long)` is **8 bytes**, as Xlib's `XChangeProperty(..., format=32, ...)` ABI requires, while `malloc(nelements * 4)` allocates only **4 bytes per element**." WITH "On x86-64 Linux (`LP64`), Xlib's `XChangeProperty(..., format=32, ...)` ABI requires **8-byte longs**."
- REPLACE "Empty comma-separated tokens hit an assertion instead of being rejected cleanly, a separate validation issue." WITH "Empty items trigger an assertion, a separate validation bug."
- REPLACE "Linux's limit on the size of a single argument keeps the counter far from a signed `int` overflow in normal command-line use." WITH "Linux's per-argument size limit keeps the counter far below signed `int` overflow in normal use."
- REPLACE "The PRE and POST lines come from *separate runs*." WITH "PRE and POST are *separate runs*."
- REPLACE "Check the installed permissions and the members of group `qubes` on **your** system." WITH "Check the installed permissions and `qubes` membership on **your** system."
- REPLACE "Removing the setuid bit breaks normal `qvm-start-daemon` startup, unless the daemon is launched with the lock and log permissions it needs." WITH "Removing the setuid bit breaks normal `qvm-start-daemon` startup unless the daemon has the required lock and log permissions."
- REPLACE "The revision is the one-line allocation fix, like patch 26 below, and leaves the empty item alone." WITH "Like patch 26, it fixes only the allocation."
- REPLACE "which replaces `malloc(nelements * 4)` with `malloc(nelements * sizeof(*value_c))` and **only** fixes the demonstrated LP64 buffer overflow." WITH "which uses `malloc(nelements * sizeof(*value_c))` to fix **only** the LP64 overflow."
- REPLACE "As a follow-up for defence in depth, upstream `/usr/bin/qubes-guid` should take only its minimal privileged descriptors up front." WITH "For defence in depth, `/usr/bin/qubes-guid` should first acquire only the privileged descriptors it needs."
- REPLACE "After the fix it passed with `RC=0` and zero sanitizer errors" WITH "After the fix it returned `RC=0` with no sanitizer errors"
- DELETE ", and the pull request is not merged yet"
- REPLACE "To check the original one-line fix in patch 26, run the [source-bound sanitizer test]" WITH "To check patch 26, run the [source-bound sanitizer test]"
- REPLACE "A separate check tested for cross-qube instruction pointer (`PC`) control in these GUI-agent, audio and notification bugs on Qubes OS 4.3.2." WITH "A separate test checked whether these GUI-agent, audio and notification bugs gave cross-qube instruction pointer (`PC`) control on Qubes OS 4.3.2."
- REPLACE "What the check found for each bug, the proof files and the command to re-run it" WITH "Results by bug, proof files and rerun command"
- DELETE "Treat this as a memory-safety fix, not a proven local-root exploit."
- DELETE "A root exploit has still not been demonstrated."

### Reader

1. The advisory describes a heap overflow in `qubes-guid` when a local user supplies numeric window properties. It documents a one-line fix and explains why the demonstrated crash doesn't establish privilege escalation or a breach of qube isolation.

2. A local caller can make `qubes-guid` abort before the qube's windows appear. Normal Qubes startup doesn't supply numeric properties, so default installations need no workaround. The impact on less trusted users in hardened dom0 or `sys-gui*` remains untested.

3. The revised upstream PR allocates `sizeof(long)` bytes per numeric value instead of four. It leaves the separate empty-item assertion and privilege-drop sequence unchanged.

4. On 64-bit Linux, each value occupies eight bytes. Matching the allocation to the stored type fixes the overflow without changing how the parser handles other inputs.

5. I'd ask the author to reconcile “Only dom0 users and scripts pass this option” with the discussion of local callers in `sys-gui*`. I'd also check that the linked proof covers the exact revision being proposed. The distinction between the current PR, patch 26 and the broader `11330a` patches takes some effort to follow.

6. I would have skimmed these sentences:

   - “Its revision of 16 December 2026 is one commit on `main` `4d8c2519` that changes one line in `gui-daemon/xside.c` (tree `4e9650aa4770fa462ebe3ca1119480165ae83de9`).”
   - “Like patch 26, it fixes only the allocation.”
   - “Patch 26 changes neither token validation nor the privilege-drop sequence.”
   - “Earlier build attempts with Ubuntu GCC 13 on 2 December stopped on an unrelated `xside.c` `strncpy` warning.”
   - “On 5 December 2026 `malloc(nelements * 4)` was still present in upstream `main` (`4.4.0`) at `4d8c2519ec` (`xside.c:4666`) and in `v4.3.20` `0542143e1b` (`xside.c:4405`).”
   - “A separate test checked whether these GUI-agent, audio and notification bugs gave cross-qube instruction pointer (`PC`) control on Qubes OS 4.3.2.”

7. There is no collapsed “Testing and verification” section in this rendering. The visible before-and-after table answers my main question. I'd open the 16 December proof to confirm the installed build matches the revised PR and that normal window properties still work.
