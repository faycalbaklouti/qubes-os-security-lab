1. An old workaround linked from the CUDA passthrough guide prevents HVMs from starting on Qubes OS 4.3.2. The page documents the failure, explains why the workaround is obsolete and tells affected users how to recover.

2. Anyone who follows the old R4.1 instructions on Qubes OS 4.3.2 changes the shared stubdomain filesystem. Every HVM then fails to start, potentially leaving the user without networking or USB access.

3. The change adds a report with reproduction steps, diagnostic checks, recovery instructions and the surviving test evidence. It doesn't change Qubes OS or the forum guide.

4. Qubes already fixed the original RAM limitation in Xen. Restoring the packaged filesystem removes the obsolete workaround without introducing another one.

5. I'd ask for a fresh run with preserved logs showing both HVMs failing and then starting normally after restoration, without extra QEMU arguments. The surviving evidence doesn't establish that full sequence. I'd also ask whether the recovery procedure without a backup was tested, and whether the claim about the cause of the separate QEMU hang is justified given the cancelled memory-map comparison.

6. I skimmed or would have skipped these sentences:

   - "The user decides whether to notify the guide's authors."
   - "Nobody posted to the forum."
   - "The table quotes the 13 December 2026 report based on the run logs."
   - "Two rows name surviving output files."
   - "The rest are lost (see Records)."
   - "Its guest console stayed at 0 lines from the boot at 16:47:47 until it was killed at 16:53:04, while its CPU time kept rising: 86.7 s at 16:49:26, 194.1 s at 16:52:03, 222.8 s at 16:52:40 (`hang-evidence.txt`)."
   - "The files omit the lab prefix from `gpu_test` and `test-hvm` and replace lab host names and addresses with placeholders."
   - "The R4.0 variant of the community patch names files that no longer exist on 4.3, so it fails at its first copy command."
   - "The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December."

7. Yes, if there were one. The rendered page has no "Testing and verification" fold. I'd look there for direct evidence of the failure and a successful recovery, especially because the original console logs are missing.
