# Responses to council round 13 (PR title and body), REV-255-FABLE

Author of the judged text and of these responses: anthropic/claude-fable-5-2. The folds are log slices; Fable edited their labels and rebuilt the CI fold and the direct-boot fold.

Judged in this round: `pr-title.txt` and `pr-body.md` as of 20:56 UTC. The text written from this round is judged in round 14. No code changed: tree f35a6e23, `2 files changed, 32 insertions(+)`.

## openai/gpt-6.3-astra

BLOCKING, the direct-boot fold shows no invocation: fixed. The fold now starts with the command of the whole series (`bash bin/run-all-boots.sh "$W"`, with its complete output, 26 lines) and then gives the two boots of the mixed volume group as that script ran them, each with its `run-boot.py` command line and its whole log (image name and hash, disks, command line, console lines, result). To stay under GitHub's limit, two repeated blocks left the folds: a second `swap.sh patched` output before the UEFI boot and the first of two identical package restores; a label line marks each place, and `lab-dom0.txt` in the proof folder has them.

NON-BLOCKING:
- Title and `[sec:mid]`, opening, grounds, both mechanisms, the rebuild instruction, the table, proof link and folds, closing lines: kept. The question for marmarek stays in the reply only.
- "So can another OS on that disk.": kept. It is the second attacker the commit message names, and it costs eight words.
- The two LVM notices: moved out of the visible text, as you, Gemini 4 Carbon (round 9) and Claude Opus 5.5 (round 10) suggest. The folds show both notices in the journal lines of the boots, and the proof README describes them.
- The untested sentence: taken as you wrote it. "I didn't test GRUB chainloading the UKI or booting a signed UKI with Secure Boot on."
- Direct-boot scope: taken. "I also booted the no-hostonly initramfs directly in QEMU, on test disks with other layouts." The mixed volume group keeps its two sentences. One short sentence keeps the layouts that still boot ("LUKS1 still booted, and so did a root VG on two LUKS devices."), because they are the regression check for the hook.
- The verification credits in the proof README: aligned. Both now say "verification by Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5" (the README this round saw was an hour older).

## anthropic/claude-opus-5-5

BLOCKING: none.

NON-BLOCKING:
- A hostonly image keeps the devices file from its build, and a PV added later isn't in it: taken as one clause, without a claim about a boot nobody ran. "A hostonly image now gets a copy of the file as it is at build time, if it exists. So an existing install gets the copy with the next kernel update or `dracut -f`, and a PV added to `qubes_dom0` later reaches the initramfs the same way."
- The grounds sentence lacks the effect across the boundary: taken. "... it can write such a volume group there, and its own system then runs as dom0 at the next boot."
- "More layouts ran ...": fixed (see GPT).
- "and the new image found no root": fixed. "It booted with the 4.3.26 image, but with the image from this commit dracut timed out waiting for the root device." (the contrast is marked with "but"; the wording follows Neon's point about the harness number)
- "started a qube, and ran another": fixed. "started a qube, and started another one whose private volume was on a second LVM pool."
- "then" pointing vaguely back: fixed. The paragraph now starts from the condition: "When the kernel command line names LUKS devices, LVM in a no-hostonly image uses only those devices, so ...".
- The table row of the UKI's initramfs: taken. "no-hostonly initramfs of the UKI, through GRUB".
- The revert sentence repeats the table: fixed by putting the third arm into the table. Its first result column is "4.3.26 and reverted", the UKI row says "second disk (4.3.26 only)", and the sentence is gone. The reverted UKI ran in the direct boots (U3 in the fold).
- How the signed UKI gets the hook: taken as one short sentence, "The UKI gets the hook at its next build with this package." The `BuildRequires` line of qubes-vmm-xen-unified is named in the proof README, not here; a bump is the maintainer's call.
- Body size: 63.3 KB after these changes, with the proof link about 63.5 KB; `push.md` tells the judge to check the length.
- The CI fold's header: fixed. "# compare the tree, f35a6e23: signing changes the commit ID in the next line, not the tree".

## ai-gateway/gemini/gemini-4-neon

BLOCKING 1, "direct QEMU boots of each initramfs" claims more than ran: fixed. The other layouts ran with the no-hostonly initramfs only, and the sentence says so, in the first person: "I also booted the no-hostonly initramfs directly in QEMU, on test disks with other layouts."

BLOCKING 2, the `Models used:` lines of the PR body and of the proof README differ: fixed, and checked against the transcripts. Claude Opus 5.5 did run one verification step: during the refusal fallback of attempt 2 it ran the read-only check of the mode of `/etc/lvm/devices` on two dom0s (`logs/31-dom0-devices-dir-mode.txt`, 17:30 UTC; the assistant messages of that time are `anthropic/claude-opus-5-5` in `attempt-2/out.jsonl`). So both texts say "verification by Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5". The README this round saw was an hour older than the body.

NON-BLOCKING:
- Heavy subject in the grounds sentence: fixed with a conditional clause, which keeps the qube as the acting subject. "if a malicious qube has write access to a second internal disk, it can write such a volume group there, and its own system then runs as dom0 at the next boot."
- "the boot" after "at the next boot", and KVM three times: fixed. "I reproduced this on Qubes OS 4.3.2 in a KVM virtual machine, with a second disk that I prepared on the KVM host, not in a qube." The verification paragraph then says "in dom0 of that system".
- "those LUKS devices" across the paragraph boundary, the unconditional "then", the missing comma: fixed. "When the kernel command line names LUKS devices, LVM in a no-hostonly image uses only those devices, so dom0 will no longer boot if its root LV needs any other PV. When it names none, the hook writes no file and LVM scans as before."
- "both kinds of initramfs" next to "both kinds of image": fixed. The revert sentence is gone (its result is in the table), and the remaining sentence says "from both kinds of initramfs".
- Present tense and the 200 seconds in the verification paragraph: fixed. "One more layout had a volume group with an encrypted and an unencrypted PV, and the root LV on the unencrypted one. It booted with the 4.3.26 image, but with the image from this commit dracut timed out waiting for the root device." The 200 seconds stay in the fold.
- Clause chaining in the hostonly sentence and three openings with "With": fixed. The hostonly part is two sentences, and one sentence of the verification part opens with "With".
- The M6 boot in the regression fold: labelled. The comment above the list of boots says why M5 and M6 show no ramdisk size, and the last block is labelled as running in the dom0 of boot M6, a normal boot from the hostonly initramfs of this commit, with its boot ID.
