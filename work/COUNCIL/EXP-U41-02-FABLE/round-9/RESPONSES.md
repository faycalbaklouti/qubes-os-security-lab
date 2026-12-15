# Round 9 (mail): responses

Round 9 judged the series, cover letter and report as revised for round 7's GPT 6.3 Astra and Fable-slot points
(artifacts of 15 Dec 10:47Z; sha256 in the round's inputs). Author: Claude Opus 5.5, as refusal fallback for Claude
Fable; these answers and the revision ran on the ai-gateway-anthropic route of the same model. No critic found a
blocking point. GPT 6.3 Astra: "ready after the non-blocking changes". Gemini 4 Neon: "ready after the non-blocking
changes". The configured Claude Fable 5.2 slot (answered by Claude Opus 5.5) wrote only a one-line plan, no review;
the spare, Gemini 4 Carbon, answered after 11 minutes: "ready after the non-blocking changes". RESULT: clean (3 valid
critiques, 0 blocking points).

The code is unchanged: tree b4085f3dfdf89999fdbc2fb1269a233d0e1f235a, `git diff --shortstat` 27 insertions and 10
deletions before and after; the shape round 8 judged it. The texts revised below are judged again in round 10.

## GPT 6.3 Astra

- Patch 2, reverse case unconditional ("the entry moves from the VF to the PF"): fixed, "the entry can move from the
  VF to the PF". The report already gives the condition.
- Patch 1, "the PF drops the VLANs and the multicast addresses of the VF" overlooks the VLAN set by the host that
  igb_vf_reset() restores: fixed, "the PF resets the VLAN and multicast filters of the VF, but it keeps these filters".
- Cover letter, "I saw all of this on the emulated 82576": fixed, "I reproduced both bugs on the emulated 82576 and
  haven't tested real hardware."
- Cover letter, heavy subjects in the second-run paragraph: fixed, "All 25 regression checks passed on every kernel.
  The PF has rejected the request of igbvf to clear its filters since commit 584af82154f5 (...), because the request
  carries a zero address."
- Script header "clear and owner (one group per fix)" describes the three-patch series: fixed in the script's comment,
  "(one group per fix; the series fixes reset and owner)". Only that comment line changed; the diff against the copy
  that ran on the test host is that one line, and the script still compiles. The copies that ran stay in the private
  archive (proof-private/kvm-host-logs-and-runners.tar.xz).
- Code placement, verification, mail structure, submission format: agreed, kept.
- "confirm the two-maintainer Cc threshold against the full document": checked in security-bugs.rst of the base tree,
  section "Copying the security team": "You must also Cc: the Linux kernel security team in any of the following
  cases: ... there are two or fewer maintainers among the recipients". The private mail has two maintainers. Kept.

## Gemini 4 Neon

- Patch 2 reverse case: fixed, as for Astra.
- Cover letter question 3 not parallel and heavy subject: fixed. It now opens with its question, like questions 1 and
  2: "Should an untrusted VF lose its filters at its next reset when the host has set its MAC? With patch 1 it does, as
  on ixgbe, and it can't add them again. Such a VF can only hold filters from before the host set its MAC, or from a
  time when it was trusted."
- Cover letter, "The request of igbvf to clear its filters" as subject: fixed, as for Astra ("The PF has rejected the
  request of igbvf ...").
- Patch 2, three heavy subjects: fixed. "Each pool then gets its own entry for an address that another pool uses",
  "Without VFs, all other filters use the queue of the PF", "The PF still accepts a filter for any address from a
  trusted VF, or from one whose MAC the host hasn't set".
- REPORT.txt tense in Problem item 1: fixed (also raised by Gemini 4 Carbon in round 7), "They stay in the registers
  when the VF goes down, when its driver is unbound and after an FLR."
- Script header comment: fixed, as for Astra.
- No model reference below `---` of each patch: fixed. Each note below `---` ends with "Written with AI assistance. The
  Assisted-by lines of the cover letter name each model and its steps." git am drops it, and checkpatch.pl doesn't read
  it as a tag. This also clears the style check's disclosure warning on both notes.
- Table, "the next guest gets frames for the old filters" with 3/3 reads like three frames in total: fixed, "the next
  guest gets frames for each old filter". Each of the two old filters (the PF address and the extra one) got three
  frames, 3/3 before and 0/3 after; fill3.py now asserts both checks.
- Choice: agreed, kept.

## Gemini 4 Carbon

Five of its six points repeat its round-7 points, which were fixed after round 9 had started (round-7 RESPONSES.md):

- REPORT.txt tense in Problem item 1: fixed (see round 7).
- REPORT.txt names no source file: fixed, "Both causes are in drivers/net/ethernet/intel/igb/igb_main.c."
- git send-email harvesting the Assisted-by: lines: fixed, the temporary section says to send with
  `--suppress-cc=all` and why; the queue item repeats it.
- Kernel configuration of the test kernels: fixed, "x86_64 defconfig with IGB, IGBVF, PCI_IOV, MACVLAN, VLAN_8021Q,
  PACKET, VIRTIO_NET, NET_NS, DEVTMPFS and BLK_DEV_INITRD built in".
- Heavy subjects: the four in the cover letter and patch 2 were fixed as listed for GPT 6.3 Astra and Gemini 4 Neon.
  The fifth is new and fixed in patch 2's note below `---`: "when no entry is free, a VF request fails but keeps its
  slot in the VF filter list until the VF is reset".
- Gemini 4 Carbon missing from the disclosure: fixed. The cover letter and the report have "Assisted-by: Gemini 4
  Carbon (review)", and the proof README's Models used line names it among the reviewers. It gave valid reviews in
  rounds 7 and 9. The tracker note's line leaves it out because it never gave a valid review of the clear patch, which
  only rounds 1 to 6 judged.
- Choice: agreed, kept.

## Next

Round 10 judges the texts with all these changes. The code is unchanged (tree b4085f3dfdf8).
