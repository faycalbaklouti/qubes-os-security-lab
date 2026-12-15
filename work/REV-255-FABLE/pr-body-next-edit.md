# Wording points for the next edit of the PR description (REV-255-FABLE)

Council round 14 judged `pr-title.txt` and `pr-body.md` clean, and the text is posted as judged. The critics' non-blocking wording points below were not applied, because an edit after the last round would make the posted text differ from the judged one. None of them changes a fact. Whoever edits the description next (for example after marmarek answers the design question) applies them and runs the council on the result.

| Where | Now | Next edit | Who asked |
|---|---|---|---|
| Security grounds | "and its own system then runs as dom0 at the next boot" | "and the system it wrote there then runs as dom0 at the next boot" | Claude Opus 5.5 |
| Security grounds | "So can another OS on that disk." | "Another OS on that disk can do the same." | Gemini 4 Neon |
| First paragraph | "After the user unlocks the real disk" | "After the user unlocks dom0's own disk" | Claude Opus 5.5 |
| Hostonly images | "and a PV added to `qubes_dom0` later reaches the initramfs the same way" | a sentence of its own: "After adding a PV to `qubes_dom0`, run `dracut -f` again." | GPT 6.3 Astra, Claude Opus 5.5 |
| Test setup | "I installed each of them, and the stock 4.3.26 package, in dom0 of that system." | "I installed both builds and the stock 4.3.26 package in dom0 of that virtual machine." | Gemini 4 Neon, Claude Opus 5.5 |
| Regression sentence | "also booted normally from both kinds of initramfs" | "also booted from both kinds of initramfs without the second disk" | Claude Opus 5.5 |
| Direct boots | "LUKS1 still booted, and so did a root VG on two LUKS devices." | "The image from this commit booted its own root from LUKS1 and from a root VG on two LUKS devices." | GPT 6.3 Astra |
| Direct boots | "a volume group with an encrypted and an unencrypted PV" | "a VG with an encrypted and an unencrypted PV" | Gemini 4 Neon |

Rejected points and their reasons are in `round-14/RESPONSES.md` of the council record.
