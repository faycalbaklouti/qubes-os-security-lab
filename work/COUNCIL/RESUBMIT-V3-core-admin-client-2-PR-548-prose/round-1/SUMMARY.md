# Council RESUBMIT-V3-core-admin-client-2-PR-548-prose, round 1 (prose, QubesOS/qubes-core-admin-client), author claude-fable-5-1+claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 30 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-2-PR-548-prose/round-1/cut-body-r1.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Listing the device assignments of one qube shows the assignments of every qube. `qvm-pci ls -s QUBE` does this." WITH "`qvm-pci ls -s QUBE` shows PCI assignments for every qube."
- REPLACE "qvm-usb and qvm-block do the same, since all three are qvm-device." WITH "qvm-usb and qvm-block share the same qvm-device bug."
- REPLACE "list_devices() reads the assignments of all qubes on purpose, because a selected qube can be the backend of a device assigned to another qube, but then it printed all of them without filtering." WITH "list_devices() reads all assignments because a selected qube may provide devices to other qubes, but printed them all without filtering."
- REPLACE "With this change, `-s` with qube names keeps only the devices assigned to a selected qube or provided by one." WITH "With qube names, `-s` now lists only devices assigned to or provided by a selected qube."
- REPLACE "A kept row still shows every qube the device is assigned to, as before." WITH "Each row still lists all qubes assigned that device."
- REPLACE "Without `-s`, or with `-s` and no qube, the output is unchanged." WITH "Output is unchanged without `-s` or without qube names."
- REPLACE "The filter reuses _load_devices() for the selected qubes. qvm-device enables the client cache, so this re-reads the cached assignments and makes no new Admin API call." WITH "The filter reuses _load_devices() for the selected qubes. With the client cache enabled by qvm-device, this needs no extra Admin API call."
- REPLACE "I had no USB device in the lab, and I tested main only with the unit tests." WITH "No USB device was available. I ran only unit tests on main."

### Reader

1. `qvm-device ls -s` ignores the qube names supplied on the command line and lists unrelated assignments. The fix limits the output to devices the selected qubes provide or have assigned to them.

2. Users trying to inspect a particular qube’s PCI, USB or block device assignments see assignments for every qube instead.

3. It filters devices by the selected qubes while retaining all assignees on each matching row. Queries without `-s` or without qube names keep their existing behavior.

4. Filtering only by assignee would miss devices a selected qube provides to other qubes. Reusing `_load_devices()` handles both roles without extra Admin API calls when the cache is enabled.

5. I’d check a backend other than dom0, multiple selected qubes, a device assigned to several qubes, and a qube with no matching devices. I’d also check the Admin API call count.

6. I would have skimmed these two sentences:
   > The filter reuses _load_devices() for the selected qubes.

   > Written with AI assistance: a user reported the problem, and AI models wrote the fix, the test and this description and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.

7. Yes. The before-and-after example names one PCI query. I’d open the testing section to see whether the tests also cover the provider case, shared assignments and the other device classes.
