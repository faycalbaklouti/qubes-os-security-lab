# FACTS: TrenchBoot/landing-zone#78 (kind bug:low, kept)

- Title now: "extend_pcr(tpm, &tag, mbi_len, 18) hashes stack pointer instead of MBI buffer [bug:low]". Proposed symptom title: "PCR 18 measures stack bytes instead of the Multiboot2 boot information [bug:low]".
- What the user sees: on a Multiboot2 boot, landing-zone extends PCR 18 with bytes from its own stack instead of the Multiboot2 information (MBI) structure, which holds the kernel command line and module command lines. So PCR 18 doesn't reflect the command line, and its value depends on stack contents.
- Who hits it and when: every DRTM launch through landing-zone (AMD SKINIT) with a Multiboot2 bootloader.
- Cause pointer: `extend_pcr(tpm, &tag, mbi_len, 18, ...)` passes the address of the local pointer variable `tag` instead of the pointer itself: https://github.com/TrenchBoot/landing-zone/blob/60bba229ae5dd12f29d205e02197313139d8ae3f/main.c#L486 (master head on 16 Dec).
- Fix: one character, `&tag` -> `tag` on that line. No PR from us.
- Steps a maintainer can paste: there is no DRTM run. Build lz_header.bin with the upstream Makefile (`make`), then check what extend_pcr receives for PCR 18 on a Multiboot2 boot (our harness logs the pointer and length passed in).
- Expected (observed with the fix, harness): "PASS: PCR18 hashes the complete 40-byte MBI at 0x401b5000"
- Actual (observed, master, harness): "FAIL: PCR18 hashes 0x7801b4900020 instead of MBI 0x40e19000 (40 bytes)"
- Not tested: a boot on AMD SKINIT hardware or in an emulator; only the built lz_header.bin with a harness around the call.
- secure-kernel-loader (TrenchBoot's newer AMD secure loader) doesn't measure the MBI this way, so this is landing-zone only. (Checked by reading its main.c; not a claim to put in the body unless linked: https://github.com/TrenchBoot/secure-kernel-loader/blob/1cc0a75191ed0309a6cc660533a8e044f40019d3/main.c#L294-L296)
- The old body said "landing-zone has been superseded by secure-kernel-loader". No linked page says that and the repository isn't archived, so the claim is dropped.
- Workaround: none.
- Proof page (harness logs and build log): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__landing-zone__issue-78/README.md
- No comments on the issue; nothing quoted.
- Disclosure: AI found the bug, ran the build and harness and wrote this text; no person re-ran it by hand.

## Decided after council round 1 (these override the lines above)
- Title: "Landing zone hashes stack bytes instead of Multiboot2 information for PCR 18 [bug:low]".
- Lead with the consequence: the PCR 18 measurement leaves out the Multiboot2 information, which carries the kernel and module command lines.
- The harness source is not published; present the source line as the check a reader can do, and the two lines as recorded harness results that check the address and length passed to extend_pcr. No SKINIT boot, real or emulated.
- Do not claim landing-zone is superseded, and don't compare with secure-kernel-loader. No attestation-bypass claim.
- End: Written with AI assistance: the AI found the bug, built lz_header.bin, ran the harness and wrote this text, and no person re-ran the check by hand.
