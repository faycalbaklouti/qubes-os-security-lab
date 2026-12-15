# B2D-trenchboot-grub-49-qemu (judge JQ10)

Edited TrenchBoot/grub#49 body in place once, 12 Dec ~16:30Z: https://github.com/TrenchBoot/grub/issues/49 (no comments existed; live body matched what was read before PATCH). Title unchanged ([bug:low]).
Judgement: the edit helps. The old para 3 said tb-dev was only checked by reading the code and linked a mutable main-branch diff; the QEMU runs are the strongest evidence and were hidden. Changes:
- Para 3 rewritten into short paragraphs: QEMU 8.2.2 boots on tb-dev 7abf7b64 and v16 3be2ffd7, stock vs patched, guard overwrite + `free magic is broken` loop vs `error: invalid ELF segment size.`, normal mb1/mb2 still boot; 4 decisive tb-dev lines visible; untested scope kept (no DRTM hardware, item 2 not on TXT/SKINIT, Secure Boot not tested); immutable patch links at 0200816; no-Signed-off-by note kept.
- One fold with all 16 runs + the two tb-dev VGA screenshots (checked visually: stock shows the free-magic loop, patched shows the error and grub> prompt).
- The 60-line ASan trace fold and the two one-line "with the fix"/realxen folds dropped; their full-log links moved into the harness summary fold. slrt before/after folds kept (only evidence for item 2).
- Body 9321 -> 7155 chars, 4 balanced folds. Final text: JQ10/grub49-final.md
