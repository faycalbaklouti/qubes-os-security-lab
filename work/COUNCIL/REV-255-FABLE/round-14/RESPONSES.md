# Responses to council round 14 (PR title and body), REV-255-FABLE

Author of the judged text and of these responses: anthropic/claude-fable-5-2 (since 21:16 UTC through the gateway route `ai-gateway-anthropic/claude-fable-5-2`, the same model).

Result: clean. Three valid critiques, no blocking point. This was the fourth round on the PR text (rounds 8, 9, 13 and 14), and the council skill ends a text at a clean round, at most four rounds. So the text is final as judged, and nothing was edited after the round:

- `pr-title.txt`: sha256 `3eb198411f627fe0e4dc0d6fc1b9f53dac8f650b8171564bf4bee69c4dad6e6a`
- `pr-body.md`: sha256 `0790742a5ca149c3b13425a637a2a61bc79c3e015ab320dc72e926b2a93dcec9` (the copy in `inputs/` of this folder is the same file)

The judge puts the proof link in place of `<PROOF_URL>` and changes nothing else. No code changed: tree f35a6e23, `2 files changed, 32 insertions(+)`.

Every point below is non-blocking. Each one is either rejected with its reason, or noted as a wording choice for the next edit of the description (`pr-body-next-edit.md` in the lane folder), which will come when marmarek answers the design question. None of the noted points changes a fact in the text.

## openai/gpt-6.3-astra

BLOCKING: none.

NON-BLOCKING:
- Title and `[sec:mid]`, opening, the no-hostonly paragraph, the table rows and the untested items, evidence placement, closing lines: kept, as you say.
- "its own system then runs as dom0 at the next boot" implies a guaranteed result: rejected. With such a volume group on the second disk, every boot with 4.3.26 came up from it: the three kinds of boot of the installed dom0 (U1, H1, E1) and the direct boots N1, H1 and U1. The sentence states that result, and the next sentence gives the precondition.
- "a PV added to `qubes_dom0` later reaches the initramfs the same way" mixes the device with its entry: noted for the next edit, in the form you and Claude Opus 5.5 both propose ("After adding a PV to `qubes_dom0`, run `dracut -f` again."). The present sentence says the same thing: the PV is known to the initramfs after the next rebuild.
- "no-hostonly initramfs extracted from the UKI": rejected. The image wasn't extracted. `mkuki.sh` builds it with `dracut --no-hostonly` and puts it into the UKI, and `usenoho.sh` compares it byte for byte with the `.ramdisk` section of the UKI before GRUB boots it (fold "Before", `scripts/dom0-runs/dom0/` in the proof folder). "of the UKI" says that.
- "LUKS1 still booted, and so did a root VG on two LUKS devices.": your account of the runs is right. R3 and R7 are boots of the image from this commit, R3b (4.3.26) came up from the second disk, and the two-device layout has no 4.3.26 run. The sentence stays: it says that the commit doesn't stop these two layouts from booting, which R3 and R7 show, and the fold lists every run with its image. Your wording, with the image as subject, is noted for the next edit.

## anthropic/claude-opus-5-5

BLOCKING: none.

NON-BLOCKING:
- "its own system" can be read as the qube's own OS: noted for the next edit ("the system it wrote there"). Both readings name a system the attacker controls, and the first paragraph says which one runs ("the system on the other disk").
- Delete "So can another OS on that disk.": rejected. The commit message names both ways the volume group can get there, and the description follows it. The grounds for the tag rest on the qube, which the paragraph names first. The other OS is not beside the point for this revision either: marmarek's request is about the signed UKI, and Secure Boot is meant to stop another OS from changing what dom0 boots (reasoning only; no boot ran with Secure Boot on, and the text says so).
- "has typed" next to "unlocks", and three names for dom0's disk: rejected for the tense ("before the user has typed" is the usual form for a step that isn't finished yet). One name for the disk ("dom0's own disk") is noted for the next edit.
- "a PV added to `qubes_dom0` later ...": see GPT's point; noted.
- "if it exists" hides the hostonly dom0 without a devices file: rejected for the visible text. The condition is in the sentence, and the proof README states the case under "Side effects and limits". No such dom0 was tested, so the description makes no statement about which installs lack the file; the lane summary lists it as a follow-up check for upgraded installs.
- "in dom0 of that system" is far from its antecedent: noted for the next edit ("in dom0 of that virtual machine"). Gemini 4 Neon says the same.
- "booted normally" is unclear: noted for the next edit ("without the second disk"). The runs are M0 to M6 in the regression fold, normal boots without the second disk; the qube on the second pool ran in R1 and R2, and the sentence doesn't place it in the M runs.
- Move the mixed volume group's run up to the limits paragraph: rejected. The text keeps the mechanism and its limit apart from what was run, so each result stands next to its setup, and GPT 6.3 Astra asked twice to keep that run and its 4.3.26 comparison visible as the cost of the change.
- Drop or cut the CI fold: rejected. The workspace rule asks for the unit and CI output in the description, and GPT 6.3 Astra asked in round 13 for the commands and exit statuses. The fold shows that the commit touches nothing the pipeline tests, which is what a reviewer wants to know before the pipeline runs. Size: 63,529 characters, about 63,700 with the proof link, under GitHub's 65,536; `push.md` has the judge check the length.

## ai-gateway/gemini/gemini-4-neon

BLOCKING: none. VERDICT: ready. (The tool lists two actual models for this critic, Gemini 4 Neon and Gemini 4 Carbon: both are Google models.)

NON-BLOCKING:
- "So can another OS" no longer follows "can write": noted for the next edit ("Another OS on that disk can do the same."). The nearest "can" is "can write such a volume group there", which is the reading meant.
- "each of them" without a plural noun, and "that system": noted for the next edit ("I installed both builds and the stock 4.3.26 package in dom0 of that virtual machine.").
- Split the paragraph on the two kinds of image, and condense the last paragraph: rejected. The paragraph has one topic, how each kind of image gets the file. The last paragraph keeps the mixed volume group's run because it is the compatibility cost (see GPT's point).
- "root VG" next to "volume group" in the last paragraph: noted for the next edit (one term there, "VG", as in the layouts' other names `PV` and `LV`).
- The swap LV in `rd.lvm.lv=`: not in the visible text. No boot had a swap LV on another PV; the proof README states it as an inference from dracut's source.
