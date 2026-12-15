# Responses, round 8

Who edited: the answers below were applied on 15 December by Claude Opus 5.5, the model of this session (the writer gate picked it while Claude Fable 5.2 is constrained).

Round 8 had three valid critiques, all "ready" with no blocking point. Before delivering, the author checked the upstream state once more and found one fact that had changed after the text was written: QubesOS/qubes-core-admin-linux#255 was revised on 15 December at 11:09 UTC, after the 09:56 UTC snapshot the text relied on. The fix-state section described the pull request before that revision. That correction comes first, then every round-8 point.

## Author's correction: #255 was revised on 15 December

Evidence, GitHub snapshot of 15 December 2026, 13:08:50 UTC (`GITHUB-SNAPSHOT/QubesOS__qubes-core-admin-linux__255.json` and `.diff` on the lab host):

- one commit, head `42fdf229` (the body names tree `f35a6e23`)
- our comment of 11:09:55 UTC: "I added a cmdline hook for no-hostonly images that writes the LVM devices file at boot when the kernel command line names LUKS devices. The hook takes the list of devices from the LUKS options already there (`rd.luks.uuid=` on a default install), not from a new option"
- the diff: `module-setup.sh` installs `/etc/lvm/devices/system.devices` with `inst_multiple -H -o` in hostonly mode, else `inst_hook cmdline 30 "$moddir/qubes-lvm-devices.sh"`; the hook reads `rd.luks.uuid`/`luks.uuid` and `rd.luks.name`/`luks.name` and logs "Limiting LVM to the LUKS devices named on the kernel command line."
- its tracker record is `proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md` (tracker commit `da82577f`, 15 December, 10:53 UTC); it tested a second disk and never a card

The draft that run 2 booted (`files/run2/`) takes the devices from `rd.qubes.lvm_device=` and is a different design; its hook file hashes `eba06aef...`, the hook of the current commit `3a028a1e...` (sha256 in the pull request's own trace). Run 1 installed `files/module-setup.sh.p255`, the hostonly-only head `696df560` of 14 December that the round-8 context listed.

Changes:

- Advisory, fix state: the heading now reads "Fix state on 15 December 2026, 13:08 UTC". Fix row: "Open. Its commit copies the devices file into hostonly images. The first run tested an earlier version of that commit, which copied the same file, and LVM ignored the card. The second run used a draft with the same hostonly copy, and LVM ignored the card too." No-hostonly row: "A maintainer asked for this case on 13 December. Since 15 December the commit also adds a boot hook for these images, which limits LVM to the LUKS devices named on the kernel command line. The hook was tested with a second disk, not with a card. An earlier draft kept the card out in one test boot." The "tested" link points at the record of the current revision. The sentence that linked the earlier draft's record is removed, because the boot proof's "Not covered" list keeps that link.
- Boot proof, "Not covered": a new line, "A boot with a card and the hook for no-hostonly images that #255 has carried since 15 December. The hook reads the LUKS devices from the kernel command line, and its test record used a second disk." The next line now starts "The earlier draft for no-hostonly images". The note on `files/` adds "where `module-setup.sh.p255` is an earlier version of the #255 commit".
- Audit notes: "The fix is qubes-core-admin-linux#255. It copies the LVM devices file into hostonly images, and since 15 December it also limits LVM in no-hostonly images to the LUKS devices named on the kernel command line. The issue and the pull request are both open."

## openai/gpt-6.3-astra

No blocking point. Every round-7 point is marked resolved, verdict "ready". Nothing to change.

CHOICE: agreed.

## ai-gateway/gemini/gemini-4-neon

Verdict "ready". Three optional points:

1. Udev proof lead (S1, T1): fixed. Both paragraphs open with the main clause: "udev in dom0 assembled a RAID array from a card in a PCI SD reader, and Qubes OS offered that array to qubes." and "One udev rule stopped all of it, and qubes could still attach the card through `qvm-block`." The past tense keeps the scope, and the same paragraph says "The tests compared the stock rules, the rule added and the stock rules restored."
2. The emergency-shell boot described two ways (T7): fixed on both pages, from the logs rather than by copying either sentence. In `logs/run2/nohostonly-first-attempt-com1.log` (lines 1401 to 1405) the first LVM scan of that boot already lists `dm-0 mmcblk0`, followed by `WARNING: VG name qubes_dom0 is used by VGs ...` and `Multiple VGs found with the same name: skipping qubes_dom0`. The step log (`logs/run2/p255-build-and-boot.log`, step 3F) shows the script typing the passphrase three rounds of 5 seconds after the prompt, with no check for the card (`SEEN_CRYPT at i=24`, `TYPING_PASSPHRASE try=1 at i=27`). The second attempt waited for `mmcblk0:` "so lvm_scan settles on mmcblk0 first". The verifier's note says the same: "if passphrase unlocks `dm-0` before `mmcblk0` settles ..., LVM sees duplicate VG `qubes_dom0` and enters dracut emergency shell". The serial console doesn't show the prompt, so neither "before the card was detected" nor "while the card was still being detected" was supported. Both pages now say "the passphrase was typed before LVM had scanned the card". The boot proof adds "LVM then found two volume groups with the same name, one on the card and one in the unlocked LUKS volume." The audit notes now say "One boot outcome depended on whether LVM scanned the card before the disk was unlocked".
3. PCIe proof, long subject (S2): fixed. "Names that contain `u32` are tags of this audit's test programs, for example `boot-u32.sh`."

CHOICE: agreed.

## ai-gateway/gemini/gemini-4-carbon

Verdict "ready", no change requested.

## Checks after the changes

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on all six pages: exit 0, no FAIL. The only WARN left is S6 on each `Models used:` line, which stays one sentence (D2.1). The first run after these edits also showed W11 on two new sentences of the boot proof (three identifiers each). Both were rewritten to two identifiers or fewer, and the check is clean of them.
- `render_md.py --check`: 0 errors and 0 warnings on all six pages. Its first run warned that the new no-hostonly row was 440 characters long. The row is now 372 characters.
- The changed sections were rendered at 1280 and 390 pixels, light and dark, and looked at.
- Quote check: every line quoted in a code block is in the raw files.

## Diff size

`git diff --shortstat` of the six pages: 668 insertions and 5 deletions in round 8, 670 insertions and 7 deletions now. The advisory is one line shorter (the sentence that linked the earlier draft's record is gone, with its blank line, and one link definition was added). The boot proof has three more added lines and two more changed lines of the published text: the new "Not covered" line, and the rewritten emergency-shell paragraph and `files/` note.
