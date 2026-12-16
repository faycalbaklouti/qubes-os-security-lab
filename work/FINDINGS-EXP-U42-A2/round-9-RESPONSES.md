# Responses to council FINDINGS-EXP-U42, round 9 (prose), written by lane FINDINGS-EXP-U42-A2

Round 9 of the stranded lane had three valid critiques and nobody answered them before lanes4 went down. This lane continues the item on aws2 (anthropic/claude-opus-5-5, 16 Dec 2026), from the round-9 text applied to tracker HEAD `f5f888ed`. Line numbers below are those of the files in the working tree.

## Gemini 4 Neon, blocking

1. Audit page, finding 4, "Shown by" said "before, after and reverted on an installed system under OVMF", but the reverted run wasn't booted. Fixed: "boots under OVMF before and after a change to the package script; the reverted run checked the file hash without a boot". The proof page keeps the method in its Setup paragraph and its first "Not tested" bullet: the after run used the installed script text with the awk program replaced, not a rebuilt RPM.

## Gemini 4 Neon, non-blocking

2. `r4.3.2-dom0/README.md`, "Not covered": "timed out with dom0 in emergency mode" isn't in a published file. Fixed: "it stopped with a timeout after 242 seconds" (`logs/wave4c-13.log` line 269, `RESULT TIMEOUT after 242s`).
3. Secure Boot page, Reproduce step 3: `efibootmgr -c ... -u '<options>'` isn't what ran. Fixed: the options go to a file as UTF-16LE text that ends in a NUL character, `efibootmgr -c` takes that file as `-@ <file>`, "Lines 321 to 329 of the script create the entry, and line 334 boots it" (`scripts/wave6-v3.sh` lines 322 to 325 write the file and the entry, 334 boots).
4. Install page, Files: `logs/kvm-host-versions.txt` and `logs/verifier-source-reads.log` were missing. Fixed: two rows.
5. `qubes-issues#8206` plain text. Fixed: a link on both pages. The old reason for plain text is gone: on the current tracker, `check_index.py` `inventory_numbers()` lets proofs and audit notes cite related upstream issues, and with the links in place `check_index.py` prints PASS and `test_index.py` gives 10 passed. #8206 is "Sign boot images" (EXP-U42 `finding-02/report.md`), which the pages call the signed-boot work.
6. Audit page, "What was audited, and how", bullet 1. Fixed: "Boots under OVMF. ... The kickstart rerun booted the ISO itself in the same kind of guest."
7. "The Qubes GRUB 2.06-8". Fixed: "The Qubes GRUB package 2.06-8".
8. W11 in narrative sentences. Fixed in nine sentences: install page (stub step 2, the disk layout, the ISO menu, the ESP stub hash), `pecheck` page (the 0/1 legend, the shipped-binary result), GRUB entry page (the `xl info` check), NVMe rerun (the test disk) and kernel-install rerun (the update command). Kept where the reader needs the exact strings: Setup, Reproduce and Files rows, and the sentence that lists the placeholders used in the logs.
9. Round-8 fixes and kept points. Noted.
10. Spot-checks. Noted.

## GPT 6.3 Astra, non-blocking

11. Finding 4 row. Fixed with point 1.
12. "A volume group name is the same on every install" goes beyond the default setup. Fixed: "The volume group is named `qubes_dom0` on every default install".
13. "The one fault in this boot chain" sounds exhaustive. Fixed: "The problem with the GRUB stub has its own folder."
14. `efibootmgr -u`. Fixed with point 3.
15. `qubes-issues#8206`. Fixed with point 5.
16. to 20. Round-8 dispositions, kept points, page and proof organization, spot-checks. Noted.
21. CHOICE. Noted: the stub page keeps the smaller R4.3 change as the candidate and says neither fix was tested.

## Gemini 4 Carbon, non-blocking

22. Dracut parent README: "reproduced the before, after and reverted results above", but the parent table has a control, a before and an after run. Fixed: "reproduced the before and after results above. A third boot with the stock module restored started the test disk again" (`uefi-nvme-rerun/logs/wave4a.log`, section 09, `RESULT PLANTED_ROOT after 55s`).
23. `efibootmgr -u`. Fixed with point 3.
24. Finding 4 row. Fixed with point 1.
25. Install page, the cleft "`bootctl update` is what `systemd-boot-update.service` runs". Fixed: "The unit `systemd-boot-update.service` runs the same command. Its unit file, read on the bare-metal install, is in `logs/bare-metal-esp-readers.txt`." (line 22 there: `ExecStart=bootctl --no-variables --graceful update`, the command the test ran).
26. Install page, step 2 with three paths. Fixed: "GRUB reads the stub next to it on the ESP. The stub finds the `/boot` filesystem by its UUID and loads `/boot/grub2/grub.cfg`."
27. Agentless passives. Fixed: "The verifier thought through backup archives and the update path as possible sources, but didn't test them." on the audit page, the same on the stub page, and "a qube can give a disk attached with `qvm-block` any filesystem UUID".
28. to 30. Round-8 check, decisions, spot-checks, CHOICE. Noted.

## Other changes in this lane

- The findings table now says where each finding went ("this tracker only", or "already in this tracker, no PR sent" for finding 5), as the lane brief asks.
- Re-checked on 16 Dec: no judge-queue item, submission or open PR covers any finding; qubes-issues#11406, #11407, qubes-anaconda#43 and qubes-core-admin-linux#255 are open (GitHub snapshot of 06:16 UTC); the kernel-install PR item `EXP-U3-ver-xen-efi-install-pr` is still held, so "In this tracker, not sent" stays true.

## Diff size

Markdown only, against the base: 16 files, 1,195 insertions and 1 deletion before; 1,198 insertions and 1 deletion after (two Files rows and the #8206 link definition).
