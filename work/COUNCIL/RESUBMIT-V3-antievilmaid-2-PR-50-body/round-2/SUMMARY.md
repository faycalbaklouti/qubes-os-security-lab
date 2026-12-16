# Council RESUBMIT-V3-antievilmaid-2-PR-50-body, round 2 (prose, QubesOS/qubes-antievilmaid), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-antievilmaid-2-PR-50-body/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Kernel and Xen updates on R4.4 print GRUB deprecation warnings when anti-evil-maid is installed. Every `grub2-mkconfig` run prints warnings such as" WITH "On R4.4 with anti-evil-maid installed, `grub2-mkconfig` prints deprecation warnings on every run, including during kernel and Xen updates. For example:"
- REPLACE "`19_linux_xen_tboot` now uses `version_sort` to sort the Xen and kernel lists once each, newest first." WITH "`19_linux_xen_tboot` now calls `version_sort` once per Xen and kernel list, newest first."
- REPLACE "Menu order changes only for names Qubes packages don't install: an unversioned /boot/xen.gz now comes last, and, as in GRUB's own `20_linux_xen`, kernels under several path prefixes are ordered by path first." WITH "Menu order changes only for names Qubes packages don't install: an unversioned /boot/xen.gz comes last, and kernels under multiple prefixes sort by path first, as in GRUB's `20_linux_xen`."
- REPLACE "I built the RPM from this branch and installed it with dnf in R4.4 and R4.3 KVM guests." WITH "I built this branch's RPM and installed it with dnf in R4.4 and R4.3 KVM guests."
- REPLACE "On both releases, grub.cfg was byte-identical with either package for the installed /boot and the test layouts below." WITH "On both releases, both packages produced byte-identical grub.cfg files for the installed /boot and each test layout."

### Reader

1. The anti-evil-maid GRUB script uses deprecated helpers that GRUB 2.14 removed. This PR switches to `version_sort` while preserving the boot menu order for kernels and Xen versions shipped by Qubes.

2. On R4.4 with anti-evil-maid installed, users see warnings whenever `grub2-mkconfig` runs, including during kernel and Xen updates. With GRUB 2.14, generating the configuration will fail.

3. `19_linux_xen_tboot` sorts each list once with `version_sort`, adjusts the old-file markers so extensions don't affect sorting, and uses `tac` to put the newest versions first.

4. GRUB 2.06 ignores `version_sort -r`, so reversing the sorted output keeps compatibility with older GRUB versions. The ordering of kernels under multiple prefixes follows GRUB's `20_linux_xen`.

5. I'd compare the generated menu entries and default boot selection on R4.3 and R4.4, including older kernels and Xen versions. I'd also ask whether the patch was tested against GRUB 2.14 itself or only by removing the deprecated helpers from an older library.

6. I skimmed these sentences:

   > For example: "Warning: version_find_latest() is deprecated. Use version_sort() instead."

   > Written with AI assistance: AI models found the cause, wrote the patch and this text, and tested the built package in Qubes OS virtual machines, with nothing checked by hand.

7. Yes. I'd want to see whether the generated boot entries stay identical for supported layouts and how the tests establish compatibility with GRUB 2.14.
