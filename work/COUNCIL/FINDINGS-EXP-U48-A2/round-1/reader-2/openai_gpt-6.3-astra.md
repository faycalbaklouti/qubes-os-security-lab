1. This documents how Heads booted an installed Qubes OS 4.3.2 in QEMU with a TPM-sealed disk key. It shows which disk changes Heads detected, where its warnings could mislead the owner, and how checking an unsigned ISO overwrote a file in Heads.

2. Owners can mistake tampering for a routine package update or accept the highlighted option to sign an unverified `/boot`. During a genuine kernel update, they can also sign an unexpected Xen configuration change without seeing it. Checking a crafted unsigned ISO can overwrite a system script before the ISO boots.

3. The change documents the tests, their results and their limits, with screenshots, logs and reproduction scripts. It links to the separate ISO bug report and tested patches. No change to Heads itself is described.

4. The virtual machine lets the reviewer compare normal boots with individual disk changes from the same signed state. Why this particular virtual board was chosen is not stated.

5. I'd check the evidence for “A kernel update alone changes the same files.” Is there a separate run without the Xen change? I'd also ask whether the reproduction instructions cover cases 8 and 9, since the listed tamper script options stop at the LUKS label change.

6. I would have skimmed these sentences on the first pass:

   - “The 14 December 2026 audit notes list every finding and its outcome.”
   - “The KVM host had kernel samepage merging (KSM) on.”
   - “None of these results depend on timing or memory.”
   - “Two unpublished screenshots show the test PINs and TOTP QR code.”
   - “The fwupd Heads updater reads this output.”
   - “The fwupd runs used a fixed copy of such output because that lab boots SeaBIOS.”
   - “Test host paths appear as `<lab-workdir>` and `<lab-images>`.”
   - “Models used: runs by Claude Opus 5.5 except tamper case 9 by Gemini 4 Neon, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section here. The README is itself the test record. I'd open the screenshots for cases 5 and 5b side by side to see exactly how the warning changed.
