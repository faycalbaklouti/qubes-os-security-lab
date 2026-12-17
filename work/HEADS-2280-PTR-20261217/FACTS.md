# Facts for the in-place edit of linuxboot/heads#2280

Read on 2026-12-17 at 03:32Z with the anonymous GitHub REST API (raw responses in `live/`).

## What is under review

One new paragraph, the first under the `### Patches (anonymous RFC)` heading:

    Draft PR #2295 is the Heads maintainer's fix for this issue.

Everything else in body.md is the live body, byte for byte (edit.diff shows the only change). The owner decided that this edit adds only that pointer: the rest of the body was judged and posted on 12 Dec and is not being rewritten now. Cuts outside the new paragraph will not be applied.

## The issue (linuxboot/heads#2280)

- Opened by faycalbaklouti (us) on 2026-12-11; open, 0 comments, not locked.
- Title: `Untrusted boot media reaches eval/sed and BusyBox cpio traversal in initrd, and Restricted Boot allows unsigned ISOs [sec:high]`
- Live body: 12,890 characters, sha256 `5465d2c6b5100e5fe36f66eaca253c0fd5fc5e8951eb68fcde9fc02b7e429c88`. It is identical to the text we posted on 2026-12-12 at 17:29Z, so nobody else has edited it.
- Timeline since then: PR #2295 cross-referenced the issue on 2026-12-15 at 14:55:55Z, and nine commits by tlaurion referenced it at 14:59:46Z. No comments.

## The PR (linuxboot/heads#2295)

- Title: `initrd: harden untrusted boot media parsing and extraction (#2280)`
- Author: tlaurion (Thierry Laurion), author_association `COLLABORATOR`.
- State: open, draft, not merged; created 2026-12-15 at 14:55:54Z; 9 commits, 15 files, +357 -124.
- Body, first line: "Fixes the vulnerabilities reported in #2280 and closes the same defect classes found while extending the audit across the boot path:"
- Body, last lines: "Draft until full QEMU ROM boot validation and the disclosure walkthrough on #2280." and "Fixes #2280".
- Its bullet list covers all three problems in the issue (no eval or interpolation of boot config text, `../` traversal blocked in BusyBox cpio unpacking, Restricted Boot refuses unsigned ISOs), plus PCR4 extension before USB autoboot parsing and argument parsing without xargs.
- Comments: 2, both by coderabbitai[bot] (a notice that drafts aren't reviewed automatically).
- We did not build or test PR #2295.

## Why "the Heads maintainer"

- tlaurion authored both merge commits among the last 40 commits on master: "Merge pull request #2277 from gaspar-ilom/hotp-verification-without-boot" (2026-12-15) and "Merge pull request #2262 from tlaurion/deterministic-update-zip" (2026-12-11).
- He also commits directly to master (16 of those 40 commits).
- The README names no maintainer list, and the repository has no MAINTAINERS or CODEOWNERS file.
