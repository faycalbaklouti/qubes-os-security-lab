# Council RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 38 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403/round-2/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In an HVM qube with an assigned PCI device, one 4-byte write that moves a BAR while memory decoding is on doesn't move the device. The BAR reads back the new address, but the device keeps answering at the old one until the qube turns memory decoding off and on again." WITH "In an HVM qube, a single 4-byte BAR write with memory decoding on changes the address read back, but the assigned PCI device answers at the old address until the qube toggles decoding."
- REPLACE "Linux normally turns decoding off before it updates a 64-bit BAR, and hvmloader programs BARs with decoding off, so ordinary guests don't hit this." WITH "Ordinary guests avoid this because Linux normally disables decoding before updating a 64-bit BAR and hvmloader programs BARs with decoding off."
- REPLACE "Create an HVM app qube from `fedora-44-xfce` with no net qube, called `test-hvm` here, then in dom0:" WITH "Create an HVM app qube named `test-hvm` from `fedora-44-xfce` with no net qube, then run in dom0:"
- REPLACE "The guest script that runs steps 2 to 5 for 8086:43ed:" WITH "Guest script for steps 2–5 (8086:43ed):"
- REPLACE "Only after step 5 does the device answer at the new address." WITH "The device answers at the new address only after step 5."
- REPLACE "I think the cause is line 51 of QEMU patch 0005" WITH "The likely cause is line 51 of QEMU patch 0005"
- REPLACE "For a 4-byte register this shifts an int by 32 bits, which C leaves undefined." WITH "For a 4-byte register this shifts an int by 32 bits, undefined in C."
- REPLACE "I rebuilt QEMU with a change to `hw/xen/xen_pt.c` on top of patch 0005: a 64-bit mask, and the loop saves the emulated bytes instead of the value sent to the device." WITH "I rebuilt QEMU after patch 0005 with two changes to `hw/xen/xen_pt.c`: a 64-bit mask and saving the emulated bytes instead of the value sent to the device."
- REPLACE "With it BAR0 moved right after the write. A rebuild without the change behaved like the shipped build." WITH "BAR0 moved immediately in the changed build. The unmodified rebuild matched the shipped build."
- REPLACE "I tested only 4.3.4; the same line is on main (33cfacf), which I didn't test." WITH "I tested only 4.3.4. The same line is on main (33cfacf)."
- REPLACE "Proof page with the shipped, rebuilt and changed builds, logs and scripts:" WITH "Proof: all three builds, logs and scripts:"

### Reader

1. An HVM qube can change a passed-through PCI device’s BAR and read back the new address while the device still responds at the old one. The report traces this to a likely mask calculation bug in QEMU’s Xen passthrough code and describes a tested fix.

2. Guests that move a BAR with a single 4-byte write while memory decoding is enabled get a stale device mapping. Ordinary Linux guests and hvmloader normally avoid this sequence. The report doesn't identify an affected application or normal user workflow.

3. The experimental fix uses a 64-bit mask and saves the emulated register bytes rather than the value sent to the physical device. The device then responds at the new address immediately. There is no PR.

4. The existing calculation shifts an `int` by 32 bits, which is undefined in C. An empty mask prevents QEMU from updating the mapping. The report doesn't explain why the second change is necessary.

5. I'd ask whether widening the mask alone fixes the reproducer, what requires the second change, and whether either change affects other emulated registers. I'd also check the result on `main` and whether any ordinary guest driver triggers this sequence.

6. I skimmed these sentences:
   - “QubesOS/qubes-vmm-xen-stubdom-linux#65 fixed a similar shift a few lines below in the same patch (#8631, #8783, #9003); this line was left.”
   - “Written with AI assistance: AI models found the bug, ran the test on a bare-metal Qubes OS 4.3.2 system, tested the change and wrote this report, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the guest script on the shipped build” to confirm the discrepancy between BAR readback and the actual device mapping, then check the linked proof for the patched result.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE "still"

### Reader

1. This reports a PCI device addressing bug in HVM qubes. After a write to a Base Address Register (BAR), the device still responds at its previous address.

2. PCI devices in HVM qubes continue responding at the old address after a BAR write. The user-visible consequences are not stated.

3. Not stated.

4. Not stated.

5. Does the device respond at both addresses or only the old one? Which devices and Qubes releases are affected? What happens to the guest in practice?

6. None. The title is the only text.

7. Yes, if available. I'd want to see the observed behavior before and after the BAR write. No “Testing and verification” section is visible.
