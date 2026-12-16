# QubesOS/qubes-antievilmaid#50: decision

Decision: rewrite, keeping the behaviour. The code is written again in this lane (Claude Opus 5.5) because the
lane that wrote the posted commit, BEN-11415-FIX, left no readable transcript. aws2 has no copy, the lane ran on
aws4, and aws4 doesn't answer on ssh. The behaviour, the single-commit layout and the design stay as they are.

## Why the design stays

- Owner: the menu loop of `etc/grub.d/19_linux_xen_tboot` (base lines 220-292). It alone decides the order of the
  Xen files and kernels in the AEM menu, and its two `version_find_latest` calls (lines 222 and 234) are the only
  callers of the deprecated helpers in the repository.
- Existing helper: `version_sort` from GRUB's grub-mkconfig_lib, present in GRUB 2.06, 2.12 and 2.14. `tac`
  comes from coreutils, which the package already depends on.
- Sibling: GRUB's own `20_linux_xen`, which this script was copied from, sorts both lists once since GRUB
  commit 32d97497 and loops with `for`. The fix does the same, with two differences that the comment and the
  commit message explain: `.~1`/`.~2` markers, because upstream's `' 1'`/`' 2'` make `sort -V` stop ignoring the
  `.gz` and `.config` suffixes, and `tac`, because GRUB 2.06 ignores `version_sort -r`.
- Places changed: the two `while` headers and their two list-shrinking lines, plus the two sort lines and one
  comment before the loop. +10 -8 in one file, no new function, no new dependency.
- A helper function for the two sort lines was weighed again (GPT asked for one in BEN-11415-FIX rounds 2 and 3).
  I keep the two inline lines: they match `20_linux_xen` line for line, which is what a maintainer compares the
  script against, and a helper would change the tree that the end-to-end proof ran on.

## What this lane changes

- Code: every changed line written again in this session on a fresh branch from main c085d776. I write the same
  lines, so the tree should stay 448417784ed0aec99668919ade69992e9e74c1d7 and the published proof (run on that
  tree) still holds. If the tree differs, the proof is redone.
- Commit message: written again, shorter, in the repository's style (the guide: 42/62 characters subject, 23% of
  commits have a body; recent ones are short imperative). The commit then changes, so the item is a
  `pr-revision` with a force-push of the same tree.
- Tests: the repository has none (its guide: test on hardware; CI runs only shellcheck and RPM builds), so no test
  commit and nothing to split. Every commit (the one) passes both CI shellcheck commands.
- Body: rewritten by prose_writer.py from FACTS.md, with the testing fold cut to a few sentences and the decisive
  lines only, and the one-sentence disclosure.
- Title: unchanged ("Stop using deprecated GRUB version_find_latest [bug:low]").

## Not changed, recorded as tracker follow-ups (non-security)

- AEM lists `/boot/xen-*.config` files as Xen images (`file_is_not_sym` only skips `xen-syms`).
- With no Xen file in /boot, the AEM block is an empty `if` that `grub2-script-check` rejects.
- qubes-vmm-xen-unified `25_unified_xen_linux` still calls `version_find_latest`.
