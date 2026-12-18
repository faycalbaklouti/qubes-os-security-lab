# Council DOCS-ADV-02-2-A2-27, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md: openai/gpt-6.3-astra | 27 cuts applied, 0 not found | - | - | 53 s |
| reader 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-27/round-1/cut-27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md` (27 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The GUI daemon that dom0 starts for each qube writes past the end of a heap buffer when a dom0 user passes it a long list of numeric window properties. With 1000 values it aborts before any window of the qube appears." WITH "When a dom0 user passes 1000 numeric window properties to qubes-guid, it aborts before any window of the qube appears."
- REPLACE "Only dom0 users and scripts pass this option, and Qubes itself uses it only for KDE, with string values, so a default system needs no change." WITH "Only dom0 users and scripts pass this option. Qubes uses it only for KDE string values, so default systems need no change."
- REPLACE "In a default dom0, the members of group `qubes`, who may run the setuid binary, already have passwordless root, so this is dom0 attacking itself." WITH "In default dom0, members of `qubes` can run the setuid binary and already have passwordless root."
- REPLACE "No qube can reach the option, and no privilege escalation was demonstrated, also not in disaggregated GUI domains (`sys-gui*`) or hardened dom0 setups without passwordless `sudo`." WITH "No qube can reach the option. No privilege escalation was demonstrated, including in `sys-gui*` or hardened dom0 without passwordless `sudo`."
- REPLACE "It is still worth fixing: the overflow happens in a setuid-root binary before it drops privileges, and the abort keeps a qube's windows from appearing." WITH "The overflow occurs before the setuid-root binary drops privileges."
- REPLACE "Tag of this audit" WITH "Audit tag"
- REPLACE "It stays root (`EUID == 0`) through almost all of its startup. In that time it parses the `-p` options and `-C` config files given by the caller, connects to X11, loads PNG icons, rotates its log and even connects to the guest over XenStore and vchan. Only then, at line `5263`, does it drop privileges." WITH "It runs as root (`EUID == 0`) until line `5263`."
- REPLACE "It then writes caller-controlled 64-bit integers straight past the end of the heap buffer while running as `root`." WITH "It writes caller-controlled 64-bit integers past the buffer as `root`."
- REPLACE "A list of 3 values writes past the allocation too, but small overruns don't always make glibc abort, and this run saw no abort." WITH "Three values also overflow the buffer, but small overruns don't always make glibc abort."
- REPLACE "The pull request head of 12 December refused the empty item with a clear message. The revision of 16 December changes only the allocation and leaves the empty item as it was." WITH "The 12 December version rejected the empty item with a clear message. The 16 December revision fixes only the allocation."
- REPLACE "Before that privilege drop, while **`EUID == 0`**, it does all of the following on caller-controlled or guest-adjacent inputs:" WITH "While **`EUID == 0`**, it handles these caller-controlled or guest-adjacent inputs:"
- REPLACE "The hostile verifier noted that an earlier lab branch commit, `8812a28`, fixed `malloc(nelements * 4)` locally, but upstream `origin/main` and the live Qubes OS 4.3.2 `v4.3.18` stayed unpatched, and the broad startup window with `EUID == 0` also stayed open." WITH "Local commit `8812a28` fixed the allocation. Upstream `origin/main` and live Qubes OS 4.3.2 `v4.3.18` remained unpatched, and the daemon still ran as root through most of startup."
- DELETE "Run these in the system you are checking, not in a source checkout:"
- DELETE "Qubes packaging declares this file setuid (`%attr(4750,root,qubes)`)."
- DELETE "The live lab reported dom0 `qubes-gui-daemon-4.3.18-1.fc41` earlier."
- REPLACE "If all members of the group are fully trusted administrators, this test doesn't show a privilege boundary crossing." WITH "If all members are trusted administrators, this test shows no privilege boundary crossing."
- REPLACE "On a hardened dom0 or `sys-gui*`, where non-root members of group `qubes` should not reach `root`, audit the membership of `qubes` carefully until a fixed `qubes-gui-daemon` package is installed." WITH "On hardened dom0 or `sys-gui*` where `qubes` members should not have root, audit group membership until you install a fixed `qubes-gui-daemon` package."
- REPLACE "Both bare-metal runs above used builds made from the repository's spec file and installed over the stock 4.3.20 packages, and both put the stock packages back afterwards with `rpm -V` clean." WITH "Both bare-metal runs installed builds from the repository's spec file over stock 4.3.20 packages, then restored the stock packages with `rpm -V` clean."
- DELETE "This repository has two older patches."
- DELETE "The 11330a patches build."
- REPLACE "The first evidence was an ASan and UBSan harness compiled directly against the upstream `origin/main` `gui-daemon/xside.c:4545-4622` (`parse_cmdline_prop()`)." WITH "The ASan and UBSan harness used upstream `parse_cmdline_prop()` (`origin/main`, `gui-daemon/xside.c:4545-4622`)."
- REPLACE "A second, source-bound test reproduced the overflow in the real upstream parser before patch 26, and found no overflow after it" WITH "A second test reproduced the overflow in the upstream parser before patch 26 but not after it"
- REPLACE "The script extracts the function from the upstream source and applies the **actual patch**, and it refuses to pass if the patch doesn't fix the parser." WITH "The script extracts the upstream function, applies the patch and fails if the overflow persists."
- REPLACE "A separate check asked whether this and related GUI-agent, audio and notification bugs give an attacker in another qube control of an instruction pointer (`PC`) on Qubes OS 4.3.2." WITH "A separate check tested for cross-qube instruction pointer (`PC`) control in these GUI-agent, audio and notification bugs on Qubes OS 4.3.2."
- REPLACE "For `qubes-guid -p` it found no path from a qube at all, because the option is a local command-line flag (Class B)." WITH "`qubes-guid -p` is a local option unreachable from another qube (Class B)."
- REPLACE "The proof index files the result as Class A1 / B / C: `0` cross-boundary `PC` control before the fixes, and `PC_CONTROLLED = 0` in all cases after them." WITH "The proof index classifies the results as A1 / B / C."
- REPLACE "On 18 December 2026 the test record was corrected. The page said that no full daemon or RPM rebuild and no live run of the setuid binary had been done." WITH "On 18 December 2026 we corrected the claim that nobody had rebuilt the full daemon or RPM or run the setuid binary live."

### Reader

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
