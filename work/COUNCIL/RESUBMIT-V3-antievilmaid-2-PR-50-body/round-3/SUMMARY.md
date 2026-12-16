# Council RESUBMIT-V3-antievilmaid-2-PR-50-body, round 3 (prose, QubesOS/qubes-antievilmaid), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-antievilmaid-2-PR-50-body/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Kernel and Xen updates on R4.4 print GRUB deprecation warnings when anti-evil-maid is installed. Every `grub2-mkconfig` run prints warnings such as" WITH "On R4.4 with anti-evil-maid installed, `grub2-mkconfig` warns on every run, including during kernel and Xen updates:"
- REPLACE "I built this branch's RPM and installed it with dnf in R4.4 and R4.3 KVM guests." WITH "I built and installed this branch's RPM with dnf in R4.4 and R4.3 KVM guests."
- REPLACE "On both releases, both packages produced byte-identical grub.cfg files for the installed /boot and each test layout." WITH "On both releases, grub.cfg was byte-identical before and after for the installed /boot and each test layout."
- REPLACE "An AEM boot on TPM and TXT hardware wasn't tested." WITH "Untested: AEM boot on TPM and TXT hardware."
- REPLACE "R4.4, the three helpers deleted from the library" WITH "R4.4, three helpers removed"
- REPLACE "R4.4, grub.cfg of the test layouts, shipped vs fix (same result on R4.3)" WITH "Test layouts, shipped vs fixed grub.cfg (R4.4 and R4.3 identical)"

### Reader

1. Anti-evil-maid uses deprecated GRUB helpers to order Xen and kernel boot entries. This PR replaces them with `version_sort` while preserving menu order for the files Qubes packages install.

2. On R4.4, users with anti-evil-maid installed get warnings whenever `grub2-mkconfig` runs, including during kernel and Xen updates. With GRUB 2.14, the command will fail because those helpers are gone.

3. `19_linux_xen_tboot` sorts each list once and reverses it with `tac`. It also adjusts the old-file markers so suffixes such as `.gz` don't affect sorting. The description identifies two cases where menu order changes for nonstandard installations.

4. `version_sort` replaces the removed helpers. Using `tac` keeps newest-first ordering on GRUB 2.06, which ignores `-r`. The ordering for kernels under multiple prefixes matches GRUB's own `20_linux_xen`.

5. I'd check whether the generated boot entries and default selection remain identical on supported R4.3 and R4.4 installations. I'd also check whether the GRUB 2.14 result comes from running that release or removing the three helpers from an older version.

6. “Written with AI assistance: AI models found the cause, wrote the patch and this text, and tested the built package in Qubes OS virtual machines, with nothing checked by hand.”

7. Yes. I'd want to see which GRUB versions were actually tested and whether the comparison covered the complete generated configuration. A change to boot ordering warrants checking both.
