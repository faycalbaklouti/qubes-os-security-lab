# Council RESUBMIT-V3-antievilmaid-2-PR-50-body, round 1 (prose, QubesOS/qubes-antievilmaid), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-antievilmaid-2-PR-50-body/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every `grub2-mkconfig` run prints them, 30 per run on a dom0 with two kernels, for example" WITH "Every `grub2-mkconfig` run prints warnings such as"
- REPLACE "GRUB 2.14 removed these helpers, so with GRUB 2.14 this script will make `grub2-mkconfig` fail." WITH "GRUB 2.14 removed these helpers, so this script will make `grub2-mkconfig` fail there."
- REPLACE "`19_linux_xen_tboot` now sorts the Xen list and the kernel list once, newest first, with `version_sort`, and loops over the result." WITH "`19_linux_xen_tboot` now uses `version_sort` to sort the Xen and kernel lists once each, newest first."
- REPLACE "GRUB's own `20_linux_xen`, which this script was copied from, has done the same since GRUB commit 32d97497." WITH "The original `20_linux_xen` has done this since GRUB commit 32d97497."
- DELETE "Two details differ, as the code comment says."
- REPLACE "The markers for old files have no space, so the version sort still ignores file suffixes such as .gz." WITH "Old-file markers omit spaces so the sort ignores suffixes such as .gz."
- REPLACE "And `tac` reverses the lists, because GRUB 2.06 ignores `version_sort -r`." WITH "`tac` reverses the lists because GRUB 2.06 ignores `version_sort -r`."
- REPLACE "For the file names that Qubes packages install, the menu order stays the same. Other names can move:" WITH "Menu order changes only for names Qubes packages don't install:"
- REPLACE "I built the RPM from this branch and installed it with dnf on R4.4 and R4.3, both running in KVM virtual machines." WITH "I built the RPM from this branch and installed it with dnf in R4.4 and R4.3 KVM guests."
- REPLACE "On R4.4, `grub2-mkconfig` printed 30 deprecation warnings with the shipped package, 0 with the fix and 30 again after going back, and a kernel reinstall with `qubes-dom0-update` went from 30 to 0." WITH "On R4.4 with two kernels, `grub2-mkconfig` printed 30 warnings before the fix, 0 after and 30 on rollback. A `qubes-dom0-update` kernel reinstall went from 30 to 0."
- REPLACE "With the three helpers deleted from a copy of the GRUB 2.12 library, standing in for GRUB 2.14, the shipped script exited with status 127 and the fix wrote the same grub.cfg." WITH "To simulate GRUB 2.14, I removed the three helpers from a copy of the GRUB 2.12 library. The shipped script exited 127; the fix wrote the same grub.cfg."

### Reader

1. The Anti Evil Maid GRUB script still uses deprecated helpers to order Xen and kernel versions. This PR switches to the sorting method used by GRUB’s own Xen script while retaining compatibility with GRUB 2.06.

2. R4.4 users with anti-evil-maid installed see warnings on every kernel or Xen update. With GRUB 2.14, the missing helpers will cause `grub2-mkconfig` to fail.

3. It sorts each list once with `version_sort`, then reverses it with `tac`. It also adjusts the old-file markers so suffixes don't affect sorting. Menu order changes for unversioned `xen.gz` and kernels installed under multiple path prefixes.

4. It follows upstream `20_linux_xen` and avoids relying on `version_sort -r`, which GRUB 2.06 ignores.

5. I'd compare the generated boot entries and default selection before and after the change on both supported releases. I'd also ask whether anyone tested GRUB 2.14 itself or only removed the deprecated helpers from an older installation.

6. “The original `20_linux_xen` has done this since GRUB commit 32d97497.”

   “Written with AI assistance: AI models found the cause, wrote the patch and this text, and tested the built package in Qubes OS virtual machines, with nothing checked by hand.”

7. Yes. The main concern is whether the new sort preserves which Xen and kernel versions boot by default. I'd open it to see which layouts were tested and whether the tests included an actual boot.
