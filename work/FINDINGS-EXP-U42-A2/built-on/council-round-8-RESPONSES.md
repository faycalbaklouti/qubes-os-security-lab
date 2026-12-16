# Responses to council FINDINGS-EXP-U42, round 8 (prose)

Round 8 had three valid critiques: `openai/gpt-6.3-astra` (1 blocking point), `ai-gateway/gemini/gemini-4-neon` and `ai-gateway/gemini/gemini-4-carbon` (none, both "ready after the non-blocking changes"). The revision was made on 15 December 2026 by the lane on Claude Opus 5.5.

## GPT 6.3 Astra, blocking

1. The audit row for the kernel-install rerun said "before, after and reverted", which reads like a third boot result, but the reverted run only checked `xen.cfg` and wasn't booted (`r4.3.2-dom0/README.md`, table: "not booted"). Fixed: "the old kernel kept booting with the shipped plugin, and the new one booted with the changed plugin. The reverted plugin was checked without a boot." The NVMe row keeps "before, after and reverted", because all three of those runs booted.

## GPT 6.3 Astra, non-blocking

2. Round-7 points. Noted: all hold.
3. Finding 1 on the audit page, the clause "as it did in every run here" could refer to the protection or to the disk order. Fixed: "A qube that controls a USB stick would still need the random `/boot` UUID, and GRUB would have to find its stick before the internal disk, as it did in every run here. None of the qube interfaces checked reveals the UUID."
4. "The difference is a secret." Fixed: "The difference is what a qube has to know." The next sentences say that the volume group name is the same on every install and the `/boot` UUID is random per install.
5. Custom directory page, Files: "serial console of the setup boot and of each run". Fixed: "of the boots before and after the change".
6. "Nothing new is claimed here." Deleted on the OEMDRV and the NVMe rerun pages.
7. Audit structure, proof structure, evidence boundaries, spot-checks and CHOICE. Noted; no change needed.

## Gemini 4 Neon, non-blocking

8. Sentence 2 of the GRUB stub page: 38 words, and the disk-order condition twice. Fixed: two sentences, and the condition once ("if GRUB reaches it before the internal disk").
9. The Secure Boot lead opens with a frame and names the package in sentence 1. Fixed: "The firmware refuses an unsigned or altered unified Xen image under Secure Boot with the OVMF test keys, and it boots a signed one." The package is named in sentence 2.
10. The first sentences of the three rerun pages carry an identifier. Kept: each has one, the exact label, volume group name or file that the test is about, and the lane `SUMMARY.md` answers the style-check warning.
11. "So were `qubes-sbsigntools` 0.9.5-2 ..." on the install page. Fixed: "`qubes-sbsigntools` 0.9.5-2 and the three patches its spec applies were read too, with no finding (section H1 of the source check)."
12. Bare "Qubes" as the name of the OS in the middle of a sentence. Fixed on the audit page ("that Qubes OS is preparing for signed boot") and the GRUB entry page ("until Qubes OS ships a Xen ...").
13. British spellings. Fixed: "labeled" on the OEMDRV rerun page and the install page, "undefined-behavior" on the `pecheck` page.
14. "Related build tools" in the audit lead, though `pecheck` is a validation tool. Fixed: "related build and validation tools".
15. The Machine row of the Secure Boot page. Fixed: "QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB), S3 disabled". The standalone boots run QEMU with `-smp 4 -m 6144 -global ICH9-LPC.disable_s3=1` and run 16E-4 uses the boot script with `S3=off LAB_MEM=6144 LAB_SMP=4` (`scripts/wave6-v3.sh`, lines 270 and 334).
16. The impersonal passive in the S3 page, "so it is not shown that the change fixes this boot". Fixed: "so these runs don't show whether the change fixes this boot."
17. W11 and wide table cells. Kept in Setup, Reproduce and Files sentences and in the tables, where readers need the exact identifiers; answered in the lane `SUMMARY.md`.
18. Sentence case for the two added parent headings. Kept: both parent files write all their headings in title case, and the added headings follow the file they are in.
19. Verification record and CHOICE. Noted.

## Gemini 4 Carbon, non-blocking

20. Finding 6 on the audit page leaves out `SizeOfImage`. Fixed: "The overlap checks skip sections without content flags and trust `VirtualSize`, and `SizeOfImage` isn't compared with anything", as the `pecheck` page says under Cause.
21. Sentence 2 of the GRUB stub page. Fixed with point 8.
22. Bare "Qubes". Fixed with point 12.
23. W11. Kept, as point 17.
24. The Secure Boot lead and the rerun leads. Fixed and kept, as points 9 and 10.
25. Three sentences with "It" in the verifier paragraph. Kept, as in rounds 5 and 6: each refers to the subject of the sentence before. Bullet 2 of "Checks that found no new bug" is now two finite sentences ("The new entry boots, and the update scripts leave the ESP stub alone."), and the first paragraph of the signing service page now uses active verbs ("should refuse", "The service cuts a larger image ...").
26. Verification record, decisions and CHOICE. Noted.

## Diff size

Markdown only, against the base (`git diff --numstat`): 16 files, 1,195 insertions and 1 deletion before this revision and after it.
