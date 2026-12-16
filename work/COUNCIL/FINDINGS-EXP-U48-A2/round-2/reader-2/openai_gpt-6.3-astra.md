1. This documents how Heads handles normal boots, disk tampering and kernel updates on an installed Qubes OS 4.3.2 system in QEMU. Heads detected every tested disk change, but some warnings could lead the owner to approve tampered files. The tests also reproduced a previously reported file overwrite during ISO verification.

2. Someone with offline access to the disk can make Heads tell the owner that a verification failure probably came from package updates. If integrity files are missing, the dialog defaults to signing new ones. An owner reviewing a legitimate kernel update can also miss a changed Xen boot parameter. Separately, checking an untrusted ISO can overwrite a file in the Heads recovery environment.

3. It adds a record of the tests, with screenshots, logs, scripts and instructions for reproducing them. It doesn't describe a change to Heads itself.

4. Restoring the same signed disk state before each tamper test makes the results comparable. Why QEMU was chosen over physical hardware is not stated.

5. Was the Xen parameter change deliberately introduced alongside the kernel update, or did installing the package cause it? I'd also check that the screenshots support both warning claims and that the scripts explain how to reproduce the owner setup and re-signing steps.

6. I would have skimmed these sentences:

   - “KSM was on in the KVM host.”
   - “No result depends on timing or memory.”
   - “In dom0, `fwupdtool hwids` reports the BIOS version `Heads-v0.2.1-3340-gca3541e` and an empty family ([log](logs/dom0-heads-hwids.txt)).”
   - “Test host paths appear as `<lab-workdir>` and `<lab-images>`.”
   - “Models used: runs by Claude Opus 5.5 except tamper case 9 by Gemini 4 Neon, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. No. There's no “Testing and verification” fold in this text. The page itself presents the test results. I'd open screenshots 038 and 039 to compare the warnings with and without the unsigned trigger file.
