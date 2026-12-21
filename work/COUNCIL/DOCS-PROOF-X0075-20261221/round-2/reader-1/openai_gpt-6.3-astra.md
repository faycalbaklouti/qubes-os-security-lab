1. This documents a Xen host crash caused by a 64-bit PV guest kernel writing to its own page table with an x87 instruction. All eight lab runs crashed across two Xen versions built from Qubes sources. The demonstrated impact is denial of service, not privilege escalation.

2. A guest kernel can bring down the host and every guest running on it. On Qubes OS, the relevant cases are a compromised stub domain kernel or a qube explicitly configured to use PV. Neither scenario was reproduced on Qubes OS itself.

3. The change adds a proof README and checksums for 16 logs. It explains the cause, identifies affected versions, describes a proposed fix and distinguishes observed results from untested scenarios. It doesn't fix Xen.

4. The proposed fix records FPU use only after acquisition succeeds. That keeps cleanup consistent across emulator implementations and avoids an assertion failure that a NULL check at the call site alone wouldn't prevent.

5. I'd check that all 16 logs are present and match the checksums. I'd also ask whether the affected-versions table should say explicitly that the crashes occurred on locally built Xen binaries, not the shipped Qubes packages. The distinction is clear elsewhere but easy to miss when scanning the table.

6. I would have skimmed these sentences:

   > Log names identify the build, instruction and run, e.g. `xen44-release-fsts-run2.serial.log`.

   > The original serial logs capture the Xen console.

   > The run logs give versions, KSM state and normal-use checks.

   > Written with AI assistance: AI models did every step in the table above, Claude Opus 5.5 wrote this page and OpenAI GPT 6.3 Astra reviewed it, and no person checked it by hand.

7. There is no “Testing and verification” section to open. I'd open “Decisive console lines” to check that both builds show the same failure and that the normal-use checks passed before the crash.
