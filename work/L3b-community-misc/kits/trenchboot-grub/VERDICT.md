# TrenchBoot/grub: Multiboot ELF p_filesz/p_memsz check (16b) and SLRT log-format ternary (19)

Recommendation: do not open a PR (real-name sign-off convention, and item 1 belongs in GNU GRUB). Instead EDIT the existing issue #49 in place: item 2 is already fixed on the active branch and the issue currently says otherwise. `[low priority]` tag: already set, keep.

## DCO / sign-off check
- No CONTRIBUTING, no PR template, no DCO bot or required checks (TrenchBoot/.github only holds CI workflows; PR head commits show no check runs or statuses).
- Practice: every commit in every recent merged PR carries `Signed-off-by:` (PRs #42-#48: 13/13 commits); `tb-dev` last 50 commits: 47 signed off (the 3 without are imported upstream GRUB commits). The fork exists to be upstreamed into GNU GRUB, which takes patches on grub-devel with real-name `Signed-off-by:`.
- Our standing rule: never put a pseudonym in `Signed-off-by:`. So: "do not open PR: de-facto real-name DCO sign-off on 100% of contributed commits; code is destined for GNU GRUB".

## Freshness (2026-12-12)
- Active branch is `tb-dev` (`7abf7b64`, 2026-12-05 activity), with `tb-dev-qubes` for Qubes. `master` (`bd7fe35`) is an old GRUB snapshot plus CI; `grub-sl-2.12-v16` (`3be2ffd`, May 2026) is a frozen series branch.
- Item 2 (slrt.c ternary, patch 19): ALREADY FIXED on `tb-dev` and `tb-dev-qubes` by `d1abbefce` "grub-core/loader/slaunch/slrt.c: fix log format for TPM1.2" (Sergii Dmytruk, 2025-02-18). It is only wrong on the older `grub-sl-2.12-v16` branch. Issue #49 presents it as an open bug "on slaunch v16"; that wording is accurate for v16 but misleading, since the maintained branch has had the fix for almost two years.
- Item 1 (multiboot_elfxx.c, patch 16b): still present on `tb-dev` `7abf7b64` (source reading: the relocatable path sizes the segment from `p_memsz` and reads `p_filesz` bytes with no `p_filesz <= p_memsz` check; the existing check at the memset only covers `p_filesz < p_memsz`). Also present in GNU GRUB; the RFC patch to grub-devel was sent by the earlier wave. The ASan harness (earlier lane `sub-f3`) ran on `master`, AEM and v16 branches, not on `tb-dev`. `patch --dry-run` of `16b` on `tb-dev`'s file: applies (offset 28, fuzz 1). That is a dry-run, not a tested fix on `tb-dev`.

## Threat model
Item 1: needs a malicious kernel/module image on the boot partition; Secure Boot verifies before parsing; without it the attacker already controls GRUB. Hardening. Item 2: functional, AMD/TPM 1.2 launches on the v16 branch only.

## Kit
- `issue-edit.md`: replacement body for #49 (edit in place, no new comment).
- No `pr.md`, no patch for upstream PR (see above). Patches stay in the tracker (`final-completion-20261212/16b`, `19`).
