# Responses to council round 8 (PR title and body), REV-255-FABLE

Author of the judged text and of these responses: anthropic/claude-fable-5-2. The folds are log slices that anthropic/claude-opus-5-5 assembled earlier (refusal fallback); their labels are edited here. Critics with a valid critique: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5.

The visible text is written again for the next round (`pr-body-visible.md`); the folds are edited with `bin/fix-folds.py`. `style-check --kind pr-body`: 0 failures, 1 warning (the `Models used:` line, which D2.1 fixes as one sentence). No code changed: tree f35a6e23, `2 files changed, 32 insertions(+)` before and after.

## All three critics

BLOCKING, the `<PROOF_URL>` placeholder: rejected as a change to this text, because a lane can't fill it. A lane has no GitHub credentials. The judge publishes the proof folder first and gets its commit permalink only then (`push.md` step 1), and replaces the token before the body is posted (step 3). The token never reaches GitHub; `push.md` says it occurs once. What the link will show is fixed now: the README of the proof folder, which goes to the next round as a context file so that every figure in the body can be checked against it (18 dom0 runs, 26 direct boots, L1 and L1b, CI on tree f35a6e23).

## openai/gpt-6.3-astra

BLOCKING 2, "Hostonly images now get a copy." claims too much: fixed. "A hostonly image now gets a copy when the file exists, and existing installs get it with the next kernel update or `dracut -f`." Checked for this answer: the package has no scriptlet that rebuilds the initramfs (`rpm_spec/core-dom0-linux.spec.in`, `%post` and the triggers), and the dom0 runs rebuilt it with `dracut -f` after each package swap.

BLOCKING 3, the untested GRUB chainloader path: fixed. The table row is "unsigned UKI, from the UEFI shell", and the one untested item is "the signed UKI started by GRUB with Secure Boot on".

NON-BLOCKING:
- Grounds sentence with the permission on the attacker: taken. "a malicious qube with write access to a second internal disk can write such a volume group to it."
- "I showed the boot": taken, with Opus's point about where the disk came from. "I reproduced this with a disk written on the host of the test VM, not from a qube." "(table below)" is gone.
- Make the observed regression recognisable: partly taken. The limitation sentence keeps the general rule, which holds by construction ("LVM then uses only those LUKS devices, so dom0 will no longer boot if its root LV needs any other PV"). The proof sentence points at the tested case ("more layouts, including the one that no longer boots"), and the fold "More layouts" has the L1 and L1b lines.
- Notices: taken in substance. One sentence names both and says they don't stop the boot; the exact messages are in the folds.
- Qube sentence: taken. dom0 is the agent, and the second qube is "one whose private volume is on a second LVM pool" (its root volume stays in the first pool, as you note).
- Title, issue line, disclosure: kept.
- Table: taken. The first column is "Boot of the installed dom0". The reverted column is gone (Opus's point); one sentence gives the third arm for the rows where it ran.

## ai-gateway/gemini/gemini-4-neon

BLOCKING 2, limits and untested scope:
- One limitation sentence: fixed. "In a no-hostonly image LVM then uses only those LUKS devices, so dom0 will no longer boot if its root LV needs any other PV." The case without LUKS options follows as its own sentence and says what it means ("Without LUKS options the hook writes no file, so such an install stays as exposed as it is today."). The question to marmarek is asked once, in the reply (Opus, round 10).
- Notices in one brief sentence: fixed (see GPT).
- One untested item, and how the UEFI boot ran: fixed (see GPT 3). "and real hardware" is gone, since "in a KVM virtual machine" says it.

BLOCKING 3, the regression fold: fixed in the fold labels, with no log line changed. Two labels mark the reboots with the boot IDs from the per-boot logs ("# reboot R1: the hostonly initramfs of this commit, second disk attached (dom0 boot_id=b2ca57ce-...)", "# reboot R2: the no-hostonly initramfs of the patched UKI ... (dom0 boot_id=633e7492-...)"). The two package restores are both kept, in the order they ran, and labelled "after the boots through GRUB" and "after the boots from the UEFI shell".

BLOCKING 4, the visible prose:
- (1) "while dom0 waits for the passphrase": <redacted> "Before the user has typed the passphrase, LVM in the initramfs activates ...".
- (2) images that start qubes: fixed, dom0 is the subject.
- (3) "I showed the boot ... (table below)", the repeated release and setup: fixed. The release is named once, in the verification paragraph; the second disk is described once in the first paragraph and then called "the second disk".
- (4) "from it" and the missing modal: fixed. "dom0 will no longer boot if its root LV needs any other PV".

NON-BLOCKING:
- Possessives on things (W12): fixed. "the system on the other disk"; the table cells are "second disk" and "own disk".
- Pronoun links and the clunky spans: fixed where a sentence picks up the one before ("So can another OS on that disk.", "There, a cmdline hook creates it ...", "So the installer and GRUB stay as they are ..."). The root-filesystem parenthetical is gone, the disk clause sits on the qube ("a malicious qube with write access to a second internal disk"), and the precondition reads "A default install doesn't attach an internal disk to a qube".
- Blank line between folds: fixed (five places).
- The `Models used:` warning: one sentence in the lane note (D2.1 fixes the line's form).

## anthropic/claude-opus-5-5

NON-BLOCKING:
- Where the test disk came from: taken (see GPT).
- The precondition sentence: taken in substance (see Neon).
- Two limitation sentences and two untested items: fixed (see Neon 2).
- The notices sentence: rewritten (see GPT).
- The verification sentence's subject: fixed.
- One name for the unified image: taken. "UKI" in the visible text, the table and the fold labels; script output inside the folds keeps "unified image", since those lines are logs.
- The reverted column: dropped. "With the commit reverted, the first two rows boot the second disk again." The proof README keeps the three-column table and says the reverted UKI ran in the direct boots only.
- The CI fold's first line: fixed. "# run on tree f35a6e23, the tree of this commit".
- Length: a second pass was done; the text carries what a `sec` item has to (grounds, the limit, the result) and nothing about how it was found. `style-check` prints the count as information.
- The in-tree argument for the grounds: already in the cause paragraph ("The LVM devices file limits the running dom0 to its own PVs, but dracut doesn't copy it into the initramfs."); no second statement.
- Code, the installer's hostonly image: checked, no code change. On a 4.3.2 system installed from the ISO, the installer's log and source show the order (`logs/34-installer-devices-file.txt`): anaconda 41.35 copies its devices file into the new system in the task that writes fstab and crypttab (00:39:11) and builds the initramfs at 00:44:24, and the installed file continues the installer's version counter. So a fresh install has the file when the installer runs dracut. This rests on source and log; no install was run with the patched package, and the proof README says so under "Not tested". No hook for hostonly builds without a file: on a host with a custom crypttab name that would stop a boot that works today (option C's risk).
- `unset` at the end of the hook: not taken. The neighbour hook clears its variables at the start and leaves them set at the end, and only exported variables reach `/dracut-state.sh` (round 1).
