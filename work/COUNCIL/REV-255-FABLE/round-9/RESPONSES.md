# Responses to council round 9 (PR title and body), REV-255-FABLE

Author of the judged text and of these responses: anthropic/claude-fable-5-2. The folds are log slices; their labels and the CI fold were edited by Fable.

Critics with a valid critique: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, ai-gateway/gemini/gemini-4-carbon. anthropic/claude-opus-5-5 returned an empty answer in this round, so council.py called the spare critic, Gemini 4 Carbon.

Judged in this round: `pr-title.txt` and `pr-body.md` as of 20:32 UTC. The round waited 36 minutes for its last critic. To save that time the text was revised from the first two critiques and sent to round 13 while this round was still open, so Carbon's points below go into the text after round 13. No code changed: tree f35a6e23, `2 files changed, 32 insertions(+)`.

## openai/gpt-6.3-astra

BLOCKING 1, the CI fold shows labels instead of the commands: fixed by running the commands again. The script now prints each command line and its exit status, and it ran on the final commit in a Fedora 41 container (`logs/30-ci-checks.txt`, every exit status 0, the two pytest warnings as before). The fold "CI commands on this commit" is that log.

BLOCKING 2, "the UKI only needs a rebuild" implies more than was shown: fixed. The sentence is "On a default install, the hook uses the LUKS UUID that GRUB already passes." The limit and the untested path keep their own sentences.

NON-BLOCKING:
- Title and `[sec:mid]`, the opening, the security grounds, the hostonly and no-hostonly distinction, the table, proof placement, closing reference and disclosure: kept as you list them. The question for marmarek is in the reply only.
- Who prepared the disk: taken. "I reproduced the boot under KVM with a second disk that I prepared on the KVM host, not in a qube."
- The observed regression stays visible: kept, and moved out of the limits paragraph to the verification part, where it stands with the kind of run it comes from (Neon's blocking point). "One more layout has a volume group with an encrypted and an unencrypted PV, and the root LV on the unencrypted one. It booted with the 4.3.26 no-hostonly image, and the new image found no root within 200 seconds."
- The notices: taken as you wrote it, plus one short sentence. "LVM also warns that it ignores the `lvm.conf` filter and, in no-hostonly images, that the devices file lacks a PVID. Neither warning stops the boot."
- The revert sentence: fixed, with dom0 as the subject and in the past tense. "With the commit reverted, dom0 booted from the second disk again with both kinds of initramfs."
- The regression sentence: fixed, in the past tense, with the private-volume detail kept. "With the commit, dom0 also booted normally from both kinds of image, started a qube, and ran another whose private volume was on a second LVM pool."
- Mechanical check: here `style-check --kind pr-body` runs with its linguistic detectors (the spaCy environment exists on this host): 0 failures, 1 warning, the `Models used:` line, whose form D2.1 fixes.

## ai-gateway/gemini/gemini-4-neon

BLOCKING, the extra layouts and the failing layout read as if they ran on the installed dom0: fixed. The limits paragraph now holds behaviour and limits only. A separate paragraph after the table says where the other layouts ran and what each did: "More layouts ran as direct QEMU boots of each initramfs on test disks. LUKS1 and a root VG on two LUKS devices booted with the commit." Then the mixed volume group, with the two images named (quoted above). The reply was changed the same way.

NON-BLOCKING:
- The revert sentence (rows that boot, tense): fixed, see above.
- "the host of the test VM": fixed, see above. The virtual machine is introduced in the verification paragraph, and the grounds paragraph says "under KVM" and "on the KVM host".
- "existing installs get it": fixed. "A hostonly image now gets a copy when the file exists, and an existing install gets that copy with the next kernel update or `dracut -f`."
- The two clauses after the colon: fixed with the parallel form quoted above ("that it ignores ... and ... that the devices file lacks a PVID").
- The `Models used:` warning: one sentence in the lane note (D2.1 fixes the line's form).

## ai-gateway/gemini/gemini-4-carbon

BLOCKING: none.

NON-BLOCKING:
- "the host of the test VM" mixes "VM" with "qube" and comes before the virtual machine is introduced: already fixed in the round 13 text ("under KVM with a second disk that I prepared on the KVM host, not in a qube").
- "one host's devices file" and "There" with two possible antecedents: taken for the PR text. "The signed UKI uses a no-hostonly image, which can't include the devices file of one host. In no-hostonly images, a cmdline hook creates the file at boot ...". The commit message keeps "one host's devices file": the possessive is on a machine, not on a program or file (W12), and the message has been through its last rounds.
- The limitation names only the root LV, and dracut also waits for every LV in `rd.lvm.lv=`: confirmed in the source (dracut 103, `modules.d/90lvm/parse-lvm.sh`: `for dev in $LV_DEVS; do wait_for_dev -n "/dev/$dev"; done`). Not put into the visible text: one boot showed the root LV case, none had the swap LV on another PV, and both belong to the same class of layout, which the reply's question names ("root VGs with a PV outside LUKS"). The proof README now says it under "Side effects and limits", marked as not booted.
- Cut the mixed-volume-group sentence and the notices sentence from the limits paragraph: half taken. The mixed-volume-group sentence moved to the paragraph on the direct boots, with dom0's images as its subjects (round 13 text). The notices stay, in one sentence: they are a change a user sees at every boot (D2.3), and the first PR text, which marmarek has read, had the filter notice too.
- "the first two rows boot": fixed in the round 13 text, and gone in the text after it, where the table's first column covers 4.3.26 and the reverted build.

## anthropic/claude-opus-5-5

No critique in this round (the file has one empty line). Its points on the next version of this text are in round 13.
