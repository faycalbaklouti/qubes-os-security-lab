# RESPONSES: XEN-QI-14-issue, round 1 (issue, QubesOS/qubes-issues)

Author: anthropic/claude-opus-5-5 (writer lane XEN-QI-W-14). Critic and reader: openai/gpt-6.3-astra. Result: clean (0 open reader points).

Round input: `inputs/body.md`, sha256 252d61b9e13702b7b3e9ecf6ebaca3ca1eb751bf4a2c904bc092afc43de522b3.
Cut text: `cut-body.md`. Final text: the cut text with one cut sentence restored and one reader-skimmed sentence deleted, sha256 b7312820ea9d139f3dbc9470105a76ca1563c420043454f144cecb860b89f6b9. Every sentence of the final text appears word for word in the round input or the cut text (checked by script in the lane). Nothing else changed.

## Cuts

1. REPLACE the "In Qubes OS that domain is ..." sentence with "In Qubes OS this means a qube switched to `virt_mode=pv` (not the default) or an HVM qube's PV stub domain after a QEMU compromise." Accepted: same attacker roles and the same "not the default" limit (FACTS.md, who can trigger it).
2. REPLACE "I showed the crash ... in a KVM VM under OVMF firmware with S3 enabled." with "I reproduced the crash with the shipped R4.3 hypervisor binary in KVM with OVMF and S3 enabled." Accepted: still says shipped binary, KVM, OVMF and S3 (FACTS.md, evidence tier); the limitation sentence still says it wasn't real hardware.
3. DELETE "For the user, a compromised PV qube or stub domain can reset the whole machine." Rejected and restored word for word: the brief requires the Brief summary to give what breaks for the user in one plain sentence after the grounds (FACTS.md, "What breaks for the user").
4. REPLACE the Expected line with "Xen keeps running and either rejects the flush or confines it to the guest's page." Accepted: same observable.
5. REPLACE the branch sentence with "The fix is on stable-4.21, stable-4.22 and staging, but not on stable-4.19 or stable-4.20." Accepted: the upstream ref 5642a6055c and every branch stay named; only the branch hashes go, which the judges can check on the fact sheet. The sentence stays although the reader would skim it (answer 6): "not on stable-4.19" is why Qubes OS has to backport instead of waiting for a point release.
6. REPLACE "R4.4 isn't affected, because Xen 4.22 contains the fix." with "R4.4 is unaffected because it uses Xen 4.22." Accepted: with the sentence before it ("fixed this for 4.21 and later"), the reason stays clear.
7. REPLACE the two backport sentences with "I rebuilt 4.19.6-9 with 5642a6055c backported. The same call returned `-ENOSYS` and Xen kept running." Accepted: same facts (FACTS.md, decision line and evidence tier).
8. REPLACE the report sentence with "I reported this publicly to security@xenproject.org on 18 Dec 2026." Accepted: same date, address and public status (FACTS.md, Xen security report).
9. REPLACE the limitation with "All runs used KVM with an Ubuntu dom0 kernel. I didn't test on real hardware or with a Qubes dom0." Accepted: same limitation.

## Reader

- Answers 1 to 3: the reader restated what breaks, for whom, the unknown real-hardware layout and what the upstream fix does. No change.
- Answer 4 (why disabling the operation rather than fixing the range is not stated): no change. The issue proposes no design of its own; it asks Qubes OS to take the upstream commit, whose title says what it does.
- Answer 5, "Can this happen on a physical Qubes installation?": the text already says this is unknown. FACTS.md has one more detail (two bare-metal hosts have RAM regions ending before small reserved ranges, but their logs don't show whether Xen maps them). I left it out: it doesn't change the answer and would add an unreviewed sentence.
- Answer 5, "Does anything shipped with R4.3 depend on the operation succeeding?" and "Is Xen planning a stable-4.19 backport?": FACTS.md has no answer to either (no acknowledgement from the Xen security team is recorded as of 21 Dec), so the text makes no claim. A maintainer who asks gets the answer in a comment.
- Answer 6, skimmed sentences:
  - The four XTF guest names: kept, because the brief asks for the names of the commands the proof runs.
  - "The fix is on stable-4.21, stable-4.22 and staging, but not on stable-4.19 or stable-4.20.": kept, see cut 5.
  - "The Qubes patches in qubes-vmm-xen `release4.3` don't touch this path.": deleted. It holds none of the facts that must stay (grounds, behaviour change, the case a reviewer would assume was tested), and "Upstream Xen fixed this" already places the bug upstream.
  - The disclosure sentence: kept, as the council's instructions require.
- Answer 7 (no Testing and verification section): no change. Issues use the six template headings only, and the proof link sits in Steps to reproduce.

## Round count

One round, clean. No round 2: the only changes after the round are restoring a sentence the brief requires (word for word from the round input) and deleting a sentence the reader quoted in answer 6, both steps the council's "next step" text allows.
