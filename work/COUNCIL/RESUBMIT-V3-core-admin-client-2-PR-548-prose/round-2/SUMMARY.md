# Council RESUBMIT-V3-core-admin-client-2-PR-548-prose, round 2 (prose, QubesOS/qubes-core-admin-client), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r4.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 32 s |
| reader body-r4.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r4.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-2-PR-548-prose/round-2/cut-body-r4.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`qvm-pci ls -s QUBE` lists the device assignments of every qube, not only those of QUBE." WITH "`qvm-pci ls -s QUBE` lists every qube's assignments instead of just QUBE's."
- REPLACE "Since 922bce8, list_devices() loads assignments with an empty qube list. That way a selected qube is still found when it is the backend of a device assigned to another qube, but the selection is lost." WITH "Since 922bce8, list_devices() passes an empty qube list to include assignments where the selected qube is the backend. This loses the selection."
- REPLACE "With this change, list_devices() passes the selected qubes again." WITH "list_devices() again passes the selected qubes."
- DELETE "Without -s, or with -s and no qube, the output is unchanged."
- DELETE "`qvm-pci ls -s dom0` still lists every PCI assignment."
- REPLACE "I tested on a Qubes OS 4.3.2 test system. I installed stock 4.3.36, then 4.3.36 with the fix cherry-picked, then stock again." WITH "On Qubes OS 4.3.2, I installed stock 4.3.36, then 4.3.36 with the fix cherry-picked, then stock again."
- REPLACE "On stock, `qvm-pci ls -s` and `qvm-block ls -s` for a qube with no assignments printed those assignments, and with the fix they printed nothing." WITH "For a qube with no assignments, both commands below printed other qubes' assignments on stock and nothing with the fix."

### Reader

1. The PR fixes qube filtering in `qvm-pci`, `qvm-usb` and `qvm-block`. It restores the selection while keeping devices whose backend is the selected qube.

2. Users running `qvm-pci ls -s QUBE` or its USB and block equivalents see assignments for every qube, including unrelated ones.

3. `list_devices()` passes the selected qubes again. `_load_devices()` reads all assignments but keeps only those where a selected qube holds the assignment or provides the device. Each listed device still shows all its assignees.

4. Reading all assignments preserves the backend lookup introduced by `922bce8`. Applying the selection afterward avoids losing that information.

5. I'd check multiple selected qubes, an unfiltered listing, and a device shared by selected and unselected qubes. I'd also check whether the tests cover `qvm-usb`, since the trace summary names only PCI and block devices.

6. I would have skimmed:
   - “This loses the selection.”
   - “Written with AI assistance: a user reported the problem.”
   - “AI models wrote the fix, the test and this description, and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.”

7. Yes. I'd want to see whether the tests distinguish a selected backend from a selected assignee and verify that unrelated assignments disappear without hiding other assignees of a listed device.
