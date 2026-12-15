BLOCKING: none

NON-BLOCKING:
- Brief summary, "It starts ticked when setup detects a USB keyboard, but its label discourages ticking it when a non-USB keyboard is available." (W7, T7). The box is already ticked, so the label discourages leaving it ticked, not ticking it. "It" also points back into a relative clause of the previous sentence. | `The box starts ticked when setup detects a USB keyboard, but its label says "discouraged if non-USB keyboard is available".` This matches line 543 of the source excerpt and screenshot 02 word for word.
- W9, two terms for one referent: "On the unpatched install" (Actual) and "Stock install with the box unticked" (fold summary). "Stock" is our lab word. | Fold summary: `Unpatched install with the box unticked: the screen before "Done", the setup journal, and dom0 after the next two boots`.
- Fold, "Three sections came back empty in this VM, in the run with the fix too" (T7). The count and names match logs 44 and 45. "in this VM" reads as a cause, and the record gives none. | `Three sections of this log are empty, and they are empty in the log of the run with the fix too: ...`. Keep the last sentence as it is.
- Fold, "I added the emulated IOMMU for the reboot checks." The sentence before says the VM had none, so the definite article has no referent. | `I added an emulated IOMMU for the reboot checks.`
- Step 3 holds two actions and a command block, against "numbered, one action each" (ISSUES.md rule 5; click-level steps in https://github.com/QubesOS/qubes-issues/issues/11298 and https://github.com/QubesOS/qubes-issues/issues/11113). | Optional: `3. Finish setup and reboot.` then `4. Once sys-usb has started, run as root in dom0:`. Expected and Actual would then say "step 4".
- Expected "Here are the relevant lines from step 3 (shortened):" and Actual "step 3 showed these lines ... (shortened):" introduce the same thing in two forms (S7). | Optional: `Step 3 then showed (shortened):` in Expected.
- Screenshot 02 lists "QEMU QEMU_USB_Keyboard" twice, while step 1 says "an emulated USB keyboard". The proof README records one `usb-kbd` device and does not explain the second entry. | No change to the body; a maintainer may ask.
- Timing of the package installation: "With the fixed addon installed before initial setup ran" matches the README (patched RPM installed into the never-booted root). The journal order in log 30 supports "By then, setup had written the policy and kernel options": highstate at 16:16, networking failure at 16:32. | No change.
- Every output line in the visible blocks and the fold matches logs 30, 40, 44 and 45. The quoted screen sentence matches source lines 699-700 and the screenshot. | No change.
- Disclosure: the review names equal the earlier reviewer plus the `ok` critics of rounds 1-3 (Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Fable 5.2). The text names match CONSTRAINTS.md. The S6 warning is the mandated single line. | No change.
- Trade-off, Expected carries three fixed-run lines that QubesOS/qubes-anaconda-addon#30 also has, against a one-sentence Expected (ISSUES.md s. 4). Keeping them holds Steps, Expected and Actual on the same three commands, which round 1 blocked on. The sourced quote answers the "works as intended" reply of https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602. | Keep.
- Trade-off, a seven-sentence Brief summary against the three-sentence norm (ISSUES.md rule 4). All four grounds are in it; without them maintainers ask "what security issue is" (https://github.com/QubesOS/qubes-issues/issues/9044). | Keep.

CHOICE: n/a. The body offers no options. It implements the plan's D1a, D2a, D4b and D5a, and I agree with each.

VERDICT: ready
