## Description

PCR 18 omits the Multiboot2 information, including the kernel and module command lines. The PCR value depends on stack contents instead of the command lines. Every DRTM launch through landing zone with a Multiboot2 bootloader is affected.

The call in `main.c` passes the address of the local pointer `tag` instead of the pointer itself: https://github.com/TrenchBoot/landing-zone/blob/60bba229ae5dd12f29d205e02197313139d8ae3f/main.c#L485. Replace `&tag` with `tag`. I haven't sent a PR.

## Steps to reproduce

I haven't booted this on SKINIT hardware or in an emulator. To check the source:

```
git clone https://github.com/TrenchBoot/landing-zone && cd landing-zone
make
grep -n 'extend_pcr(tpm, &tag' main.c
```

I ran `lz_header.bin` with an unpublished harness that records the address and length passed to `extend_pcr` for PCR 18. 

## Expected behavior

`extend_pcr` receives the MBI address and `mbi_len`, so PCR 18 covers the whole Multiboot2 information.

## Actual behavior

The function receives the pointer's stack address, so PCR 18 covers `mbi_len` bytes of stack.

## Additional information

Harness results on master and with the one-character fix:

```
FAIL: PCR18 hashes 0x7801b4900020 instead of MBI 0x40e19000 (40 bytes)
PASS: PCR18 hashes the complete 40-byte MBI at 0x401b5000
```

Harness logs and the build log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/TrenchBoot__landing-zone__issue-78/README.md

No workaround.

Written with AI assistance: the AI found the bug, ran the harness and wrote this text, with no manual rerun.
