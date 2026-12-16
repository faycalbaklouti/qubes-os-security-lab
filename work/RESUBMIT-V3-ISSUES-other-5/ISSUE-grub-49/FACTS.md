# FACTS: TrenchBoot/grub#49 (kind bug:low, kept)

- Title now: "Multiboot ELF loader lacks p_filesz <= p_memsz and 32-bit end-wrap checks; inverted TPM ternary in slaunch slrt.c [bug:low]". Proposed symptom title: "multiboot writes past a segment for an ELF with p_filesz > p_memsz or a wrapping segment end [bug:low]".
- What the user sees: `multiboot` (and `multiboot2` with an ELF kernel) loading an ELF whose program header has p_filesz larger than p_memsz, or whose p_paddr + p_memsz wraps past 4 GiB, writes past the memory GRUB reserved for that segment. On i386-pc GRUB then loops printing "free magic is broken at 0x4002000". It should refuse the file.
- Who hits it and when: anyone booting a malformed or crafted Multiboot ELF with these TrenchBoot branches; a normal kernel never has p_filesz > p_memsz. Reaching it needs a file on the boot partition, so the tag stays bug:low (judge verdict GRUB-KIND-REJUDGE, 14 Dec; not for the body).
- Affected: tb-dev 7abf7b642e23 (GRUB 2.13, current head on 16 Dec) and grub-sl-2.12-v16 3be2ffd73c70 (GRUB 2.12, current head). GNU GRUB master has the same code (ASan harness on master, AEM and v16 branches: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49/README.md).
- Cause pointer: the segment is sized from p_memsz (line 242) and then p_filesz bytes are read into it (line 261), with no check that p_filesz <= p_memsz or that the end doesn't wrap: https://github.com/TrenchBoot/grub/blob/7abf7b642e23be2da24bbbf3dc92d70493bedb4b/grub-core/loader/multiboot_elfxx.c#L241-L262
- Steps a maintainer can paste (from the proof page): 1. Build i386-pc GRUB from tb-dev. 2. Make the crafted kernel with mk_variants.c from the proof page (variant b sets p_memsz=0x1000, p_filesz=0x2000 on the second PT_LOAD), and put it in a GRUB ISO as /boot/kernel-filesz.elf. 3. Boot it in QEMU (qemu-system-x86_64 -enable-kvm -m 256M -cdrom <iso> -boot d) and at grub> run: multiboot /boot/kernel-filesz.elf
- Expected (observed with the patch): "error: invalid ELF segment size." and back to grub>; memory past the segment stays untouched.
- Actual (observed, stock tb-dev and v16): a guard word placed past the segment is overwritten, then GRUB loops on "free magic is broken at 0x4002000". The wrap variant does the same at 0x4001000.
- Decisive trace lines (proof page results-summary.log / tbdev logs):
    tbdev-stock    filesz  guard=0x04002000 intact=False post=OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB
    tbdev-stock    wrap    guard=0x04001000 intact=False post=OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC
    tbdev-patched  filesz  guard=0x04002000 intact=True  post=0xdeadbeef (intact)
    tbdev-patched  wrap    guard=0x04001000 intact=True  post=0xdeadbeef (intact)
  and on screen: "multiboot /boot/kernel-filesz.elf" then "free magic is broken at 0x4002000" (stock) / "error: invalid ELF segment size." (patched).
- Regression: normal multiboot and multiboot2 kernels boot on all four builds (stock and patched, both branches).
- Not tested: DRTM hardware (TXT/SKINIT), UEFI Secure Boot, ELF64 images (only ELF32 booted).
- Fix: two diffs on the proof page, one per branch, adding both checks: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49-qemu/16-grub-tbdev.diff and https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49-qemu/16b-grub-aem.diff . They carry no Signed-off-by, so a maintainer would have to take them over. No PR from us.
- The same fix for GNU GRUB was sent to grub-devel: https://lists.gnu.org/archive/html/grub-devel/2026-12/msg00015.html ("[RFC PATCH] loader/multiboot_elfxx: reject p_filesz > p_memsz and wrapping segment end").
- Second, smaller problem (only on grub-sl-2.12-v16): slrt.c picks the TPM 1.2 event log format on TPM 2.0 and the reverse. tb-dev already fixed it in d1abbef ("fix log format for TPM1.2"). Seen only in a unit harness ("FAIL: TPM version 2 produced SLRT log format 1, expected 2"), not on DRTM hardware: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49/README.md (grub-slrt-log-pre.log / -post.log).
- Workaround: none needed for normal kernels; only boot kernels you trust.
- Proof page (QEMU before/after, screenshots, logs): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49-qemu/README.md
- No comments on the issue; nothing quoted, nothing to keep word for word.
- Disclosure sentence facts: AI found the bug, ran the QEMU and harness tests, wrote the patches and this text; no person re-ran the steps by hand.

## Decided after council round 1 (these override the lines above)
- Title: "GRUB overwrites memory when loading a malformed Multiboot ELF [bug:low]".
- Body covers ONLY the Multiboot ELF overwrite (both the p_filesz > p_memsz case and the wrapping p_paddr + p_memsz case). Do NOT mention slrt.c, TPM log formats or d1abbef.
- Lead with what is seen: GRUB loops printing "free magic is broken" instead of rejecting the file.
- Runs were ELF32 kernels on i386-pc in QEMU. Not tested: ELF64, DRTM hardware, UEFI Secure Boot (one sentence).
- One fold: the command and on-screen error, and the run lines for both branches (stock/patched, guard = a test word placed past the segment), plus the normal-kernel regression line ("normal multiboot and multiboot2 kernels boot on all four builds").
- Label the two diffs per branch as unsigned proposals for a maintainer to take over; label the grub-devel mail as an RFC. No open PR exists.
- End: Written with AI assistance: the AI found the bug, ran the QEMU tests, wrote the patches and this text, and no person re-ran the tests by hand.
